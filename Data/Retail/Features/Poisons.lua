local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- Rogue poison reminder: the poisons that the rogue lacks of each kind, the poison that
-- the click applies, and the poison that expires first.

local L = BR.L
local min = math.min
local AuraField = BR.Secret.AuraField
local GetTime = GetTime
local Define = BR.BuffCatalog.Define

local poisonCache = {
    time = -1,
    activeL = 0,
    activeNL = 0,
    requiredL = 0,
    requiredNL = 0,
    knownL = 0,
    knownNL = 0,
    missingL = nil, ---@type number|nil First missing lethal spell ID by priority
    missingNL = nil, ---@type number|nil First missing non-lethal spell ID by priority
    minRemaining = nil, ---@type number|nil Seconds until the soonest-expiring poison ends
    expiringID = nil, ---@type number|nil Spell ID of the soonest-expiring poison
    nextCastID = nil, ---@type number|nil Spell ID of the next poison to apply
}

local poisonScratch = { lethal = {}, nonLethal = {} }

---Ordered enabled spell IDs of a category.
---The result is a shared scratch list: it is valid only until the next call.
---@param category "lethal"|"nonLethal"
---@return number[] orderedSpellIDs
local function GetEnabledPoisons(category)
    local out = poisonScratch[category]
    local count = 0
    for _, entry in ipairs(BR.PoisonPreferences.List(category)) do
        if entry and entry.enabled and entry.spellID then
            count = count + 1
            out[count] = entry.spellID
        end
    end
    for i = #out, count + 1, -1 do
        out[i] = nil
    end
    return out
end

---@param poisons number[] Enabled spell IDs in priority order
---@param now number
---@return number active, number known, number|nil missing, number|nil minRemaining, number|nil expiringID
local function ScanPoisonCategory(poisons, now)
    local active, known, missing = 0, 0, nil
    local minRem, expID = nil, nil
    for _, id in ipairs(poisons) do
        local isKnown = BR.GameContext.Spells.IsKnown(id)
        if isKnown then
            known = known + 1
        end
        local auraData = BR.Auras.Find("player", id)
        if auraData then
            -- A secret struct still means that the poison is applied. AuraField gives
            -- the timer only when the struct and its field are plain.
            active = active + 1
            local exp = AuraField(auraData, "expirationTime")
            if exp and exp > 0 then
                local rem = exp - now
                if not minRem or rem < minRem then
                    minRem = rem
                    expID = id
                end
            end
        elseif isKnown and not missing then
            missing = id
        end
    end
    return active, known, missing, minRem, expID
end

---Safe to call many times per frame: the scan runs once per frame.
local function RefreshPoisonCache()
    local now = GetTime()
    if poisonCache.time == now then
        return
    end
    poisonCache.time = now

    local activeL, knownL, missingL, minRemL, expIDL = ScanPoisonCategory(GetEnabledPoisons("lethal"), now)
    local activeNL, knownNL, missingNL, minRemNL, expIDNL = ScanPoisonCategory(GetEnabledPoisons("nonLethal"), now)

    poisonCache.activeL = activeL
    poisonCache.activeNL = activeNL
    poisonCache.knownL = knownL
    poisonCache.knownNL = knownNL
    poisonCache.missingL = missingL
    poisonCache.missingNL = missingNL

    -- Dragon-Tempered Blades (381801) allows 2 poisons of each kind.
    local hasDTB = BR.GameContext.Spells.IsKnown(381801)
    poisonCache.requiredL = min(knownL, hasDTB and 2 or 1)
    poisonCache.requiredNL = min(knownNL, hasDTB and 2 or 1)

    if minRemL and minRemNL then
        if minRemL <= minRemNL then
            poisonCache.minRemaining = minRemL
            poisonCache.expiringID = expIDL
        else
            poisonCache.minRemaining = minRemNL
            poisonCache.expiringID = expIDNL
        end
    elseif minRemL then
        poisonCache.minRemaining = minRemL
        poisonCache.expiringID = expIDL
    elseif minRemNL then
        poisonCache.minRemaining = minRemNL
        poisonCache.expiringID = expIDNL
    else
        poisonCache.minRemaining = nil
        poisonCache.expiringID = nil
    end

    local needL = missingL and activeL < poisonCache.requiredL
    local needNL = missingNL and activeNL < poisonCache.requiredNL

    if needL and activeL <= activeNL then
        poisonCache.nextCastID = missingL
    elseif needNL then
        poisonCache.nextCastID = missingNL
    elseif needL then
        poisonCache.nextCastID = missingL
    else
        poisonCache.nextCastID = nil
    end
end

---@return number|nil castID Spell ID of the next poison to apply, or nil if none needed
local function GetNextPoisonCastID()
    RefreshPoisonCache()
    return poisonCache.nextCastID
end

---@return number|nil remaining Seconds until the soonest-expiring poison expires
---@return number|nil expiringID Spell ID of the soonest-expiring poison
local function GetPoisonExpirationInfo()
    RefreshPoisonCache()
    return poisonCache.minRemaining, poisonCache.expiringID
end

---Call after a change to the poison preferences.
function BR.InvalidatePoisonCache()
    poisonCache.time = -1
end

---@type SelfBuff
local ROGUE_POISONS = {
    icons = {
        textures = { 136242 }, -- Deadly Poison (menu fallback)
        dynamic = function()
            local castID = GetNextPoisonCastID()
            return castID and BR.Icons.GetBuffTexture(castID)
        end,
    },
    castSpellID = 315584, -- Instant Poison, baseline, so the click-to-cast overlay exists
    key = "roguePoisons",
    name = L["Buff.RoguePoisons"],
    class = "ROGUE",
    overlayText = L["Overlay.ApplyPoison"],
    customCheck = function()
        RefreshPoisonCache()
        -- A low-level rogue knows no poison yet.
        if poisonCache.knownL == 0 and poisonCache.knownNL == 0 then
            return nil
        end
        return poisonCache.activeL < poisonCache.requiredL or poisonCache.activeNL < poisonCache.requiredNL
    end,
    getExpirationInfo = GetPoisonExpirationInfo,
    clickMacro = function()
        local castID = GetNextPoisonCastID()
        if not castID then
            -- Nothing is missing: renew the soonest-expiring poison.
            local _, expiringID = GetPoisonExpirationInfo()
            castID = expiringID
        end
        if castID then
            return "/cast " .. (BR.GetSpellName(castID) or "")
        end
        return ""
    end,
}
Define(ROGUE_POISONS)
