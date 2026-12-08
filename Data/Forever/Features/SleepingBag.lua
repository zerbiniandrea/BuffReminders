local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Sleeping bag reminder: where the bag can go down, and the Well-Rested countdown while
-- the player rests in it.

local L = BR.L
local Define = BR.BuffCatalog.Define
local SLEEPING_BAG = {
    itemID = 211527, -- Cozy Sleeping Bag
    auraID = 429959, -- Well-Rested
    maxStacks = 3,
    stackSeconds = 60,
}

local GetTime = GetTime
local max = math.max

-- The Resting aura has no duration, so the rest starts when the addon first sees it.
local restInstanceID, restStartedAt

---GetTime()-based moment of the next Well-Rested gain while the player rests in the bag:
---the full stack, or at full stacks the duration refresh.
---@return number? endsAt nil when the player is not in the bag or is at max level
---@return number? sweepSeconds
---@return string? stacksText
local function SleepingBagRestEnd()
    local GameContext = BR.GameContext
    if GameContext.GetPlayerLevel() >= GameContext.GetMaxExpansionLevel() then
        return nil
    end
    local resting = BR.Auras.SleepingBagRest()
    if not resting then
        restInstanceID = nil
        return nil
    end
    if resting.auraInstanceID ~= restInstanceID then
        restInstanceID = resting.auraInstanceID
        restStartedAt = GetTime()
    end
    local lastStackAt = restStartedAt
    local stacks = 0
    local rested = BR.Auras.Find("player", SLEEPING_BAG.auraID)
    if rested then
        stacks = max(rested.applications or 0, 1)
        -- Each stack refreshes the duration, so the aura start is the time of the last stack.
        if rested.duration and rested.duration > 0 then
            lastStackAt = max(lastStackAt, rested.expirationTime - rested.duration)
        end
    end
    local stacksText = stacks .. "/" .. SLEEPING_BAG.maxStacks
    if stacks >= SLEEPING_BAG.maxStacks then
        return lastStackAt + SLEEPING_BAG.stackSeconds, SLEEPING_BAG.stackSeconds, stacksText
    end
    local fullSeconds = SLEEPING_BAG.maxStacks * SLEEPING_BAG.stackSeconds
    local endsAt = lastStackAt + (SLEEPING_BAG.maxStacks - stacks) * SLEEPING_BAG.stackSeconds
    return endsAt, fullSeconds, stacksText
end

-- The bag cannot go down in a city or an inn, and the buff gives only experience.
---@param isAuraRestricted boolean
---@return boolean
local function CanPlaceSleepingBag(isAuraRestricted)
    local GameContext = BR.GameContext
    if isAuraRestricted or GameContext.IsInCombat() or GameContext.IsResting() then
        return false
    end
    if GameContext.GetPlayerLevel() >= GameContext.GetMaxExpansionLevel() then
        return false
    end
    return BR.GameContext.Items.Count(SLEEPING_BAG.itemID) > 0
        and BR.GameContext.Items.IsOffCooldown(SLEEPING_BAG.itemID)
end

---@param isAuraRestricted boolean
---@return boolean
local function IsSleepingBagMissing(isAuraRestricted)
    return CanPlaceSleepingBag(isAuraRestricted) and not BR.Auras.Find("player", SLEEPING_BAG.auraID)
end

---@type UtilityBuff
local SLEEPING_BAG_BUFF = {
    key = "sleepingBag",
    name = L["Buff.SleepingBag"],
    icons = { textures = { C_Item.GetItemIconByID(SLEEPING_BAG.itemID) or 134400 } }, -- else a question mark
    overlayText = L["Overlay.SleepingBag"],
    infoTooltip = { title = L["Buff.SleepingBag"], desc = L["Tooltip.SleepingBag.Desc"] },
    clickItem = SLEEPING_BAG.itemID,
    countdown = SleepingBagRestEnd,
    customCheck = IsSleepingBagMissing,
    renewAuraID = SLEEPING_BAG.auraID,
    canRenew = CanPlaceSleepingBag,
    expiryLead = "sleepingBagSeconds",
}
Define(SLEEPING_BAG_BUFF)
