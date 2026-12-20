local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Elixir reminder: the stack slot of each elixir and of each other aura that blocks one, and the class buff ranks
-- that outrank a single-stat elixir.

local L = BR.L
local Lib = BR.ForeverLib
local ARCANE_INTELLECT = Lib.ARCANE_INTELLECT
local POWER_WORD_FORTITUDE = Lib.POWER_WORD_FORTITUDE
local DIVINE_SPIRIT = Lib.DIVINE_SPIRIT
local Define = BR.BuffCatalog.Define
---@type { auras: number[], stackSlots: table<number, ConsumableStackSlot[]>, outrankedBy: table<number, number[]> }
local ELIXIR = { auras = {}, stackSlots = {}, outrankedBy = {} }
-- A class buff and an elixir of the same stat both stay up, and only the higher value counts. The stat slot of each
-- class buff that a single-stat elixir shares.
---@type { [1]: RankedBuff, [2]: ConsumableStackSlot[] }[]
local CLASS_BUFF_SLOTS = {
    { ARCANE_INTELLECT, { "intellect" } },
    { POWER_WORD_FORTITUDE, { "stamina" } },
    { DIVINE_SPIRIT, { "spirit" } },
}

do
    -- Aura spell ID, the stack slots that the elixir takes, and the base points of the stat effect of a single-stat
    -- elixir that shares its stat with a class buff.
    ---@type { [1]: number, [2]: ConsumableStackSlot[], [3]?: number }[]
    local ELIXIRS = {
        { 24361, { "healthRegen" } }, -- Major Troll's Blood Elixir
        { 17539, { "spellDamage" } }, -- Greater Arcane Elixir
        { 17538, { "agility", "crit" } }, -- Elixir of the Mongoose
        { 17537, { "strength", "stamina" } }, -- Elixir of Brute Force
        { 1250918, { "agility", "intellect" } }, -- Elixir of Cunning
        { 1250920, { "maxHealth", "armor" } }, -- Elixir of the Phalanx
        { 1250926, { "healing" } }, -- Greater Cleric's Elixir
        { 1250931, { "maxHealth" } }, -- Elixir of Greater Fortitude
        { 1250932, { "healthRegen", "manaRegen" } }, -- Elixir of Wicked Regeneration
        { 1250940, { "intellect", "crit" } }, -- Elixir of the Owl
        { 1250941, { "spirit", "crit" } }, -- Elixir of Sages
        { 1250948, { "manaRegen" } }, -- Greater Mageblood Elixir
        { 1250972, { "natureDamage" } }, -- Elixir of Nature Power
        { 1250979, { "spirit" }, 18 }, -- Elixir of Greater Spirit
        { 1250981, { "spirit", "crit" } }, -- Elixir of the Whale
        { 1250985, { "strength", "agility" } }, -- Elixir of Ferocity
        { 1250986, { "strength", "crit" } }, -- Elixir of the Grizzly
        { 11348, { "armor" } }, -- Elixir of Greater Defense
        { 11474, { "shadowDamage" } }, -- Elixir of Shadow Power
        { 24363, { "manaRegen" } }, -- Mageblood Elixir
        { 1310077, { "holyDamage" } }, -- Elixir of Holy Power
        { 11334, { "agility" } }, -- Elixir of Greater Agility
        { 11405, { "strength", "jujuPower" } }, -- Elixir of Greater Strength
        { 11390, { "spellDamage" } }, -- Arcane Elixir
        { 11396, { "intellect" }, 25 }, -- Elixir of Greater Intellect
        { 1250925, { "healing" } }, -- Cleric's Elixir
        { 1250928, { "maxHealth" } }, -- Elixir of Fortitude
        { 1250978, { "spirit" }, 10 }, -- Elixir of Spirit
        { 1250984, { "strength" } }, -- Elixir of Strength
        { 1250989, { "intellect" }, 10 }, -- Elixir of Intellect
        { 17535, { "intellect", "spirit" } }, -- Elixir of the Sages
        { 11349, { "armor" } }, -- Elixir of Defense
        { 21920, { "frostDamage" } }, -- Elixir of Frost Power
        { 439959, { "spellDamage" } }, -- Lesser Arcane Elixir
        { 11328, { "agility" } }, -- Elixir of Agility
        { 3223, { "healthRegen" } }, -- Troll's Blood Elixir
        { 3593, { "maxHealth" } }, -- Elixir of Lesser Fortitude
        { 3164, { "strength" } }, -- Elixir of Ogre Strength
        { 3160, { "agility" } }, -- Elixir of Lesser Agility
        { 7844, { "fireDamage" } }, -- Elixir of Fire Power
        { 3220, { "armor" } }, -- Elixir of Lesser Defense
        { 3222, { "healthRegen" } }, -- Lesser Troll's Blood Elixir
        { 1250924, { "healing" } }, -- Lesser Cleric's Elixir
        { 1250944, { "manaRegen" } }, -- Lesser Mageblood Elixir
        { 1250971, { "spellDamage" } }, -- Lesser Arcane Elixir
        { 1250976, { "spirit" }, 6 }, -- Elixir of Lesser Spirit
        { 1250988, { "intellect" }, 6 }, -- Elixir of Lesser Intellect
        { 3166, { "intellect" }, 3 }, -- Elixir of Wisdom
        { 2374, { "agility" } }, -- Elixir of Minor Agility
        { 2378, { "maxHealth" } }, -- Elixir of Minor Fortitude
        { 3219, { "healthRegen" } }, -- Minor Troll's Blood Elixir
        { 2367, { "strength" } }, -- Elixir of Minor Strength
        { 673, { "armor" } }, -- Elixir of Minor Defense
        { 1245244, { "spellDamage" } }, -- Minor Arcane Elixir
        { 1245249, { "physicalDamage" } }, -- Elixir of Minor Force
        { 1250922, { "healing" } }, -- Minor Cleric's Elixir
        { 1250942, { "manaRegen" } }, -- Minor Mageblood Elixir
        { 1250974, { "spirit" }, 3 }, -- Elixir of Minor Spirit
        { 27653, { "dodge" } }, -- Bloodkelp Elixir of Dodging
        { 27652, { "resistance" } }, -- Bloodkelp Elixir of Resistance
    }
    ---@type table<ConsumableStackSlot, RankedBuff>
    local CLASS_BUFF_OF_SLOT = {}
    for _, entry in ipairs(CLASS_BUFF_SLOTS) do
        for _, slot in ipairs(entry[2]) do
            CLASS_BUFF_OF_SLOT[slot] = entry[1]
        end
    end
    for _, elixir in ipairs(ELIXIRS) do
        ELIXIR.auras[#ELIXIR.auras + 1] = elixir[1]
        ELIXIR.stackSlots[elixir[1]] = elixir[2]
        if elixir[3] then
            local classBuff = CLASS_BUFF_OF_SLOT[elixir[2][1]]
            Lib.AddBlocker(classBuff, elixir[1], elixir[3])
            ELIXIR.outrankedBy[elixir[1]] = Lib.RanksAtLeast(classBuff, elixir[3])
        end
    end
end

-- A scroll or a camp aura takes the slot of its stat, so it blocks an elixir of that stat. An elixir among the
-- blockers keeps its own slots.
-- A feature that adds to the blockers at load must load before this file.
for _, entry in ipairs(CLASS_BUFF_SLOTS) do
    for _, blocker in ipairs(entry[1].blockers) do
        ELIXIR.stackSlots[blocker[1]] = ELIXIR.stackSlots[blocker[1]] or entry[2]
    end
end
ELIXIR.stackSlots[16323] = { "jujuPower" } -- Juju Power

---@type ConsumableBuff
local ELIXIR_BUFF = {
    spellID = ELIXIR.auras,
    icons = { spells = { 17539, 17538 } }, -- Greater Arcane Elixir, Elixir of the Mongoose
    key = "elixir",
    name = L["Buff.Elixir"],
    overlayText = L["Overlay.NoElixir"],
    consumableCategory = "elixir",
    stackSlots = ELIXIR.stackSlots,
    outrankedBy = ELIXIR.outrankedBy,
    disabledInCompetitivePvP = true,
}
Define(ELIXIR_BUFF)
