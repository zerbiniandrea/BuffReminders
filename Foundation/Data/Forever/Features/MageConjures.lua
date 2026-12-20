local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

local L = BR.L
local CastHighestKnownMacro = BR.ForeverLib.CastHighestKnownMacro
local Define = BR.BuffCatalog.Define

---@param buff ConsumableBuff
---@param spells number[] Highest rank first
---@param beneficiaries? BeneficiaryKey The classes besides the mage that use the item. nil: every class
local function DefineConjure(buff, spells, beneficiaries)
    buff.casterClass = "MAGE"
    buff.icons = { spells = { spells[1] } }
    buff.freeConsumable = true
    buff.chatRequestable = true
    buff.visibilityCondition = function()
        local class = BR.GameContext.PLAYER_CLASS
        if class == "MAGE" then
            return BR.GameContext.Spells.FirstKnown(spells) ~= nil
        end
        return not beneficiaries or BR.ClassBenefits(beneficiaries, class)
    end
    buff.clickMacro = function()
        return CastHighestKnownMacro(spells)
    end
    Define(buff)
end

DefineConjure({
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
    overlayText = L["Overlay.NoWater"],
    readyCheckSetting = "conjuredWaterVisibility",
    newTagExpires = "2027-01-31",
}, { 10140, 10139, 10138, 6127, 5506, 5505, 5504 }, "spirit")

DefineConjure({
    itemID = {
        22895, -- Conjured Cinnamon Roll
        8076, -- Conjured Sweet Roll
        8075, -- Conjured Sourdough
        1487, -- Conjured Pumpernickel
        1114, -- Conjured Rye
        1113, -- Conjured Bread
        5349, -- Conjured Muffin
    },
    key = "conjuredFood",
    name = L["Buff.ConjuredFood"],
    overlayText = L["Overlay.NoFood"],
    readyCheckSetting = "conjuredFoodVisibility",
    newTagExpires = "2027-01-31",
    defaultEnabled = false,
}, { 28612, 10145, 10144, 6129, 990, 597, 587 })
