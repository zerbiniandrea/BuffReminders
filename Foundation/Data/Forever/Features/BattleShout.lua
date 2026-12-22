local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Battle Shout reminder: whether the rage of the player allows the cast.

local L = BR.L
local Define = BR.BuffCatalog.Define
local BATTLE_SHOUT = { 25289, 11551, 11550, 11549, 6192, 5242, 6673 }

-- The usable check includes talents that change the rage cost.
---@return boolean
local function BattleShoutReady()
    local castID = BR.GameContext.Spells.FirstKnown(BATTLE_SHOUT)
    if castID == nil then
        return false
    end
    local withoutRage = BR.profile.defaults.battleShoutWithoutRage
    if withoutRage == "show" or (withoutRage == "combat" and BR.GameContext.IsInCombat()) then
        return true
    end
    return BR.GameContext.Spells.IsUsable(castID)
end

---@type RaidBuff
local BATTLE_SHOUT_BUFF = {
    spellID = BATTLE_SHOUT,
    key = "attackPower",
    name = L["Buff.BattleShout"],
    class = "WARRIOR",
    reach = "raid",
    requiresKnownSpell = true,
    visibilityCondition = BattleShoutReady,
    castMemory = "soleCaster",
    assumedDuration = 120,
    expiryWarning = "inCombat",
    expiryLead = "battleShoutSeconds",
}
Define(BATTLE_SHOUT_BUFF)
