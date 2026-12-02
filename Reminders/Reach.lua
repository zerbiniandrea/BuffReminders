local _, ns = ...
---@class BR
local BR = ns

-- Which members a cast of the player reaches: the known rank, the rank that fits a level, and the group rank
-- with its gate.

local AsSpellList = BR.GameContext.Spells.AsList
local IsPlayerSpellKnown = BR.GameContext.Spells.IsKnown
local Roster = BR.GameContext.Roster
local Plain = BR.Secret.Plain
local CastRange = Roster.CastRange
local GroupRankSubgroup = Roster.GroupRankSubgroup
local GroupRankTargets = Roster.GroupRankTargets
local IsInRaid = IsInRaid
local next = next
local pairs = pairs
local wipe = wipe

---@class Reach
local Reach = {}

---@param ranks GroupCastRank[]
---@return number?
function Reach.GroupRank(ranks)
    local groupRank = BR.Ranks and BR.Ranks.GroupRank
    return groupRank and groupRank(ranks)
end

---@param ranks number[] Highest rank first
---@return number?
local function FirstKnown(ranks)
    for _, id in ipairs(ranks) do
        if IsPlayerSpellKnown(id) then
            return id
        end
    end
    return nil
end

---The first rank of the buff that the player knows. The ranks share one range.
---@param buff GroupBuff
---@return number?
function Reach.KnownRank(buff)
    return FirstKnown(AsSpellList(buff.spellID))
end

---The rank that the level of the unit accepts, else the highest known rank.
---@param ranks number[] Highest rank first
---@param unit string
---@return number?
function Reach.FitRank(ranks, unit)
    local fit = BR.Ranks and BR.Ranks.Fit
    return fit and fit(ranks, Plain(UnitLevel(unit)) or -1) or FirstKnown(ranks)
end

---Whether a single-target cast of the buff misses the unit. An unmeasured range counts as in range.
---@param buff GroupBuff
---@param unit string
---@return boolean
function Reach.OutOfRange(buff, unit)
    return CastRange(unit, Reach.KnownRank(buff)) == false
end

---The number of members who lack the buff or need a renewal before a click casts a group rank.
---@param buff RaidBuff
---@return number? minCount nil when the user did not turn on the group cast of the buff
function Reach.GroupCastMin(buff)
    local enabled = BR.profile.groupCast
    if not (enabled and enabled[buff.key]) then
        return nil
    end
    return BR.profile.defaults.groupCastMin
end

---The highest of the group ranks that the player knows and has the reagent for, when the
---user turned on the group cast of the buff.
---@param buff RaidBuff
---@param ranks GroupCastRank[]? The group ranks of the buff, or of its class choice
---@return number? spellID
---@return number? minCount
function Reach.GroupCastRank(buff, ranks)
    local minCount = Reach.GroupCastMin(buff)
    local spellID = minCount and ranks and Reach.GroupRank(ranks)
    if not spellID then
        return nil
    end
    return spellID, minCount
end

do
    -- Members by raid subgroup, reused on each call.
    local counts = {}

    ---Count the members who lack the buff or need a renewal in each subgroup that the group rank reaches.
    ---@param missing string[]
    ---@param renew RenewTargets?
    ---@param targets table<number, string> Roster.GroupRankTargets of the rank
    local function CountBySubgroup(missing, renew, targets)
        local renewUnits = renew and renew.units or missing
        local missingCount = #missing
        local total = missingCount + (renew and #renewUnits or 0)
        wipe(counts)
        for i = 1, total do
            local group = GroupRankSubgroup(i <= missingCount and missing[i] or renewUnits[i - missingCount])
            if group and targets[group] then
                counts[group] = (counts[group] or 0) + 1
            end
        end
    end

    ---Whether the click casts the group rank on the subgroup, after CountBySubgroup.
    ---@param group number
    ---@param minCount number
    ---@return boolean
    local function CastsOnSubgroup(group, minCount)
        local count = counts[group]
        return count ~= nil and count >= minCount
    end

    ---The target of a group rank that reaches the subgroup with the most members who lack
    ---the buff or need a renewal. The player's subgroup wins a tie, then the lowest subgroup.
    ---@param missing string[]
    ---@param renew RenewTargets?
    ---@param spellID number The group rank
    ---@param minCount number
    ---@return string? unit nil when no reached subgroup has minCount such members
    ---@return number? group nil outside a raid
    function Reach.PickGroupTarget(missing, renew, spellID, minCount)
        local playerGroup = GroupRankSubgroup("player")
        local targets = GroupRankTargets(spellID)
        CountBySubgroup(missing, renew, targets)
        local best
        for group, count in pairs(counts) do
            local bestCount = best and counts[best]
            if
                CastsOnSubgroup(group, minCount)
                and (
                    not bestCount
                    or count > bestCount
                    or (count == bestCount and best ~= playerGroup and (group == playerGroup or group < best))
                )
            then
                best = group
            end
        end
        if not best then
            return nil
        end
        return targets[best], IsInRaid() and best or nil
    end

    ---Fill out with each member that a click cannot reach. A group rank reaches a subgroup
    ---only when the subgroup holds minCount members, because the click casts it only then.
    ---An unmeasured range or an unknown subgroup counts as reached. A count without the
    ---units in out keeps every member of a reached subgroup, so the result holds for it.
    ---@param buff RaidBuff
    ---@param missing string[]
    ---@param renew RenewTargets?
    ---@param out table<string, true> Wiped, then filled by unit
    ---@return boolean any Whether out holds a unit
    function Reach.Unreachable(buff, missing, renew, out)
        wipe(out)
        local renewUnits = renew and renew.units or missing
        local missingCount = #missing
        local total = missingCount + (renew and #renewUnits or 0)
        local groupID, minCount = Reach.GroupCastRank(buff, buff.groupCast)
        local playerGroup
        if groupID then
            playerGroup = GroupRankSubgroup("player")
            CountBySubgroup(missing, renew, GroupRankTargets(groupID))
        end
        local any = false
        for i = 1, total do
            local unit = i <= missingCount and missing[i] or renewUnits[i - missingCount]
            if Reach.OutOfRange(buff, unit) then
                local group = minCount and GroupRankSubgroup(unit)
                local reached = minCount and (not group or not playerGroup or CastsOnSubgroup(group, minCount))
                if not reached then
                    out[unit] = true
                    any = true
                end
            end
        end
        return any
    end
end

-- Keys of the buffs whose reach the last refresh checked.
---@type table<string, true>
local watched = {}

---Forget every watched buff. The refresh calls it before the categories run.
function Reach.ClearWatched()
    wipe(watched)
end

---Mark that the refresh decided the buff by a range answer that can change.
---@param key string
function Reach.Watch(key)
    watched[key] = true
end

---@param key string
---@return boolean
function Reach.IsWatched(key)
    return watched[key] == true
end

---Whether the last refresh decided a buff by a range answer that can change.
---@return boolean
function Reach.Watching()
    return next(watched) ~= nil
end

BR.Reach = Reach
