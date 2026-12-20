local _, ns = ...
---@class BR
local BR = ns

-- Eating state of the player. The aura payloads of the player keep it, so a render does not scan.

local Plain = BR.Secret.Plain
local AuraList = BR.Secret.AuraList
local AuraField = BR.Secret.AuraField
local AuraByIndex = BR.Secret.AuraByIndex
local AuraByInstanceID = BR.Secret.AuraByInstanceID

local EATING_AURA_ICON = BR.EATING_AURA_ICON

local Eating = {}

---@type number?
local eatingAuraInstanceID = nil

---@return boolean
function Eating.IsEating()
    return eatingAuraInstanceID ~= nil
end

---Seed the eating state with a full aura scan.
function Eating.Scan()
    eatingAuraInstanceID = nil
    local i = 1
    local auraData = AuraByIndex("player", i, "HELPFUL")
    while auraData do
        if AuraField(auraData, "icon") == EATING_AURA_ICON then
            eatingAuraInstanceID = AuraField(auraData, "auraInstanceID")
            return
        end
        i = i + 1
        auraData = AuraByIndex("player", i, "HELPFUL")
    end
end

---Skips a secret payload. Eating cannot start in combat, so a scan at combat end recovers the state.
---@param updateInfo table? The updateInfo payload from UNIT_AURA
function Eating.Update(updateInfo)
    if not updateInfo then
        return
    end
    -- A full update lists no removals, so the stored instance can be gone with no match.
    if Plain(updateInfo.isFullUpdate) then
        if not BR.Restrictions.AurasRestricted() then
            Eating.Scan()
        end
        return
    end
    for _, aura in ipairs(AuraList(updateInfo.addedAuras)) do
        if AuraField(aura, "icon") == EATING_AURA_ICON then
            eatingAuraInstanceID = AuraField(aura, "auraInstanceID")
            break
        end
    end
    if eatingAuraInstanceID then
        for _, id in ipairs(AuraList(updateInfo.removedAuraInstanceIDs)) do
            if Plain(id) == eatingAuraInstanceID then
                eatingAuraInstanceID = nil
                break
            end
        end
    end
end

---Countdown of the food entry while the player eats.
---eatingAuraInstanceID is always plain, because only AuraField assigns it. A field
---of the returned aura can still be secret.
---@return number? expirationTime GetTime()-based expiration, nil if not eating or no duration
---@return number? duration
---@return string? progressText
---@return number? icon
function Eating.Countdown()
    if not eatingAuraInstanceID then
        return nil
    end
    local auraData = AuraByInstanceID("player", eatingAuraInstanceID)
    local exp = AuraField(auraData, "expirationTime")
    if not exp or exp == 0 then
        return nil
    end
    return exp, AuraField(auraData, "duration"), nil, EATING_AURA_ICON
end

BR.GameContext.Eating = Eating
