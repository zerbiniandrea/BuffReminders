local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

---@type ExternalEntry[]
BR.EXTERNALS = {
    { key = "blessingOfProtection", section = "personal", spellIDs = { 1022 } }, -- Paladin
    { key = "blessingOfSacrifice", section = "personal", spellIDs = { 6940 } }, -- Paladin
    { key = "blessingOfSpellwarding", section = "personal", spellIDs = { 204018 } }, -- Paladin
    { key = "guardianSpirit", section = "personal", spellIDs = { 47788 } }, -- Priest
    { key = "intervene", section = "personal", spellIDs = { 147833 } }, -- Warrior
    { key = "ironbark", section = "personal", spellIDs = { 102342 } }, -- Druid
    { key = "lifeCocoon", section = "personal", spellIDs = { 116849 } }, -- Monk
    { key = "painSuppression", section = "personal", spellIDs = { 33206 } }, -- Priest
    { key = "timeDilation", section = "personal", spellIDs = { 357170 } }, -- Evoker

    -- A zone aura re-lands each time the player re-enters the zone, hence the throttle.
    { key = "antiMagicZone", section = "groupDefensives", spellIDs = { 145629 }, soundThrottle = 5 }, -- Death Knight
    { key = "darkness", section = "groupDefensives", spellIDs = { 209426 }, soundThrottle = 5 }, -- Demon Hunter
    { key = "powerWordBarrier", section = "groupDefensives", spellIDs = { 81782 }, soundThrottle = 5 }, -- Priest
    { key = "rallyingCry", section = "groupDefensives", spellIDs = { 97463 } }, -- Warrior
    { key = "spiritLinkTotem", section = "groupDefensives", spellIDs = { 325174 }, soundThrottle = 5 }, -- Shaman

    {
        key = "massBarrier", -- Mage
        section = "minorGroupDefensives",
        labelSpellID = 414660,
        spellIDs = {
            414661, -- Ice Barrier
            414662, -- Blazing Barrier
            414663, -- Prismatic Barrier
        },
    },
    { key = "zephyr", section = "minorGroupDefensives", spellIDs = { 374227 } }, -- Evoker

    {
        key = "blessingOfSeasons", -- Paladin
        defaultSound = false,
        section = "boosts",
        labelSpellID = 395355,
        spellIDs = {
            388007, -- Blessing of Summer
            388010, -- Blessing of Autumn
            388011, -- Blessing of Winter
            388013, -- Blessing of Spring
        },
    },
    {
        key = "bloodlust", -- Shaman + the cross-class variants
        section = "boosts",
        soundThrottle = 5,
        labelSpellIDs = { 2825, 32182 },
        spellIDs = {
            2825, -- Bloodlust
            32182, -- Heroism
            80353, -- Time Warp
            90355, -- Ancient Hysteria
            264667, -- Primal Rage
            390386, -- Fury of the Aspects
            466904, -- Harrier's Cry
        },
    },
    { key = "innervate", section = "boosts", spellIDs = { 29166 } }, -- Druid
    { key = "powerInfusion", section = "boosts", spellIDs = { 10060 } }, -- Priest

    { key = "blessingOfFreedom", section = "movement", spellIDs = { 1044 } }, -- Paladin
    { key = "piercingHowl", section = "movement", spellIDs = { 1244157 } }, -- Warrior
    { key = "spatialParadox", section = "movement", spellIDs = { 406789 } }, -- Evoker
    { key = "stampedingRoar", section = "movement", spellIDs = { 106898, 77761, 77764 } }, -- Druid
    { key = "tigersLust", section = "movement", spellIDs = { 116841 } }, -- Monk
    {
        key = "timeSpiral", -- Evoker
        section = "movement",
        spellIDs = {
            375234, -- Time Spiral itself. The rest are its movement buffs for each class.
            375226,
            375229,
            375230,
            375238,
            375240,
            375252,
            375253,
            375254,
            375255,
            375256,
            375257,
            375258,
        },
    },
    { key = "windRushTotem", section = "movement", spellIDs = { 192082 }, defaultSound = false }, -- Shaman

    { key = "misdirection", section = "aggro", spellIDs = { 34477 }, defaultSound = false }, -- Hunter
    { key = "tricksOfTheTrade", section = "aggro", spellIDs = { 57934 }, defaultSound = false }, -- Rogue

    { key = "blisteringScales", section = "augmentation", spellIDs = { 360827 }, defaultSound = false }, -- Evoker
    { key = "ebonMight", section = "augmentation", spellIDs = { 395152, 395296 }, defaultSound = false }, -- Evoker
    { key = "prescience", section = "augmentation", spellIDs = { 410089 }, defaultSound = false }, -- Evoker
}
