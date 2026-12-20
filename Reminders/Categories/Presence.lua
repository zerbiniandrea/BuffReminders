local _, ns = ...
---@class BR
local BR = ns

-- Presence buffs: one group member with the buff satisfies the reminder.

local Reminders = BR.Reminders
local GameContext = BR.GameContext
local Roster = GameContext.Roster
local IsBuffEnabled = BR.Config.IsBuffEnabled
local SettingKeyOf = BR.BuffIndex.SettingKeyOf
local HasCasterForBuff = Roster.HasCasterForBuff
local currentValidUnits = Roster.GetValidUnits()
local IsInCombat = GameContext.IsInCombat
local IncludesNPCs = Roster.IncludesNPCs
local Auras = BR.Auras
local UnitHasBuff = Auras.Has
local HasFromPlayer = Auras.HasFromPlayer
local HasOwnCopy = Auras.HasOwnCopy
local IsAuraTrackable = Auras.IsTrackable
local LeadOf = BR.WarningLead.Of
local WarningCopy = BR.WarningCopy
local BeginScan = WarningCopy.BeginScan
local AddCopy = WarningCopy.AddCopy
local ScanResult = WarningCopy.ScanResult
local Observe = BR.TargetMemory.Observe
local BuffTargets = BR.BuffTargets
local ResolveTarget = BuffTargets.Resolve
local CopiesOf = BuffTargets.Copies
local PicksUnit = BuffTargets.PicksUnit
local SCOPE_HIDDEN = BR.TrackingMode.HIDDEN
local GetTrackingScope = BR.TrackingMode.ScopeFor
local playerClass = GameContext.PLAYER_CLASS
local ipairs = ipairs

---Check if anyone in the group has a presence buff active
---@param spellIDs SpellID
---@param playerOnly? boolean Only check the player, not the group
---@param playerCastOnly? boolean Count only auras cast by the player (copies = "own" for the caster class)
---@param partyOnly? boolean In a raid, look only in the player's subgroup
---@param threshold number Input of WarningLead.Of
---@param floor number Input of WarningLead.Of
---@param share number Input of WarningLead.Of
---@return boolean hasBuff
---@return number? minRemaining
---@return RosterUnit? targetEntry
---@return number? minLead
---@return number? nextSlack
local function HasPresenceBuff(spellIDs, playerOnly, playerCastOnly, partyOnly, threshold, floor, share)
    if playerOnly or #currentValidUnits <= 1 then
        local hasBuff, remaining, duration, _
        if playerCastOnly then
            hasBuff, remaining, duration = HasFromPlayer("player", spellIDs)
        else
            hasBuff, remaining, _, duration = UnitHasBuff("player", spellIDs)
        end
        local lead = remaining and LeadOf(duration, threshold, floor, share)
        return hasBuff, lead and remaining, nil, lead
    end

    BeginScan(threshold, floor, share)
    local countNPCs = IncludesNPCs()

    for _, data in ipairs(currentValidUnits) do
        if (data.isPlayer or countNPCs) and (data.inPlayerParty or not partyOnly) then
            local hasBuff, remaining, duration, _
            if playerCastOnly then
                hasBuff, remaining, duration = HasOwnCopy(data.unit, spellIDs)
            else
                hasBuff, remaining, _, duration = UnitHasBuff(data.unit, spellIDs)
            end
            if hasBuff and AddCopy(data, remaining, duration) then
                return ScanResult()
            end
        end
    end

    return ScanResult()
end

-- A casterCheck replaces the aura read for the caster class.
---@param buff PresenceBuff
---@return boolean
local function UsesCasterCheck(buff)
    return buff.casterCheck ~= nil and buff.class == playerClass
end

---@class PresenceScratch
---@field isOwnCaster boolean
---@field scanned boolean The target memory scan ran, and the scan fields hold its result
---@field scanHasBuff boolean
---@field scanRemaining? number
---@field scanLead? number
---@field scanSlack? number
---@field scope TrackingScope
---@field noClick? boolean

---@type PresenceScratch
local scratch = { isOwnCaster = false, scanned = false, scanHasBuff = false, scope = SCOPE_HIDDEN }

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.presence,
    groupRefresh = true,
    groupSpells = function(add)
        BR.GroupSpells.AddBuffSpells(BR.BuffData.buffTables.presence, add)
    end,
    skipsTrackability = UsesCasterCheck,
    resetScratch = function()
        scratch.isOwnCaster, scratch.scanned, scratch.scanHasBuff = false, false, false
        scratch.scanRemaining, scratch.scanLead, scratch.scanSlack = nil, nil, nil
        scratch.scope, scratch.noClick = SCOPE_HIDDEN, nil
    end,
    -- The target memory of a one-unit buff, for example Soulstone, updates whatever the
    -- visibility, because the click macro needs it while the display waits for a ready
    -- check. Detection reuses this scan.
    ---@param buff PresenceBuff
    preGate = function(buff, ctx)
        local isOwnCaster = CopiesOf(buff, "presence") == "own" and buff.class == playerClass
        scratch.isOwnCaster = isOwnCaster
        if
            isOwnCaster
            and PicksUnit(ResolveTarget(buff, "presence"))
            and not IsInCombat()
            and #currentValidUnits > 1
            and IsBuffEnabled(SettingKeyOf(buff.key))
            and (not ctx.restricted or IsAuraTrackable(buff))
        then
            -- The buff lives on the target, so a player-only scan never finds it.
            local hasBuff, remaining, targetEntry, lead, nextSlack =
                HasPresenceBuff(buff.spellID, false, true, false, ctx.threshold, ctx.floor, ctx.share)
            scratch.scanned = true
            scratch.scanHasBuff, scratch.scanRemaining, scratch.scanLead, scratch.scanSlack =
                hasBuff, remaining, lead, nextSlack
            Observe(buff.key, hasBuff, targetEntry and targetEntry.name, targetEntry and targetEntry.class)
        end
    end,
    ---@param buff PresenceBuff
    gate = function(buff, ctx)
        local scope = GetTrackingScope(
            ctx.trackingMode,
            buff.class,
            ResolveTarget(buff, "presence"),
            HasCasterForBuff(buff.class, buff.levelRequired, buff.reach)
        )
        scratch.scope = scope
        return scope.show
    end,
    ---@param buff PresenceBuff
    detect = function(buff, ctx, out)
        if UsesCasterCheck(buff) then
            out.text, scratch.noClick = buff.casterCheck(ctx.restricted)
            out.state = out.text and "missing" or nil
            return
        end
        -- copies = "own": for the caster class, count only the player's own cast. That
        -- resolves the right target and keeps another caster's coverage from hiding the icon.
        local hasBuff, remaining, lead, nextSlack, _
        if scratch.scanned then
            hasBuff, remaining, lead, nextSlack =
                scratch.scanHasBuff, scratch.scanRemaining, scratch.scanLead, scratch.scanSlack
        else
            hasBuff, remaining, _, lead, nextSlack = HasPresenceBuff(
                buff.spellID,
                scratch.scope.playerOnly,
                scratch.isOwnCaster,
                buff.reach == "party",
                ctx.threshold,
                ctx.floor,
                ctx.share
            )
        end
        if hasBuff then
            out.state, out.remaining, out.lead, out.nextSlack = "present", remaining, lead, nextSlack
        else
            out.state = "missing"
        end
    end,
    decorate = function(_, _, entry)
        entry.noClick = scratch.noClick
    end,
}

Reminders.RegisterCategory("presence", handler)
