local _, ns = ...
---@class BR
local BR = ns

-- Chores: class-gated and driven by customCheck. Chores never depend on group state.

local Reminders = BR.Reminders
local ExpiryWanted = Reminders.CategoryAPI.ExpiryWanted
local UnitHasBuff = BR.Auras.Has
local LeadOf = BR.WarningLead.Of
local playerClass = BR.GameContext.PLAYER_CLASS

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.utility,
    -- A chore check reads no aura, and canRenew keeps the renew read out of a restricted context.
    skipsTrackability = function()
        return true
    end,
    ---@param buff UtilityBuff
    gate = function(buff)
        return not buff.class or buff.class == playerClass
    end,
    ---@param buff UtilityBuff
    detect = function(buff, ctx, out)
        local isAuraRestricted = ctx.restricted
        -- A running countdown shows the reminder, whatever customCheck answers.
        if buff.countdown and not isAuraRestricted then
            out.countdownEnd, out.countdownDuration, out.progressText, out.countdownIcon = buff.countdown()
        end
        if out.countdownEnd or not buff.customCheck or buff.customCheck(isAuraRestricted) then
            out.state = "missing"
        else
            out.state = "present"
            local renewAuraID = buff.renewAuraID
            if
                ExpiryWanted("utility", buff)
                and renewAuraID
                and (not buff.canRenew or buff.canRenew(isAuraRestricted))
            then
                local _, duration
                _, out.remaining, _, duration = UnitHasBuff("player", renewAuraID)
                local leadKey = buff.expiryLead
                out.lead = leadKey and ctx.db.defaults[leadKey] or LeadOf(duration, ctx.threshold, ctx.floor, ctx.share)
            end
        end
    end,
}

Reminders.RegisterCategory("utility", handler)
