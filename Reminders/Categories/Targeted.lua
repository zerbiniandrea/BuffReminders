local _, ns = ...
---@class BR
local BR = ns

-- Buffs the player keeps on units that the player picks.

local Reminders = BR.Reminders
local GameContext = BR.GameContext
local Roster = GameContext.Roster
local IsPlayerSpellCached = GameContext.Spells.IsKnown
local KnowsAnySpell = GameContext.Spells.KnowsAny
local IncludesNPCs = Roster.IncludesNPCs
local HasCasterForBuff = Roster.HasCasterForBuff
local IsPlayerTank = Roster.IsPlayerTank
local IsUnitTank = Roster.IsUnitTank
local GetUnitRole = Roster.GetUnitRole
local currentValidUnits = Roster.GetValidUnits()
local IsAlone = GameContext.IsAlone
local IsInCombat = GameContext.IsInCombat
local Auras = BR.Auras
local UnitHasBuff = Auras.Has
local IsPlayerSource = Auras.IsPlayerSource
local HasFromPlayer = Auras.HasFromPlayer
local LeadOf = BR.WarningLead.Of
local PickWarningCopy = BR.WarningCopy.Pick
local Observe = BR.TargetMemory.Observe
local ResolveTarget = BR.BuffTargets.Resolve
local TrackingMode = BR.TrackingMode
local SCOPE_HIDDEN = TrackingMode.HIDDEN
local GetTrackingScope = TrackingMode.ScopeFor
local Plain = BR.Secret.Plain
local OutOfRange = BR.Reach.OutOfRange
local Watch = BR.Reach.Watch
local IsWatched = BR.Reach.IsWatched
local playerClass = GameContext.PLAYER_CLASS
local UnitIsUnit = UnitIsUnit
local ipairs = ipairs
local pairs = pairs
local type = type
local wipe = wipe

---Check if player's buff is active on anyone in the group
---@param spellID number
---@param role? RoleType Only check units with this role
---@param threshold number Input of WarningLead.Of
---@param floor number Input of WarningLead.Of
---@param share number Input of WarningLead.Of
---@return boolean
---@return number? minRemaining Remaining time of the copy that WarningCopy.Pick chose
---@return table? targetEntry Unit entry of a non-player target with the buff, for target memory
---@return number? minLead Lead of that copy
---@return number? nextSlack Seconds until the next copy enters its window
local function IsPlayerBuffActive(spellID, role, threshold, floor, share)
    local minRemaining, minLead, nextSlack = nil, nil, nil
    local found = false
    local targetEntry = nil
    local hasBeneficiary = not role
    local countNPCs = IncludesNPCs()
    for _, data in ipairs(currentValidUnits) do
        if data.isPlayer or countNPCs then
            if not role or GetUnitRole(data) == role then
                hasBeneficiary = true
                local hasBuff, remaining, sourceUnit, duration = UnitHasBuff(data.unit, spellID)
                if hasBuff then
                    local isFromPlayer = IsPlayerSource(sourceUnit)
                    if not isFromPlayer then
                        -- The copy of another caster can hide the copy of the player.
                        isFromPlayer, remaining, duration = HasFromPlayer(data.unit, spellID)
                    end
                    if isFromPlayer then
                        found = true
                        if not targetEntry and not Plain(UnitIsUnit(data.unit, "player")) then
                            targetEntry = data
                        end
                        if not remaining then
                            return true, nil, targetEntry
                        end
                        local lead = LeadOf(duration, threshold, floor, share)
                        if lead then
                            minRemaining, minLead, nextSlack =
                                PickWarningCopy(remaining, lead, minRemaining, minLead, nextSlack)
                        end
                    end
                end
            end
        end
    end
    -- With no living member of the role, nothing needs a cast.
    if not hasBeneficiary then
        return true
    end
    return found, minRemaining, targetEntry, minLead, nextSlack
end

---Reminder state of an "ally" or "allyOrSelf" buff: one copy of the player's cast on any member.
---@param buff TargetedBuff
---@param threshold number Input of WarningLead.Of
---@param floor number Input of WarningLead.Of
---@param share number Input of WarningLead.Of
---@return boolean? shouldShow nil when the player cannot provide this buff
---@return number? remainingTime
---@return number? lead Lead of the copy that remainingTime reads
---@return number? nextSlack Seconds until the next copy enters its window
local function AllyTargetState(buff, threshold, floor, share)
    local spellIDs, buffKey, casterBuffId = buff.spellID, buff.key, buff.casterBuffId
    if playerClass ~= buff.class then
        return nil
    end

    local spellID = (type(spellIDs) == "table" and spellIDs[1] or spellIDs) --[[@as number]]
    if not IsPlayerSpellCached(spellID) then
        return nil
    end

    if casterBuffId then
        local hasBuff, remaining, _, duration = UnitHasBuff("player", casterBuffId)
        -- Record only on a hit. A miss can come from a secret spell or a phased target,
        -- so it must keep the memory.
        if not IsInCombat() and hasBuff then
            for _, data in ipairs(currentValidUnits) do
                if not Plain(UnitIsUnit(data.unit, "player")) then
                    local targetHas = UnitHasBuff(data.unit, spellIDs)
                    if targetHas and data.name then
                        Observe(buffKey, true, data.name, data.class)
                        break
                    end
                end
            end
        end
        local lead = remaining and LeadOf(duration, threshold, floor, share)
        return not hasBuff, lead and remaining, lead
    end

    local isActive, remaining, targetEntry, lead, nextSlack =
        IsPlayerBuffActive(spellID, buff.beneficiaryRole, threshold, floor, share)

    -- Records in combat too, because the caller runs this path only for a trackable aura.
    Observe(buffKey, isActive, targetEntry and targetEntry.name, targetEntry and targetEntry.class)

    return not isActive, remaining, lead, nextSlack
end

-- The missing tanks out of cast range, by buff key. A tank that comes into range changes the click target.
---@type table<string, string[]>
local farTanksByKey = {}

---Reminder state of a "tankOrSelf" buff. The caster checks the first tank in range who
---lacks the buff, else the first such tank, else the player when the group has no tank. With every tank buffed,
---the click goes to the tank whose copy of the player WarningCopy.Pick chose. A tank of another class checks
---themselves, if a caster who can cast the buff is in the group.
---@param buff TargetedBuff
---@param playerOnly boolean
---@param threshold number Input of WarningLead.Of
---@param floor number Input of WarningLead.Of
---@param share number Input of WarningLead.Of
---@return boolean? shouldShow nil when the player can neither cast nor request the buff
---@return number? remainingTime
---@return number? lead Lead of the copy that remainingTime reads
---@return number? nextSlack Seconds until the next tank copy enters its window
local function TankOrSelfState(buff, playerOnly, threshold, floor, share)
    local spellIDs = buff.spellID
    if playerClass ~= buff.class then
        if
            not buff.chatRequestable
            or playerOnly
            or IsAlone()
            or not IsPlayerTank()
            or not HasCasterForBuff(buff.class, buff.levelRequired)
        then
            return nil
        end
    else
        if not KnowsAnySpell(spellIDs) then
            return nil
        end
        local target, farTarget, renewTarget, hasTank = nil, nil, nil, false
        local farTanks = farTanksByKey[buff.key]
        if farTanks then
            wipe(farTanks)
        end
        local minRemaining, minLead, nextSlack
        if not playerOnly and not IsAlone() then
            local countNPCs = IncludesNPCs()
            for _, data in ipairs(currentValidUnits) do
                if (data.isPlayer or countNPCs) and IsUnitTank(data) then
                    hasTank = true
                    -- A phased member cannot receive a cast.
                    if not data.isPhased then
                        local has, remaining, sourceUnit, duration = UnitHasBuff(data.unit, spellIDs)
                        if not has then
                            if not OutOfRange(buff, data.unit) then
                                target = data
                                break
                            end
                            farTarget = farTarget or data
                            if not farTanks then
                                farTanks = {}
                                farTanksByKey[buff.key] = farTanks
                            end
                            farTanks[#farTanks + 1] = data.unit
                        end
                        -- The copy of another caster can be stronger than the recast, which then fails.
                        local lead = remaining
                            and IsPlayerSource(sourceUnit)
                            and LeadOf(duration, threshold, floor, share)
                        if remaining and lead then
                            minRemaining, minLead, nextSlack =
                                PickWarningCopy(remaining, lead, minRemaining, minLead, nextSlack)
                            if minRemaining == remaining and minLead == lead then
                                renewTarget = data
                            end
                        end
                    end
                end
            end
        end
        target = target or farTarget or renewTarget
        local isSelf = target and (target.unit == "player" or Plain(UnitIsUnit(target.unit, "player")) == true)
        Observe(buff.key, true, target and not isSelf and target.name or nil, target and target.class)
        if target and target ~= renewTarget then
            return true, nil
        end
        if hasTank then
            return false, minRemaining, minLead, nextSlack
        end
    end
    local hasBuff, remaining, sourceUnit, duration = UnitHasBuff("player", spellIDs)
    if not (remaining and (playerClass ~= buff.class or IsPlayerSource(sourceUnit))) then
        return not hasBuff
    end
    local lead = LeadOf(duration, threshold, floor, share)
    return not hasBuff, lead and remaining, lead
end

---@class TargetedReachRecord
---@field buff TargetedBuff
---@field unit string The click target
---@field outOfRange boolean

-- The range answer of each buff, kept across refreshes so that a record allocates once.
---@type table<string, TargetedReachRecord>
local reachRecordByKey = {}

---Record and watch the range answer of the click target of the buff.
---@param buff TargetedBuff
---@param restricted boolean
---@return boolean outOfRange
local function RecordClickTargetRange(buff, restricted)
    if restricted or IsInCombat() then
        return false
    end
    local unit = BR.ClickActions.GetCastUnit(buff, "targeted")
    if not unit then
        return false
    end
    local outOfRange = OutOfRange(buff, unit)
    local record = reachRecordByKey[buff.key]
    if record then
        record.unit, record.outOfRange = unit, outOfRange
    else
        reachRecordByKey[buff.key] = { buff = buff, unit = unit, outOfRange = outOfRange }
    end
    Watch(buff.key)
    return outOfRange
end

---@class TargetedRefresh
---@field scopeMode BuffTrackingMode
---@field hidesOtherClasses boolean

---@type TargetedRefresh
local refresh = { scopeMode = "all", hidesOtherClasses = false }

---@class TargetedScratch
---@field scope TrackingScope

---@type TargetedScratch
local scratch = { scope = SCOPE_HIDDEN }

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.targeted,
    groupRefresh = true,
    groupSpells = function(add)
        BR.CategoryShared.AddBuffSpells(BR.BuffData.buffTables.targeted, add)
    end,
    prepare = function(ctx)
        local trackingMode = ctx.trackingMode
        -- Targeted buffs sit on other units, so personal mode keeps the group scope.
        refresh.scopeMode = trackingMode == "personal" and "all" or trackingMode
        refresh.hidesOtherClasses = TrackingMode.HidesOtherClasses(trackingMode)
    end,
    reachChanged = function()
        for key, record in pairs(reachRecordByKey) do
            if IsWatched(key) then
                if OutOfRange(record.buff, record.unit) ~= record.outOfRange then
                    return true
                end
                local farTanks = farTanksByKey[key]
                if farTanks then
                    for i = 1, #farTanks do
                        if not OutOfRange(record.buff, farTanks[i]) then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end,
    resetScratch = function()
        scratch.scope = SCOPE_HIDDEN
    end,
    ---@param buff TargetedBuff
    gate = function(buff)
        local scope = GetTrackingScope(refresh.scopeMode, buff.class, ResolveTarget(buff, "targeted"), true)
        scratch.scope = scope
        return scope.show and not (refresh.hidesOtherClasses and buff.class and buff.class ~= playerClass)
    end,
    ---@param buff TargetedBuff
    detect = function(buff, ctx, out)
        local shouldShow
        local picksTank = ResolveTarget(buff, "targeted") == "tankOrSelf"
        if picksTank then
            shouldShow, out.remaining, out.lead, out.nextSlack =
                TankOrSelfState(buff, scratch.scope.playerOnly, ctx.threshold, ctx.floor, ctx.share)
        else
            shouldShow, out.remaining, out.lead, out.nextSlack =
                AllyTargetState(buff, ctx.threshold, ctx.floor, ctx.share)
        end
        if shouldShow then
            local reachOnly = scratch.scope.reachOnly
            -- The range picks the tank of a caster in every group scope, so the watch needs no reach scope.
            local rangePicksTank = picksTank and buff.class == playerClass and not scratch.scope.playerOnly
            local outOfRange = buff.rangeCheck == "spell"
                and (reachOnly or rangePicksTank)
                and RecordClickTargetRange(buff, ctx.restricted)
            if not (reachOnly and outOfRange) then
                out.state, out.lead = "missing", nil
            end
        elseif shouldShow == false then
            out.state = "present"
        end
    end,
}

Reminders.RegisterCategory("targeted", handler)
