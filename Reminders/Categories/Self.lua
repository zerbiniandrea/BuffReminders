local _, ns = ...
---@class BR
local BR = ns

-- The player's own buffs on themselves, weapon imbues included.

local Reminders = BR.Reminders
local ExpiryWanted = Reminders.CategoryAPI.ExpiryWanted
local ShouldShowSelfBuff = BR.SelfBuffCheck.ShouldShowSelfBuff
local KnowsAnySpell = BR.GameContext.Spells.KnowsAny
local GetWeaponEnchantRemaining = BR.GameContext.Weapons.GetEnchantRemaining
local UnitHasBuff = BR.Auras.Has
local LeadOf = BR.WarningLead.Of

---@param buff SelfBuff
---@return number? remaining Seconds
---@return number? expiringID Spell that ends first, for the icon
---@return number? duration
local function ReadExpiry(buff)
    local detect, auraIDs = buff.detect, buff.spellID
    if detect then
        if detect.kind == "enchant" then
            return GetWeaponEnchantRemaining(detect.enchantID), nil, detect.duration
        elseif detect.kind == "enchantAndAura" then
            return GetWeaponEnchantRemaining(detect.enchantID)
        elseif detect.expiry then
            local remaining, expiringID, duration = detect.expiry()
            return remaining, expiringID, duration or detect.duration
        end
        auraIDs = detect.auraIDs
    end
    if not auraIDs then
        return nil
    end
    local _, remaining, _, duration = UnitHasBuff("player", auraIDs)
    return remaining, nil, duration
end

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.self,
    ---@param buff SelfBuff
    gate = function(buff)
        local detect, spellID = buff.detect, buff.spellID
        return (detect ~= nil and detect.kind == "custom") or (spellID ~= nil and KnowsAnySpell(spellID))
    end,
    ---@param buff SelfBuff
    detect = function(buff, ctx, out)
        local shouldShow = ShouldShowSelfBuff(buff, ctx.restricted)
        if shouldShow then
            out.state = "missing"
        elseif shouldShow == false then
            out.state = "present"
            if ExpiryWanted("self", buff) then
                local remaining, expiringID, duration = ReadExpiry(buff)
                out.remaining, out.lead = remaining, LeadOf(duration, ctx.leadRule)
                out.icon = expiringID and BR.Icons.GetBuffTexture(expiringID) or nil
            end
        end
    end,
}

Reminders.RegisterCategory("self", handler)
