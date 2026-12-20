local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Spell ranks: the highest known rank that a target of a given level accepts, and the
-- group rank that the player can cast with the reagents in the bags or the reagent talent.

local LEVELS = BR.SPELL_RANKS.levels
local LEVEL_SPAN = BR.SPELL_RANKS.levelSpan
-- IsSpellKnown answers true only for the highest learned rank, so every rank
-- below it counts as known too.
local IsPlayerSpellCached = BR.GameContext.Spells.IsKnown
local GetItemCountCached = BR.GameContext.Items.Count

-- Legacy talent that removes the vendor reagent cost of every class spell.
local REAGENT_ECONOMY = 1225503

---@return boolean
local function NeedsReagents()
    return not IsPlayerSpellCached(REAGENT_ECONOMY)
end

---@param ranks number[] Highest rank first. An ID with no level is skipped
---@param level number Target level, -1 when unknown
---@return number?
local function Fit(ranks, level)
    local known = false
    for _, id in ipairs(ranks) do
        local rankLevel = LEVELS[id]
        if rankLevel then
            known = known or IsPlayerSpellCached(id)
            if known and (level < 0 or level >= rankLevel - LEVEL_SPAN) then
                return id
            end
        end
    end
    return nil
end

---Highest rank in the list that the player knows and can cast.
---@param ranks GroupCastRank[]
---@return number? spellID nil when no known rank is castable
---@return boolean known The player knows a rank of the list
local function GroupRank(ranks)
    local known = false
    local needsReagents = NeedsReagents()
    for i = 1, #ranks do
        local rank = ranks[i]
        known = known or IsPlayerSpellCached(rank.spellID)
        if known and (not needsReagents or GetItemCountCached(rank.reagent) > 0) then
            return rank.spellID, true
        end
    end
    return nil, known
end

BR.Ranks = {
    Fit = Fit,
    GroupRank = GroupRank,
    NeedsReagents = NeedsReagents,
}
