local _, ns = ...
---@class BR
local BR = ns

-- Live aura reads for reminder code: single-aura queries, the trackability of a buff in
-- restricted contexts, and the filter of group UNIT_AURA payloads.

local Plain = BR.Secret.Plain
local AuraList = BR.Secret.AuraList
local AuraField = BR.Secret.AuraField
local AuraByIndex = BR.Secret.AuraByIndex

local IsAuraSpellTrackable = BR.Restrictions.IsAuraSpellTrackable
local GameContext = BR.GameContext
local Roster = GameContext.Roster
local IncludesNPCs = Roster.IncludesNPCs

local GetUnitAuraBySpellID = C_UnitAuras.GetUnitAuraBySpellID
local GetPlayerAuraBySpellID = C_UnitAuras.GetPlayerAuraBySpellID
local GetTime = GetTime
local UnitIsUnit = UnitIsUnit
local ipairs = ipairs
local next = next
local pairs = pairs
local type = type
local wipe = wipe

local Auras = {}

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

---The copy that the player cast of a spell on a unit.
---@param unit string
---@param spellIDs SpellID
---@return boolean found
---@return number? remainingTime
---@return number? duration
local function HasOwnCopy(unit, spellIDs)
    local hasBuff, remaining, sourceUnit, duration = Has(unit, spellIDs)
    if not hasBuff or IsPlayerSource(sourceUnit) then
        return hasBuff, remaining, duration
    end
    return HasFromPlayer(unit, spellIDs)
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
Auras.HasFromPlayer = HasFromPlayer
Auras.HasOwnCopy = HasOwnCopy
Auras.IsPlayerSource = IsPlayerSource
Auras.Find = Find
Auras.FindPlayer = FindPlayer
Auras.Each = Each
Auras.ForeignCopy = ForeignCopy
Auras.PlayerAuraByIcon = PlayerAuraByIcon
Auras.RecordInstance = RecordInstance
Auras.QueryIDs = QueryIDs
Auras.IsTrackable = IsTrackable
Auras.SleepingBagRest = SleepingBagRest

BR.Auras = Auras

BR.GameContext.RegisterCache("auraTrackable", InvalidateTrackableCache)
