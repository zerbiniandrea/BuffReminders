local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- The reagents that the low reagent reminder counts.

---@class ForeverReagentRank
---@field item number
---@field icon number
---@field spells number[] Spells that use the item

---@class ForeverReagent
---@field key string Key in defaults.reagentThresholds
---@field classes ClassName[]
---@field warnBelow number Default threshold. 0 turns the warning off
---@field ranks ForeverReagentRank[] Highest first

-- Vendor reagents only. A spell rank can need its own item, and a player keeps the
-- lower ranks, so only the item of the highest known rank counts.
---@type ForeverReagent[]
local REAGENTS = {
    {
        key = "arcanePowder",
        classes = { "MAGE" },
        warnBelow = 20,
        ranks = { { item = 17020, icon = 133848, spells = { 23028 } } },
    },
    {
        key = "teleportRune",
        classes = { "MAGE" },
        warnBelow = 3,
        ranks = {
            { item = 17031, icon = 134419, spells = { 3561, 3562, 3563, 3565, 3566, 3567, 1297659 } },
        },
    },
    {
        key = "portalRune",
        classes = { "MAGE" },
        warnBelow = 3,
        ranks = { { item = 17032, icon = 134421, spells = { 10059, 11416, 11417, 11418, 11419, 11420 } } },
    },
    {
        key = "lightFeather",
        classes = { "MAGE", "PRIEST" },
        warnBelow = 3,
        ranks = { { item = 17056, icon = 132917, spells = { 130, 1706 } } }, -- Slow Fall, Levitate
    },
    {
        key = "prayerCandle",
        classes = { "PRIEST" },
        warnBelow = 20,
        ranks = {
            { item = 17029, icon = 133751, spells = { 21564, 27681, 27683 } }, -- Sacred Candle
            { item = 17028, icon = 133752, spells = { 21562 } }, -- Holy Candle
        },
    },
    {
        key = "wildReagent",
        classes = { "DRUID" },
        warnBelow = 20,
        ranks = {
            { item = 17026, icon = 134412, spells = { 21850 } }, -- Wild Thornroot
            { item = 17021, icon = 133749, spells = { 21849 } }, -- Wild Berries
        },
    },
    {
        key = "rebirthSeed",
        classes = { "DRUID" },
        warnBelow = 3,
        ranks = {
            { item = 17038, icon = 133944, spells = { 20748 } }, -- Ironwood Seed
            { item = 17037, icon = 133944, spells = { 20747 } }, -- Hornbeam Seed
            { item = 17036, icon = 133944, spells = { 20742 } }, -- Ashwood Seed
            { item = 17035, icon = 133944, spells = { 20739 } }, -- Stranglethorn Seed
            { item = 17034, icon = 133944, spells = { 20484 } }, -- Maple Seed
        },
    },
    {
        key = "symbolOfKings",
        classes = { "PALADIN" },
        warnBelow = 20,
        ranks = { { item = 21177, icon = 134471, spells = { 25782, 25916, 25894, 25918, 25898 } } },
    },
    {
        key = "symbolOfDivinity",
        classes = { "PALADIN" },
        warnBelow = 0,
        ranks = { { item = 17033, icon = 135259, spells = { 19752 } } }, -- Divine Intervention
    },
    {
        key = "ankh",
        classes = { "SHAMAN" },
        warnBelow = 3,
        ranks = { { item = 17030, icon = 133439, spells = { 20608 } } },
    },
    {
        key = "fishScales",
        classes = { "SHAMAN" },
        warnBelow = 0,
        ranks = { { item = 17057, icon = 134310, spells = { 131 } } }, -- Water Breathing
    },
    {
        key = "fishOil",
        classes = { "SHAMAN" },
        warnBelow = 0,
        ranks = { { item = 17058, icon = 134844, spells = { 546 } } }, -- Water Walking
    },
    {
        key = "flashPowder",
        classes = { "ROGUE" },
        warnBelow = 10,
        ranks = { { item = 5140, icon = 134387, spells = { 1856, 1857, 27617, 457437, 1285372 } } },
    },
    {
        key = "infernalStone",
        classes = { "WARLOCK" },
        warnBelow = 3,
        ranks = { { item = 5565, icon = 135231, spells = { 1122 } } }, -- Inferno
    },
    {
        key = "demonicFigurine",
        classes = { "WARLOCK" },
        warnBelow = 0,
        ranks = { { item = 16583, icon = 134337, spells = { 18540 } } }, -- Ritual of Doom
    },
}

BR.REAGENTS = REAGENTS
BR.REAGENT_DROP_SECONDS = 15
