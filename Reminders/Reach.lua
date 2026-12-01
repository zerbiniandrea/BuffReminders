local _, ns = ...
---@class BR
local BR = ns

-- Which members a cast of the player reaches: the known rank, and the group rank with its gate.

local AsSpellList = BR.GameContext.Spells.AsList
local IsPlayerSpellKnown = BR.GameContext.Spells.IsKnown
local Roster = BR.GameContext.Roster
local GroupRankSubgroup = Roster.GroupRankSubgroup
local GroupRankTargets = Roster.GroupRankTargets
local IsInRaid = IsInRaid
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
    for _, id in ipairs(AsSpellList(buff.spellID)) do
        if IsPlayerSpellKnown(id) then
            return id
        end
    end
    return nil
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
    -- Members by raid subgroup, reused on each pick.
    local counts = {}

    ---The target of a group rank that reaches the subgroup with the most members who lack
    ---the buff or need a renewal. The player's subgroup wins a tie, then the lowest subgroup.
    ---@param missing string[]
    ---@param renew RenewTargets?
    ---@param spellID number The group rank
    ---@param minCount number
    ---@return string? unit nil when no reached subgroup has minCount such members
    ---@return number? group nil outside a raid
    function Reach.PickGroupTarget(missing, renew, spellID, minCount)
        local renewUnits = renew and renew.units or missing
        local missingCount = #missing
        local total = missingCount + (renew and #renewUnits or 0)
        local playerGroup = GroupRankSubgroup("player")
        local targets = GroupRankTargets(spellID)
        wipe(counts)
        for i = 1, total do
            local member = i <= missingCount and missing[i] or renewUnits[i - missingCount]
            local group = GroupRankSubgroup(member)
            if group and targets[group] then
                counts[group] = (counts[group] or 0) + 1
            end
        end
        local best
        for group, count in pairs(counts) do
            local bestCount = best and counts[best]
            if
                count >= minCount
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
end

BR.Reach = Reach
