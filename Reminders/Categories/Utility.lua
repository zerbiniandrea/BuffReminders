local _, ns = ...
---@class BR
local BR = ns

-- Chores: class-gated reminders of something to do, not of an aura.

local Reminders = BR.Reminders
local ExpiryWanted = Reminders.CategoryAPI.ExpiryWanted
local FixedLead = Reminders.CategoryAPI.FixedLead
local UnitHasBuff = BR.Auras.Has
local LeadOf = BR.WarningLead.Of
local playerClass = BR.GameContext.PLAYER_CLASS

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.utility,
    ---@param buff UtilityBuff
    gate = function(buff)
        return not buff.class or buff.class == playerClass
    end,
    ---@param buff UtilityBuff
    detect = function(buff, ctx, out)
        local isAuraRestricted = ctx.restricted
        -- A running countdown shows the reminder, whatever isMissing answers.
        if buff.countdown and not isAuraRestricted then
            out.countdownEnd, out.countdownDuration, out.progressText, out.countdownIcon = buff.countdown()
        end
        if out.countdownEnd or buff.detect.isMissing(isAuraRestricted) then
            out.state = "missing"
        else
            out.state = "present"
            local renew = buff.renew
            -- isPossible keeps the aura read out of a restricted context.
            if renew and ExpiryWanted("utility", buff) and renew.isPossible(isAuraRestricted) then
                local _, duration
                _, out.remaining, _, duration = UnitHasBuff("player", renew.auraID)
                out.lead = FixedLead(buff) or LeadOf(duration, ctx.leadRule)
            end
            local upgrade = buff.upgrade
            local expiring = out.remaining and out.lead and out.remaining < out.lead
            if upgrade and not expiring and not isAuraRestricted and upgrade.isOffered() then
                out.state, out.text = "missing", upgrade.text
            end
        end
    end,
}

Reminders.RegisterCategory("utility", handler)
