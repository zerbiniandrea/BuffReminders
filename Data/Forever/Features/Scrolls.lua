local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Scroll reminder: the highest scroll of the first stat that the player lacks.

local L = BR.L
local Lib = BR.ForeverLib
local ARCANE_INTELLECT = Lib.ARCANE_INTELLECT
local POWER_WORD_FORTITUDE = Lib.POWER_WORD_FORTITUDE
local DIVINE_SPIRIT = Lib.DIVINE_SPIRIT
local Define = BR.BuffCatalog.Define
---@class ScrollStat
---@field items number[] Highest rank first
---@field auras number[] The aura of each rank
---@field conflict? RankedBuff The class buff that replaces the scroll aura, and that a scroll at least as strong
---blocks
---@field points? number[] Base points of the stat effect of each rank, for a stat with a conflict
---@field beneficiaries? string Key in BR.BuffBeneficiaries. Absent: every class benefits

local PickScroll
do
    ---@type ScrollStat[]
    local SCROLLS = {
        { -- Agility
            items = { 10309, 4425, 1477, 3012 },
            auras = { 12174, 8117, 8116, 8115 },
            beneficiaries = "attackPower",
        },
        { -- Strength
            items = { 10310, 4426, 2289, 954 },
            auras = { 12179, 8120, 8119, 8118 },
            beneficiaries = "attackPower",
        },
        { -- Protection
            items = { 10305, 4421, 1478, 3013 },
            auras = { 12175, 8095, 8094, 8091 },
        },
        { -- Stamina
            items = { 10307, 4422, 1711, 1180 },
            auras = { 12178, 8101, 8100, 8099 },
            conflict = POWER_WORD_FORTITUDE,
            points = { 16, 12, 8, 4 },
        },
        { -- Intellect
            items = { 10308, 4419, 2290, 955 },
            auras = { 12176, 8098, 8097, 8096 },
            conflict = ARCANE_INTELLECT,
            points = { 16, 12, 8, 4 },
            beneficiaries = "intellect",
        },
        { -- Spirit
            items = { 10306, 4424, 1712, 1181 },
            auras = { 12177, 8114, 8113, 8112 },
            conflict = DIVINE_SPIRIT,
            points = { 15, 11, 7, 3 },
            beneficiaries = "spirit",
        },
    }
    for _, stat in ipairs(SCROLLS) do
        local conflict, points = stat.conflict, stat.points
        if conflict and points then
            for i, auraID in ipairs(stat.auras) do
                Lib.AddBlocker(conflict, auraID, points[i])
            end
        end
    end

    ---The highest usable scroll of the first stat that the player lacks and benefits from.
    ---@return number? itemID
    function PickScroll()
        local getCount = BR.GameContext.Items.Count
        for _, stat in ipairs(SCROLLS) do
            local classes = stat.beneficiaries and BR.BuffBeneficiaries[stat.beneficiaries]
            if not classes or classes[BR.GameContext.PLAYER_CLASS] then
                for _, itemID in ipairs(stat.items) do
                    if getCount(itemID) > 0 and C_Item.IsUsableItem(itemID) then
                        local conflict = stat.conflict
                        if
                            not BR.Auras.Has("player", stat.auras)
                            and not (conflict and BR.Auras.Has("player", conflict.auraIDs))
                        then
                            return itemID
                        end
                        break
                    end
                end
            end
        end
        return nil
    end
end

---@type ConsumableBuff
local SCROLL = {
    key = "scroll",
    name = L["Buff.Scroll"],
    overlayText = L["Overlay.UseScroll"],
    infoTooltip = { title = L["Buff.Scroll"], desc = L["Tooltip.Scroll.Desc"] },
    icons = {
        textures = { 134938 },
        dynamic = function()
            local itemID = PickScroll()
            return itemID and C_Item.GetItemIconByID(itemID)
        end,
    },
    defaultEnabled = false,
    visibilityCondition = function(isAuraRestricted)
        return not isAuraRestricted
    end,
    customCheck = function()
        return PickScroll() ~= nil
    end,
    tooltipItemID = PickScroll,
    clickMacro = function()
        local itemID = PickScroll()
        return itemID and ("/use item:" .. itemID) or ""
    end,
}
Define(SCROLL)
