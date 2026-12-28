local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Warlock weapon stone reminder: the stone that the talent group picks, and the click that
-- uses the stone in the bags or creates one.

local L = BR.L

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
    local picked = BR.profile.defaults.warlockStones[BR.ContentGrids.TalentGroupRow()]
    for _, stone in ipairs(WARLOCK_STONES) do
        if picked[stone.key] then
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

---@return TooltipSubjectKind? kind
---@return number? id
local function WarlockStoneSubject()
    local stone, itemID = ClickStone()
    if itemID then
        return "item", itemID
    end
    local castID = BR.GameContext.Spells.FirstKnown(stone.create)
    return castID and "spell", castID
end

---@return string?
local function WarlockStoneMacro()
    local kind, id = WarlockStoneSubject()
    if kind == "item" then
        return "/use item:" .. id .. "\n/use 16"
    end
    local name = id and BR.GetSpellName(id)
    return name and ("/cast " .. name)
end

---@return boolean? missing nil when the player knows no stone
local function IsStoneMissing()
    if not BR.GameContext.Spells.FirstKnown(WARLOCK_STONE_CREATE) then
        return nil
    end
    local id = BR.GameContext.Weapons.GetImbue(BR.HandSlot.MainHand)
    local picked = PickedStone()
    return not (id and (picked and picked.enchants or WARLOCK_STONE_ENCHANTS)[id])
end

---@return number? remaining Seconds on the stone enchant
local function StoneExpiry()
    return BR.GameContext.Weapons.GetEnchantRemaining(WARLOCK_STONE_ENCHANTS)
end

---@class WarlockStonesLogic
BR.BuffLogic.WarlockStones = {
    WARLOCK_STONE_CREATE = WARLOCK_STONE_CREATE,
    WARLOCK_STONE_GRID = WARLOCK_STONE_GRID,
    StoneExpiry = StoneExpiry,
    IsStoneMissing = IsStoneMissing,
    WARLOCK_STONES = WARLOCK_STONES,
    ClickStone = ClickStone,
    WarlockStoneMacro = WarlockStoneMacro,
    WarlockStoneSubject = WarlockStoneSubject,
}
