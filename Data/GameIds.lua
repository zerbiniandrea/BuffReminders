local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- GAME IDS
-- ============================================================================
-- Names for the game IDs that the code compares. A saved table keyed by one of them
-- stays valid, because the game never changes the value.

---@enum SpecId
BR.Spec = {
    DeathKnightBlood = 250,
    DeathKnightFrost = 251,
    DeathKnightUnholy = 252,
    DemonHunterHavoc = 577,
    DemonHunterVengeance = 581,
    DemonHunterDevourer = 1480,
    DruidBalance = 102,
    DruidFeral = 103,
    DruidGuardian = 104,
    DruidRestoration = 105,
    EvokerDevastation = 1467,
    EvokerPreservation = 1468,
    EvokerAugmentation = 1473,
    HunterBeastMastery = 253,
    HunterMarksmanship = 254,
    HunterSurvival = 255,
    MageArcane = 62,
    MageFire = 63,
    MageFrost = 64,
    MonkBrewmaster = 268,
    MonkWindwalker = 269,
    MonkMistweaver = 270,
    PaladinHoly = 65,
    PaladinProtection = 66,
    PaladinRetribution = 70,
    PriestDiscipline = 256,
    PriestHoly = 257,
    PriestShadow = 258,
    RogueAssassination = 259,
    RogueOutlaw = 260,
    RogueSubtlety = 261,
    ShamanElemental = 262,
    ShamanEnhancement = 263,
    ShamanRestoration = 264,
    WarlockAffliction = 265,
    WarlockDemonology = 266,
    WarlockDestruction = 267,
    WarriorArms = 71,
    WarriorFury = 72,
    WarriorProtection = 73,
}

---@enum DifficultyId
BR.Difficulty = {
    FollowerDungeon = 205,
    Delve = 208,
    -- The "Decor Duel" brawl, a hide-and-seek as furniture. Only its difficulty ID identifies it.
    DecorDuel = 253,
}

---@enum HandSlot
BR.HandSlot = {
    MainHand = 16,
    OffHand = 17,
}

BR.RANGED_SLOT = 18
