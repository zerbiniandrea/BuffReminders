local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Righteous Fury reminder: each talent group picks when it shows.

local L = BR.L
local Define = BR.BuffCatalog.Define

---@alias RighteousFuryShow "tank"|"group"|"always"

---@return boolean
local function IsWanted()
    local show = BR.profile.defaults.righteousFuryShow[BR.ContentGrids.TalentGroupRow()]
    if show == "tank" then
        return BR.GameContext.Roster.IsPlayerTank()
    end
    return show == "always" or not BR.GameContext.Roster.IsAlone()
end

---@type SelfBuff
local RIGHTEOUS_FURY = {
    spellID = 25780,
    key = "righteousFury",
    name = L["Buff.RighteousFury"],
    class = "PALADIN",
    overlayText = L["Overlay.NoRighteousFury"],
    visibilityCondition = IsWanted,
    castMemory = "always",
    assumedDuration = 1800,
}
Define(RIGHTEOUS_FURY)
