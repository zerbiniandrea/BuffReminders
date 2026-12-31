local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Low reagent reminder: which reagents of BR.REAGENTS are below their count.

local L = BR.L
local GameContext = BR.GameContext
local IsPlayerSpellCached = GameContext.Spells.IsKnown
local GetItemCountCached = GameContext.Items.Count
local ItemName = GameContext.Items.Name
local NeedsReagents = BR.Ranks.NeedsReagents

local playerClass = GameContext.PLAYER_CLASS

---@type ForeverReagent[]
local PLAYER_REAGENTS = {}
for _, reagent in ipairs(BR.REAGENTS) do
    for _, class in ipairs(reagent.classes) do
        if class == playerClass then
            PLAYER_REAGENTS[#PLAYER_REAGENTS + 1] = reagent
        end
    end
end

---@param reagent ForeverReagent
---@return ForeverReagentRank?
local function KnownRank(reagent)
    for _, rank in ipairs(reagent.ranks) do
        for _, spellID in ipairs(rank.spells) do
            if IsPlayerSpellCached(spellID) then
                return rank
            end
        end
    end
    return nil
end

---@param reagent ForeverReagent
---@return number
local function Threshold(reagent)
    return BR.profile.defaults.reagentThresholds[reagent.key] or reagent.warnBelow
end

---@param reagent ForeverReagent
---@return ForeverReagentRank? rank nil when the reagent is not low
---@return number? count
local function LowRank(reagent)
    local rank = KnownRank(reagent)
    if not rank then
        return nil
    end
    local count = GetItemCountCached(rank.item)
    if count < Threshold(reagent) then
        return rank, count
    end
    return nil
end

local dropWindow = BR.DropWindow.New(PLAYER_REAGENTS, function(reagent)
    local rank = NeedsReagents() and KnownRank(reagent)
    if not rank then
        return nil
    end
    return GetItemCountCached(rank.item, true) < Threshold(reagent)
end)

---The reagent to show: during a window, the one that dropped. Else the known reagent
---with the lowest count among those below their threshold, ties to the first in list order.
---@return ForeverReagentRank?
---@return number? count
local function Low()
    if not NeedsReagents() then
        return nil
    end
    local dropped = dropWindow.Subject()
    if dropped then
        local rank, count = LowRank(dropped)
        if rank then
            return rank, count
        end
    end
    local lowest, lowestCount
    for _, reagent in ipairs(PLAYER_REAGENTS) do
        local rank, count = LowRank(reagent)
        if rank and (not lowestCount or count < lowestCount) then
            lowest, lowestCount = rank, count
        end
    end
    return lowest, lowestCount
end

---@param tooltip GameTooltip
local function AddTooltipLines(tooltip)
    tooltip:AddLine(" ")
    tooltip:AddLine(L["Tooltip.ReagentCounts"])
    for _, reagent in ipairs(PLAYER_REAGENTS) do
        local rank = KnownRank(reagent)
        if rank then
            local count = GetItemCountCached(rank.item)
            local name = ItemName(rank.item)
            local low = count < Threshold(reagent)
            tooltip:AddDoubleLine(
                "|T" .. rank.icon .. ":0|t " .. name,
                count,
                1,
                1,
                1,
                1,
                low and 0.2 or 1,
                low and 0.2 or 1
            )
        end
    end
end

BR.Reagents = {
    Low = Low,
    AddTooltipLines = AddTooltipLines,
    ---@return boolean
    IsLow = function()
        local defaults = BR.profile.defaults
        local place = "always"
        if defaults.reagentRestedOnly then
            place = defaults.reagentDropWarning and "restedOrDrop" or "rested"
        end
        return dropWindow.Shows(place) and Low() ~= nil
    end,
}
