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

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.self,
    ---@param buff SelfBuff
    gate = function(buff)
        local spellID = buff.spellID
        return buff.customCheck ~= nil or (spellID ~= nil and KnowsAnySpell(spellID))
    end,
    ---@param buff SelfBuff
    detect = function(buff, ctx, out)
        local shouldShow = ShouldShowSelfBuff(buff, true, ctx.restricted)
        if shouldShow then
            out.state = "missing"
        elseif shouldShow == false then
            out.state = "present"
            if ExpiryWanted("self", buff) then
                -- A weapon imbue times out on the enchant, not on an aura.
                local remaining, expiringCastID, duration
                local auraID = buff.buffIdOverride or buff.spellID
                if buff.enchantID then
                    remaining = GetWeaponEnchantRemaining(buff.enchantID)
                    duration = buff.enchantDuration
                elseif buff.getExpirationInfo then
                    remaining, expiringCastID, duration = buff.getExpirationInfo()
                    duration = duration or buff.enchantDuration
                elseif auraID then
                    _, remaining, _, duration = UnitHasBuff("player", auraID)
                end
                out.remaining, out.lead = remaining, LeadOf(duration, ctx.threshold, ctx.floor, ctx.share)
                out.icon = expiringCastID and BR.Icons.GetBuffTexture(expiringCastID) or nil
            end
        end
    end,
}

Reminders.RegisterCategory("self", handler)
