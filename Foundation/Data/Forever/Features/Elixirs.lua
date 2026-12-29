local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Elixir reminder: the stack slot of each elixir and of each other aura that blocks one, and the class buff ranks
-- and scrolls that outrank an elixir.

local AuraPoints = BR.AuraPoints
local SCROLL_OF_STAT = BR.BuffLogic.Scrolls.BY_STAT

---@class ElixirsLogic
---@field auras number[]
---@field stackSlots table<number, ConsumableStackSlot[]>
---@field outrankedBy table<number, number[]>
local ELIXIR = { auras = {}, stackSlots = {}, outrankedBy = {} }

for auraID, slots in pairs(BR.BuffLogic.Camp.stackSlots) do
    ELIXIR.stackSlots[auraID] = slots
end

do
    -- Aura spell ID, the stack slots that the elixir takes, and the base points of each effect on a stat that a
    -- scroll also gives.
    ---@type { [1]: number, [2]: ConsumableStackSlot[], [3]?: number }[]
    local ELIXIRS = {
        { 24361, { "healthRegen" } }, -- Major Troll's Blood Elixir
        { 17539, { "spellDamage" } }, -- Greater Arcane Elixir
        { 17538, { "agility", "crit" }, 25 }, -- Elixir of the Mongoose
        { 17537, { "strength", "stamina" }, 18 }, -- Elixir of Brute Force
        { 1250918, { "agility", "intellect" }, 25 }, -- Elixir of Cunning
        { 1250920, { "maxHealth", "armor" }, 500 }, -- Elixir of the Phalanx
        { 1250926, { "healing" } }, -- Greater Cleric's Elixir
        { 1250931, { "maxHealth" } }, -- Elixir of Greater Fortitude
        { 1250932, { "healthRegen", "manaRegen" } }, -- Elixir of Wicked Regeneration
        { 1250940, { "intellect", "crit" }, 25 }, -- Elixir of the Owl
        { 1250941, { "spirit", "crit" }, 25 }, -- Elixir of Sages
        { 1250948, { "manaRegen" } }, -- Greater Mageblood Elixir
        { 1250972, { "natureDamage" } }, -- Elixir of Nature Power
        { 1250979, { "spirit" }, 18 }, -- Elixir of Greater Spirit
        { 1250981, { "spirit", "crit" }, 25 }, -- Elixir of the Whale
        { 1250985, { "strength", "agility" }, 18 }, -- Elixir of Ferocity
        { 1250986, { "strength", "crit" }, 25 }, -- Elixir of the Grizzly
        { 11348, { "armor" }, 450 }, -- Elixir of Greater Defense
        { 11474, { "shadowDamage" } }, -- Elixir of Shadow Power
        { 24363, { "manaRegen" } }, -- Mageblood Elixir
        { 1310077, { "holyDamage" } }, -- Elixir of Holy Power
        { 11334, { "agility" }, 25 }, -- Elixir of Greater Agility
        { 11405, { "strength", "jujuPower" }, 25 }, -- Elixir of Greater Strength
        { 11390, { "spellDamage" } }, -- Arcane Elixir
        { 11396, { "intellect" }, 25 }, -- Elixir of Greater Intellect
        { 1250925, { "healing" } }, -- Cleric's Elixir
        { 1250928, { "maxHealth" } }, -- Elixir of Fortitude
        { 1250978, { "spirit" }, 10 }, -- Elixir of Spirit
        { 1250984, { "strength" }, 10 }, -- Elixir of Strength
        { 1250989, { "intellect" }, 10 }, -- Elixir of Intellect
        { 17535, { "intellect", "spirit" }, 18 }, -- Elixir of the Sages
        { 11349, { "armor" }, 250 }, -- Elixir of Defense
        { 21920, { "frostDamage" } }, -- Elixir of Frost Power
        { 439959, { "spellDamage" } }, -- Lesser Arcane Elixir
        { 11328, { "agility" }, 15 }, -- Elixir of Agility
        { 3223, { "healthRegen" } }, -- Troll's Blood Elixir
        { 3593, { "maxHealth" } }, -- Elixir of Lesser Fortitude
        { 3164, { "strength" }, 8 }, -- Elixir of Ogre Strength
        { 3160, { "agility" }, 8 }, -- Elixir of Lesser Agility
        { 7844, { "fireDamage" } }, -- Elixir of Fire Power
        { 3220, { "armor" }, 150 }, -- Elixir of Lesser Defense
        { 3222, { "healthRegen" } }, -- Lesser Troll's Blood Elixir
        { 1250924, { "healing" } }, -- Lesser Cleric's Elixir
        { 1250944, { "manaRegen" } }, -- Lesser Mageblood Elixir
        { 1250971, { "spellDamage" } }, -- Lesser Arcane Elixir
        { 1250976, { "spirit" }, 6 }, -- Elixir of Lesser Spirit
        { 1250988, { "intellect" }, 6 }, -- Elixir of Lesser Intellect
        { 3166, { "intellect" }, 3 }, -- Elixir of Wisdom
        { 2374, { "agility" }, 4 }, -- Elixir of Minor Agility
        { 2378, { "maxHealth" } }, -- Elixir of Minor Fortitude
        { 3219, { "healthRegen" } }, -- Minor Troll's Blood Elixir
        { 2367, { "strength" }, 4 }, -- Elixir of Minor Strength
        { 673, { "armor" }, 50 }, -- Elixir of Minor Defense
        { 1245244, { "spellDamage" } }, -- Minor Arcane Elixir
        { 1245249, { "physicalDamage" } }, -- Elixir of Minor Force
        { 1250922, { "healing" } }, -- Minor Cleric's Elixir
        { 1250942, { "manaRegen" } }, -- Minor Mageblood Elixir
        { 1250974, { "spirit" }, 3 }, -- Elixir of Minor Spirit
        { 27653, { "dodge" } }, -- Bloodkelp Elixir of Dodging
        { 27652, { "resistance" } }, -- Bloodkelp Elixir of Resistance
    }
    for _, elixir in ipairs(ELIXIRS) do
        local auraID, slots, points = elixir[1], elixir[2], elixir[3]
        ELIXIR.auras[#ELIXIR.auras + 1] = auraID
        ELIXIR.stackSlots[auraID] = slots
        if points then
            AuraPoints.POINTS[auraID] = points
            for _, slot in ipairs(slots) do
                local scroll = SCROLL_OF_STAT[slot]
                if scroll then
                    AuraPoints.AddBlocker(scroll, auraID)
                end
            end
            -- An elixir with a second effect still helps beside a class buff or a scroll.
            if #slots == 1 then
                local scroll = SCROLL_OF_STAT[slots[1]]
                local outrankedBy = AuraPoints.AtLeast(scroll.auras, points)
                local classBuff = scroll.classBuff
                if classBuff then
                    AuraPoints.AddBlocker(classBuff, auraID)
                    tAppendAll(outrankedBy, AuraPoints.AtLeast(classBuff.auraIDs, points))
                end
                ELIXIR.outrankedBy[auraID] = outrankedBy
            end
        end
    end
end
ELIXIR.stackSlots[16323] = { "jujuPower" } -- Juju Power

BR.BuffLogic.Elixirs = ELIXIR
