local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

local L = BR.L
local CastHighestKnownMacro = BR.ForeverLib.CastHighestKnownMacro
local Define = BR.BuffCatalog.Define

local CONJURE_WATER = { 10140, 10139, 10138, 6127, 5506, 5505, 5504 }

---@type ConsumableBuff
local CONJURED_WATER = {
    itemID = {
        8079, -- Conjured Crystal Water
        8078, -- Conjured Sparkling Water
        8077, -- Conjured Mineral Water
        3772, -- Conjured Spring Water
        2136, -- Conjured Purified Water
        2288, -- Conjured Fresh Water
        5350, -- Conjured Water
    },
    key = "conjuredWater",
    name = L["Buff.ConjuredWater"],
    casterClass = "MAGE",
    overlayText = L["Overlay.NoWater"],
    icons = { spells = { 10140 } }, -- Conjure Water (Rank 7)
    freeConsumable = true,
    readyCheckSetting = "conjuredWaterVisibility",
    chatRequestable = true,
    visibilityCondition = function()
        local class = BR.GameContext.PLAYER_CLASS
        if class == "MAGE" then
            return BR.GameContext.Spells.FirstKnown(CONJURE_WATER) ~= nil
        end
        return BR.BuffBeneficiaries.spirit[class] == true
    end,
    clickMacro = function()
        return CastHighestKnownMacro(CONJURE_WATER)
    end,
}
Define(CONJURED_WATER)
