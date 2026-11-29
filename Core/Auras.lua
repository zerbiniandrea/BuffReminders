local _, ns = ...
---@class BR
local BR = ns

-- Live aura reads for reminder code: single-aura queries, group counts of a buff with the
-- warning lead of each copy, the trackability of a buff in restricted contexts, and the
-- filter of group UNIT_AURA payloads.

local Plain = BR.Secret.Plain
local AuraList = BR.Secret.AuraList
local AuraField = BR.Secret.AuraField
local AuraByIndex = BR.Secret.AuraByIndex

local IsAuraSpellTrackable = BR.Restrictions.IsAuraSpellTrackable
local GameContext = BR.GameContext
local GetPlayerSpecId = GameContext.GetPlayerSpecId
local Roster = GameContext.Roster
local IncludesNPCs = Roster.IncludesNPCs
local GetUnitRole = Roster.GetUnitRole
local currentValidUnits = Roster.GetValidUnits()
local allySpecCache = Roster.GetAllySpecs()

local BUFF_TABLES = BR.BuffData.buffTables
local BuffBeneficiaries = BR.BuffBeneficiaries
local SpecBeneficiaries = BR.SpecBeneficiaries

local GetUnitAuraBySpellID = C_UnitAuras.GetUnitAuraBySpellID
local GetPlayerAuraBySpellID = C_UnitAuras.GetPlayerAuraBySpellID
local GetTime = GetTime
local UnitIsUnit = UnitIsUnit
local ipairs = ipairs
local next = next
local pairs = pairs
local type = type
local mfloor = math.floor
local wipe = wipe

local _, playerClass = UnitClass("player")

local Auras = {}

-- A buff with class variants resolves to one spell ID per unit, so a scan does not
-- query every variant on each member.
local UNIT_CLASS_BUFF_SPELLS = {
    bronze = {
        DEATHKNIGHT = 381732,
        DEMONHUNTER = 381741,
        DRUID = 381746,
        EVOKER = 381748,
        HUNTER = 381749,
        MAGE = 381750,
        MONK = 381751,
        PALADIN = 381752,
        PRIEST = 381753,
        ROGUE = 381754,
        SHAMAN = 381756,
        WARLOCK = 381757,
        WARRIOR = 381758,
    },
}

-- ============================================================================
-- GROUP AURA INSTANCES
-- ============================================================================

-- Spell IDs of the raid, presence and targeted buff tables, class variants included.
local groupTrackedSpells = {}
do
    local function addSpells(val)
        if type(val) == "table" then
            for _, id in ipairs(val) do
                groupTrackedSpells[id] = true
            end
        elseif val then
            groupTrackedSpells[val] = true
        end
    end
    for _, buff in ipairs(BUFF_TABLES.raid) do
        addSpells(buff.spellID)
    end
    for _, buff in ipairs(BUFF_TABLES.presence) do
        addSpells(buff.spellID)
    end
    for _, buff in ipairs(BUFF_TABLES.targeted) do
        addSpells(buff.spellID)
    end
    for _, perClass in pairs(UNIT_CLASS_BUFF_SPELLS) do
        for _, id in pairs(perClass) do
            groupTrackedSpells[id] = true
        end
    end
end

-- Unit token -> auraInstanceIDs of the tracked auras that the last scan found. A
-- removal payload between refreshes matches against this set.
---@type table<string, table<number, true>>
local trackedAuraInstances = {}

---Record the instance ID of a found tracked aura. A secret auraInstanceID is not recorded.
---@param unit string
---@param auraData table
local function RecordInstance(unit, auraData)
    local inst = AuraField(auraData, "auraInstanceID")
    if inst == nil then
        return
    end
    local set = trackedAuraInstances[unit]
    if not set then
        set = {}
        trackedAuraInstances[unit] = set
    end
    set[inst] = true
end

---Forget the instances of the last scan. Call it before a scan of the group.
function Auras.BeginScan()
    for _, set in pairs(trackedAuraInstances) do
        wipe(set)
    end
end

---Whether an added aura is one that the addon tracks on group members. A secret spellId
---reads as not tracked, because in a restricted context the addon queries only
---NeverSecret spells on group members.
---@param aura table
---@return boolean
local function IsTrackedAddedAura(aura)
    local sid = AuraField(aura, "spellId")
    return sid ~= nil and groupTrackedSpells[sid] == true
end

---Whether a removal or update instance ID matches one that the last scan recorded. A
---secret ID never matches, because every recorded ID is plain.
---@param set table<number, true>
---@param id number
---@return boolean
local function IsRecordedInstance(set, id)
    id = Plain(id)
    return id ~= nil and set[id] == true
end

---Whether the UNIT_AURA payload of a group unit adds a tracked spell, or removes or updates
---a recorded instance. A payload without incremental info matters. A secret container
---reads as empty, so its payload does not matter.
---@param unit string
---@param updateInfo table?
---@return boolean
function Auras.GroupPayloadMatters(unit, updateInfo)
    if not updateInfo then
        return true
    end
    -- isFullUpdate can be a secret boolean, and a boolean test on it throws. A secret
    -- isFullUpdate reads as "not a full update".
    if Plain(updateInfo.isFullUpdate) then
        return true
    end
    for _, aura in ipairs(AuraList(updateInfo.addedAuras)) do
        if IsTrackedAddedAura(aura) then
            return true
        end
    end
    local set = trackedAuraInstances[unit]
    if set and next(set) then
        for _, id in ipairs(AuraList(updateInfo.removedAuraInstanceIDs)) do
            if IsRecordedInstance(set, id) then
                return true
            end
        end
        for _, id in ipairs(AuraList(updateInfo.updatedAuraInstanceIDs)) do
            if IsRecordedInstance(set, id) then
                return true
            end
        end
    end
    return false
end

-- ============================================================================
-- SINGLE-AURA READS
-- ============================================================================

---Check if unit has a specific buff (handles single spellID or table of spellIDs)
---@param unit string
---@param spellIDs SpellID
---@return boolean hasBuff
---@return number? remainingTime
---@return string? sourceUnit
---@return number? duration Full duration of the aura, nil or 0 when it never expires
local function Has(unit, spellIDs)
    if type(spellIDs) == "number" then
        local auraData = GetUnitAuraBySpellID(unit, spellIDs)
        if auraData then
            if unit ~= "player" then
                RecordInstance(unit, auraData)
            end
            local remaining
            local exp = AuraField(auraData, "expirationTime")
            if exp and exp > 0 then
                remaining = exp - GetTime()
            end
            return true, remaining, AuraField(auraData, "sourceUnit"), AuraField(auraData, "duration")
        end
        return false, nil, nil
    end

    for _, id in ipairs(spellIDs) do
        local auraData = GetUnitAuraBySpellID(unit, id)
        if auraData then
            if unit ~= "player" then
                RecordInstance(unit, auraData)
            end
            local remaining
            local exp = AuraField(auraData, "expirationTime")
            if exp and exp > 0 then
                remaining = exp - GetTime()
            end
            return true, remaining, AuraField(auraData, "sourceUnit"), AuraField(auraData, "duration")
        end
    end

    return false, nil, nil
end

---The aura of the first spell ID on the unit that GetUnitAuraBySpellID finds. The fields are
---unsanitized. Unlike Has, it records no instance for the group payload filter.
---@param unit string
---@param spellIDs SpellID
---@return table? auraData
---@return number? queriedID The ID of the list that matched
local function Find(unit, spellIDs)
    if type(spellIDs) == "number" then
        local auraData = GetUnitAuraBySpellID(unit, spellIDs)
        if auraData then
            return auraData, spellIDs
        end
        return nil
    end
    for _, id in ipairs(spellIDs) do
        local auraData = GetUnitAuraBySpellID(unit, id)
        if auraData then
            return auraData, id
        end
    end
    return nil
end

---Find on the player through GetPlayerAuraBySpellID, which matches the exact rank ID.
---@param spellIDs SpellID
---@return table? auraData
---@return number? queriedID The ID of the list that matched
local function FindPlayer(spellIDs)
    if type(spellIDs) == "number" then
        local auraData = GetPlayerAuraBySpellID(spellIDs)
        if auraData then
            return auraData, spellIDs
        end
        return nil
    end
    for _, id in ipairs(spellIDs) do
        local auraData = GetPlayerAuraBySpellID(id)
        if auraData then
            return auraData, id
        end
    end
    return nil
end

-- One iterator per filter, so a scan allocates no closure.
---@type table<string, fun(unit: string, index: integer): integer?, table?>
local eachIterators = {}

---Iterate the auras of a unit that pass the filter, as index and aura. In a restricted
---context, the loop yields nothing.
---@param unit string
---@param filter string
---@return fun(unit: string, index: integer): integer?, table?
---@return string unit
---@return integer index
local function Each(unit, filter)
    local iterator = eachIterators[filter]
    if not iterator then
        iterator = function(u, index)
            index = index + 1
            local auraData = AuraByIndex(u, index, filter)
            if auraData then
                return index, auraData
            end
            return nil
        end
        eachIterators[filter] = iterator
    end
    return iterator, unit, 0
end

---Resolve the specific spell ID(s) the addon queries for this unit.
---@param buffKey string?
---@param spellIDs SpellID
---@param class string?
---@return SpellID
local function UnitSpellIDs(buffKey, spellIDs, class)
    local perClass = buffKey and UNIT_CLASS_BUFF_SPELLS[buffKey]
    if perClass and class then
        return perClass[class] or spellIDs
    end
    return spellIDs
end

-- Per-aura match tests. AuraField reads a secret field as nil, so a secret aura never
-- matches and the call site needs no pcall.
---@param auraData table
---@param singleId number?
---@param spellIDs SpellID
---@return boolean
local function MatchesSpellIDs(auraData, singleId, spellIDs)
    local sid = AuraField(auraData, "spellId")
    if sid == nil then
        return false
    end
    if singleId then
        return sid == singleId
    end
    local idList = spellIDs --[[@as number[] ]]
    for _, id in ipairs(idList) do
        if sid == id then
            return true
        end
    end
    return false
end

---@param auraData table
---@param iconID number
---@return boolean
local function MatchesIcon(auraData, iconID)
    return AuraField(auraData, "icon") == iconID
end

---Scan the buffs that the player cast on a unit for a spell ID or any of a list.
---GetUnitAuraBySpellID can return the copy of another caster, for example when two
---Augmentation Evokers cast Blistering Scales on one tank.
---@param unit string
---@param spellIDs SpellID
---@return boolean found
---@return number? remainingTime
---@return number? duration
local function HasFromPlayer(unit, spellIDs)
    local singleId = type(spellIDs) == "number" and spellIDs or nil ---@type number?
    local i = 1
    local auraData = AuraByIndex(unit, i, "HELPFUL|PLAYER")
    while auraData do
        if MatchesSpellIDs(auraData, singleId, spellIDs) then
            if unit ~= "player" then
                RecordInstance(unit, auraData)
            end
            local remaining
            local exp = AuraField(auraData, "expirationTime")
            if exp and exp > 0 then
                remaining = exp - GetTime()
            end
            return true, remaining, AuraField(auraData, "duration")
        end
        i = i + 1
        auraData = AuraByIndex(unit, i, "HELPFUL|PLAYER")
    end
    return false, nil
end

---The first helpful aura on the player with this icon.
---@param iconID number
---@return table? auraData
local function PlayerAuraByIcon(iconID)
    local i = 1
    local auraData = AuraByIndex("player", i, "HELPFUL")
    while auraData do
        if MatchesIcon(auraData, iconID) then
            return auraData
        end
        i = i + 1
        auraData = AuraByIndex("player", i, "HELPFUL")
    end
    return nil
end

---The first helpful aura on a unit with one of the spell IDs, from a caster other than the
---player. A nil source counts as another caster.
---@param unit string
---@param spellIDs SpellID
---@return table|false aura false when no such aura is on the unit
local function ForeignCopy(unit, spellIDs)
    local index = 1
    local aura = AuraByIndex(unit, index, "HELPFUL")
    while aura do
        local source = AuraField(aura, "sourceUnit")
        if MatchesSpellIDs(aura, nil, spellIDs) and not (source and Plain(UnitIsUnit(source, "player")) == true) then
            return aura
        end
        index = index + 1
        aura = AuraByIndex(unit, index, "HELPFUL")
    end
    return false
end

-- ============================================================================
-- GROUP COUNTS
-- ============================================================================

-- Union of all spec IDs across SpecBeneficiaries tables.
-- Specs not in this set (starter specs, future specs) fall back to class-based filtering.
local knownSpecIds = {}
for _, specTable in pairs(SpecBeneficiaries) do
    for specId in pairs(specTable) do
        knownSpecIds[specId] = true
    end
end

---Check if a unit benefits from a buff using spec (preferred) or class (fallback)
---@param specBeneficiaries table? Spec-level beneficiary table for this buff key
---@param beneficiaries table? Class-level beneficiary table for this buff key
---@param specId number? Unit's spec ID (nil if unknown)
---@param class string? Unit's class
---@return boolean
local function UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, specId, class)
    if specBeneficiaries and specId and knownSpecIds[specId] then
        return specBeneficiaries[specId] or false
    end
    if beneficiaries then
        return beneficiaries[class] or false
    end
    return true -- no filter = everyone benefits
end

-- The warning window of an aura copy (its lead), and the choice of the copy that a
-- multi-member scan reports.
local Lead = {}

---Seconds before the end of an aura when its warning starts: a share of its full
---duration, at most the threshold. An aura of 5 minutes or less shows only when missing.
---The share rounds down to whole minutes (at least 1), so the first timer label
---that the icon shows matches the lead.
---An unknown duration (nil, 0, or secret) uses the threshold.
---@param duration? number
---@param threshold number Seconds
---@param floor? number Seconds. Ignores the share cap, but stays a minute under the full duration
---@param share number Fraction of the duration
---@return number? lead nil when the aura never warns
function Lead.Of(duration, threshold, floor, share)
    floor = floor or 0
    if not duration or duration <= 0 then
        return threshold > floor and threshold or floor
    end
    if duration <= 300 then
        return nil
    end
    local lead = mfloor(duration * share / 60) * 60
    if lead < 60 then
        lead = 60
    end
    if lead > threshold then
        lead = threshold
    end
    if floor > lead then
        lead = floor < duration - 60 and floor or duration - 60
    end
    return lead
end

---Fold one copy into the best copy of a scan. A copy in its window beats one outside
---it. Among copies in their window, the one that ends first wins. Among the others,
---the one that enters its window first wins. nextSlack is the earliest entry into a
---window, so a render can follow it.
---@param remaining number
---@param lead number
---@param bestRemaining? number
---@param bestLead? number
---@param nextSlack? number
---@return number bestRemaining
---@return number bestLead
---@return number? nextSlack
function Lead.Pick(remaining, lead, bestRemaining, bestLead, nextSlack)
    local slack = remaining - lead
    if slack >= 0 and (not nextSlack or slack < nextSlack) then
        nextSlack = slack
    end
    if not bestRemaining or not bestLead then
        return remaining, lead, nextSlack
    end
    local inWindow = slack < 0
    local better
    if inWindow ~= (bestRemaining < bestLead) then
        better = inWindow
    elseif inWindow then
        better = remaining < bestRemaining
    else
        better = slack < bestRemaining - bestLead
    end
    if better then
        return remaining, lead, nextSlack
    end
    return bestRemaining, bestLead, nextSlack
end

---Copies in their warning window that a click on a castOnMissing buff can renew, from
---the last refresh. The player, if listed, is "player".
---@class RenewTargets
---@field units string[]
---@field remaining table<string, number> Remaining time of the copy of each unit

---Add a copy in its warning window to the renew targets, unless a cast cannot renew it.
---@param renew RenewTargets
---@param renewBlocked? fun(unit: string): boolean
---@param unit string
---@param remaining number
---@return boolean added
local function AddRenewTarget(renew, renewBlocked, unit, remaining)
    if renewBlocked and renewBlocked(unit) then
        return false
    end
    if unit ~= "player" and Plain(UnitIsUnit(unit, "player")) == true then
        unit = "player"
    end
    renew.units[#renew.units + 1] = unit
    renew.remaining[unit] = remaining
    return true
end

---Count group members missing a buff
---@param spellIDs SpellID
---@param buffKey? string Used for class benefit filtering
---@param playerOnly? boolean Only check the player, not the group
---@param playersOnly? boolean Exclude NPCs from the count, for example for a buff that NPCs provide themselves
---@param partyOnly? boolean In a raid, count only the player's subgroup
---@param threshold number Input of Lead.Of
---@param floor number Input of Lead.Of
---@param share number Input of Lead.Of
---@param missingUnits? string[] Wiped, then filled with the unit of each counted member who lacks the buff
---@param castBlocked? fun(unit: string): boolean
---@param renew? RenewTargets Filled with each copy in its warning window that a cast can renew
---@param renewBlocked? fun(unit: string): boolean A blocked copy does not warn the caster
---@return number missing
---@return number total
---@return number? minRemaining Remaining time of the copy that Lead.Pick chose
---@return number? minLead Lead of that copy
---@return number? nextSlack Seconds until the next copy enters its window
local function CountMissingBuff(
    spellIDs,
    buffKey,
    playerOnly,
    playersOnly,
    partyOnly,
    threshold,
    floor,
    share,
    missingUnits,
    castBlocked,
    renew,
    renewBlocked
)
    if missingUnits then
        wipe(missingUnits)
    end
    local missing = 0
    local total = 0
    local minRemaining, minLead, nextSlack = nil, nil, nil
    local beneficiaries = BuffBeneficiaries[buffKey]
    local specBeneficiaries = SpecBeneficiaries[buffKey]

    if playerOnly or #currentValidUnits <= 1 then
        if not UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, GetPlayerSpecId(), playerClass) then
            return 0, 0, nil
        end
        total = 1
        local hasBuff, remaining, _, duration = Has("player", UnitSpellIDs(buffKey, spellIDs, playerClass))
        if not hasBuff and castBlocked and castBlocked("player") then
            hasBuff = true
        end
        if not hasBuff then
            missing = 1
            if missingUnits then
                missingUnits[1] = "player"
            end
        elseif remaining then
            minLead = Lead.Of(duration, threshold, floor, share)
            if
                renew
                and minLead
                and remaining < minLead
                and not AddRenewTarget(renew, renewBlocked, "player", remaining)
            then
                minLead = nil
            end
            minRemaining = minLead and remaining
        end
        return missing, total, minRemaining, minLead
    end

    local countNPCs = IncludesNPCs() and not GameContext.IsInCombat() and not playersOnly
    for _, data in ipairs(currentValidUnits) do
        -- In combat, NPCs do not count: NPC-cast raid buff IDs, for example 432661, are
        -- secret, so Has reads nil.
        if (data.isPlayer or countNPCs) and (data.inPlayerParty or not partyOnly) then
            if UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, allySpecCache[data.name], data.class) then
                local hasBuff, remaining, _, duration = Has(data.unit, UnitSpellIDs(buffKey, spellIDs, data.class))
                if not hasBuff and castBlocked and castBlocked(data.unit) then
                    hasBuff = true
                end
                -- A phased ally counts only when it has the buff, because nobody can cast on it.
                if not (data.isPhased and not hasBuff) then
                    total = total + 1
                    if not hasBuff then
                        missing = missing + 1
                        if missingUnits then
                            -- The player is listed as "player", also as a raidN unit.
                            local isSelf = data.unit == "player" or Plain(UnitIsUnit(data.unit, "player")) == true
                            missingUnits[missing] = isSelf and "player" or data.unit
                        end
                    elseif remaining and not (renew and data.isPhased) then
                        local lead = Lead.Of(duration, threshold, floor, share)
                        if
                            renew
                            and lead
                            and remaining < lead
                            and not AddRenewTarget(renew, renewBlocked, data.unit, remaining)
                        then
                            lead = nil
                        end
                        if lead then
                            minRemaining, minLead, nextSlack =
                                Lead.Pick(remaining, lead, minRemaining, minLead, nextSlack)
                        end
                    end
                end
            end
        end
    end

    return missing, total, minRemaining, minLead, nextSlack
end

---Check if anyone in the group has a presence buff active
---@param spellIDs SpellID
---@param playerOnly? boolean Only check the player, not the group
---@param playerCastOnly? boolean Count only auras cast by the player (copies = "own" for the caster class)
---@param partyOnly? boolean In a raid, look only in the player's subgroup
---@param threshold number Input of Lead.Of
---@param floor number Input of Lead.Of
---@param share number Input of Lead.Of
---@return boolean hasBuff
---@return number? minRemaining Remaining time of the copy that Lead.Pick chose
---@return table? targetEntry First non-player unit entry that has the buff
---@return number? minLead Lead of that copy
---@return number? nextSlack Seconds until the next copy enters its window
local function HasPresenceBuff(spellIDs, playerOnly, playerCastOnly, partyOnly, threshold, floor, share)
    if playerOnly or #currentValidUnits <= 1 then
        local hasBuff, remaining, duration, _
        if playerCastOnly then
            hasBuff, remaining, duration = HasFromPlayer("player", spellIDs)
        else
            hasBuff, remaining, _, duration = Has("player", spellIDs)
        end
        local lead = remaining and Lead.Of(duration, threshold, floor, share)
        return hasBuff, lead and remaining, nil, lead
    end

    local minRemaining, minLead, nextSlack = nil, nil, nil
    local found = false
    local targetEntry = nil
    local countNPCs = IncludesNPCs()

    for _, data in ipairs(currentValidUnits) do
        if (data.isPlayer or countNPCs) and (data.inPlayerParty or not partyOnly) then
            local hasBuff, remaining, sourceUnit, duration = Has(data.unit, spellIDs)
            -- The copy of another caster can hide the copy of the player.
            if playerCastOnly and hasBuff and not (sourceUnit and Plain(UnitIsUnit(sourceUnit, "player"))) then
                hasBuff, remaining, duration = HasFromPlayer(data.unit, spellIDs)
            end
            if hasBuff then
                found = true
                if not targetEntry and not Plain(UnitIsUnit(data.unit, "player")) then
                    targetEntry = data
                end
                if not remaining then
                    return true, nil, targetEntry -- a copy that never expires ends the scan
                end
                local lead = Lead.Of(duration, threshold, floor, share)
                if lead then
                    minRemaining, minLead, nextSlack = Lead.Pick(remaining, lead, minRemaining, minLead, nextSlack)
                end
            end
        end
    end

    return found, minRemaining, targetEntry, minLead, nextSlack
end

---Check if player's buff is active on anyone in the group
---@param spellID number
---@param role? RoleType Only check units with this role
---@param threshold number Input of Lead.Of
---@param floor number Input of Lead.Of
---@param share number Input of Lead.Of
---@return boolean
---@return number? minRemaining Remaining time of the copy that Lead.Pick chose
---@return table? targetEntry Unit entry of a non-player target with the buff, for target memory
---@return number? minLead Lead of that copy
---@return number? nextSlack Seconds until the next copy enters its window
local function IsPlayerBuffActive(spellID, role, threshold, floor, share)
    local minRemaining, minLead, nextSlack = nil, nil, nil
    local found = false
    local targetEntry = nil
    local hasBeneficiary = not role
    local countNPCs = IncludesNPCs()
    for _, data in ipairs(currentValidUnits) do
        if data.isPlayer or countNPCs then
            if not role or GetUnitRole(data) == role then
                hasBeneficiary = true
                local hasBuff, remaining, sourceUnit, duration = Has(data.unit, spellID)
                if hasBuff then
                    local isFromPlayer = sourceUnit and Plain(UnitIsUnit(sourceUnit, "player"))
                    if not isFromPlayer then
                        -- The copy of another caster can hide the copy of the player.
                        isFromPlayer, remaining, duration = HasFromPlayer(data.unit, spellID)
                    end
                    if isFromPlayer then
                        found = true
                        if not targetEntry and not Plain(UnitIsUnit(data.unit, "player")) then
                            targetEntry = data
                        end
                        if not remaining then
                            return true, nil, targetEntry
                        end
                        local lead = Lead.Of(duration, threshold, floor, share)
                        if lead then
                            minRemaining, minLead, nextSlack =
                                Lead.Pick(remaining, lead, minRemaining, minLead, nextSlack)
                        end
                    end
                end
            end
        end
    end
    -- With no living member of the role, nothing needs a cast.
    if not hasBeneficiary then
        return true
    end
    return found, minRemaining, targetEntry, minLead, nextSlack
end

-- ============================================================================
-- TRACKABILITY
-- ============================================================================

---The spell IDs that the aura check of a buff queries through Auras.Has.
---@param buff BuffDef
---@return SpellID|false|nil ids false: the check scans the aura list by icon. nil: the check reads no aura
local function QueryIDs(buff)
    if buff.checkWeaponEnchant or buff.checkWeaponEnchantOH then
        return nil
    end
    if buff.itemID and not buff.spellID and not buff.buffIconID then
        return nil
    end
    if buff.enchantID and not buff.requiresBuffWithEnchant then
        return nil
    end
    if buff.buffIconID then
        return false
    end
    return buff.casterBuffId or buff.buffIdOverride or buff.spellID
end

---Whether the detection of a buff works in aura-restricted contexts.
---A check that reads no aura is always safe. An aura list scan throws in restricted contexts.
---A spell ID query requires every queried ID except npcSpellID to classify as never secret.
---@param buff BuffDef
---@return boolean
local function ComputeTrackable(buff)
    local idsToCheck = QueryIDs(buff)
    if idsToCheck == false then
        return false
    end
    if not idsToCheck then
        return true
    end

    if type(idsToCheck) == "number" then
        return IsAuraSpellTrackable(idsToCheck)
    end
    for _, id in ipairs(idsToCheck) do
        if id ~= buff.npcSpellID and not IsAuraSpellTrackable(id) then
            return false
        end
    end
    return true
end

-- Keyed weakly by the buff def. A cache field on the def would leak into the saved
-- data, because custom buff and loadout defs are the live SavedVariables tables.
---@type table<table, boolean>
local auraTrackableCache = setmetatable({}, { __mode = "k" })

---@param buff BuffDef
---@return boolean
local function IsTrackable(buff)
    local result = auraTrackableCache[buff]
    if result == nil then
        result = ComputeTrackable(buff)
        auraTrackableCache[buff] = result
    end
    -- Outside follower content, no member can carry the NPC copy, so its secrecy does not matter.
    local npcID = buff.npcSpellID
    if result and npcID and IncludesNPCs() then
        return IsAuraSpellTrackable(npcID)
    end
    return result
end

---A hotfix can reclassify a spell mid-session.
local function InvalidateTrackableCache()
    auraTrackableCache = setmetatable({}, { __mode = "k" })
    BR.Restrictions.InvalidateSpellSecrecyCache()
end

Auras.Has = Has
Auras.Find = Find
Auras.FindPlayer = FindPlayer
Auras.Each = Each
Auras.ForeignCopy = ForeignCopy
Auras.Lead = Lead
Auras.CountMissing = CountMissingBuff
Auras.HasPresence = HasPresenceBuff
Auras.IsPlayerBuffActive = IsPlayerBuffActive
Auras.PlayerAuraByIcon = PlayerAuraByIcon
Auras.RecordInstance = RecordInstance
Auras.QueryIDs = QueryIDs
Auras.IsTrackable = IsTrackable

BR.Auras = Auras

BR.GameContext.RegisterCache("auraTrackable", InvalidateTrackableCache)
