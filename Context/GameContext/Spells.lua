local _, ns = ...
---@class BR
local BR = ns

-- Cached spell facts of the player.

local IsSpellKnown = C_SpellBook.IsSpellKnown
local Plain = BR.Secret.Plain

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

BR.GameContext.Spells = Spells

BR.GameContext.RegisterCache("spell", InvalidateSpellCache)
BR.GameContext.RegisterCache("tracking", InvalidateTrackingCache)
BR.GameContext.RegisterCache("spellUsable", InvalidateSpellUsableCache)
