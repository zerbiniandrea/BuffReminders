local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Data and helpers that several WoW Forever reminders share: the rank system of the
-- class buffs and blessings, and the cast macro of a ranked spell.

local SOUL_LINK = 19028
-- Demonic Pact keeps the sacrifice buff through the summon of a different demon.
local DEMONIC_PACT = 425464

---Demonic Pact counts only with Soul Link.
---@return boolean
local function KnowsDemonicPact()
    local IsKnown = BR.GameContext.Spells.IsKnown
    return IsKnown(SOUL_LINK) and IsKnown(DEMONIC_PACT)
end

-- Demonic Sacrifice and its buffs: Burning Shadow, Fel Stamina, Touch of Fire, Fel Energy.
---@type PetSacrifice
local DEMONIC_SACRIFICE = {
    spellID = 18788,
    auraIDs = { 18789, 18790, 18791, 18792 },
    keepsPet = function()
        -- Soul Link needs a live demon, so without Demonic Pact it excludes the sacrifice.
        local IsKnown = BR.GameContext.Spells.IsKnown
        if IsKnown(SOUL_LINK) and not IsKnown(DEMONIC_PACT) then
            return true
        end
        return BR.ContentGrids.IsChoiceAllowed(
            "warlockSacrificeDemons",
            BR.ContentGrids.TalentGroupRow(),
            BR.NoSacrificeChoice.key
        )
    end,
}

-- The macro names the highest spell that the player knows.
---@param spellIDs number[] Highest rank first
---@return string
local function CastHighestKnownMacro(spellIDs)
    local id = BR.GameContext.Spells.FirstKnown(spellIDs)
    return id and ("/cast " .. (BR.GetSpellName(id) or "")) or ""
end

local SYMBOL_OF_KINGS = 21177

---@class RankedGroupCast : GroupCastRank
---@field points number Base points of the first effect

---@class RankSpec
---@field key string
---@field ranks number[][] Single-target ranks, highest first: spell ID, SpellLevel, base points of the first effect
---@field groupCast? RankedGroupCast[] Highest rank first

---@class RankedBuff : RankedChoice, RankSpec
---@field blockers number[][] Auras of the same stat from other features: aura ID, base points of the stat effect
---@field renewBlocked fun(unit: string): boolean
---@field blockerAuras fun(add: SpellSink)

-- A rank lands only on a target whose level is at least the rank level minus this span.
local RANK_LEVEL_SPAN = 10
---@type table<number, number> Single-target rank -> SpellLevel
local RANK_LEVELS = {}
---@type table<number, number> Single-target or group rank -> base points of the first effect
local RANK_POINTS = {}
-- Every single-target rank, in the order of the definitions.
local SINGLE_TARGET_RANKS = {}

---The blocked checks of a ranked buff. The cast rank is the one that the unit level
---accepts, else the highest rank.
---castBlocked: a cast that is not stronger than an aura of the same stat on the target
---fails, "A more powerful spell is already active".
---renewBlocked: a copy of the buff, single-target or group rank, blocks a renewal by a
---weaker cast. A cast of equal points renews it.
---The spell ID of an aura gives its points, not a read of the aura.
---@param buff RankedBuff
---@return fun(unit: string): boolean castBlocked
---@return fun(unit: string): boolean renewBlocked
local function RankBlockers(buff)
    ---@param unit string
    ---@return number
    local function CastPoints(unit)
        local castID = BR.Ranks.Fit(buff.spellIDs, BR.Secret.Plain(UnitLevel(unit)) or -1)
        return RANK_POINTS[castID or buff.spellIDs[1]] or 0
    end
    return function(unit)
        local castPoints
        for _, blocker in ipairs(buff.blockers) do
            if BR.Auras.Has(unit, blocker[1]) then
                castPoints = castPoints or CastPoints(unit)
                if blocker[2] >= castPoints then
                    return true
                end
            end
        end
        return false
    end, function(unit)
        for _, id in ipairs(buff.auraIDs) do
            if BR.Auras.Has(unit, id) then
                return (RANK_POINTS[id] or 0) > CastPoints(unit)
            end
        end
        return false
    end
end

---@param spec RankSpec
---@return RankedBuff
local function Ranked(spec)
    local groupCast = spec.groupCast or {}
    ---@cast spec RankedBuff
    local spellIDs, auraIDs = {}, {}
    for _, rank in ipairs(spec.ranks) do
        local id = rank[1]
        spellIDs[#spellIDs + 1] = id
        auraIDs[#auraIDs + 1] = id
        SINGLE_TARGET_RANKS[#SINGLE_TARGET_RANKS + 1] = id
        RANK_LEVELS[id] = rank[2]
        RANK_POINTS[id] = rank[3]
    end
    for _, rank in ipairs(groupCast) do
        auraIDs[#auraIDs + 1] = rank.spellID
        RANK_POINTS[rank.spellID] = rank.points
    end
    spec.spellIDs = spellIDs
    spec.auraIDs = auraIDs
    spec.blockers = {}
    spec.castBlocked, spec.renewBlocked = RankBlockers(spec)
    -- Reads the blockers at call time, because a feature adds to them after this call.
    spec.blockerAuras = function(add)
        for _, blocker in ipairs(spec.blockers) do
            add(blocker[1])
        end
        for _, id in ipairs(spec.auraIDs) do
            add(id)
        end
    end
    return spec
end

---The aura then blocks a cast of the buff with at most its points. Call it at load, before a file that reads
---blockerAuras at load.
---@param buff RankedBuff
---@param auraID number
---@param points number Base points of the stat effect
local function AddBlocker(buff, auraID, points)
    buff.blockers[#buff.blockers + 1] = { auraID, points }
end

---Each aura ID of the buff, single-target or group rank, with at least the points.
---@param buff RankedBuff
---@param points number
---@return number[]
local function RanksAtLeast(buff, points)
    local ids = {}
    for _, id in ipairs(buff.auraIDs) do
        if RANK_POINTS[id] >= points then
            ids[#ids + 1] = id
        end
    end
    return ids
end

-- Single-target rank data from the SpellLevels and SpellEffect DB2 tables.
local ARCANE_INTELLECT = Ranked({
    key = "intellect",
    ranks = { { 10157, 56, 31 }, { 10156, 42, 22 }, { 1461, 28, 15 }, { 1460, 14, 7 }, { 1459, 1, 2 } },
    groupCast = { { spellID = 23028, reagent = 17020, points = 31 } },
})
local MARK_OF_THE_WILD = Ranked({
    key = "versatility",
    ranks = {
        { 9885, 60, 385 },
        { 9884, 50, 324 },
        { 8907, 40, 263 },
        { 5234, 30, 203 },
        { 6756, 20, 142 },
        { 5232, 10, 88 },
        { 1126, 1, 34 },
    },
    groupCast = {
        { spellID = 21850, reagent = 17026, points = 385 },
        { spellID = 21849, reagent = 17021, points = 324 },
    },
})
local POWER_WORD_FORTITUDE = Ranked({
    key = "stamina",
    ranks = {
        { 10938, 60, 70 },
        { 10937, 48, 56 },
        { 2791, 36, 42 },
        { 1245, 24, 26 },
        { 1244, 12, 10 },
        { 1243, 1, 4 },
    },
    groupCast = {
        { spellID = 21564, reagent = 17029, points = 70 },
        { spellID = 21562, reagent = 17028, points = 56 },
    },
})
local SHADOW_PROTECTION = Ranked({
    key = "shadowProtection",
    ranks = { { 10958, 56, 60 }, { 10957, 42, 45 }, { 976, 30, 30 } },
    groupCast = { { spellID = 27683, reagent = 17029, points = 60 } },
})
local DIVINE_SPIRIT = Ranked({
    key = "spirit",
    ranks = { { 27841, 60, 40 }, { 14819, 50, 33 }, { 14818, 40, 23 }, { 14752, 30, 17 } },
    groupCast = { { spellID = 27681, reagent = 17029, points = 40 } },
})

-- A player keeps one blessing from each paladin, and the same blessing from two
-- paladins does not stack. A Greater Blessing reaches every group member of the
-- target's class.
---@type RankedBuff[]
local PALADIN_BLESSINGS = {
    Ranked({
        key = "might",
        ranks = {
            { 25291, 60, 133 },
            { 19838, 52, 112 },
            { 19837, 42, 83 },
            { 19836, 32, 61 },
            { 19835, 22, 40 },
            { 19834, 12, 25 },
            { 19740, 4, 14 },
        },
        groupCast = {
            { spellID = 25916, reagent = SYMBOL_OF_KINGS, points = 133 },
            { spellID = 25782, reagent = SYMBOL_OF_KINGS, points = 112 },
        },
    }),
    Ranked({
        key = "wisdom",
        ranks = {
            { 25290, 60, 40 },
            { 19854, 54, 36 },
            { 19853, 44, 30 },
            { 19852, 34, 24 },
            { 19850, 24, 18 },
            { 19742, 14, 12 },
        },
        groupCast = {
            { spellID = 25918, reagent = SYMBOL_OF_KINGS, points = 40 },
            { spellID = 25894, reagent = SYMBOL_OF_KINGS, points = 36 },
        },
    }),
    Ranked({
        key = "kings",
        ranks = { { 20217, 20, 10 } },
        groupCast = { { spellID = 25898, reagent = SYMBOL_OF_KINGS, points = 10 } },
    }),
}

---@class SpellRankData
---@field levelSpan number
---@field levels table<number, number> Single-target rank -> SpellLevel

-- Only code of this client reads this export, so retail has no mirror.
---@type SpellRankData
BR.SPELL_RANKS = { levelSpan = RANK_LEVEL_SPAN, levels = RANK_LEVELS }

---@type table<string, RankedBuff>
local BLESSING_BY_KEY = {}
for _, choice in ipairs(PALADIN_BLESSINGS) do
    BLESSING_BY_KEY[choice.key] = choice
end

BR.ForeverLib = {
    ARCANE_INTELLECT = ARCANE_INTELLECT,
    MARK_OF_THE_WILD = MARK_OF_THE_WILD,
    POWER_WORD_FORTITUDE = POWER_WORD_FORTITUDE,
    DIVINE_SPIRIT = DIVINE_SPIRIT,
    SHADOW_PROTECTION = SHADOW_PROTECTION,
    PALADIN_BLESSINGS = PALADIN_BLESSINGS,
    BLESSING_BY_KEY = BLESSING_BY_KEY,
    SINGLE_TARGET_RANKS = SINGLE_TARGET_RANKS,
    DEMONIC_SACRIFICE = DEMONIC_SACRIFICE,
    SOUL_LINK = SOUL_LINK,
    KnowsDemonicPact = KnowsDemonicPact,
    CastHighestKnownMacro = CastHighestKnownMacro,
    AddBlocker = AddBlocker,
    RanksAtLeast = RanksAtLeast,
}
