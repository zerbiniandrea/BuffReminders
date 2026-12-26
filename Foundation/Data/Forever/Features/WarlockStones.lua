local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Warlock weapon stone reminder: the stone that the talent group picks, and the click that
-- uses the stone in the bags or creates one.

local L = BR.L
local Lib = BR.ForeverLib
local CastHighestKnownMacro = Lib.CastHighestKnownMacro
local Define = BR.BuffCatalog.Define

---@alias WarlockStoneKey "spellstone"|"firestone"

---@class WarlockStone: PickChoice
---@field key WarlockStoneKey
---@field create number[] Create spells, highest rank first
---@field items number[] Stone items, highest rank first
---@field enchants table<number, true>
---@field icon number

-- A stone takes the imbue slot, so it stacks with a weapon oil.
---@type WarlockStone[]
local WARLOCK_STONES = {
    {
        key = "spellstone",
        label = L["Buff.Spellstone"],
        labelSpellID = 1237152,
        create = { 17728, 17727, 2362 },
        items = { 13603, 13602, 5522 },
        enchants = { [8061] = true, [8060] = true, [8059] = true },
        icon = 134131,
    },
    {
        key = "firestone",
        label = L["Buff.Firestone"],
        labelSpellID = 758,
        create = { 17953, 17952, 17951, 6366 },
        items = { 13701, 13700, 13699, 1254 },
        enchants = { [1825] = true, [1824] = true, [1823] = true, [1803] = true },
        icon = 134085,
    },
}
---@type PickGrid
local WARLOCK_STONE_GRID = {
    setting = "warlockStones",
    hint = L["BuffPanel.WarlockStone.Hint"],
    choices = WARLOCK_STONES,
    rows = "talentGroup",
    pick = "atMostOne",
}
local WARLOCK_STONE_CREATE = {}
local WARLOCK_STONE_ENCHANTS = {}
for _, stone in ipairs(WARLOCK_STONES) do
    for _, id in ipairs(stone.create) do
        WARLOCK_STONE_CREATE[#WARLOCK_STONE_CREATE + 1] = id
    end
    for id in pairs(stone.enchants) do
        WARLOCK_STONE_ENCHANTS[id] = true
    end
end

---The known stone that the active talent group picks, or nil when either stone counts.
---@return WarlockStone?
local function PickedStone()
    local row = BR.ContentGrids.TalentGroupRow()
    for _, stone in ipairs(WARLOCK_STONES) do
        if BR.ContentGrids.IsChoiceAllowed(WARLOCK_STONE_GRID.setting, row, stone.key) then
            return BR.GameContext.Spells.FirstKnown(stone.create) and stone or nil
        end
    end
    return nil
end

---The stone of the click: the picked stone, else a stone in the bags, else the first known stone.
---@return WarlockStone stone
---@return number? itemID nil when the click creates the stone
local function ClickStone()
    local FirstOwned = BR.GameContext.Items.FirstOwned
    local picked = PickedStone()
    if picked then
        return picked, FirstOwned(picked.items)
    end
    for _, stone in ipairs(WARLOCK_STONES) do
        local itemID = FirstOwned(stone.items)
        if itemID then
            return stone, itemID
        end
    end
    for _, stone in ipairs(WARLOCK_STONES) do
        if BR.GameContext.Spells.FirstKnown(stone.create) then
            return stone
        end
    end
    return WARLOCK_STONES[1]
end

---@return string
local function WarlockStoneMacro()
    local stone, itemID = ClickStone()
    if itemID then
        return "/use item:" .. itemID .. "\n/use 16"
    end
    return CastHighestKnownMacro(stone.create)
end

---@type SelfBuff
local WARLOCK_STONE = {
    spellID = WARLOCK_STONE_CREATE,
    pickGrid = WARLOCK_STONE_GRID,
    key = "warlockStone",
    name = L["Buff.WarlockStone"],
    class = "WARLOCK",
    overlayText = L["Overlay.NoStone"],
    -- The enchant set times the expiry warning. customCheck decides what is missing.
    enchantID = WARLOCK_STONE_ENCHANTS,
    enchantDuration = 7200, -- seconds
    visibilityCondition = function()
        return BR.GameContext.Equipment.HoldsWeapon(BR.HandSlot.MainHand)
    end,
    customCheck = function()
        if not BR.GameContext.Spells.FirstKnown(WARLOCK_STONE_CREATE) then
            return nil
        end
        local id = BR.GameContext.Weapons.GetImbue(BR.HandSlot.MainHand)
        local picked = PickedStone()
        return not (id and (picked and picked.enchants or WARLOCK_STONE_ENCHANTS)[id])
    end,
    icons = {
        textures = { WARLOCK_STONES[1].icon, WARLOCK_STONES[2].icon },
        dynamic = function()
            return (ClickStone()).icon
        end,
    },
    clickMacro = WarlockStoneMacro,
}
Define(WARLOCK_STONE)
