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
local Roster = GameContext.Roster
local IncludesNPCs = Roster.IncludesNPCs
local GetUnitRole = Roster.GetUnitRole
local currentValidUnits = Roster.GetValidUnits()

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

-- Spell IDs that the categories read on group members.
---@type table<number, true>
local groupTrackedSpells = {}

---Add a spell ID that a category reads on group members. An added aura of it refreshes the group.
---@param spellID number
function Auras.TrackGroupSpell(spellID)
    groupTrackedSpells[spellID] = true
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

---Whether the player cast the aura. A nil or secret source reads false.
---@param sourceUnit string?
---@return boolean
local function IsPlayerSource(sourceUnit)
    if not sourceUnit then
        return false
    end
    return Plain(UnitIsUnit(sourceUnit, "player")) == true
end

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

---The spell ID of each class for a buff with class variants.
---@param buffKey string
---@return table<string, number>? perClass nil when the buff has no class variants
function Auras.ClassVariants(buffKey)
    return UNIT_CLASS_BUFF_SPELLS[buffKey]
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
        if MatchesSpellIDs(aura, nil, spellIDs) and not IsPlayerSource(source) then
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
            if playerCastOnly and hasBuff and not IsPlayerSource(sourceUnit) then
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
                    local isFromPlayer = IsPlayerSource(sourceUnit)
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

local SLEEPING_BAG_REST_AURA = BR.ByClient({ retail = BR.NONE, forever = 1331671 }) -- Resting, in a Cozy Sleeping Bag

---The aura of the player while the player lies in a sleeping bag.
---@return table? auraData
local function SleepingBagRest()
    return SLEEPING_BAG_REST_AURA and Find("player", SLEEPING_BAG_REST_AURA)
end

---A hotfix can reclassify a spell mid-session.
local function InvalidateTrackableCache()
    auraTrackableCache = setmetatable({}, { __mode = "k" })
    BR.Restrictions.InvalidateSpellSecrecyCache()
end

Auras.Has = Has
Auras.IsPlayerSource = IsPlayerSource
Auras.Find = Find
Auras.FindPlayer = FindPlayer
Auras.Each = Each
Auras.ForeignCopy = ForeignCopy
Auras.Lead = Lead
Auras.HasPresence = HasPresenceBuff
Auras.IsPlayerBuffActive = IsPlayerBuffActive
Auras.PlayerAuraByIcon = PlayerAuraByIcon
Auras.RecordInstance = RecordInstance
Auras.QueryIDs = QueryIDs
Auras.IsTrackable = IsTrackable
Auras.SleepingBagRest = SleepingBagRest

BR.Auras = Auras

BR.GameContext.RegisterCache("auraTrackable", InvalidateTrackableCache)
