local _, ns = ...
---@class BR
local BR = ns

-- Low water reminder: how many useful drinks the player carries, and whether that is too few.

local L = BR.L
local GameContext = BR.GameContext
local GetItemCountCached = GameContext.Items.Count
local IsBuffEnabled = BR.Config.IsBuffEnabled

local ipairs = ipairs

local WATER_LABEL = L["Overlay.WaterLabel"]
local WATER_TEXT = L["Overlay.LowWater"]

-- A drink of an older tier restores too little mana to count.
local USEFUL_TIERS = 2

---@type fun(): boolean
local NeedsWater = BR.ByClient({
    retail = function()
        return GameContext.Spec.GetPlayerRole() == "HEALER"
    end,
    forever = function()
        return BR.ClassBenefits("spirit", GameContext.PLAYER_CLASS)
            and BR.profile.defaults.lowWaterSpecs[BR.ContentGrids.TalentGroupRow()]
    end,
})

---@param live? boolean Skip the item cache
---@return number? count nil when the player needs no water, or is below the level of every drink
local function Count(live)
    if not NeedsWater() then
        return nil
    end
    local level = GameContext.GetPlayerLevel()
    local tiers, total = 0, 0
    for _, tier in ipairs(BR.DRINK_TIERS) do
        if tier.level <= level then
            if tier.conjured then
                total = total + GetItemCountCached(tier.conjured, live)
            end
            for _, itemID in ipairs(tier.items) do
                total = total + GetItemCountCached(itemID, live)
            end
            tiers = tiers + 1
            if tiers == USEFUL_TIERS then
                break
            end
        end
    end
    return tiers > 0 and total or nil
end

---@param live? boolean Skip the item cache
---@return boolean? low nil when the player needs no water
local function IsBelowThreshold(live)
    local count = Count(live)
    if not count then
        return nil
    end
    return count < BR.profile.defaults.lowWaterThreshold
end

local dropWindow = BR.DropWindow.New({ "water" }, function()
    if not IsBuffEnabled("lowWater") then
        return nil
    end
    return IsBelowThreshold(true)
end)

BR.Water = {
    ---@return string
    OverlayText = function()
        local count = Count()
        return count and (WATER_LABEL .. "\n" .. count) or WATER_TEXT
    end,
    ---@return boolean
    IsLow = function()
        return dropWindow.Shows(BR.profile.defaults.lowWaterPlace) and IsBelowThreshold() == true
    end,
}
