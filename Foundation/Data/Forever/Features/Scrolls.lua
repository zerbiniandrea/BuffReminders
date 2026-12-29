local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Scroll reminder: the highest scroll of the first stat that the player lacks.

local AuraPoints = BR.AuraPoints
local RankedSpells = BR.RankedSpells
local ARCANE_INTELLECT = RankedSpells.ARCANE_INTELLECT
local POWER_WORD_FORTITUDE = RankedSpells.POWER_WORD_FORTITUDE
local DIVINE_SPIRIT = RankedSpells.DIVINE_SPIRIT

---@class ScrollStat : BlockableBuff
---@field stat ConsumableStackSlot
---@field items number[] Highest rank first
---@field auras number[] The aura of each rank
---@field points number[] Base points of the stat effect of each rank
---@field classBuff? RankedBuff The class buff that replaces the scroll aura, and that a scroll at least as strong blocks
---@field beneficiaries? BeneficiaryKey Key in BR.BuffBeneficiaries. Absent: every class benefits

---@type ScrollStat[]
local SCROLLS = {
    {
        stat = "agility",
        items = { 10309, 4425, 1477, 3012 },
        auras = { 12174, 8117, 8116, 8115 },
        points = { 17, 13, 9, 5 },
        blockers = {},
        beneficiaries = "attackPower",
    },
    {
        stat = "strength",
        items = { 10310, 4426, 2289, 954 },
        auras = { 12179, 8120, 8119, 8118 },
        points = { 17, 13, 9, 5 },
        blockers = {},
        beneficiaries = "attackPower",
    },
    {
        stat = "armor",
        items = { 10305, 4421, 1478, 3013 },
        auras = { 12175, 8095, 8094, 8091 },
        points = { 240, 180, 120, 60 },
        blockers = {},
    },
    {
        stat = "stamina",
        items = { 10307, 4422, 1711, 1180 },
        auras = { 12178, 8101, 8100, 8099 },
        points = { 16, 12, 8, 4 },
        blockers = {},
        classBuff = POWER_WORD_FORTITUDE,
    },
    {
        stat = "intellect",
        items = { 10308, 4419, 2290, 955 },
        auras = { 12176, 8098, 8097, 8096 },
        points = { 16, 12, 8, 4 },
        blockers = {},
        classBuff = ARCANE_INTELLECT,
        beneficiaries = "intellect",
    },
    {
        stat = "spirit",
        items = { 10306, 4424, 1712, 1181 },
        auras = { 12177, 8114, 8113, 8112 },
        points = { 15, 11, 7, 3 },
        blockers = {},
        classBuff = DIVINE_SPIRIT,
    },
}
---@type table<number, number> Scroll item ID -> base points of its stat effect
local ITEM_POINTS = {}
---@type table<ConsumableStackSlot, ScrollStat>
local BY_STAT = {}
for _, scroll in ipairs(SCROLLS) do
    BY_STAT[scroll.stat] = scroll
    for i, points in ipairs(scroll.points) do
        local auraID = scroll.auras[i]
        ITEM_POINTS[scroll.items[i]] = points
        AuraPoints.POINTS[auraID] = points
        if scroll.classBuff then
            AuraPoints.AddBlocker(scroll.classBuff, auraID)
        end
    end
end

---The highest usable scroll of the first stat that the player lacks and benefits from.
---@return number? itemID
local function PickScroll()
    local FirstUsable = BR.GameContext.Items.FirstUsable
    for _, scroll in ipairs(SCROLLS) do
        local key = scroll.beneficiaries
        if not key or BR.ClassBenefits(key, BR.GameContext.PLAYER_CLASS) then
            local itemID = FirstUsable(scroll.items)
            local classBuff = scroll.classBuff
            if
                itemID
                and not BR.Auras.Has("player", scroll.auras)
                and not (classBuff and BR.Auras.Has("player", classBuff.auraIDs))
                and not AuraPoints.IsBlocked("player", scroll, ITEM_POINTS[itemID])
            then
                return itemID
            end
        end
    end
    return nil
end

---@class ScrollsLogic
BR.BuffLogic.Scrolls = {
    PickScroll = PickScroll,
    BY_STAT = BY_STAT,
}
