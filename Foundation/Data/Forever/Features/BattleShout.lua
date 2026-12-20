local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Battle Shout reminder: the predicted expiry of the shout, also while auras are secret.

local L = BR.L
local max = math.max
local Plain = BR.Secret.Plain
local GetTime = GetTime
local Define = BR.BuffCatalog.Define
local BATTLE_SHOUT = { 25289, 11551, 11550, 11549, 6192, 5242, 6673 }
local IS_BATTLE_SHOUT = {}
for _, id in ipairs(BATTLE_SHOUT) do
    IS_BATTLE_SHOUT[id] = true
end

-- The shout on the player from the last plain read and the casts of the player. 0: absent. nil: unknown.
---@type number?
local shoutExpiresAt
-- A talent lengthens the shout, so the last plain read sets the duration.
local shoutDuration = 120

---The shout expiry, read live while auras are readable. Restricted, the last plain value.
---@param isAuraRestricted boolean
---@return number? expiresAt 0 when the shout is absent. nil: unknown
local function ShoutExpiresAt(isAuraRestricted)
    if isAuraRestricted then
        return shoutExpiresAt
    end
    shoutExpiresAt = 0
    for _, id in ipairs(BATTLE_SHOUT) do
        local aura = BR.Auras.FindPlayer(id)
        if aura then
            local duration = Plain(aura.duration)
            if duration and duration > 0 then
                shoutDuration = duration
            end
            shoutExpiresAt = Plain(aura.expirationTime) or 0
            break
        end
    end
    return shoutExpiresAt
end

-- The cast event carries a plain spell ID in combat, for the player only.
local shoutCastFrame = CreateFrame("Frame")
BR.Client.RegisterEvent(shoutCastFrame, "UNIT_SPELLCAST_SUCCEEDED", "player")
shoutCastFrame:SetScript("OnEvent", function(_, _, _, _, spellID)
    if IS_BATTLE_SHOUT[Plain(spellID)] then
        shoutExpiresAt = GetTime() + shoutDuration
        BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
    end
end)

---@return number?
local function PredictShoutRemaining()
    local expiresAt = ShoutExpiresAt(true)
    if not expiresAt then
        return nil
    end
    local warriors = 0
    for _, data in ipairs(BR.GameContext.Roster.GetValidUnits()) do
        if data.class == "WARRIOR" then
            warriors = warriors + 1
        end
    end
    -- The shout of another warrior refreshes the copy of the player unseen.
    if warriors > 1 then
        return nil
    end
    return max(expiresAt - GetTime(), 0)
end

-- The usable check includes talents that change the rage cost.
---@param isAuraRestricted boolean
---@return boolean
local function BattleShoutReady(isAuraRestricted)
    -- A false return skips the prediction, so the read that seeds it happens first.
    if not isAuraRestricted then
        ShoutExpiresAt(false)
    end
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
    predictedRemaining = PredictShoutRemaining,
    expiryWarning = "inCombat",
    expiryLead = "battleShoutSeconds",
}
Define(BATTLE_SHOUT_BUFF)
