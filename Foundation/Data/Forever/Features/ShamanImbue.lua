local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Shaman weapon imbue reminder: the imbue that the talent group picks, and its enchants.

local L = BR.L

---@alias ShamanImbueKey "windfury"|"flametongue"|"rockbiter"|"frostbrand"

---@class ShamanImbue: PickChoice
---@field key ShamanImbueKey
---@field spellIDs number[]
---@field onlyPicked? boolean Cast only when the player picks it

---@type ShamanImbue[]
local SHAMAN_IMBUES = {
    {
        key = "windfury",
        label = L["Buff.WindfuryWeapon"],
        spellIDs = { 16362, 10486, 8235, 8232 },
    },
    {
        key = "flametongue",
        label = L["Buff.FlametongueWeapon"],
        spellIDs = { 16342, 16341, 16339, 8030, 8027, 8024 },
    },
    {
        key = "rockbiter",
        label = L["Buff.RockbiterWeapon"],
        spellIDs = { 16316, 16315, 16314, 10399, 8019, 8018, 8017 },
    },
    {
        key = "frostbrand",
        label = L["Buff.FrostbrandWeapon"],
        spellIDs = { 16356, 16355, 10456, 8038, 8033 },
        onlyPicked = true,
    },
}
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
local SHAMAN_IMBUE_IDS = {}
for _, imbue in ipairs(SHAMAN_IMBUES) do
    for _, id in ipairs(imbue.spellIDs) do
        SHAMAN_IMBUE_IDS[#SHAMAN_IMBUE_IDS + 1] = id
    end
end

---@type PickGrid
local SHAMAN_IMBUE_GRID = {
    setting = "shamanImbues",
    hint = L["BuffPanel.ShamanImbue.Hint"],
    choices = SHAMAN_IMBUES,
    rows = "talentGroup",
    pick = "atMostOne",
}

---Highest known rank of the imbue that the active talent group picks, else of the first known imbue without onlyPicked.
---@return number?
local function ShamanImbueCastID()
    local row = BR.ContentGrids.TalentGroupRow()
    for _, imbue in ipairs(SHAMAN_IMBUES) do
        if BR.ContentGrids.IsChoiceAllowed(SHAMAN_IMBUE_GRID.setting, row, imbue.key) then
            local id = BR.GameContext.Spells.FirstKnown(imbue.spellIDs)
            if id then
                return id
            end
        end
    end
    for _, imbue in ipairs(SHAMAN_IMBUES) do
        local id = not imbue.onlyPicked and BR.GameContext.Spells.FirstKnown(imbue.spellIDs)
        if id then
            return id
        end
    end
    return nil
end

---@class ShamanImbueLogic
BR.BuffLogic.ShamanImbue = {
    SHAMAN_IMBUE_IDS = SHAMAN_IMBUE_IDS,
    SHAMAN_IMBUE_GRID = SHAMAN_IMBUE_GRID,
    SHAMAN_IMBUE_ENCHANTS = SHAMAN_IMBUE_ENCHANTS,
    ShamanImbueCastID = ShamanImbueCastID,
}
