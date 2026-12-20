local _, ns = ...
---@class BR
local BR = ns

-- Cached spell facts of the player.

local IsSpellKnown = C_SpellBook.IsSpellKnown
local Plain = BR.Secret.Plain
local CooldownsRestricted = BR.Restrictions.CooldownsRestricted
local GetTime = GetTime
local wipe = wipe

local Spells = {}

-- The next call overwrites the shared buffer, so a caller must consume the result at once.
local singleSpellBuf = {}
---@param val SpellID
---@return number[]
function Spells.AsList(val)
    if type(val) == "table" then
        return val
    end
    singleSpellBuf[1] = val
    return singleSpellBuf
end
local AsList = Spells.AsList

---@param spellID number
---@return boolean valid
---@return string? name
---@return number? iconID
function Spells.Validate(spellID)
    -- pcall: the ID is user-entered and an invalid ID can throw.
    local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
    if not ok or not info then
        return false
    end
    return true, info.name, info.iconID
end

local cachedSpellKnowledge = {}

---Check if player knows a spell (cached version of C_SpellBook.IsSpellKnown)
---@param spellID number
---@return boolean
function Spells.IsKnown(spellID)
    if cachedSpellKnowledge[spellID] ~= nil then
        return cachedSpellKnowledge[spellID]
    end
    local knows = IsSpellKnown(spellID)
    cachedSpellKnowledge[spellID] = knows
    return knows
end
local IsKnown = Spells.IsKnown

---The first spell of the list that the player knows. A rank list starts with the highest rank.
---@param spellIDs number[]
---@return number?
function Spells.FirstKnown(spellIDs)
    for _, id in ipairs(spellIDs) do
        if IsKnown(id) then
            return id
        end
    end
    return nil
end

---@param spellIDs SpellID
---@return boolean
function Spells.KnowsAny(spellIDs)
    for _, id in ipairs(AsList(spellIDs)) do
        if IsKnown(id) then
            return true
        end
    end
    return false
end

---The spells of a flyout that the player knows, in slot order. Reads live.
---@param flyoutID number
---@return number[]? spellIDs nil when the player does not know the flyout
function Spells.KnownFlyoutSpells(flyoutID)
    local ok, _, _, numSlots, isKnown = pcall(GetFlyoutInfo, flyoutID)
    if not ok or not isKnown or not numSlots then
        return nil
    end
    local spellIDs = {}
    for i = 1, numSlots do
        local slotOk, spellID, _, slotIsKnown = pcall(GetFlyoutSlotInfo, flyoutID, i)
        if slotOk and spellID and slotIsKnown then
            spellIDs[#spellIDs + 1] = spellID
        end
    end
    return spellIDs
end

local function InvalidateSpellCache()
    cachedSpellKnowledge = {}
end

local trackingActive ---@type boolean? nil = not read
local function InvalidateTrackingCache()
    trackingActive = nil
end

do
    local GetNumTrackingTypes = C_Minimap and C_Minimap.GetNumTrackingTypes
    local GetTrackingInfo = C_Minimap and C_Minimap.GetTrackingInfo
    local GetTrackingTexture = GetTrackingTexture

    -- A town type (banker, flight master) is not a spell and can stay on, so only a
    -- spell type counts. A secret flag counts as active, so the reminder fails closed.
    ---@return boolean
    local function ReadTrackingActive()
        if GetNumTrackingTypes and GetTrackingInfo then
            local count = Plain(GetNumTrackingTypes())
            -- An unreadable or empty list (before the minimap loads) is not proof of no tracking.
            if not count or count == 0 then
                return true
            end
            for i = 1, count do
                -- Some builds return a table, others return name, texture, active, type, subType, spellID.
                local info, _, active, trackingType, _, spellID = GetTrackingInfo(i)
                if type(info) == "table" then
                    active, trackingType, spellID = info.active, info.type, info.spellID
                end
                trackingType = Plain(trackingType)
                local isSpell = trackingType == "spell" or (trackingType == nil and Plain(spellID) ~= nil)
                if Plain(active) ~= false and isSpell then
                    return true
                end
            end
            return false
        end
        if GetTrackingTexture then
            return GetTrackingTexture() ~= nil
        end
        return true
    end

    ---Whether a tracking spell is active (cached). true on a client with no tracking API.
    ---@return boolean
    function Spells.IsTrackingActive()
        if trackingActive == nil then
            trackingActive = ReadTrackingActive()
        end
        return trackingActive
    end
end

local IsSpellUsable = C_Spell.IsSpellUsable
---@type table<number, boolean>
local cachedSpellUsable = {}

---@param spellID number
---@return boolean
function Spells.IsUsable(spellID)
    local usable = cachedSpellUsable[spellID]
    if usable == nil then
        usable = IsSpellUsable(spellID) == true
        cachedSpellUsable[spellID] = usable
    end
    return usable
end

---@return boolean held Whether the cache held data
local function InvalidateSpellUsableCache()
    local held = next(cachedSpellUsable) ~= nil
    wipe(cachedSpellUsable)
    return held
end

-- A cooldown of this length or less is the global cooldown.
local GLOBAL_COOLDOWN = 1.5

---"unknown": cooldowns are secret, or the read failed.
---@alias CooldownStatus "ready"|"cooling"|"unknown"

---@alias CooldownStateFn fun(id: number, ignoreGlobalCooldown?: boolean): CooldownStatus, number?

---A cached cooldown read over a WoW read. The state function returns readyIn, the seconds
---until a "cooling" ID is ready. ignoreGlobalCooldown reads a global cooldown as ready.
---@param read fun(id: number): start: number?, duration: number?, enabled: boolean?
---@return CooldownStateFn state
---@return fun(): boolean invalidate Returns whether the cache held data
function Spells.CooldownCache(read)
    ---@type table<number, number> ID -> GetTime() at which the ID is ready
    local readyAtByID = {}
    ---@type table<number, number>
    local durationByID = {}

    local function State(id, ignoreGlobalCooldown)
        if CooldownsRestricted() then
            return "unknown"
        end
        local readyAt = readyAtByID[id]
        if readyAt == nil then
            local start, duration, enabled = read(id)
            start, duration = Plain(start), Plain(duration)
            if not start or not duration then
                return "unknown"
            end
            -- A cooldown paused until combat ends has no end time yet.
            if duration > 0 and Plain(enabled) == false then
                readyAt = math.huge
            else
                readyAt = duration > 0 and start + duration or 0
            end
            readyAtByID[id] = readyAt
            durationByID[id] = duration
        end
        if ignoreGlobalCooldown and durationByID[id] <= GLOBAL_COOLDOWN then
            return "ready"
        end
        if readyAt == math.huge then
            return "cooling"
        end
        local readyIn = readyAt - GetTime()
        if readyIn > 0 then
            return "cooling", readyIn
        end
        return "ready"
    end

    local function Invalidate()
        local held = next(readyAtByID) ~= nil
        wipe(readyAtByID)
        wipe(durationByID)
        return held
    end

    return State, Invalidate
end

local GetSpellCooldown = C_Spell.GetSpellCooldown
local InvalidateSpellCooldownCache
---@type CooldownStateFn
Spells.CooldownState, InvalidateSpellCooldownCache = Spells.CooldownCache(function(spellID)
    local info = GetSpellCooldown(spellID)
    if info then
        return info.startTime, info.duration, info.isEnabled
    end
end)

BR.GameContext.Spells = Spells

BR.GameContext.RegisterCache("spell", InvalidateSpellCache)
BR.GameContext.RegisterCache("tracking", InvalidateTrackingCache)
BR.GameContext.RegisterCache("spellUsable", InvalidateSpellUsableCache)
BR.GameContext.RegisterCache("spellCooldown", InvalidateSpellCooldownCache)
