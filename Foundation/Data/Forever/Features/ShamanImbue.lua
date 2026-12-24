local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Shaman weapon imbue reminder: the imbue that the talent group picks, and its enchants.

local L = BR.L
local Define = BR.BuffCatalog.Define

---@alias ShamanImbueKey "windfury"|"flametongue"|"rockbiter"|"frostbrand"

-- Shaman weapon imbues per choice key of the shamanImbues grid, highest rank first.
---@type table<ShamanImbueKey, number[]>
local SHAMAN_IMBUE_RANKS = {
    windfury = { 16362, 10486, 8235, 8232 },
    flametongue = { 16342, 16341, 16339, 8030, 8027, 8024 },
    rockbiter = { 16316, 16315, 16314, 10399, 8019, 8018, 8017 },
    frostbrand = { 16356, 16355, 10456, 8038, 8033 },
}
-- Frostbrand is cast only when the player picks it.
---@type ShamanImbueKey[]
local SHAMAN_IMBUE_FALLBACK = { "windfury", "flametongue", "rockbiter" }
-- Each rank applies its own temporary enchant. 7566-7569 come from the rank
-- variants 461633-461636, which the addon detects but never casts.
local SHAMAN_IMBUE_ENCHANTS = {}
for _, enchantIDs in ipairs({
    { 29, 6, 1, 503, 1663, 683, 1664 }, -- Rockbiter Weapon
    { 5, 4, 3, 523, 1665, 1666 }, -- Flametongue Weapon
    { 2, 12, 524, 1667, 1668 }, -- Frostbrand Weapon
    { 283, 284, 525, 1669 }, -- Windfury Weapon
    { 7566, 7567, 7568, 7569 },
}) do
    for _, id in ipairs(enchantIDs) do
        SHAMAN_IMBUE_ENCHANTS[id] = true
    end
end
local SHAMAN_IMBUES = {}
for _, key in ipairs({ "rockbiter", "flametongue", "frostbrand", "windfury" }) do
    for _, id in ipairs(SHAMAN_IMBUE_RANKS[key]) do
        SHAMAN_IMBUES[#SHAMAN_IMBUES + 1] = id
    end
end

---Highest known rank of the imbue that the active talent group picks, else of the first known fallback imbue.
---@return number?
local function ShamanImbueCastID()
    local row = BR.ContentGrids.TalentGroupRow()
    for key, ranks in pairs(SHAMAN_IMBUE_RANKS) do
        if BR.ContentGrids.IsChoiceAllowed("shamanImbues", row, key) then
            local id = BR.GameContext.Spells.FirstKnown(ranks)
            if id then
                return id
            end
        end
    end
    for _, key in ipairs(SHAMAN_IMBUE_FALLBACK) do
        local id = BR.GameContext.Spells.FirstKnown(SHAMAN_IMBUE_RANKS[key])
        if id then
            return id
        end
    end
    return nil
end

-- Vanilla shamans do not dual-wield, so any imbue on the weapon counts.
---@type SelfBuff
local SHAMAN_IMBUE = {
    spellID = SHAMAN_IMBUES,
    key = "shamanImbue",
    name = L["Buff.ShamanImbue"],
    class = "SHAMAN",
    overlayText = L["Overlay.NoImbue"],
    enchantID = SHAMAN_IMBUE_ENCHANTS,
    enchantDuration = 3600, -- seconds
    visibilityCondition = function()
        return BR.GameContext.Equipment.HoldsWeapon(BR.HandSlot.MainHand)
    end,
    icons = {
        spells = { 16362, 16342, 16316, 16356 }, -- Windfury, Flametongue, Rockbiter, Frostbrand
        dynamic = function()
            local id = ShamanImbueCastID()
            return id and BR.Icons.GetBuffTexture(id)
        end,
    },
    clickMacro = function()
        local id = ShamanImbueCastID()
        return id and ("/cast " .. (BR.GetSpellName(id) or "")) or ""
    end,
}
Define(SHAMAN_IMBUE)
