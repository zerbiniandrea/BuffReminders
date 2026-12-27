local _, ns = ...
---@class BR
local BR = ns

-- Which members a cast of the player reaches: the known rank, the rank that fits a level, and the group rank
-- with its gate.

local AsSpellList = BR.GameContext.Spells.AsList
local FirstKnown = BR.GameContext.Spells.FirstKnown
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

-- Members who lack the buff or need a renewal before a click casts a group rank. For a blessing, members of
-- one class who want the same blessing.
local GROUP_CAST_MIN = 2

---The number of members before a click casts a group rank.
---@return number? minCount nil when the group cast mode allows no group rank now
function Reach.GroupCastMin()
    local mode = BR.profile.defaults.groupCastMode
    if mode == "always" then
        return GROUP_CAST_MIN
    end
    local ranks = BR.Ranks
    if mode == "free" and ranks and not ranks.NeedsReagents() then
        return GROUP_CAST_MIN
    end
    return nil
end

---The highest of the group ranks that the player knows and can cast, when the group cast mode allows it.
---@param ranks GroupCastRank[]? The group ranks of the buff, or of its class choice
---@return number? spellID
---@return number? minCount
function Reach.GroupCastRank(ranks)
    local minCount = Reach.GroupCastMin()
    local spellID = minCount and ranks and Reach.GroupRank(ranks)
    if not spellID then
        return nil
    end
    return spellID, minCount
end

---The Greater rank that a click can cast on the class of a listed member. nil when the members of the
---class want different choices, because the rank replaces the choice that the player gives each of them.
---@param choices ClassChoiceState
---@param unit string A key of choices.classes
---@return number? spellID
function Reach.ClassGroupRank(choices, unit)
    local choice = choices.classWant[choices.classes[unit]]
    if not choice then
        return nil
    end
    local spellID = Reach.GroupCastRank(choice.groupCast)
    return spellID
end

do
    -- Members by raid subgroup, or by class for a classChoices buff, reused on each call.
    local counts = {}

    ---The unit at an index of the two lists in a row.
    ---@param missing string[]
    ---@param renewUnits string[]
    ---@param index number 1 to #missing + #renewUnits
    ---@return string
    local function ListedAt(missing, renewUnits, index)
        return missing[index] or renewUnits[index - #missing]
    end

    ---Count the members who lack the buff or need a renewal in each subgroup that the group rank reaches.
    ---@param missing string[]
    ---@param renewUnits string[] Members who need a renewal
    ---@param targets table<number, string> Roster.GroupRankTargets of the rank
    local function CountBySubgroup(missing, renewUnits, targets)
        wipe(counts)
        for i = 1, #missing + #renewUnits do
            local group = GroupRankSubgroup(ListedAt(missing, renewUnits, i))
            if group and targets[group] then
                counts[group] = (counts[group] or 0) + 1
            end
        end
    end

    ---Count the members in range of the Greater rank in each class that a click can cast it on.
    ---@param missing string[]
    ---@param renewUnits string[] Members who need a renewal
    ---@param choices ClassChoiceState
    local function CountByClass(missing, renewUnits, choices)
        wipe(counts)
        for i = 1, #missing + #renewUnits do
            local unit = ListedAt(missing, renewUnits, i)
            local spellID = Reach.ClassGroupRank(choices, unit)
            if spellID and CastRange(unit, spellID) == true then
                local class = choices.classes[unit]
                counts[class] = (counts[class] or 0) + 1
            end
        end
    end

    ---Whether the click casts the group rank on the subgroup or the class, after the count.
    ---@param set number|string
    ---@param minCount number
    ---@return boolean
    local function CastsOnSet(set, minCount)
        local count = counts[set]
        return count ~= nil and count >= minCount
    end

    ---The target of a group rank that reaches the subgroup with the most members who lack
    ---the buff or need a renewal. The player's subgroup wins a tie, then the lowest subgroup.
    ---@param missing string[]
    ---@param renewUnits string[] Members who need a renewal
    ---@param spellID number The group rank
    ---@param minCount number
    ---@return string? unit nil when no reached subgroup has minCount such members
    ---@return number? group nil outside a raid
    function Reach.PickGroupTarget(missing, renewUnits, spellID, minCount)
        local playerGroup = GroupRankSubgroup("player")
        local targets = GroupRankTargets(spellID)
        CountBySubgroup(missing, renewUnits, targets)
        local best
        for group, count in pairs(counts) do
            local bestCount = best and counts[best]
            if
                CastsOnSet(group, minCount)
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
    ---A Greater rank reaches a class under the same condition.
    ---An unmeasured range or an unknown subgroup counts as reached. A count without the
    ---units in out keeps every member of a reached subgroup or class, so the result holds for it.
    ---@param buff RaidBuff
    ---@param choices ClassChoiceState? nil without classChoices
    ---@param missing string[]
    ---@param renewUnits string[] Members who need a renewal
    ---@param out table<string, true> Wiped, then filled by unit
    ---@return boolean any Whether out holds a unit
    function Reach.Unreachable(buff, choices, missing, renewUnits, out)
        wipe(out)
        local ranked = buff.rankedSpell
        local groupID, minCount = Reach.GroupCastRank(ranked and ranked.groupCast)
        local playerGroup
        if choices then
            minCount = Reach.GroupCastMin()
            CountByClass(missing, renewUnits, choices)
        elseif groupID then
            playerGroup = GroupRankSubgroup("player")
            CountBySubgroup(missing, renewUnits, GroupRankTargets(groupID))
        end
        local any = false
        for i = 1, #missing + #renewUnits do
            local unit = ListedAt(missing, renewUnits, i)
            if Reach.OutOfRange(buff, unit) then
                local reached = false
                if minCount and choices then
                    reached = CastsOnSet(choices.classes[unit], minCount)
                elseif minCount then
                    local group = GroupRankSubgroup(unit)
                    reached = not group or not playerGroup or CastsOnSet(group, minCount)
                end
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
