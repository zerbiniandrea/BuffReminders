local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Mage armor reminder: the armor that the content row picks.

local L = BR.L
local Define = BR.BuffCatalog.Define

---@alias MageArmorKey "mage"|"ice"

-- Ice Armor is the higher rank line of Frost Armor, so both are one choice. Highest rank first.
local ICE_ARMOR_IDS = { 10220, 10219, 7320, 7302, 7301, 7300, 168 }
local MAGE_ARMOR_IDS = { 22783, 22782, 6117 }
local ALL_MAGE_ARMOR_IDS = {}
for _, list in ipairs({ ICE_ARMOR_IDS, MAGE_ARMOR_IDS }) do
    for _, id in ipairs(list) do
        ALL_MAGE_ARMOR_IDS[#ALL_MAGE_ARMOR_IDS + 1] = id
    end
end

---@type PickGrid
local MAGE_ARMOR_GRID = {
    setting = "mageArmors",
    hint = L["BuffPanel.MageArmor.Hint"],
    choices = {
        { key = "mage", label = L["BuffPanel.MageArmor.Mage"], iconSpellID = MAGE_ARMOR_IDS[1] },
        { key = "ice", label = L["BuffPanel.MageArmor.Ice"], iconSpellID = ICE_ARMOR_IDS[1] },
    },
    rows = "content",
    pick = "exactlyOne",
}

---Highest known rank of the armor that the content row picks, else of the other armor.
---@return number?
local function PreferredMageArmor()
    local preferIce = BR.ContentGrids.IsChoiceAllowed(MAGE_ARMOR_GRID.setting, BR.ContentGrids.ContentRow(), "ice")
    local first, second = MAGE_ARMOR_IDS, ICE_ARMOR_IDS
    if preferIce then
        first, second = ICE_ARMOR_IDS, MAGE_ARMOR_IDS
    end
    return BR.GameContext.Spells.FirstKnown(first) or BR.GameContext.Spells.FirstKnown(second)
end

---@type SelfBuff
local MAGE_ARMOR = {
    spellID = ALL_MAGE_ARMOR_IDS,
    pickGrid = MAGE_ARMOR_GRID,
    key = "mageArmor",
    icons = {
        spells = { 10220 },
        dynamic = function()
            local castID = PreferredMageArmor()
            return castID and BR.Icons.GetBuffTexture(castID)
        end,
    },
    name = L["Buff.MageArmor"],
    class = "MAGE",
    overlayText = L["Overlay.NoArmor"],
    clickMacro = function(spellID)
        return "/cast " .. (BR.GetSpellName(PreferredMageArmor() or spellID) or "")
    end,
    castMemory = "always",
    assumedDuration = 1800,
}
Define(MAGE_ARMOR)
