local _, ns = ...
---@class BR
local BR = ns

-- The effective tracking mode and the scope it gives a buff: the player alone, the group, or hidden.

local GameContext = BR.GameContext
local GetContentType = GameContext.GetContentType
local IsAlone = GameContext.Roster.IsAlone
local BuffTargets = BR.BuffTargets

local playerClass = GameContext.PLAYER_CLASS

---@alias TrackingScope { show: boolean, playerOnly: boolean, reachOnly: boolean }

-- Shared results of TrackingMode.ScopeFor. A caller must not mutate them.
---@type TrackingScope
local SCOPE_HIDDEN = { show = false, playerOnly = false, reachOnly = false }
---@type TrackingScope
local SCOPE_PLAYER_ONLY = { show = true, playerOnly = true, reachOnly = false }
---@type TrackingScope
local SCOPE_GROUP = { show = true, playerOnly = false, reachOnly = false }
-- The group, limited to the members that a click of the player reaches.
---@type TrackingScope
local SCOPE_GROUP_IN_REACH = { show = true, playerOnly = false, reachOnly = true }

---Modes that hide buffs from classes other than the player's.
---@param trackingMode BuffTrackingMode
---@return boolean
local function HidesOtherClasses(trackingMode)
    return trackingMode == "my_buffs" or trackingMode == "self_only"
end

-- A higher rank is a narrower scope. Among the base mode and every active context
-- override, the highest rank wins.
local MODE_RANK = {
    all = 1,
    smart = 2,
    my_buffs = 3,
    personal = 4,
    self_only = 5,
}

---Apply one context override. The more restrictive mode wins.
---A "default" override leaves the current mode untouched.
---@param mode BuffTrackingMode
---@param rank number
---@param override TrackingOverride
---@return BuffTrackingMode mode
---@return number rank
local function ApplyOverride(mode, rank, override)
    if override ~= "default" then
        local r = MODE_RANK[override]
        if r and r > rank then
            local narrowed = override --[[@as BuffTrackingMode]]
            return narrowed, r
        end
    end
    return mode, rank
end

---Resolve the active tracking mode. A context override can only narrow the base mode,
---so a wider override has no effect.
---@param db BRProfile
---@return BuffTrackingMode
local function Effective(db)
    local mode = db.buffTrackingMode
    local rank = MODE_RANK[mode] or 1
    local ct = GetContentType()

    if ct ~= "raid" and ct ~= "dungeon" and ct ~= "pvp" and ct ~= "scenario" then
        mode, rank = ApplyOverride(mode, rank, db.outsideInstancesMode)
    end
    if ct == "pvp" and not GameContext.IsPvPPrepPhase() then
        mode, rank = ApplyOverride(mode, rank, db.pvpMatchMode)
    end
    if GameContext.IsInCombat() then
        mode, rank = ApplyOverride(mode, rank, db.combatMode)
    end
    if GameContext.GetPlayerLevel() < GameContext.GetMaxExpansionLevel() then
        mode = ApplyOverride(mode, rank, db.levelingMode)
    end

    return mode
end

---Determine visibility and scan scope for a buff based on tracking mode.
---"group" buffs go on everyone, so "scan group" means showing coverage numbers.
---"anyone" buffs need one copy, so "scan group" means finding if anyone has the aura.
---@param trackingMode BuffTrackingMode
---@param buffClass ClassName
---@param target BuffTarget
---@param hasCaster boolean
---@return TrackingScope
local function ScopeFor(trackingMode, buffClass, target, hasCaster)
    if not hasCaster then
        return SCOPE_HIDDEN
    end
    if HidesOtherClasses(trackingMode) and buffClass ~= playerClass then
        return SCOPE_HIDDEN
    end
    if target == "ally" and IsAlone() then
        return SCOPE_HIDDEN
    end
    if target == "self" then
        return SCOPE_PLAYER_ONLY
    end

    if trackingMode == "self_only" then
        return BuffTargets.IncludesPlayer(target) and SCOPE_PLAYER_ONLY or SCOPE_HIDDEN
    elseif trackingMode == "personal" then
        -- An "anyone" buff of another class sits on its caster, never on the player.
        if target == "anyone" and buffClass ~= playerClass then
            return SCOPE_HIDDEN
        end
        return BuffTargets.IncludesPlayer(target) and SCOPE_PLAYER_ONLY or SCOPE_HIDDEN
    elseif trackingMode == "smart" then
        local isMyClass = buffClass == playerClass
        if target == "group" then
            return isMyClass and SCOPE_GROUP_IN_REACH or SCOPE_PLAYER_ONLY
        elseif target == "anyone" and isMyClass then
            return SCOPE_PLAYER_ONLY
        end
        return isMyClass and SCOPE_GROUP_IN_REACH or SCOPE_GROUP
    elseif trackingMode == "my_buffs" then
        return target == "anyone" and SCOPE_PLAYER_ONLY or SCOPE_GROUP
    end
    return SCOPE_GROUP
end

BR.TrackingMode = {
    HIDDEN = SCOPE_HIDDEN,
    HidesOtherClasses = HidesOtherClasses,
    Effective = Effective,
    ScopeFor = ScopeFor,
}
