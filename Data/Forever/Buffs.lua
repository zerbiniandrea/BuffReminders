local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

local L = BR.L

local floor = math.floor
local max = math.max
local AuraField = BR.Secret.AuraField
local Plain = BR.Secret.Plain
local CooldownsRestricted = BR.Restrictions.CooldownsRestricted
local UnitIsUnit = UnitIsUnit
local GetTime = GetTime
local GetSpellCooldown = C_Spell.GetSpellCooldown
-- The global cooldown reads as a cooldown of up to 1.5 s.
local GLOBAL_COOLDOWN = 1.5

local REPAIR_LABEL = L["Overlay.RepairLabel"]
local REAGENT_LABEL = L["Overlay.ReagentLabel"]
local AMMO_LABEL = L["Overlay.AmmoLabel"]
local REAGENTS_TEXT = L["Overlay.Reagents"]
local AMMO_TEXT = L["Overlay.Ammo"]
local AMMO_EQUIP_TEXT = L["Overlay.EquipAmmo"]

-- Forever has no housing, scenarios or arenas, and all its dungeons have one difficulty.
-- The raid map holds the raid difficultyIDs that Forever raids use.
---@type InstanceContent
local INSTANCE_CONTENT = {
    contentTypes = { "openWorld", "dungeon", "raid", "pvp" },
    difficulties = {
        raid = { "raid40", "raid20" },
    },
    difficultyIDs = {
        raid = {
            [9] = "raid40",
            [186] = "raid40",
            [148] = "raid20",
            [185] = "raid20",
            [226] = "raid20",
        },
    },
    titles = {
        dungeon = L["Content.AnyDungeon"],
        pvp = L["Content.Battlegrounds"],
    },
    legacyLoot = false,
    keystones = false,
}

-- One poison column per hand. Each entry is the rank 1 spell of a poison type.
local DEFAULT_POISON_PREFERENCES = {
    mainHand = {
        { spellID = 8679, enabled = true }, -- Instant
        { spellID = 2823, enabled = true }, -- Deadly
        { spellID = 13219, enabled = true }, -- Wound
        { spellID = 3408, enabled = true }, -- Crippling
        { spellID = 5761, enabled = true }, -- Mind-numbing
    },
    offHand = {
        { spellID = 2823, enabled = true }, -- Deadly
        { spellID = 8679, enabled = true }, -- Instant
        { spellID = 13219, enabled = true }, -- Wound
        { spellID = 3408, enabled = true }, -- Crippling
        { spellID = 5761, enabled = true }, -- Mind-numbing
    },
}

---@type PoisonColumn[]
local POISON_COLUMNS = {
    { key = "mainHand", label = L["Options.PoisonMainHand"] },
    { key = "offHand", label = L["Options.PoisonOffHand"] },
}

---@type PetSpells
local PET_SPELLS = {
    callPet = { 883 },
    demonSummons = { 688, 697, 712, 691 }, -- Imp, Voidwalker, Succubus, Felhunter
    demonChoices = { "imp", "voidwalker", "succubus", "felhunter" },
    -- Voidwalker first for solo play. Felhunter is learned at level 30, Imp at level 1.
    demonPreference = { "voidwalker", "felhunter", "imp", "succubus" },
    felDomination = 18708,
}

-- Pet food type (ItemPetFood ID) -> the items of that type. Buff food is in the list, and
-- the feed click skips it. Quest items are absent.
-- stylua: ignore
local PET_FOOD_ITEMS = {
    [1] = {
        117, 723, 724, 729, 733, 769, 1015, 1017, 1080, 1081, 1082, 2287,
        2672, 2673, 2677, 2679, 2680, 2681, 2684, 2685, 2687, 2886, 2888, 2924,
        3173, 3220, 3404, 3662, 3664, 3665, 3666, 3667, 3712, 3726, 3727, 3728,
        3729, 3730, 3731, 3770, 3771, 4457, 4599, 5465, 5467, 5469, 5470, 5471,
        5472, 5473, 5474, 5477, 5478, 5479, 5480, 6888, 6890, 7097, 8952, 11444,
        12037, 12184, 12202, 12203, 12204, 12205, 12206, 12208, 12209, 12210, 12212, 12213,
        12214, 12215, 12216, 12217, 12218, 12224, 13851, 16971, 17119, 17222, 17407, 17408,
        18045, 18633, 18635, 19223, 19224, 19304, 19305, 19306, 19995, 20074, 20424, 20452,
        21023, 21235, 238637, 238638, 238639, 238641, 238642, 250065, 250066, 250067, 250068, 250069,
        250070, 250071, 250072, 250073, 250074, 250075, 250076, 250077, 250078, 250079, 250080, 252022,
        252029, 262433, 263509, 263512, 268913, 274976, 278117, 278118, 278121, 287963, 287973,
    },
    [2] = {
        787, 1326, 2608, 2674, 2675, 2682, 2683, 3663, 4592, 4593, 4594, 4603,
        4655, 5095, 5468, 5476, 5503, 5504, 5525, 5526, 5527, 6038, 6289, 6290,
        6291, 6292, 6294, 6295, 6299, 6303, 6308, 6309, 6310, 6311, 6316, 6317,
        6358, 6359, 6361, 6362, 6363, 6364, 6458, 6522, 6657, 6887, 7974, 8364,
        8365, 8957, 8959, 9681, 12238, 13422, 13546, 13754, 13755, 13756, 13757, 13758,
        13759, 13760, 13842, 13843, 13844, 13845, 13846, 13847, 13848, 13849, 13876, 13877,
        13878, 13879, 13880, 13882, 13883, 13884, 13885, 13886, 13887, 13888, 13889, 13893,
        13901, 13902, 13903, 13904, 13905, 13906, 13907, 13908, 13909, 13910, 13911, 13912,
        13913, 13914, 13915, 13916, 13917, 13927, 13928, 13929, 13930, 13931, 13932, 13933,
        13934, 13935, 16766, 18254, 18255, 19803, 19804, 19805, 19806, 19807, 19996, 21071,
        21072, 21153, 21217, 21238, 21552, 232436, 232438, 250081, 251524, 251525, 268912, 274971,
        286152, 287974,
    },
    [3] = {
        414, 422, 1707, 2070, 3927, 8932, 16167, 17406, 252023, 252030, 278569,
    },
    [4] = {
        1113, 1114, 1487, 4540, 4541, 4542, 4544, 4601, 5349, 8075, 8076, 8950,
        11109, 13724, 16166, 16169, 17344, 18632, 19060, 19061, 19062, 19301, 19696, 20031,
        20062, 20063, 20064, 20222, 20223, 20224, 20225, 20226, 20227, 20388, 20389, 20390,
        21215, 21236, 21254, 21537, 22895, 23160, 23175, 252026, 252028, 260623, 272053, 272054,
        272055, 278119, 287416,
    },
    [5] = {
        4604, 4605, 4606, 4607, 4608, 5569, 8948, 17747, 267474,
    },
    [6] = {
        4536, 4537, 4538, 4539, 4602, 4656, 5057, 8953, 11415, 11584, 11950, 11951,
        11952, 12763, 16168, 16170, 16171, 19994, 20516, 21030, 21031, 21033, 21240, 22324,
        23172, 249796, 251917, 252032, 260624, 260625, 260627, 260628, 278120, 278122,
    },
    [7] = {
        887, 2085, 3181, 3300, 4879, 8427, 252671,
    },
}

---@type table<number, number>
local PET_FOOD_TYPE = {}
for foodType, items in pairs(PET_FOOD_ITEMS) do
    for _, itemID in ipairs(items) do
        PET_FOOD_TYPE[itemID] = foodType
    end
end

-- Creature family -> pet food mask. Bit n - 1 is set if the family eats food type n.
local PET_DIETS = {
    [1] = 1, -- Wolf
    [2] = 3, -- Cat
    [3] = 1, -- Spider
    [4] = 63, -- Bear
    [5] = 63, -- Boar
    [6] = 3, -- Crocolisk
    [7] = 3, -- Carrion Bird
    [8] = 58, -- Crab
    [9] = 48, -- Gorilla
    [11] = 1, -- Raptor
    [12] = 52, -- Tallstrider
    [20] = 1, -- Scorpid
    [21] = 178, -- Turtle
    [24] = 48, -- Bat
    [25] = 33, -- Hyena
    [26] = 1, -- Bird of Prey
    [27] = 14, -- Wind Serpent
    [312] = 1, -- Core Hound
    [319] = 1, -- Fox
}

local FEED_PET = 6991

---@param diet number? Pet food mask, nil when the family is unknown
---@param foodType number
---@return boolean
local function PetEats(diet, foodType)
    return diet == nil or floor(diet / 2 ^ (foodType - 1)) % 2 == 1
end

---Bag food that the pet eats, highest item level first. Food closer to the pet level
---gives more happiness.
---@return number? itemID
local function FindPetFood()
    local _, familyID = UnitCreatureFamily("pet")
    familyID = Plain(familyID)
    local diet = type(familyID) == "number" and PET_DIETS[familyID] or nil
    local buffFood = BR.ConsumableData.items.food
    local bestID, bestLevel = nil, -1
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            local foodType = itemID and PET_FOOD_TYPE[itemID]
            if foodType and not buffFood[itemID] and PetEats(diet, foodType) then
                local level = select(4, C_Item.GetItemInfo(itemID)) or 0
                if level > bestLevel then
                    bestID, bestLevel = itemID, level
                end
            end
        end
    end
    return bestID
end

---If the Feed Pet cast fails, a /use line makes the hunter eat the food. So the macro
---names food only when Feed Pet and the global cooldown are ready.
---@return string
local function FeedPetMacro()
    local name = BR.GetSpellName(FEED_PET)
    if not name then
        return ""
    end
    local macro = "/cast " .. name
    -- C_Spell.GetSpellCooldown returns secret values when cooldowns are restricted.
    if BR.Restrictions.CooldownsRestricted() then
        return macro
    end
    local info = C_Spell.GetSpellCooldown(FEED_PET)
    local startTime = info and Plain(info.startTime)
    if startTime ~= 0 then
        return macro
    end
    local food = FindPetFood()
    return food and (macro .. "\n/use item:" .. food) or macro
end

---@type SelfBuff
local PET_HAPPINESS = {
    key = "petHappiness",
    name = L["Buff.PetHappiness"],
    class = "HUNTER",
    overlayText = L["Overlay.FeedPet"],
    icons = { textures = { 132165 } }, -- Feed Pet
    defaultEnabled = false, -- A content pet still fights at full damage.
    requiresSpellID = FEED_PET,
    castSpellID = FEED_PET,
    customCheck = function()
        local happiness = BR.GameContext.Pets.GetPetHappiness()
        return happiness ~= nil and happiness < 3 and not UnitIsDead("pet") or nil
    end,
    clickMacro = FeedPetMacro,
}

-- Demonic Sacrifice and its buffs: Burning Shadow, Fel Stamina, Touch of Fire, Fel Energy.
---@type PetSacrifice
local DEMONIC_SACRIFICE = { spellID = 18788, auraIDs = { 18789, 18790, 18791, 18792 } }
-- Sacrifice buff -> summon spell of the sacrificed demon.
local SACRIFICED_DEMON = { [18789] = 688, [18790] = 691, [18791] = 712, [18792] = 697 }
-- Soul Link needs a live demon, so without Demonic Pact it excludes the sacrifice.
-- Demonic Pact keeps the sacrifice buff through the summon of a different demon.
local SOUL_LINK = 19028
local SOUL_LINK_AURA = 25228
local DEMONIC_PACT = 425464
-- Summon spells of the demons that Soul Link accepts: Imp, Voidwalker, Felhunter, Succubus.
local SOUL_LINK_DEMONS = { 688, 697, 691, 712 }

---@param familyID number
---@return boolean
local function IsSoulLinkFamily(familyID)
    local families = BR.PetHelpers.WARLOCK_DEMON_FAMILIES
    for _, summonID in ipairs(SOUL_LINK_DEMONS) do
        if families[summonID][familyID] then
            return true
        end
    end
    return false
end

---Summon spell of the sacrificed demon, nil without a sacrifice buff.
---@return number?
local function SacrificedDemon()
    for auraID, summonID in pairs(SACRIFICED_DEMON) do
        if BR.Auras.FindPlayer(auraID) then
            return summonID
        end
    end
    return nil
end

---@return boolean
local function KnowsDemonicPact()
    local IsKnown = BR.GameContext.Spells.IsKnown
    return IsKnown(SOUL_LINK) and IsKnown(DEMONIC_PACT)
end

---@alias DemonSetupStep "sacrifice"|"summon"|"link"

---Next step of the sacrifice and Soul Link setup, nil when the setup is complete or does not apply.
---@return DemonSetupStep?
local function DemonSetupStep()
    local link = BR.GameContext.Spells.IsKnown(SOUL_LINK)
    local pact = link and KnowsDemonicPact()
    local sacrificed = SacrificedDemon()
    if not sacrificed and (pact or not link) then
        return "sacrifice"
    end
    if not link then
        return nil
    end
    local familyID = BR.GameContext.Pets.GetPetFamily()
    if familyID == nil then
        return nil
    end
    if familyID == false or UnitIsDead("pet") then
        -- Without Demonic Pact, the missing-demon reminder covers this state.
        return pact and "summon" or nil
    end
    if IsSoulLinkFamily(familyID) and not BR.Auras.FindPlayer(SOUL_LINK_AURA) then
        return "link"
    end
    return nil
end

---Row of a talent group grid for the active talent group.
---@return string
local function TalentGroupRow()
    return "spec" .. BR.GameContext.GetPlayerSpecGroup()
end

---Known demon of the first choice that a grid allows in a row.
---@param setting string Key of the grid in profile.defaults
---@param row string
---@param skipSpellID number?
---@return PetAction?
local function GridDemonAction(setting, row, skipSpellID)
    local actions = BR.PetHelpers.GetPetActions("WARLOCK")
    if not actions then
        return nil
    end
    for _, demon in ipairs(BR.PetHelpers.WARLOCK_DEMON_CHOICES) do
        if demon.spellID ~= skipSpellID and BR.Visibility.IsContentChoiceAllowed(setting, row, demon.key) then
            for _, action in ipairs(actions) do
                if action.spellID == demon.spellID then
                    return action
                end
            end
        end
    end
    return nil
end

---First known demon other than the given one.
---@param skipSpellID number?
---@return PetAction?
local function OtherDemonAction(skipSpellID)
    for _, action in ipairs(BR.PetHelpers.GetPetActions("WARLOCK") or {}) do
        if action.spellID ~= skipSpellID then
            return action
        end
    end
    return nil
end

---Demon to summon after a Demonic Pact sacrifice. A summon of the sacrificed demon cancels the buff.
---@return PetAction?
local function PactSummonAction()
    local sacrificed = SacrificedDemon()
    local desired = BR.PetHelpers.GetDesiredWarlockDemon()
    if desired and desired.spellID ~= sacrificed then
        return desired
    end
    return GridDemonAction("warlockDemons", BR.Visibility.GetContentRow(), sacrificed) or OtherDemonAction(sacrificed)
end

---Demon that the sacrifice click summons when no demon is out and the talent group picks none.
---@return PetAction?
local function FallbackSacrificeDemon()
    local actions = BR.PetHelpers.GetPetActions("WARLOCK")
    local desired = BR.PetHelpers.GetDesiredWarlockDemon() or (actions and actions[1])
    -- With Demonic Pact, the preferred demon is the one that stays out after the sacrifice.
    if desired and KnowsDemonicPact() then
        return OtherDemonAction(desired.spellID) or desired
    end
    return desired
end

local DEMON_SETUP_TEXT = {
    sacrifice = L["Overlay.NoSacrifice"],
    summon = L["Overlay.NoPet"],
    link = L["Overlay.NoLink"],
}

-- IsSpellKnown answers true only for the highest rank, so each list holds every rank.
local CREATE_HEALTHSTONE = { 11730, 11729, 5699, 6202, 6201 }
local CREATE_SOULSTONE = { 20757, 20756, 20755, 20752, 693 }
local SOULSTONE_ITEMS = { 16896, 16895, 16893, 16892, 5232 } -- Major to Minor
---@type { auras: number[], stackSlots: table<number, ConsumableStackSlot[]> }
local ELIXIR = { auras = {}, stackSlots = {} }
do
    local ALL_SCHOOLS = { "arcaneDamage", "fireDamage", "frostDamage", "natureDamage", "shadowDamage", "holyDamage" }
    -- Aura spell ID and the stack slots that the elixir takes.
    ---@type { [1]: number, [2]: ConsumableStackSlot[] }[]
    local ELIXIRS = {
        { 24361, { "healthRegen" } }, -- Major Troll's Blood Elixir
        { 17539, ALL_SCHOOLS }, -- Greater Arcane Elixir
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
        { 1250979, { "spirit" } }, -- Elixir of Greater Spirit
        { 1250981, { "spirit", "crit" } }, -- Elixir of the Whale
        { 1250985, { "strength", "agility" } }, -- Elixir of Ferocity
        { 1250986, { "strength", "crit" } }, -- Elixir of the Grizzly
        { 11348, { "armor" } }, -- Elixir of Greater Defense
        { 11474, { "shadowDamage" } }, -- Elixir of Shadow Power
        { 24363, { "manaRegen" } }, -- Mageblood Elixir
        { 1310077, { "holyDamage" } }, -- Elixir of Holy Power
        { 11334, { "agility" } }, -- Elixir of Greater Agility
        { 11405, { "strength" } }, -- Elixir of Greater Strength
        { 11390, ALL_SCHOOLS }, -- Arcane Elixir
        { 11396, { "intellect" } }, -- Elixir of Greater Intellect
        { 1250925, { "healing" } }, -- Cleric's Elixir
        { 1250928, { "maxHealth" } }, -- Elixir of Fortitude
        { 1250978, { "spirit" } }, -- Elixir of Spirit
        { 1250984, { "strength" } }, -- Elixir of Strength
        { 1250989, { "intellect" } }, -- Elixir of Intellect
        { 17535, { "intellect", "spirit" } }, -- Elixir of the Sages
        { 11349, { "armor" } }, -- Elixir of Defense
        { 21920, { "frostDamage" } }, -- Elixir of Frost Power
        { 439959, ALL_SCHOOLS }, -- Lesser Arcane Elixir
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
        { 1250971, ALL_SCHOOLS }, -- Lesser Arcane Elixir
        { 1250976, { "spirit" } }, -- Elixir of Lesser Spirit
        { 1250988, { "intellect" } }, -- Elixir of Lesser Intellect
        { 3166, { "intellect" } }, -- Elixir of Wisdom
        { 2374, { "agility" } }, -- Elixir of Minor Agility
        { 2378, { "maxHealth" } }, -- Elixir of Minor Fortitude
        { 3219, { "healthRegen" } }, -- Minor Troll's Blood Elixir
        { 2367, { "strength" } }, -- Elixir of Minor Strength
        { 673, { "armor" } }, -- Elixir of Minor Defense
        { 1245244, ALL_SCHOOLS }, -- Minor Arcane Elixir
        { 1245249, { "physicalDamage" } }, -- Elixir of Minor Force
        { 1250922, { "healing" } }, -- Minor Cleric's Elixir
        { 1250942, { "manaRegen" } }, -- Minor Mageblood Elixir
        { 1250974, { "spirit" } }, -- Elixir of Minor Spirit
        { 27653, { "dodge" } }, -- Bloodkelp Elixir of Dodging
        { 27652, { "resistance" } }, -- Bloodkelp Elixir of Resistance
    }
    for _, elixir in ipairs(ELIXIRS) do
        ELIXIR.auras[#ELIXIR.auras + 1] = elixir[1]
        ELIXIR.stackSlots[elixir[1]] = elixir[2]
    end
end
local CONJURE_MANA_GEM = { 10054, 10053, 3552, 759 } -- Ruby, Citrine, Jade, Agate
local SKYBORNE_RACIALS = { 1259705, 1259686 } -- Read Leyline (High Order), Skysight (Windshaper)
-- Water Shield, the restoration talent, comes first, so that the click and the icon prefer it.
local SHAMAN_SHIELDS = { 408510, 10432, 10431, 8134, 945, 905, 325, 324 } -- Water Shield, Lightning Shield

-- Shaman weapon imbues per choice key of the shamanImbues grid, highest rank first.
local SHAMAN_IMBUE_RANKS = {
    windfury = { 16362, 10486, 8235, 8232 },
    flametongue = { 16342, 16341, 16339, 8030, 8027, 8024 },
    rockbiter = { 16316, 16315, 16314, 10399, 8019, 8018, 8017 },
    frostbrand = { 16356, 16355, 10456, 8038, 8033 },
}
-- Frostbrand is cast only when the player picks it.
local SHAMAN_IMBUE_FALLBACK = { "windfury", "flametongue", "rockbiter" }
-- Each rank applies its own temporary enchant. 7566-7569 come from the rank
-- variants 461633-461636, which the addon detects but never casts.
local SHAMAN_IMBUE_ENCHANTS = {}
for _, enchantIDs in ipairs({
    { 29, 6, 1, 503, 1663, 683, 1664 }, -- Rockbiter Weapon
    { 5, 4, 3, 523, 1665, 1666 }, -- Flametongue Weapon
    { 2, 12, 524, 1667, 1668 }, -- Frostbrand Weapon
    { 283, 284, 525, 1669 }, -- Windfury Weapon
    { 7566, 7567, 7568, 7569 },
}) do
    for _, id in ipairs(enchantIDs) do
        SHAMAN_IMBUE_ENCHANTS[id] = true
    end
end
local SHAMAN_IMBUES = {}
for _, key in ipairs({ "rockbiter", "flametongue", "frostbrand", "windfury" }) do
    for _, id in ipairs(SHAMAN_IMBUE_RANKS[key]) do
        SHAMAN_IMBUES[#SHAMAN_IMBUES + 1] = id
    end
end
---@class WarlockStone
---@field key string Choice key in the warlockStones grid
---@field create number[] Create spells, highest rank first
---@field items number[] Stone items, highest rank first
---@field enchants table<number, true>
---@field icon number

-- A stone takes the imbue slot, so it stacks with a weapon oil.
---@type WarlockStone[]
local WARLOCK_STONES = {
    {
        key = "spellstone",
        create = { 17728, 17727, 2362 },
        items = { 13603, 13602, 5522 },
        enchants = { [8061] = true, [8060] = true, [8059] = true },
        icon = 134131,
    },
    {
        key = "firestone",
        create = { 17953, 17952, 17951, 6366 },
        items = { 13701, 13700, 13699, 1254 },
        enchants = { [1825] = true, [1824] = true, [1823] = true, [1803] = true },
        icon = 134085,
    },
}
local WARLOCK_STONE_CREATE = {}
local WARLOCK_STONE_ENCHANTS = {}
for _, stone in ipairs(WARLOCK_STONES) do
    for _, id in ipairs(stone.create) do
        WARLOCK_STONE_CREATE[#WARLOCK_STONE_CREATE + 1] = id
    end
    for id in pairs(stone.enchants) do
        WARLOCK_STONE_ENCHANTS[id] = true
    end
end

---@param spellIDs number[] Highest rank first
---@return number?
local function HighestKnownSpell(spellIDs)
    for _, id in ipairs(spellIDs) do
        if BR.GameContext.Spells.IsKnown(id) then
            return id
        end
    end
    return nil
end

local SKYBORNE_AURAS = { 1259691, 1270893 } -- Attuned, Charged

---The expiration warning shows the aura that expires, not the racial that the missing state shows.
---@return number? remaining
---@return number? auraID
---@return number? duration
local function SkyborneAuraExpiration()
    for _, id in ipairs(SKYBORNE_AURAS) do
        local aura = BR.Auras.Find("player", id)
        if aura then
            local exp = AuraField(aura, "expirationTime")
            if not exp or exp <= 0 then
                return nil
            end
            return exp - GetTime(), id, AuraField(aura, "duration")
        end
    end
    return nil
end

-- The macro names the highest spell that the player knows.
---@param spellIDs number[] Highest rank first
---@return string
local function CastHighestKnownMacro(spellIDs)
    local id = HighestKnownSpell(spellIDs)
    return id and ("/cast " .. (BR.GetSpellName(id) or "")) or ""
end

---@return number? itemID
local function SoulstoneInBags()
    for _, id in ipairs(SOULSTONE_ITEMS) do
        if BR.GameContext.Items.Count(id) > 0 then
            return id
        end
    end
    return nil
end

-- All Soulstone ranks share one cooldown. A stone outside the bags still reports it.
---@return boolean ready
---@return number? readyIn
local function SoulstoneReady()
    for _, id in ipairs(SOULSTONE_ITEMS) do
        local startTime, duration = C_Item.GetItemCooldown(id)
        startTime, duration = Plain(startTime), Plain(duration)
        if startTime and duration and duration > GLOBAL_COOLDOWN then
            local readyIn = startTime + duration - GetTime()
            if readyIn > 0 then
                return false, readyIn
            end
        end
    end
    return true
end

local FEAR_WARD = 6346

---@return boolean ready
---@return number? readyIn
local function FearWardReady()
    if CooldownsRestricted() then
        return false
    end
    local info = GetSpellCooldown(FEAR_WARD)
    local duration = info and Plain(info.duration)
    local startTime = info and Plain(info.startTime)
    if not (duration and startTime) or duration <= GLOBAL_COOLDOWN then
        return true
    end
    local readyIn = startTime + duration - GetTime()
    if readyIn <= 0 then
        return true
    end
    return false, readyIn
end

-- The sacrifice needs a demon out. If the talent group picks a demon and another one is out,
-- the click summons the picked demon first.
---@param spellID number?
---@return string
local function DemonicSacrificeMacro(spellID)
    local sacrifice = BR.GetSpellName(spellID or DEMONIC_SACRIFICE.spellID) or ""
    local picked = GridDemonAction("warlockSacrificeDemons", TalentGroupRow())
    if picked then
        local familyID = BR.GameContext.Pets.GetPetFamily()
        if familyID == nil then
            return "/cast [nopet] " .. picked.spellName .. "; " .. sacrifice
        end
        local families = BR.PetHelpers.WARLOCK_DEMON_FAMILIES[picked.spellID]
        if familyID and families[familyID] and not UnitIsDead("pet") then
            return "/cast " .. sacrifice
        end
        return "/cast " .. picked.spellName
    end
    local demon = FallbackSacrificeDemon()
    if not demon then
        return "/cast " .. sacrifice
    end
    return "/cast [nopet] " .. demon.spellName .. "; " .. sacrifice
end

---@param spellID number?
---@return string
local function DemonSetupMacro(spellID)
    local step = DemonSetupStep()
    if step == "link" then
        return "/cast " .. (BR.GetSpellName(SOUL_LINK) or "")
    end
    if step == "summon" then
        local demon = PactSummonAction()
        return demon and ("/cast " .. demon.spellName) or ""
    end
    return DemonicSacrificeMacro(spellID)
end

---Highest known rank of the imbue that the active talent group picks, else of the first known fallback imbue.
---@return number?
local function ShamanImbueCastID()
    local row = TalentGroupRow()
    for key, ranks in pairs(SHAMAN_IMBUE_RANKS) do
        if BR.Visibility.IsContentChoiceAllowed("shamanImbues", row, key) then
            local id = HighestKnownSpell(ranks)
            if id then
                return id
            end
        end
    end
    for _, key in ipairs(SHAMAN_IMBUE_FALLBACK) do
        local id = HighestKnownSpell(SHAMAN_IMBUE_RANKS[key])
        if id then
            return id
        end
    end
    return nil
end

-- A poison sits in the imbue slot of a weapon, beside an oil in the temporary slot.
-- Poison items per type, highest rank first. The rank 1 spell names the type.
local POISON_ITEMS = {
    [8679] = { 8928, 8927, 8926, 6950, 6949, 6947 }, -- Instant Poison
    [2823] = { 20844, 8985, 8984, 2893, 2892 }, -- Deadly Poison
    [13219] = { 10922, 10921, 10920, 10918 }, -- Wound Poison
    [3408] = { 3776, 3775 }, -- Crippling Poison
    [5761] = { 9186, 6951, 5237 }, -- Mind-numbing Poison
}
local POISONS_SKILL = 2842
local FISHING_POLE = Enum.ItemWeaponSubclass.Fishingpole
local POISON_HANDS =
    { { slot = INVSLOT_MAINHAND, column = "mainHand" }, { slot = INVSLOT_OFFHAND, column = "offHand" } }

---@param slot number INVSLOT_MAINHAND or INVSLOT_OFFHAND
---@return boolean
local function HandHoldsWeapon(slot)
    if slot == INVSLOT_OFFHAND then
        return BR.GameContext.Equipment.HasOffHandWeapon()
    end
    local subclass = BR.GameContext.Equipment.GetWeaponSubclass(INVSLOT_MAINHAND)
    return subclass ~= nil and subclass ~= FISHING_POLE
end

---@param column string
---@return { spellID: number, enabled: boolean }[]
local function PoisonList(column)
    local prefs = BR.profile.roguePoisonPreferences
    local list = prefs and prefs[column]
    if not list or #list == 0 then
        list = DEFAULT_POISON_PREFERENCES[column]
    end
    return list
end

---First enabled poison of the hand that the bags hold, as its highest rank item.
---@param column string
---@return number? itemID
---@return number? spellID rank 1 spell of the poison type
local function PickPoison(column)
    local GetItemCountCached = BR.GameContext.Items.Count
    for _, entry in ipairs(PoisonList(column)) do
        local items = entry.enabled and POISON_ITEMS[entry.spellID]
        if items then
            for _, itemID in ipairs(items) do
                if GetItemCountCached(itemID) > 0 then
                    return itemID, entry.spellID
                end
            end
        end
    end
    return nil
end

---@param column string
---@return boolean
local function HasEnabledPoison(column)
    for _, entry in ipairs(PoisonList(column)) do
        if entry.enabled and POISON_ITEMS[entry.spellID] then
            return true
        end
    end
    return false
end

---First hand with a weapon, no imbue, and an enabled poison.
---@return { slot: number, column: string }?
local function HandMissingPoison()
    for _, hand in ipairs(POISON_HANDS) do
        if
            HandHoldsWeapon(hand.slot)
            and not BR.GameContext.Weapons.GetImbue(hand.slot)
            and HasEnabledPoison(hand.column)
        then
            return hand
        end
    end
    return nil
end

---@return number? remaining seconds on the poison that expires first
local function PoisonRemaining()
    local soonest
    for _, hand in ipairs(POISON_HANDS) do
        if HandHoldsWeapon(hand.slot) then
            local id, remaining = BR.GameContext.Weapons.GetImbue(hand.slot)
            if id and remaining and (not soonest or remaining < soonest) then
                soonest = remaining
            end
        end
    end
    return soonest
end

---The hand that the click poisons: a hand with no poison first, else the soonest to expire.
---@return {slot: number, column: string}?
local function PoisonTargetHand()
    local hand = HandMissingPoison()
    if hand then
        return hand
    end
    local soonest
    for _, h in ipairs(POISON_HANDS) do
        local id, remaining = BR.GameContext.Weapons.GetImbue(h.slot)
        if HandHoldsWeapon(h.slot) and id and remaining and (not soonest or remaining < soonest) then
            hand, soonest = h, remaining
        end
    end
    return hand
end

---@return string
local function PoisonMacro()
    local hand = PoisonTargetHand()
    if not hand then
        return ""
    end
    local itemID = PickPoison(hand.column)
    return itemID and ("/use item:" .. itemID .. "\n/use " .. hand.slot) or ""
end

---The known stone that the active talent group picks, or nil when either stone counts.
---@return WarlockStone?
local function PickedStone()
    local row = TalentGroupRow()
    for _, stone in ipairs(WARLOCK_STONES) do
        if BR.Visibility.IsContentChoiceAllowed("warlockStones", row, stone.key) then
            return HighestKnownSpell(stone.create) and stone or nil
        end
    end
    return nil
end

---@param stone WarlockStone
---@return number? itemID
local function StoneInBags(stone)
    local GetItemCountCached = BR.GameContext.Items.Count
    for _, itemID in ipairs(stone.items) do
        if GetItemCountCached(itemID) > 0 then
            return itemID
        end
    end
    return nil
end

---The stone of the click: the picked stone, else a stone in the bags, else the first known stone.
---@return WarlockStone stone
---@return number? itemID nil when the click creates the stone
local function ClickStone()
    local picked = PickedStone()
    if picked then
        return picked, StoneInBags(picked)
    end
    for _, stone in ipairs(WARLOCK_STONES) do
        local itemID = StoneInBags(stone)
        if itemID then
            return stone, itemID
        end
    end
    for _, stone in ipairs(WARLOCK_STONES) do
        if HighestKnownSpell(stone.create) then
            return stone
        end
    end
    return WARLOCK_STONES[1]
end

---@return string
local function WarlockStoneMacro()
    local stone, itemID = ClickStone()
    if itemID then
        return "/use item:" .. itemID .. "\n/use 16"
    end
    return CastHighestKnownMacro(stone.create)
end

local NO_STANCE = BR.NO_STANCE

---@type StanceGrid
local WARRIOR_STANCE_GRID = {
    setting = "warriorStances",
    hint = L["BuffPanel.WarriorStance.Hint"],
    choices = {
        { key = "battle", spellIDs = { 2457 } },
        { key = "defensive", spellIDs = { 71 } },
        { key = "berserker", spellIDs = { 2458 } },
    },
}

-- Bear Form and Dire Bear Form are one choice, so either known spell counts.
---@type StanceGrid
local DRUID_FORM_GRID = {
    setting = "druidForms",
    hint = L["BuffPanel.DruidForm.Hint"],
    choices = {
        { key = "bear", spellIDs = { 9634, 5487 } },
        { key = "cat", spellIDs = { 768 } },
        { key = "moonkin", spellIDs = { 24858 } },
        { key = "caster", spellIDs = {}, label = L["BuffPanel.DruidForm.Caster"], iconSpellID = 5185 },
    },
}

---Highest known spell of a choice, NO_STANCE for the caster choice, or nil if unknown.
---@param choice StanceChoice
---@return number?
local function KnownChoiceSpell(choice)
    if #choice.spellIDs == 0 then
        return NO_STANCE
    end
    return HighestKnownSpell(choice.spellIDs)
end

---A choice counts only if the active talent group allows it and the player knows it.
---@param grid StanceGrid
---@return StanceRule
local function GridStanceRule(grid)
    local allowedSet = {}
    return {
        grid = grid,
        -- The set is reused, so a caller must read it before the next call.
        allowed = function()
            wipe(allowedSet)
            local row = TalentGroupRow()
            local any = false
            for _, choice in ipairs(grid.choices) do
                local known = KnownChoiceSpell(choice)
                if known and BR.Visibility.IsContentChoiceAllowed(grid.setting, row, choice.key) then
                    any = true
                    allowedSet[known] = true
                    for _, id in ipairs(choice.spellIDs) do
                        allowedSet[id] = true
                    end
                end
            end
            return any and allowedSet or nil
        end,
        castID = function()
            local row = TalentGroupRow()
            for _, choice in ipairs(grid.choices) do
                local known = KnownChoiceSpell(choice)
                if known and BR.Visibility.IsContentChoiceAllowed(grid.setting, row, choice.key) then
                    return known
                end
            end
            return nil
        end,
    }
end

---@type table<string, StanceRule>
local STANCE_RULES = {
    WARRIOR = GridStanceRule(WARRIOR_STANCE_GRID),
    DRUID = GridStanceRule(DRUID_FORM_GRID),
}

---@param castID number? Stance spell, or NO_STANCE to cancel the current form
---@return string
local function StanceMacro(castID)
    if castID == NO_STANCE then
        return "/cancelform"
    end
    return castID and ("/cast " .. (BR.GetSpellName(castID) or "")) or ""
end

---@return boolean
local function RighteousFuryWanted()
    local defaults = BR.profile.defaults
    return (defaults ~= nil and defaults.righteousFuryShow == "always") or BR.GameContext.Roster.IsPlayerTank()
end

-- Ice Armor is the higher rank line of Frost Armor, so both are one choice. Highest rank first.
local ICE_ARMOR_IDS = { 10220, 10219, 7320, 7302, 7301, 7300, 168 }
local MAGE_ARMOR_IDS = { 22783, 22782, 6117 }
local ALL_MAGE_ARMOR_IDS = {}
for _, list in ipairs({ ICE_ARMOR_IDS, MAGE_ARMOR_IDS }) do
    for _, id in ipairs(list) do
        ALL_MAGE_ARMOR_IDS[#ALL_MAGE_ARMOR_IDS + 1] = id
    end
end

---Highest known rank of the armor that the content row picks, else of the other armor.
---@return number?
local function PreferredMageArmor()
    local preferIce = BR.Visibility.IsContentChoiceAllowed("mageArmors", BR.Visibility.GetContentRow(), "ice")
    local first, second = MAGE_ARMOR_IDS, ICE_ARMOR_IDS
    if preferIce then
        first, second = ICE_ARMOR_IDS, MAGE_ARMOR_IDS
    end
    return HighestKnownSpell(first) or HighestKnownSpell(second)
end

local SYMBOL_OF_KINGS = 21177

---@class RankedGroupCast : GroupCastRank
---@field points number Base points of the first effect

---@class RankSpec
---@field key string
---@field ranks number[][] Single-target ranks, highest first: spell ID, SpellLevel, base points of the first effect
---@field groupCast? RankedGroupCast[] Highest rank first
---@field blockers? number[][] Scroll auras: aura ID, base points of the first effect. Each camp feature adds the
---aura of its buff

---@class RankedBuff : StanceChoice, RankSpec
---@field blockers number[][] The auras exclude each other, so the first one found decides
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
        for _, blocker in ipairs(buff.blockers) do
            if BR.Auras.Has(unit, blocker[1]) then
                return blocker[2] >= CastPoints(unit)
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
    spec.blockers = spec.blockers or {}
    spec.castBlocked, spec.renewBlocked = RankBlockers(spec)
    -- Reads the blockers at call time, because a camp feature can add one after this call.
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

-- Single-target rank data from the SpellLevels and SpellEffect DB2 tables.
local ARCANE_INTELLECT = Ranked({
    key = "intellect",
    ranks = { { 10157, 56, 31 }, { 10156, 42, 22 }, { 1461, 28, 15 }, { 1460, 14, 7 }, { 1459, 1, 2 } },
    groupCast = { { spellID = 23028, reagent = 17020, points = 31 } },
    blockers = { { 12176, 16 }, { 8098, 12 }, { 8097, 8 }, { 8096, 4 } }, -- Scroll of Intellect IV to I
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
    blockers = { { 12178, 16 }, { 8101, 12 }, { 8100, 8 }, { 8099, 4 } }, -- Scroll of Stamina IV to I
})
local DIVINE_SPIRIT = Ranked({
    key = "spirit",
    ranks = { { 27841, 60, 40 }, { 14819, 50, 33 }, { 14818, 40, 23 }, { 14752, 30, 17 } },
    groupCast = { { spellID = 27681, reagent = 17029, points = 40 } },
    blockers = { { 12177, 15 }, { 8114, 11 }, { 8113, 7 }, { 8112, 3 } }, -- Scroll of Spirit IV to I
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

-- Every rank of a blessing covers the member, whoever cast it. The stored click
-- action is the first known ID in spellID, so the single-target ranks come first.
local ALL_BLESSING_IDS = {}
---@type table<string, RankedBuff>
local BLESSING_BY_KEY = {}
---@type table<number, RankedBuff> Every aura ID of a blessing -> the blessing
local BLESSING_BY_SPELL = {}
for _, choice in ipairs(PALADIN_BLESSINGS) do
    for _, id in ipairs(choice.spellIDs) do
        ALL_BLESSING_IDS[#ALL_BLESSING_IDS + 1] = id
    end
    BLESSING_BY_KEY[choice.key] = choice
    for _, id in ipairs(choice.auraIDs) do
        BLESSING_BY_SPELL[id] = choice
    end
end
for _, choice in ipairs(PALADIN_BLESSINGS) do
    for _, rank in ipairs(choice.groupCast) do
        ALL_BLESSING_IDS[#ALL_BLESSING_IDS + 1] = rank.spellID
    end
end

---@type table<string, StanceChoice[]>
local knownBlessingsByClass = {}

---The blessings of the class list that the player knows, in priority order.
---The list is reused, so a caller must read it before the next call for the class.
---@param class string
---@return StanceChoice[]
local function KnownBlessingsForClass(class)
    local list = knownBlessingsByClass[class]
    if list then
        wipe(list)
    else
        list = {}
        knownBlessingsByClass[class] = list
    end
    local defaults = BR.profile.defaults
    local byClass = defaults and defaults.paladinBlessingsByClass
    local order = type(byClass) == "table" and byClass[class]
    if type(order) ~= "table" then
        return list
    end
    for i = 1, #PALADIN_BLESSINGS do
        local choice = BLESSING_BY_KEY[order[i]]
        if choice and HighestKnownSpell(choice.spellIDs) then
            local listed = false
            for j = 1, #list do
                listed = listed or list[j] == choice
            end
            if not listed then
                list[#list + 1] = choice
            end
        end
    end
    return list
end

---@type ClassChoiceGrid
local PALADIN_BLESSING_GRID = {
    setting = "paladinBlessingsByClass",
    choices = PALADIN_BLESSINGS,
    rows = { "WARRIOR", "ROGUE", "HUNTER", "MAGE", "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN" },
    slots = 3,
    clusterEnds = { ROGUE = true, HUNTER = true },
    forClass = KnownBlessingsForClass,
    castID = function(choice)
        return HighestKnownSpell(choice.spellIDs)
    end,
}

---@param order any
---@return StanceChoice?
local function FirstBlessing(order)
    if type(order) ~= "table" then
        return nil
    end
    for i = 1, #PALADIN_BLESSINGS do
        local choice = order[i] and BLESSING_BY_KEY[order[i]]
        if choice then
            return choice
        end
    end
    return nil
end

---The blessing that the player asks for: the first one of the class list in the
---options grid. A missing list uses the default list. An empty list asks for none.
---@return number? spellID
local function RequestedBlessing()
    local defaults = BR.profile.defaults
    local byClass = defaults and defaults.paladinBlessingsByClass
    local class = BR.GameContext.PLAYER_CLASS
    local order = type(byClass) == "table" and byClass[class]
    if order == nil or order == false then
        order = BR.defaults.defaults.paladinBlessingsByClass[class]
    end
    local choice = FirstBlessing(order)
    return choice and choice.spellIDs[1]
end

-- A unit keeps one aura of each type, whoever casts it. A resistance aura reaches the
-- whole raid. The other auras reach only the party.
---@type ChoiceOrderGrid
local PALADIN_AURA_GRID = {
    setting = "paladinAuraOrder",
    choices = {
        { key = "devotion", spellIDs = { 10293, 10292, 1032, 10291, 643, 10290, 465 } },
        { key = "retribution", spellIDs = { 10301, 10300, 10299, 10298, 7294 } },
        { key = "concentration", spellIDs = { 19746 } },
        { key = "shadowResistance", spellIDs = { 19896, 19895, 19876 }, resistance = true },
        { key = "frostResistance", spellIDs = { 19898, 19897, 19888 }, resistance = true },
        { key = "fireResistance", spellIDs = { 19900, 19899, 19891 }, resistance = true },
        { key = "sanctity", spellIDs = { 20218 } },
    },
    rows = { "world", "dungeon", "raid", "pvp" },
    slots = 2,
    castID = function(choice)
        return HighestKnownSpell(choice.spellIDs)
    end,
}
local PALADIN_AURA_CHOICES = PALADIN_AURA_GRID.choices
---@type table<number, integer>
local PALADIN_AURA_TYPE = {}
---@type table<string, integer>
local PALADIN_AURA_TYPE_BY_KEY = {}
local ALL_PALADIN_AURA_IDS = {}
for auraType, choice in ipairs(PALADIN_AURA_CHOICES) do
    PALADIN_AURA_TYPE_BY_KEY[choice.key] = auraType
    for _, id in ipairs(choice.spellIDs) do
        PALADIN_AURA_TYPE[id] = auraType
        ALL_PALADIN_AURA_IDS[#ALL_PALADIN_AURA_IDS + 1] = id
    end
end

local UnitGUID = UnitGUID
local IsInRaid = IsInRaid
local IsGUIDInGroup = IsGUIDInGroup
local UnitTokenFromGUID = UnitTokenFromGUID
local UnitInSubgroup = UnitInSubgroup

-- The scan reads auras only out of combat. An entry stays while its paladin is out
-- of range or the player is in combat, so a taken aura does not flip back and forth.
---@type table<string, integer> GUID of another paladin -> the aura type that the paladin gives the player
local otherPaladinAuras = {}

---Forget each paladin who left the group. In a raid, a party aura reaches only the
---subgroup of its caster.
local function PruneOtherPaladinAuras()
    local inRaid = IsInRaid()
    for guid, auraType in pairs(otherPaladinAuras) do
        local keep = Plain(IsGUIDInGroup(guid)) ~= false
        if keep and inRaid and not PALADIN_AURA_CHOICES[auraType].resistance then
            local unit = Plain(UnitTokenFromGUID(guid))
            keep = not unit or Plain(UnitInSubgroup(unit)) ~= false
        end
        if not keep then
            otherPaladinAuras[guid] = nil
        end
    end
end

---@param auraType integer
---@return boolean
local function IsAuraTypeTaken(auraType)
    for _, other in pairs(otherPaladinAuras) do
        if other == auraType then
            return true
        end
    end
    return false
end

---The aura that the player runs: the first choice of the content row list that the
---player knows and that no other paladin gives. nil when no choice qualifies.
---@return integer? auraType
---@return number? castID
local function WantedPaladinAura()
    local defaults = BR.profile.defaults
    local byRow = defaults and defaults.paladinAuraOrder
    local order = type(byRow) == "table" and byRow[BR.Visibility.GetContentRow()]
    if type(order) ~= "table" then
        return nil
    end
    for i = 1, PALADIN_AURA_GRID.slots do
        local auraType = PALADIN_AURA_TYPE_BY_KEY[order[i]]
        local castID = auraType and HighestKnownSpell(PALADIN_AURA_CHOICES[auraType].spellIDs)
        if castID and not IsAuraTypeTaken(auraType) then
            return auraType, castID
        end
    end
    return nil
end

local NO_AURA_TEXT = L["Overlay.NoAura"]
local WRONG_AURA_TEXT = L["Overlay.WrongAura"]
local DUPLICATE_TEXT = L["Overlay.Duplicate"]

---@type table<integer, true>
local ownAuraTypes = {}
---@type table<integer, true>
local foreignAuraTypes = {}

-- Only for use out of combat. In a restricted context, the enumeration finds no aura.
local function ScanPlayerAuraTypes()
    wipe(ownAuraTypes)
    wipe(foreignAuraTypes)
    for _, aura in BR.Auras.Each("player", "HELPFUL") do
        local auraType = PALADIN_AURA_TYPE[AuraField(aura, "spellId")]
        if auraType then
            local source = AuraField(aura, "sourceUnit")
            if source and Plain(UnitIsUnit(source, "player")) == true then
                ownAuraTypes[auraType] = true
            else
                foreignAuraTypes[auraType] = true
                local guid = source and Plain(UnitGUID(source))
                if guid then
                    otherPaladinAuras[guid] = auraType
                end
            end
        end
    end
    PruneOtherPaladinAuras()
end

---@return boolean anyKnown The player knows an aura
---@return boolean allOnBar Each known aura type has a slot on the stance bar
local function KnownAurasOnStanceBar()
    local bar = BR.GameContext.Stances.GetStanceBarSpells()
    local anyKnown, allOnBar = false, true
    for _, choice in ipairs(PALADIN_AURA_CHOICES) do
        if HighestKnownSpell(choice.spellIDs) then
            anyKnown = true
            local onBar = false
            for _, id in ipairs(choice.spellIDs) do
                onBar = onBar or bar[id] == true
            end
            allOnBar = allOnBar and onBar
        end
    end
    return anyKnown, allOnBar
end

---Overlay text for the aura reminder of a paladin, or nil when the own aura is fine
---or unknown. The stance bar shows the active aura also in combat. Out of combat, an
---own aura instance stands in for an aura with no stance bar slot. A running
---resistance aura counts as a choice for the current boss.
---@param isAuraRestricted boolean
---@return string?
---@return boolean? noClick
local function CheckOwnPaladinAura(isAuraRestricted)
    local stanceID, unstanced = BR.GameContext.Stances.GetActiveStance()
    if not stanceID and not unstanced then
        return nil
    end
    local anyKnown, allOnBar = KnownAurasOnStanceBar()
    if not anyKnown then
        return nil
    end
    local runType = stanceID and PALADIN_AURA_TYPE[stanceID]
    local givenByOther = false
    if isAuraRestricted or BR.GameContext.IsInCombat() then
        if not runType then
            return allOnBar and NO_AURA_TEXT or nil
        end
    else
        ScanPlayerAuraTypes()
        runType = runType or next(ownAuraTypes)
        if not runType then
            return NO_AURA_TEXT
        end
        givenByOther = foreignAuraTypes[runType] == true and not ownAuraTypes[runType]
    end
    -- The scan marks each aura of another paladin as taken, so no paladin gives the wanted aura.
    local wantedType = WantedPaladinAura()
    if runType == wantedType then
        return nil
    end
    if givenByOther then
        if wantedType then
            return WRONG_AURA_TEXT
        end
        return DUPLICATE_TEXT, true
    end
    if not wantedType or PALADIN_AURA_CHOICES[runType].resistance then
        return nil
    end
    return WRONG_AURA_TEXT
end

---@class ForeverReagentRank
---@field item number
---@field icon number
---@field spells number[] Spells that use the item

---@class ForeverReagent
---@field key string Key in defaults.reagentThresholds
---@field classes ClassName[]
---@field warnBelow number Default threshold. 0 turns the warning off
---@field ranks ForeverReagentRank[] Highest first. Only the highest rank that the player knows counts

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
        warnBelow = 3,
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

---The icon of the first reagent of the class, else Arcane Powder.
---@return number
local function DefaultReagentIcon()
    -- Runs at file load, before GameContext.
    local _, playerClass = UnitClass("player")
    for _, reagent in ipairs(REAGENTS) do
        for _, class in ipairs(reagent.classes) do
            if class == playerClass then
                return reagent.ranks[1].icon
            end
        end
    end
    return 133848
end

BR.REAGENTS = REAGENTS

local AMMO_ICON_ARROW = 132382
local AMMO_ICON_BULLET = 132384
-- Arrows and bullets stack to 200 on Forever.
local AMMO_STACK_SIZE = 200

-- Ranged weapon subclass (Enum.ItemWeaponSubclass) to its ammo items.
---@type table<number, number[]>
local AMMO_BY_WEAPON = {}
do
    -- Every arrow and bullet in the item data, without test, deprecated and creature items.
    local arrows = { 2512, 2515, 3030, 3043, 3464, 9399, 10579, 11285, 12654, 18042, 19316, 223648, 231806, 274387 }
    local bullets = {
        2516,
        2519,
        3033,
        3465,
        4960,
        5568,
        8067,
        8068,
        8069,
        10512,
        10513,
        11284,
        11630,
        13377,
        15997,
        19317,
        231807,
        235699,
        274388,
    }
    AMMO_BY_WEAPON[Enum.ItemWeaponSubclass.Bows] = arrows
    AMMO_BY_WEAPON[Enum.ItemWeaponSubclass.Crossbow] = arrows
    AMMO_BY_WEAPON[Enum.ItemWeaponSubclass.Guns] = bullets
end

-- The client can lack the ranged slot, so the main hand is the fallback.
---@return number? subclassID A ranged weapon that fires ammo
local function AmmoWeaponSubclass()
    local subclass = INVSLOT_RANGED and BR.GameContext.Equipment.GetWeaponSubclass(INVSLOT_RANGED)
    if not (subclass and AMMO_BY_WEAPON[subclass]) then
        subclass = BR.GameContext.Equipment.GetWeaponSubclass(INVSLOT_MAINHAND)
    end
    return subclass and AMMO_BY_WEAPON[subclass] and subclass or nil
end

---Count of the ammo that the weapon can fire.
---@param subclass number
---@return number
local function AmmoCount(subclass)
    local getCount = BR.GameContext.Items.Count
    local total = 0
    for _, itemID in ipairs(AMMO_BY_WEAPON[subclass]) do
        total = total + getCount(itemID)
    end
    return total
end

---Shots left before the weapon stops firing: the game fires only the equipped ammo type
---and never swaps to another one. A client without an ammo slot fires any matching ammo.
---@param subclass number
---@return number shots
---@return number total All matching ammo in the bags
local function AmmoShots(subclass)
    local total = AmmoCount(subclass)
    if not INVSLOT_AMMO then
        return total, total
    end
    local itemID, count = BR.GameContext.Equipment.GetEquippedAmmo()
    if itemID then
        for _, id in ipairs(AMMO_BY_WEAPON[subclass]) do
            if id == itemID then
                return count, total
            end
        end
    end
    return 0, total
end

-- A hunter fires ammo all the time. Other classes only pull with it.
---@return number threshold In ammo, not stacks
local function AmmoThreshold()
    local defaults = BR.profile.defaults
    if BR.GameContext.PLAYER_CLASS == "HUNTER" then
        return (defaults and defaults.ammoThresholdStacks or 1) * AMMO_STACK_SIZE
    end
    return defaults and defaults.ammoThresholdShots or 20
end

local BATTLE_SHOUT = { 25289, 11551, 11550, 11549, 6192, 5242, 6673 }
local IS_BATTLE_SHOUT = {}
for _, id in ipairs(BATTLE_SHOUT) do
    IS_BATTLE_SHOUT[id] = true
end

-- The shout on the player from the last plain read and the casts of the player. 0: absent. nil: unknown.
---@type number?
local shoutExpiresAt
-- A talent lengthens the shout, so the last plain read sets the duration.
local shoutDuration = 120

---The shout expiry, read live while auras are readable. Restricted, the last plain value.
---@param isAuraRestricted boolean
---@return number? expiresAt 0 when the shout is absent. nil: unknown
local function ShoutExpiresAt(isAuraRestricted)
    if isAuraRestricted then
        return shoutExpiresAt
    end
    shoutExpiresAt = 0
    for _, id in ipairs(BATTLE_SHOUT) do
        local aura = BR.Auras.FindPlayer(id)
        if aura then
            local duration = Plain(aura.duration)
            if duration and duration > 0 then
                shoutDuration = duration
            end
            shoutExpiresAt = Plain(aura.expirationTime) or 0
            break
        end
    end
    return shoutExpiresAt
end

-- The cast event carries a plain spell ID in combat, for the player only.
local shoutCastFrame = CreateFrame("Frame")
BR.Client.RegisterEvent(shoutCastFrame, "UNIT_SPELLCAST_SUCCEEDED", "player")
shoutCastFrame:SetScript("OnEvent", function(_, _, _, _, spellID)
    if IS_BATTLE_SHOUT[Plain(spellID)] then
        shoutExpiresAt = GetTime() + shoutDuration
        BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
    end
end)

---@return number?
local function PredictShoutRemaining()
    local expiresAt = ShoutExpiresAt(true)
    if not expiresAt then
        return nil
    end
    local warriors = 0
    for _, data in ipairs(BR.GameContext.Roster.GetValidUnits()) do
        if data.class == "WARRIOR" then
            warriors = warriors + 1
        end
    end
    -- The shout of another warrior refreshes the copy of the player unseen.
    if warriors > 1 then
        return nil
    end
    return max(expiresAt - GetTime(), 0)
end

-- The usable check includes talents that change the rage cost.
---@param isAuraRestricted boolean
---@return boolean
local function BattleShoutReady(isAuraRestricted)
    -- A false return skips the prediction, so the read that seeds it happens first.
    if not isAuraRestricted then
        ShoutExpiresAt(false)
    end
    local castID = HighestKnownSpell(BATTLE_SHOUT)
    if castID == nil then
        return false
    end
    local withoutRage = BR.profile.defaults.battleShoutWithoutRage
    if withoutRage == "show" or (withoutRage == "combat" and BR.GameContext.IsInCombat()) then
        return true
    end
    return BR.GameContext.Spells.IsUsable(castID)
end

---A single-target blessing rank that the level of the unit accepts.
---@param spellID number
---@param unit string
---@return number
local function FitBlessingRank(spellID, unit)
    local choice = BLESSING_BY_SPELL[spellID]
    if not choice or not RANK_LEVELS[spellID] or unit == "player" then
        return spellID
    end
    return BR.Ranks.Fit(choice.spellIDs, BR.Secret.Plain(UnitLevel(unit)) or -1) or spellID
end

---@param def RaidBuff
---@return number? spellID
---@return string? unit
local function BlessingPick(def)
    local spellID, unit = BR.ClickActions.GetGroupCast(def)
    if spellID then
        return spellID, unit or "player"
    end
    spellID, unit = BR.ClickActions.GetChoiceCast(def)
    if not spellID then
        return nil
    end
    unit = unit or "player"
    return FitBlessingRank(spellID, unit), unit
end

local otherBlessings = {}

---@param unit string
---@param auraIDs number[]
---@return boolean
local function UnitHasAnyAura(unit, auraIDs)
    return (BR.Auras.Has(unit, auraIDs))
end

---@class ScrollStat
---@field items number[] Highest rank first
---@field auras number[] The aura of each rank
---@field conflicts number[] Class buff auras that replace the scroll aura
---@field beneficiaries? string Key in BR.BuffBeneficiaries. Absent: every class benefits

local PickScroll
do
    ---@type ScrollStat[]
    local SCROLLS = {
        { -- Agility
            items = { 10309, 4425, 1477, 3012 },
            auras = { 12174, 8117, 8116, 8115 },
            conflicts = {},
            beneficiaries = "attackPower",
        },
        { -- Strength
            items = { 10310, 4426, 2289, 954 },
            auras = { 12179, 8120, 8119, 8118 },
            conflicts = {},
            beneficiaries = "attackPower",
        },
        { -- Protection
            items = { 10305, 4421, 1478, 3013 },
            auras = { 12175, 8095, 8094, 8091 },
            conflicts = {},
        },
        { -- Stamina
            items = { 10307, 4422, 1711, 1180 },
            auras = { 12178, 8101, 8100, 8099 },
            conflicts = POWER_WORD_FORTITUDE.auraIDs,
        },
        { -- Intellect
            items = { 10308, 4419, 2290, 955 },
            auras = { 12176, 8098, 8097, 8096 },
            conflicts = ARCANE_INTELLECT.auraIDs,
            beneficiaries = "intellect",
        },
        { -- Spirit
            items = { 10306, 4424, 1712, 1181 },
            auras = { 12177, 8114, 8113, 8112 },
            conflicts = DIVINE_SPIRIT.auraIDs,
            beneficiaries = "spirit",
        },
    }

    ---The highest usable scroll of the first stat that the player lacks and benefits from.
    ---@return number? itemID
    function PickScroll()
        local getCount = BR.GameContext.Items.Count
        for _, stat in ipairs(SCROLLS) do
            local classes = stat.beneficiaries and BR.BuffBeneficiaries[stat.beneficiaries]
            if not classes or classes[BR.GameContext.PLAYER_CLASS] then
                for _, itemID in ipairs(stat.items) do
                    if getCount(itemID) > 0 and C_Item.IsUsableItem(itemID) then
                        if
                            not UnitHasAnyAura("player", stat.auras) and not UnitHasAnyAura("player", stat.conflicts)
                        then
                            return itemID
                        end
                        break
                    end
                end
            end
        end
        return nil
    end
end

---A ChoiceRead of a group member, with the unit level as ctx. The row needs only
---the absent blessings, so a copy from any paladin reads as Other. A blessing with
---no rank for the level reads as Blocked.
---@param unit string
---@param choice StanceChoice
---@param level number
---@return ChoiceCopy
local function ReadMemberBlessing(unit, choice, level)
    local Copy = BR.ClassChoices.Copy
    if UnitHasAnyAura(unit, choice.auraIDs) then
        return Copy.Other
    end
    if choice.castBlocked(unit) or not BR.Ranks.Fit(choice.spellIDs, level) then
        return Copy.Blocked
    end
    return Copy.None
end

---@param unit string
---@param spellID number
---@return number[][]
local function OtherBlessings(_, unit, spellID)
    wipe(otherBlessings)
    local level = BR.Secret.Plain(UnitLevel(unit)) or -1
    BR.ClassChoices.Others(unit, PALADIN_BLESSINGS, spellID, ReadMemberBlessing, level, otherBlessings)
    return otherBlessings
end

---@type SubChoiceRow
local BLESSING_ROW = {
    pick = BlessingPick,
    others = OtherBlessings,
}

---@type SubChoiceRow
local DRIVE_BY_ROW = {
    pick = function()
        local spellID = BR.DriveBy.Pick()
        if spellID then
            return spellID, "target"
        end
        return nil
    end,
    others = function(_, _, spellID)
        return BR.DriveBy.Others(spellID)
    end,
}

local SLEEPING_BAG = {
    itemID = 211527, -- Cozy Sleeping Bag
    auraID = 429959, -- Well-Rested
    restingID = 1331671, -- Resting, while the player lies in the bag
    maxStacks = 3,
    stackSeconds = 60,
}

---@return boolean
local function IsRestingInBag()
    return BR.Auras.Find("player", SLEEPING_BAG.restingID) ~= nil
end

-- The Resting aura has no duration, so the rest starts when the addon first sees it.
local restInstanceID, restStartedAt

---GetTime()-based moment of the next Well-Rested gain while the player rests in the bag:
---the full stack, or at full stacks the duration refresh.
---@return number? endsAt nil when the player is not in the bag or is at max level
---@return number? sweepSeconds
---@return string? stacksText
local function SleepingBagRestEnd()
    local GameContext = BR.GameContext
    if GameContext.GetPlayerLevel() >= GameContext.GetMaxExpansionLevel() then
        return nil
    end
    local FindAura = BR.Auras.Find
    local resting = FindAura("player", SLEEPING_BAG.restingID)
    if not resting then
        restInstanceID = nil
        return nil
    end
    if resting.auraInstanceID ~= restInstanceID then
        restInstanceID = resting.auraInstanceID
        restStartedAt = GetTime()
    end
    local lastStackAt = restStartedAt
    local stacks = 0
    local rested = FindAura("player", SLEEPING_BAG.auraID)
    if rested then
        stacks = max(rested.applications or 0, 1)
        -- Each stack refreshes the duration, so the aura start is the time of the last stack.
        if rested.duration and rested.duration > 0 then
            lastStackAt = max(lastStackAt, rested.expirationTime - rested.duration)
        end
    end
    local stacksText = stacks .. "/" .. SLEEPING_BAG.maxStacks
    if stacks >= SLEEPING_BAG.maxStacks then
        return lastStackAt + SLEEPING_BAG.stackSeconds, SLEEPING_BAG.stackSeconds, stacksText
    end
    local fullSeconds = SLEEPING_BAG.maxStacks * SLEEPING_BAG.stackSeconds
    local endsAt = lastStackAt + (SLEEPING_BAG.maxStacks - stacks) * SLEEPING_BAG.stackSeconds
    return endsAt, fullSeconds, stacksText
end

-- The bag cannot go down in a city or an inn, and the buff gives only experience.
---@param isAuraRestricted boolean
---@return boolean
local function CanPlaceSleepingBag(isAuraRestricted)
    local GameContext = BR.GameContext
    if isAuraRestricted or GameContext.IsInCombat() or GameContext.IsResting() then
        return false
    end
    if GameContext.GetPlayerLevel() >= GameContext.GetMaxExpansionLevel() then
        return false
    end
    return BR.GameContext.Items.Count(SLEEPING_BAG.itemID) > 0
        and BR.GameContext.Items.IsOffCooldown(SLEEPING_BAG.itemID)
end

local CAMP = {
    benefitsID = 1229741, -- Camp Benefits
    nearbyID = 1283391, -- Campfire Nearby
    countdownIDs = { 1229739, 1289723 }, -- Welcoming Campfire, while the player sits or crafts
    -- Best tier first. Each kit needs a Cooking rank, and all kits share one cooldown.
    kits = { 279974, 279961, 279981 }, -- Expert, Journeyman, Basic Campfire Kit
}
local CAMP_SIT_TEXT = L["Overlay.CampSit"]
local CAMP_KIT_TEXT = L["Overlay.CampKit"]
-- The emote token works in every client language. The /sit command is localized.
local CAMP_SIT_MACRO = '/run DoEmote("SIT")'
local CAMP_KIT_MACROS = {}
local CAMP_KIT_ICONS = {}
for _, itemID in ipairs(CAMP.kits) do
    CAMP_KIT_MACROS[itemID] = "/use item:" .. itemID
    CAMP_KIT_ICONS[itemID] = C_Item.GetItemIconByID(itemID)
end

---@class CampFeature
---@field itemIDs number[] Highest tier first. A higher tier also gives the buff of its tier 1 feature
---@field auraID? number The feature buff, from the "mutually exclusive" spell tooltip
---@field conflict? RankedBuff The class buff that does not stack with the feature buff
---@field points? number Base points of the first effect of the feature buff. Required with conflict
---@field conflictAuras? number[] Aura IDs of a totem or aura that does not stack with the feature buff

-- The placeable features that give a buff to players who sit nearby. A feature needs
-- a campfire nearby, and all features share one cooldown.
---@type CampFeature[]
local CAMP_FEATURES = {
    -- Alchemy Laboratory, Fermenter, Mana Well
    { itemIDs = { 279990, 279970, 279956 }, auraID = 1230587, points = 29, conflict = BLESSING_BY_KEY.wisdom },
    -- Master Forge, Anvil, Sharpening Wheel. Strength of Earth Totem ranks 5 to 1
    { itemIDs = { 279955, 279988, 279944 }, conflictAuras = { 25362, 10441, 8163, 8162, 8076 } },
    -- Arcane Forge, Arcane Salvager, Enchanted Lute
    { itemIDs = { 279987, 279985, 279976 }, auraID = 1230653, points = 308, conflict = MARK_OF_THE_WILD },
    -- Plague Doctor's Laboratory, Toxin Study, First Aid Kit
    { itemIDs = { 279951, 279940, 279968 }, auraID = 1230124, points = 56, conflict = POWER_WORD_FORTITUDE },
    -- Fishing Hut, Fishing Rack, Fish Bowl
    { itemIDs = { 279966, 279965, 279967 }, auraID = 1230098, points = 8, conflict = BLESSING_BY_KEY.kings },
    -- Seed Hybridizer, Greenhouse, Incense Candle
    { itemIDs = { 279947, 279964, 279962 }, auraID = 1229513, points = 25, conflict = ARCANE_INTELLECT },
    -- Molten Foundry, Rock Garden, Lodestone
    { itemIDs = { 279952, 279948, 279960 }, auraID = 1230164, points = 90, conflict = BLESSING_BY_KEY.might },
    -- Field Guide, Camp Chair. Moonkin Aura
    { itemIDs = { 279969, 279979 }, conflictAuras = { 24907 } },
    -- Loom, Spinning Wheel, Faction Banner (Horde, Alliance)
    { itemIDs = { 279959, 279943, 279972, 279973 }, auraID = 1229718, points = 32, conflict = DIVINE_SPIRIT },
    -- Sewing Machine, Tanning Rack, Camp Tent
    { itemIDs = { 279945, 279941, 279978 } },
}
---@type table<number, SubChoiceItem>
local CAMP_FEATURE_CHOICES = {}
for _, feature in ipairs(CAMP_FEATURES) do
    for _, itemID in ipairs(feature.itemIDs) do
        CAMP_FEATURE_CHOICES[itemID] = { itemID = itemID }
    end
    if feature.conflict and feature.auraID and feature.points then
        local blockers = feature.conflict.blockers
        blockers[#blockers + 1] = { feature.auraID, feature.points }
    end
end

---@alias CampStage "sit"|"camp"

---The next step toward Camp Benefits, also while the buff is present, so that the step renews it.
---@return CampStage? stage
---@return number? kitID The kit that the click uses at the camp stage
local function ComputeCampStage()
    local FindAura = BR.Auras.Find
    if FindAura("player", CAMP.nearbyID) then
        for _, spellID in ipairs(CAMP.countdownIDs) do
            if FindAura("player", spellID) then
                return nil
            end
        end
        return "sit"
    end
    local defaults = BR.profile.defaults
    if defaults and defaults.campLightFire == false then
        return nil
    end
    -- IsUsableItem also answers false indoors, so a cached answer goes stale on the way out.
    local kitID
    for _, itemID in ipairs(CAMP.kits) do
        if BR.GameContext.Items.Count(itemID) > 0 and C_Item.IsUsableItem(itemID) then
            kitID = itemID
            break
        end
    end
    if not kitID or not BR.GameContext.Items.IsOffCooldown(kitID) then
        return nil
    end
    -- A campfire alone gives no benefit: the benefits come from the features placed near it.
    for itemID in pairs(CAMP_FEATURE_CHOICES) do
        if BR.GameContext.Items.Count(itemID) > 0 then
            return "camp", kitID
        end
    end
    return nil
end

---GetTime()-based end of the Welcoming Campfire countdown while the player sits or crafts.
---@return number? endsAt nil when no countdown runs
---@return number? duration
local function CampCountdownEnd()
    for _, spellID in ipairs(CAMP.countdownIDs) do
        local aura = BR.Auras.Find("player", spellID)
        if aura and aura.duration and aura.duration > 0 then
            return aura.expirationTime, aura.duration
        end
    end
    return nil
end

-- One refresh asks for the stage from several callbacks in the same frame.
local campStageAt, campStage, campKitID
---@return CampStage? stage
---@return number? kitID
local function CampStage()
    local now = GetTime()
    if campStageAt ~= now then
        campStageAt = now
        campStage, campKitID = ComputeCampStage()
    end
    return campStage, campKitID
end

-- The game blocks both the sit and the kit while the player is mounted.
---@param isAuraRestricted boolean
---@return boolean
local function CanRenewCamp(isAuraRestricted)
    local GameContext = BR.GameContext
    if isAuraRestricted or GameContext.IsInCombat() or GameContext.IsResting() or GameContext.IsMounted() then
        return false
    end
    return CampStage() ~= nil
end

local campChoices = {}

---The carried camp features, while the player can place one. A feature whose buff
---the player already has from a class buff goes last.
---@return SubChoiceItem[]
local function CampFeatureChoices()
    wipe(campChoices)
    if CampStage() ~= "sit" then
        return campChoices
    end
    local GetItemCount = BR.GameContext.Items.Count
    local covered = 0
    for _, feature in ipairs(CAMP_FEATURES) do
        local conflictIDs = feature.conflict and feature.conflict.auraIDs or feature.conflictAuras
        local last = conflictIDs ~= nil and UnitHasAnyAura("player", conflictIDs)
        for _, itemID in ipairs(feature.itemIDs) do
            if GetItemCount(itemID) > 0 then
                local choice = CAMP_FEATURE_CHOICES[itemID]
                if last then
                    covered = covered + 1
                    tinsert(campChoices, choice)
                else
                    tinsert(campChoices, #campChoices - covered + 1, choice)
                end
            end
        end
    end
    if campChoices[1] and not BR.GameContext.Items.IsOffCooldown(campChoices[1].itemID) then
        wipe(campChoices)
    end
    return campChoices
end

---@type SubChoiceRow
local CAMP_ROW = {
    pick = function()
        if CampStage() == "sit" then
            return CAMP.benefitsID, "player"
        end
        return nil
    end,
    others = CampFeatureChoices,
}

---@alias TrackingKind "profession"|"racial"|"class"

---@class TrackingSpell
---@field key string Choice key in defaults.trackingSpells[kind]
---@field spellID number
---@field kind TrackingKind
---@field form? number Stance spell that the cast needs. The game ends the tracking when the form ends

-- Minimap tracking spells, in the order of the fallback pick. The game allows one active tracking.
---@type TrackingSpell[]
BR.TRACKING_SPELLS = {
    { key = "herbs", spellID = 2383, kind = "profession" }, -- Find Herbs
    { key = "minerals", spellID = 2580, kind = "profession" }, -- Find Minerals
    { key = "treasure", spellID = 2481, kind = "racial" }, -- Find Treasure
    { key = "beasts", spellID = 1494, kind = "class" }, -- Track Beasts
    { key = "humanoids", spellID = 19883, kind = "class" }, -- Track Humanoids
    { key = "undead", spellID = 19884, kind = "class" }, -- Track Undead
    { key = "demons", spellID = 19878, kind = "class" }, -- Track Demons
    { key = "elementals", spellID = 19880, kind = "class" }, -- Track Elementals
    { key = "giants", spellID = 19882, kind = "class" }, -- Track Giants
    { key = "dragonkin", spellID = 19879, kind = "class" }, -- Track Dragonkin
    { key = "hidden", spellID = 19885, kind = "class" }, -- Track Hidden
    { key = "humanoidsCat", spellID = 5225, kind = "class", form = 768 }, -- Track Humanoids (Druid), Cat Form
    { key = "senseUndead", spellID = 5502, kind = "class" }, -- Sense Undead
    { key = "senseDemons", spellID = 5500, kind = "class" }, -- Sense Demons
}

---@type number[]
local TRACKING_SPELL_IDS = {}
for i, spell in ipairs(BR.TRACKING_SPELLS) do
    TRACKING_SPELL_IDS[i] = spell.spellID
end

---@type SubChoiceRow
local TRACKING_ROW = {
    pick = function()
        local spellID = BR.Tracking.Pick()
        if spellID then
            return spellID, "player"
        end
        return nil
    end,
    others = function(_, _, spellID)
        return BR.Tracking.Others(spellID)
    end,
}

-- A class buff, a scroll or a camp aura takes the slot of its stat, so it blocks an elixir of that stat. The
-- Mark of the Wild bonus to all stats is left out, so that a druid does not block every elixir.
for _, entry in ipairs({
    { ARCANE_INTELLECT, { "intellect" } },
    { POWER_WORD_FORTITUDE, { "stamina" } },
    { DIVINE_SPIRIT, { "spirit" } },
    { MARK_OF_THE_WILD, { "armor", "resistance" } },
}) do
    entry[1].blockerAuras(function(id)
        ELIXIR.stackSlots[id] = entry[2]
    end)
end
for _, id in ipairs({ 10958, 10957, 976, 27683 }) do -- Shadow Protection
    ELIXIR.stackSlots[id] = { "resistance" }
end

-- Spells have ranks, and every rank ID counts as the buff. Click-to-cast casts the
-- first ID in spellID that the player knows, so each list starts with the highest rank.
-- A raid buff lists its single-target ranks before its reagent group version.
-- A single-target raid buff sets castOnMissing, so that the click casts on a member
-- who lacks the buff. groupCast lists its group ranks, highest first.
---@type BuffTables
local BUFF_TABLES = {
    ---@type RaidBuff[]
    raid = {
        {
            spellID = ARCANE_INTELLECT.auraIDs,
            castBlocked = ARCANE_INTELLECT.castBlocked,
            renewBlocked = ARCANE_INTELLECT.renewBlocked,
            blockerAuras = ARCANE_INTELLECT.blockerAuras,
            key = "intellect",
            name = L["Buff.ArcaneIntellect"],
            class = "MAGE",
            reach = "raid",
            icons = { spells = { 10157 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = ARCANE_INTELLECT.groupCast,
            chatRequestable = true,
        },
        {
            spellID = BATTLE_SHOUT,
            key = "attackPower",
            name = L["Buff.BattleShout"],
            class = "WARRIOR",
            reach = "raid",
            requiresKnownSpell = true,
            visibilityCondition = BattleShoutReady,
            predictedRemaining = PredictShoutRemaining,
            expiryWarning = "inCombat",
            expiryLead = "battleShoutSeconds",
        },
        {
            spellID = DIVINE_SPIRIT.auraIDs,
            castBlocked = DIVINE_SPIRIT.castBlocked,
            renewBlocked = DIVINE_SPIRIT.renewBlocked,
            blockerAuras = DIVINE_SPIRIT.blockerAuras,
            key = "spirit",
            name = L["Buff.DivineSpirit"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 27841 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = DIVINE_SPIRIT.groupCast,
            -- A talent: only a priest who knows it sees the reminder.
            requiresKnownSpell = true,
        },
        {
            spellID = MARK_OF_THE_WILD.auraIDs,
            castBlocked = MARK_OF_THE_WILD.castBlocked,
            renewBlocked = MARK_OF_THE_WILD.renewBlocked,
            blockerAuras = MARK_OF_THE_WILD.blockerAuras,
            key = "versatility",
            name = L["Buff.MarkOfTheWild"],
            class = "DRUID",
            reach = "raid",
            icons = { spells = { 9885 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = MARK_OF_THE_WILD.groupCast,
            chatRequestable = true,
        },
        -- A member wants the blessing of their class list, unless they have one from the player.
        {
            spellID = ALL_BLESSING_IDS,
            key = "paladinBlessing",
            name = L["Buff.PaladinBlessing"],
            class = "PALADIN",
            reach = "raid",
            icons = { spells = { 25291 } },
            castOnMissing = true,
            requiresKnownSpell = true,
            classChoices = PALADIN_BLESSING_GRID,
            subChoices = BLESSING_ROW,
            levelRequired = 4, -- Blessing of Might rank 1
            chatRequestable = true,
            chatRequestSpell = RequestedBlessing,
            target = function()
                local defaults = BR.profile.defaults
                return defaults ~= nil and defaults.paladinBlessingScope == "self" and "self" or "group"
            end,
        },
        {
            spellID = POWER_WORD_FORTITUDE.auraIDs,
            castBlocked = POWER_WORD_FORTITUDE.castBlocked,
            renewBlocked = POWER_WORD_FORTITUDE.renewBlocked,
            blockerAuras = POWER_WORD_FORTITUDE.blockerAuras,
            key = "stamina",
            name = L["Buff.PowerWordFortitude"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 10938 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = POWER_WORD_FORTITUDE.groupCast,
            chatRequestable = true,
        },
        {
            spellID = { 10958, 10957, 976, 27683 },
            key = "shadowProtection",
            name = L["Buff.ShadowProtection"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 10958 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = { { spellID = 27683, reagent = 17029 } },
            defaultEnabled = false, -- Only fights with shadow damage need it.
            chatRequestable = true,
        },
    },
    ---@type PresenceBuff[]
    presence = {
        {
            spellID = ALL_PALADIN_AURA_IDS,
            key = "paladinAura",
            name = L["Buff.PaladinAura"],
            class = "PALADIN",
            reach = "party",
            icons = {
                spells = { 10293 },
                dynamic = function()
                    local _, castID = WantedPaladinAura()
                    return castID and BR.Icons.GetBuffTexture(castID)
                end,
            },
            overlayText = L["Overlay.NoAura"],
            casterCheck = CheckOwnPaladinAura,
            choiceOrder = PALADIN_AURA_GRID,
            clickMacro = function(spellID)
                local _, castID = WantedPaladinAura()
                return "/cast " .. (BR.GetSpellName(castID or spellID) or "")
            end,
            infoTooltip = { title = L["Tooltip.PaladinDuplicate"], desc = L["Tooltip.PaladinAuraDuplicate.Desc"] },
        },
        -- The target gets the buff from a Soulstone item, so the click uses the stone in
        -- the bags, else creates one.
        {
            spellID = { 20765, 20764, 20763, 20762, 20707 }, -- Soulstone Resurrection, one per rank
            key = "soulstone",
            name = L["Buff.Soulstone"],
            class = "WARLOCK",
            reach = "raid",
            levelRequired = 18, -- Create Soulstone (Minor)
            overlayText = L["Overlay.NoSoulstone"],
            chatRequestable = true,
            readyCheckMode = BR.BuffGateSettings.SoulstoneReadyCheck,
            target = "allyOrSelf", -- solo, a warlock stones itself
            copies = "own",
            castSpellID = CREATE_SOULSTONE,
            castReady = function()
                if BR.GameContext.PLAYER_CLASS ~= "WARLOCK" then
                    return nil
                end
                local defaults = BR.profile.defaults
                if not (defaults and defaults.soulstoneHideCooldown) then
                    return nil
                end
                if CooldownsRestricted() then
                    return false
                end
                return SoulstoneReady()
            end,
            pinnedTarget = function()
                local defaults = BR.profile.defaults
                local pinned = defaults and defaults.soulstonePinnedTarget
                return pinned ~= "" and pinned or nil
            end,
            fallbackRole = "HEALER",
            clickItem = SoulstoneInBags,
        },
    },
    ---@type TargetedBuff[]
    targeted = {
        {
            spellID = FEAR_WARD,
            key = "fearWard",
            name = L["Buff.FearWard"],
            class = "PRIEST",
            overlayText = L["Overlay.NoFearWard"],
            target = "allyOrSelf",
            rangeCheck = "spell",
            defaultEnabled = false,
            castReady = FearWardReady,
        },
        {
            spellID = 1328548,
            key = "oathOfLight",
            target = "allyOrSelf",
            rangeCheck = "spell",
            name = L["Buff.OathOfLight"],
            class = "PALADIN",
            overlayText = L["Overlay.NoOath"],
        },
        {
            spellID = { 9910, 9756, 8914, 1075, 782, 467 },
            key = "thorns",
            name = L["Buff.Thorns"],
            class = "DRUID",
            overlayText = L["Overlay.NoThorns"],
            levelRequired = 6, -- Thorns rank 1
            target = "tankOrSelf",
            copies = "any",
            rangeCheck = "spell",
            targetHint = L["Tooltip.TankHint"],
            chatRequestable = true,
            -- A tank of another class sees the request only when the user turns it on.
            visibilityCondition = function()
                local defaults = BR.profile.defaults
                return BR.GameContext.PLAYER_CLASS == "DRUID" or (defaults ~= nil and defaults.thornsRequest == true)
            end,
            infoTooltip = { title = L["Tooltip.TankTarget"], desc = L["Tooltip.ThornsTank.Desc"] },
        },
    },
    ---@type SelfBuff[]
    self = {
        -- spellID holds the racials for the known-spell gate. Each Skyborne race knows one of them.
        {
            spellID = SKYBORNE_RACIALS,
            buffIdOverride = SKYBORNE_AURAS,
            getExpirationInfo = SkyborneAuraExpiration,
            key = "skyborneAttunement",
            defaultEnabled = false,
            name = L["Buff.SkyborneAttunement"],
            overlayText = L["Overlay.FindLeyline"],
            icons = {
                spells = SKYBORNE_RACIALS,
                dynamic = function()
                    local id = HighestKnownSpell(SKYBORNE_RACIALS)
                    return id and BR.Icons.GetBuffTexture(id)
                end,
            },
        },
        {
            spellID = {
                11735, -- Demon Armor
                11734,
                11733,
                1086,
                706,
                696, -- Demon Skin
                687,
            },
            key = "warlockArmor",
            icons = { spells = { 11735 } },
            name = L["Buff.WarlockArmor"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoArmor"],
        },
        -- One reminder for the whole setup, because the order of the steps matters: a
        -- sacrifice kills the linked demon. The link ends with its demon, so each summon needs a new cast.
        {
            spellID = DEMONIC_SACRIFICE.spellID,
            -- Sacrifice buffs first, so that the expiration check reads the timed buff.
            buffIdOverride = { 18789, 18790, 18791, 18792, SOUL_LINK_AURA },
            key = "demonicSacrifice",
            name = L["Buff.DemonicSacrificeSoulLink"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoSacrifice"],
            overlayTextFn = function()
                return DEMON_SETUP_TEXT[DemonSetupStep() or "sacrifice"]
            end,
            icons = {
                spells = { DEMONIC_SACRIFICE.spellID, SOUL_LINK },
                dynamic = function()
                    local step = DemonSetupStep()
                    if step == "summon" then
                        local demon = PactSummonAction()
                        return demon and demon.icon
                    end
                    return BR.Icons.GetBuffTexture(step == "link" and SOUL_LINK or DEMONIC_SACRIFICE.spellID)
                end,
            },
            requiresSpellID = DEMONIC_SACRIFICE.spellID,
            customCheck = function()
                return DemonSetupStep() ~= nil
            end,
            clickMacro = DemonSetupMacro,
            infoTooltip = { title = L["Tooltip.DemonSetup"], desc = L["Tooltip.DemonSetup.Desc"] },
        },
        {
            spellID = { 11743, 2970, 132 }, -- Detect Greater, normal, Lesser Invisibility
            key = "detectInvisibility",
            name = L["Buff.DetectInvisibility"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoDetectInvisibility"],
            defaultEnabled = false, -- Only fights with invisible enemies need it.
        },
        -- The stance bar stays readable in combat, so this reminder works there.
        {
            key = "druidWrongForm",
            defaultEnabled = false,
            name = L["Buff.DruidForm"],
            class = "DRUID",
            overlayText = L["Overlay.WrongForm"],
            icons = {
                spells = { 5487, 768, 24858 }, -- Bear, Cat, Moonkin
                dynamic = function()
                    local expected = BR.StanceRules.GetExpectedDruidFormID()
                    if expected and expected ~= NO_STANCE then
                        return BR.Icons.GetBuffTexture(expected)
                    end
                    return BR.GameContext.Stances.GetCurrentStanceIcon()
                end,
            },
            -- Any known form enables the click. The caster choice cancels a form.
            castSpellID = { 9634, 5487, 768, 24858 },
            customCheck = function()
                return BR.StanceRules.IsWrongDruidForm()
            end,
            clickMacro = function()
                return StanceMacro(BR.StanceRules.GetExpectedDruidFormID())
            end,
        },
        {
            spellID = ALL_MAGE_ARMOR_IDS,
            key = "mageArmor",
            icons = {
                spells = { 10220 },
                dynamic = function()
                    local castID = PreferredMageArmor()
                    return castID and BR.Icons.GetBuffTexture(castID)
                end,
            },
            name = L["Buff.MageArmor"],
            class = "MAGE",
            overlayText = L["Overlay.NoArmor"],
            clickMacro = function(spellID)
                return "/cast " .. (BR.GetSpellName(PreferredMageArmor() or spellID) or "")
            end,
        },
        {
            spellID = {
                25296, -- Aspect of the Hawk
                14322,
                14321,
                14320,
                14319,
                14318,
                13165,
                13163, -- Aspect of the Monkey
                20190, -- Aspect of the Wild
                20043,
                1299447, -- Aspect of the Beast
                1299446,
                1299445,
                13161,
                5118, -- Aspect of the Cheetah
                13159, -- Aspect of the Pack
            },
            key = "hunterAspect",
            icons = { spells = { 25296 } },
            name = L["Buff.HunterAspect"],
            class = "HUNTER",
            overlayText = L["Overlay.NoAspect"],
        },
        {
            spellID = { 10952, 10951, 1006, 602, 7128, 588 },
            key = "innerFire",
            name = L["Buff.InnerFire"],
            class = "PRIEST",
            overlayText = L["Overlay.NoInnerFire"],
        },
        {
            spellID = 25780,
            key = "righteousFury",
            name = L["Buff.RighteousFury"],
            class = "PALADIN",
            overlayText = L["Overlay.NoRighteousFury"],
            visibilityCondition = RighteousFuryWanted,
            infoTooltip = { title = L["Tooltip.TankOnly"], desc = L["Tooltip.RighteousFuryTank.Desc"] },
        },
        {
            icons = {
                spells = { 8679, 2823 }, -- Instant Poison, Deadly Poison
                dynamic = function()
                    local hand = PoisonTargetHand()
                    local _, spellID = PickPoison(hand and hand.column or "mainHand")
                    return spellID and BR.Icons.GetBuffTexture(spellID)
                end,
            },
            key = "roguePoisons",
            name = L["Buff.RoguePoisons"],
            class = "ROGUE",
            overlayText = L["Overlay.ApplyPoison"],
            requiresSpellID = POISONS_SKILL,
            castSpellID = POISONS_SKILL,
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted
            end,
            customCheck = function()
                return HandMissingPoison() ~= nil
            end,
            getExpirationInfo = PoisonRemaining,
            enchantDuration = 1800, -- seconds
            clickMacro = PoisonMacro,
        },
        -- The stance bar shows Shadowform, and it stays readable in combat.
        {
            key = "shadowform",
            name = L["Buff.Shadowform"],
            class = "PRIEST",
            overlayText = L["Overlay.NoForm"],
            icons = { textures = { 136200 } }, -- spell_shadow_shadowform
            requiresSpellID = BR.SHADOWFORM_SPELL_ID,
            castSpellID = BR.SHADOWFORM_SPELL_ID,
            expiryWarning = "never",
            customCheck = function()
                return not BR.GameContext.Stances.IsShadowFormActive()
            end,
        },
        {
            spellID = { 19312, 19311, 19310, 19309, 19308, 18137 },
            key = "shadowguard",
            name = L["Buff.Shadowguard"],
            class = "PRIEST",
            overlayText = L["Overlay.NoShadowguard"],
            defaultEnabled = false,
        },
        -- Vanilla shamans do not dual-wield, so any imbue on the weapon counts.
        {
            spellID = SHAMAN_IMBUES,
            key = "shamanImbue",
            name = L["Buff.ShamanImbue"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoImbue"],
            enchantID = SHAMAN_IMBUE_ENCHANTS,
            enchantDuration = 3600, -- seconds
            -- An unarmed hand or a fishing pole takes no imbue.
            visibilityCondition = function()
                local subclass = BR.GameContext.Equipment.GetWeaponSubclass(INVSLOT_MAINHAND)
                return subclass ~= nil and subclass ~= FISHING_POLE
            end,
            icons = {
                spells = { 16362, 16342, 16316, 16356 }, -- Windfury, Flametongue, Rockbiter, Frostbrand
                dynamic = function()
                    local id = ShamanImbueCastID()
                    return id and BR.Icons.GetBuffTexture(id)
                end,
            },
            clickMacro = function()
                local id = ShamanImbueCastID()
                return id and ("/cast " .. (BR.GetSpellName(id) or "")) or ""
            end,
        },
        {
            spellID = WARLOCK_STONE_CREATE,
            key = "warlockStone",
            name = L["Buff.WarlockStone"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoStone"],
            -- The enchant set times the expiry warning. customCheck decides what is missing.
            enchantID = WARLOCK_STONE_ENCHANTS,
            enchantDuration = 7200, -- seconds
            visibilityCondition = function()
                return HandHoldsWeapon(INVSLOT_MAINHAND)
            end,
            customCheck = function()
                if not HighestKnownSpell(WARLOCK_STONE_CREATE) then
                    return nil
                end
                local id = BR.GameContext.Weapons.GetImbue(INVSLOT_MAINHAND)
                local picked = PickedStone()
                return not (id and (picked and picked.enchants or WARLOCK_STONE_ENCHANTS)[id])
            end,
            icons = {
                textures = { WARLOCK_STONES[1].icon, WARLOCK_STONES[2].icon },
                dynamic = function()
                    return (ClickStone()).icon
                end,
            },
            clickMacro = WarlockStoneMacro,
        },
        {
            spellID = { 19266, 19265, 19264, 19262, 19261, 2652 },
            key = "touchOfWeakness",
            name = L["Buff.TouchOfWeakness"],
            class = "PRIEST",
            overlayText = L["Overlay.NoTouchOfWeakness"],
            defaultEnabled = false,
        },
        {
            spellID = { 20906, 20905, 19506, 1299348, 1299346 },
            key = "trueshotAura",
            name = L["Buff.TrueshotAura"],
            class = "HUNTER",
            overlayText = L["Overlay.NoAura"],
        },
        -- The stance bar stays readable in combat, so this reminder works there.
        {
            key = "warriorWrongStance",
            defaultEnabled = false,
            name = L["Buff.WarriorStance"],
            class = "WARRIOR",
            overlayText = L["Overlay.WrongStance"],
            icons = {
                spells = { 2457, 71, 2458 }, -- Battle, Defensive, Berserker
                dynamic = function()
                    local current = BR.GameContext.Stances.GetCurrentStanceIcon()
                    if current then
                        return current
                    end
                    local expected = BR.StanceRules.GetExpectedWarriorStanceID()
                    return expected and BR.Icons.GetBuffTexture(expected)
                end,
            },
            castSpellID = 2457, -- Battle Stance: known from level 1
            customCheck = function()
                return BR.StanceRules.IsWrongWarriorStance()
            end,
            clickMacro = function()
                return StanceMacro(BR.StanceRules.GetExpectedWarriorStanceID())
            end,
        },
        {
            spellID = SHAMAN_SHIELDS,
            key = "lightningShield",
            name = L["Buff.WaterLightningShield"],
            class = "SHAMAN",
            icons = {
                spells = { 10432 }, -- Lightning Shield
                dynamic = function()
                    local id = HighestKnownSpell(SHAMAN_SHIELDS)
                    return id and BR.Icons.GetBuffTexture(id)
                end,
            },
            overlayText = L["Overlay.NoShield"],
        },
    },
    ---@type SelfBuff[]
    pet = {
        {
            key = "petPassive",
            name = L["Buff.PetPassive"],
            overlayText = L["Overlay.PassivePet"],
            icons = { textures = { 132311 } },
            customCheck = function()
                return BR.PetHelpers.IsPetOnPassive()
            end,
            combatVisibility = BR.BuffGateSettings.PetPassiveCombat,
        },
        -- A hunter tames the first pet at level 10, where Call Pet is learned.
        {
            key = "hunterPet",
            name = L["Buff.HunterPet"],
            class = "HUNTER",
            overlayText = L["Overlay.NoPet"],
            icons = { textures = { 132161 } }, -- Call Pet
            requiresSpellID = 883,
            groupId = "pets",
            customCheck = function()
                return not UnitExists("pet") or UnitIsDead("pet") or nil
            end,
        },
        {
            key = "warlockPet",
            name = L["Buff.WarlockDemon"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoPet"],
            icons = { textures = { 136218 } }, -- Summon Imp
            requiresSpellID = 688, -- Summon Imp
            petSacrifice = DEMONIC_SACRIFICE,
            suppressedByEntry = "demonicSacrifice",
            groupId = "pets",
            customCheck = function()
                return not UnitExists("pet")
            end,
        },
        {
            key = "warlockWrongPet",
            name = L["Buff.WrongDemon"],
            class = "WARLOCK",
            overlayText = L["Overlay.WrongPet"],
            icons = { textures = { 136217 } }, -- Summon Felhunter
            groupId = "pets",
            -- The setup reminder picks the demons, and a summon can cancel the sacrifice.
            petSacrifice = DEMONIC_SACRIFICE,
            suppressedByEntry = "demonicSacrifice",
            customCheck = function()
                local defaults = BR.profile.defaults
                if defaults and defaults.warlockWrongDemon == false then
                    return false
                end
                return BR.PetHelpers.IsWrongDemonPet()
            end,
            getPetActions = function()
                return BR.PetHelpers.GetDesiredWarlockDemonList()
            end,
        },
    },
    custom = {},
    loadout = {},
    ---@type ConsumableBuff[]
    consumable = {
        {
            spellID = ELIXIR.auras,
            icons = { spells = { 17539, 17538 } }, -- Greater Arcane Elixir, Elixir of the Mongoose
            key = "elixir",
            name = L["Buff.Elixir"],
            overlayText = L["Overlay.NoElixir"],
            consumableCategory = "elixir",
            stackSlots = ELIXIR.stackSlots,
            defaultEnabled = false,
            disabledInCompetitivePvP = true,
        },
        {
            spellID = {
                17626, -- Flask of the Titans
                17627, -- Distilled Wisdom
                17628, -- Supreme Power
                17629, -- Chromatic Resistance
                17624, -- Petrification
            },
            icons = { spells = { 17626, 17627, 17628, 17629 } },
            key = "flask",
            name = L["Buff.Flask"],
            overlayText = L["Overlay.NoFlask"],
            groupId = "flask",
            consumableCategory = "flask",
            disabledInCompetitivePvP = true,
        },
        -- The list holds each aura that a food item gives. Icon 136000 also catches the
        -- older Well Fed auras that no item gives.
        {
            spellID = {
                1248406, -- Well Fed (Stamina)
                1248420, -- Well Fed (Agility)
                1248421, -- Well Fed (Intellect)
                1248422, -- Well Fed (Strength)
                1302064, -- Well Fed (Strength)
                1249519, -- Well Fed (Attack Power)
                1249520, -- Well Fed (Spell Damage)
                1249521, -- Well Fed (Fishing)
                1249523, -- Well Fed (Critical Strike)
                1319310, -- Well Fed (Armor)
                1225779, -- Well Fed (Agility and Stamina)
                1248688, -- Well Fed (movement speed in Westfall)
                1294007, -- Well Fed (movement speed in Hyjal)
                1249907, -- Well Fed (Herbalism, Goldthorn Tea)
                1249926, -- Well Fed (Spirit, smoothies)
                1249927, -- Well Fed (Healing Power, teas)
                19705, -- Well Fed (Stamina and Spirit)
                19706,
                19708,
                19709,
                19710,
                19711,
                25661, -- Increased Stamina (Dirge's Kickin' Chimaerok Chops)
                18191, -- Increased Stamina (Windblossom Berries)
                18125, -- Blessed Sunfruit
                18141, -- Blessed Sunfruit Juice
                15852, -- Dragonbreath Chili
            },
            buffIconID = 136000,
            icons = { textures = { 133943 } },
            key = "food",
            name = L["Buff.Food"],
            overlayText = L["Overlay.NoFood"],
            groupId = "food",
            consumableCategory = "food",
            disabledInCompetitivePvP = true,
        },
        -- A healthstone is unique and has one use. No Soulwell exists.
        {
            itemID = {
                9421, -- Major Healthstone
                19012,
                19013,
                5510, -- Greater Healthstone
                19010,
                19011,
                5509, -- Healthstone
                19008,
                19009,
                5511, -- Lesser Healthstone
                19006,
                19007,
                5512, -- Minor Healthstone
                19004,
                19005,
            },
            key = "healthstone",
            name = L["Buff.Healthstone"],
            casterClass = "WARLOCK",
            overlayText = L["Overlay.NoStone"],
            groupId = "healthstone",
            icons = { textures = { 135230 } },
            freeConsumable = true,
            readyCheckMode = BR.BuffGateSettings.HealthstoneReadyCheck,
            chatRequestable = true,
            clickMacro = function()
                return CastHighestKnownMacro(CREATE_HEALTHSTONE)
            end,
        },
        {
            itemID = {
                8008, -- Mana Ruby
                8007, -- Mana Citrine
                5513, -- Mana Jade
                5514, -- Mana Agate
            },
            key = "manaGem",
            name = L["Buff.ManaGem"],
            casterClass = "MAGE",
            overlayText = L["Overlay.NoGem"],
            icons = { textures = { 134128 } },
            freeConsumable = true,
            readyCheckMode = BR.BuffGateSettings.HealthstoneReadyCheck,
            visibilityCondition = function()
                return BR.GameContext.PLAYER_CLASS == "MAGE" and HighestKnownSpell(CONJURE_MANA_GEM) ~= nil
            end,
            clickMacro = function()
                return CastHighestKnownMacro(CONJURE_MANA_GEM)
            end,
        },
        {
            key = "scroll",
            name = L["Buff.Scroll"],
            overlayText = L["Overlay.UseScroll"],
            infoTooltip = { title = L["Buff.Scroll"], desc = L["Tooltip.Scroll.Desc"] },
            icons = {
                textures = { 134938 },
                dynamic = function()
                    local itemID = PickScroll()
                    return itemID and C_Item.GetItemIconByID(itemID)
                end,
            },
            defaultEnabled = false,
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted
            end,
            customCheck = function()
                return PickScroll() ~= nil
            end,
            tooltipItemID = PickScroll,
            clickMacro = function()
                local itemID = PickScroll()
                return itemID and ("/use item:" .. itemID) or ""
            end,
        },
        -- Create Soulstone has no cooldown, so a stone can wait in the bags while the last one is on a target.
        {
            itemID = SOULSTONE_ITEMS,
            key = "soulstoneItem",
            name = L["Buff.SoulstoneItem"],
            casterClass = "WARLOCK",
            overlayText = L["Overlay.NoSoulstoneInBags"],
            icons = { spells = { 693 } }, -- Create Soulstone (Minor)
            defaultEnabled = false,
            suppressedByEntry = "soulstone", -- the Soulstone click creates a stone too
            visibilityCondition = function()
                return BR.GameContext.PLAYER_CLASS == "WARLOCK" and HighestKnownSpell(CREATE_SOULSTONE) ~= nil
            end,
            clickMacro = function()
                return CastHighestKnownMacro(CREATE_SOULSTONE)
            end,
        },
        {
            checkWeaponEnchant = true,
            enchantDuration = 1800, -- seconds
            key = "weaponBuff",
            name = L["Buff.Weapon"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 134727, 135252 } }, -- Brilliant Wizard Oil, Dense Sharpening Stone
            consumableCategory = "weapon",
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted
            end,
            disabledInCompetitivePvP = true,
        },
        {
            checkWeaponEnchantOH = true,
            enchantDuration = 1800, -- seconds
            key = "weaponBuffOH",
            name = L["Buff.WeaponOH"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 134727, 135252 } }, -- Brilliant Wizard Oil, Dense Sharpening Stone
            consumableCategory = "weapon",
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted and BR.GameContext.Equipment.HasOffHandWeapon()
            end,
            disabledInCompetitivePvP = true,
        },
    },
    ---@type UtilityBuff[]
    utility = {
        {
            key = "camp",
            name = L["Buff.Camp"],
            icons = {
                spells = { CAMP.benefitsID },
                dynamic = function()
                    local stage, kitID = CampStage()
                    -- A nil icon keeps the texture of the previous stage on the frame.
                    if stage == "camp" and kitID then
                        local icon = CAMP_KIT_ICONS[kitID] or C_Item.GetItemIconByID(kitID)
                        CAMP_KIT_ICONS[kitID] = icon
                        return icon
                    end
                    return BR.Icons.GetBuffTexture(CAMP.benefitsID)
                end,
            },
            overlayText = CAMP_SIT_TEXT,
            overlayTextFn = function()
                return CampStage() == "camp" and CAMP_KIT_TEXT or CAMP_SIT_TEXT
            end,
            subChoices = CAMP_ROW,
            clickMacroText = function()
                local stage, kitID = CampStage()
                if stage == "sit" then
                    return CAMP_SIT_MACRO
                end
                return kitID and CAMP_KIT_MACROS[kitID]
            end,
            countdown = CampCountdownEnd,
            customCheck = function(isAuraRestricted)
                return CanRenewCamp(isAuraRestricted) and not BR.Auras.Find("player", CAMP.benefitsID)
            end,
            renewAuraID = CAMP.benefitsID,
            canRenew = CanRenewCamp,
        },
        {
            key = "sleepingBag",
            name = L["Buff.SleepingBag"],
            icons = { textures = { C_Item.GetItemIconByID(SLEEPING_BAG.itemID) or 134400 } }, -- else a question mark
            overlayText = L["Overlay.SleepingBag"],
            infoTooltip = { title = L["Buff.SleepingBag"], desc = L["Tooltip.SleepingBag.Desc"] },
            clickItem = SLEEPING_BAG.itemID,
            countdown = SleepingBagRestEnd,
            customCheck = function(isAuraRestricted)
                return CanPlaceSleepingBag(isAuraRestricted) and not BR.Auras.Find("player", SLEEPING_BAG.auraID)
            end,
            renewAuraID = SLEEPING_BAG.auraID,
            canRenew = CanPlaceSleepingBag,
        },
        -- spellID gives the click overlay a known spell. PreClick replaces it with the pick.
        {
            key = "driveByBuffs",
            defaultEnabled = false, -- The click casts on strangers.
            name = L["Buff.DriveByBuffs"],
            spellID = SINGLE_TARGET_RANKS,
            icons = {
                spells = { 10157, 10938, 9885 },
                dynamic = function()
                    local spellID = BR.DriveBy.Pick()
                    return spellID and BR.Icons.GetBuffTexture(spellID)
                end,
            },
            overlayText = L["Overlay.DriveBy"],
            infoTooltip = { title = L["Buff.DriveByBuffs"], desc = L["Tooltip.DriveBy.Desc"] },
            castUnit = "target",
            subChoices = DRIVE_BY_ROW,
            clickSpell = function()
                return BR.DriveBy.Pick()
            end,
            customCheck = function()
                return BR.DriveBy.Pick() ~= nil
            end,
        },
        {
            key = "lowAmmo",
            name = L["Buff.LowAmmo"],
            icons = {
                textures = { AMMO_ICON_ARROW },
                dynamic = function()
                    return AmmoWeaponSubclass() == 3 and AMMO_ICON_BULLET or AMMO_ICON_ARROW -- 3 = Gun
                end,
            },
            overlayText = AMMO_TEXT,
            overlayTextFn = function()
                local subclass = AmmoWeaponSubclass()
                if not subclass then
                    return AMMO_TEXT
                end
                -- Enough other ammo in the bags: a swap fixes it, not a vendor.
                local shots, total = AmmoShots(subclass)
                if total - shots >= AmmoThreshold() or (shots == 0 and total > 0) then
                    return AMMO_EQUIP_TEXT
                end
                return AMMO_LABEL .. "\n" .. shots
            end,
            customCheck = function()
                local subclass = AmmoWeaponSubclass()
                if not subclass then
                    return false
                end
                return AmmoShots(subclass) < AmmoThreshold()
            end,
            combatVisibility = "hideInCombat",
        },
        {
            key = "lowReagents",
            name = L["Buff.LowReagents"],
            icons = {
                textures = { DefaultReagentIcon() },
                dynamic = function()
                    local reagent = BR.Reagents.Low()
                    return reagent and reagent.icon
                end,
            },
            overlayText = REAGENTS_TEXT,
            overlayTextFn = function()
                local _, count = BR.Reagents.Low()
                return count and (REAGENT_LABEL .. "\n" .. count) or REAGENTS_TEXT
            end,
            tooltipItemID = function()
                local reagent = BR.Reagents.Low()
                return reagent and reagent.item
            end,
            tooltipLines = function(tooltip)
                BR.Reagents.AddTooltipLines(tooltip)
            end,
            customCheck = function()
                local defaults = BR.profile.defaults
                local restedOnly = not defaults or defaults.reagentRestedOnly ~= false
                local dropWarning = not defaults or defaults.reagentDropWarning ~= false
                if
                    restedOnly
                    and not BR.GameContext.IsResting()
                    and not (dropWarning and BR.Reagents.IsWindowOpen())
                then
                    return false
                end
                return BR.Reagents.Low() ~= nil
            end,
            combatVisibility = "hideInCombat",
        },
        {
            key = "repairGear",
            defaultEnabled = false,
            name = L["Buff.RepairGear"],
            icons = { textures = { 136241 } }, -- Trade_BlackSmithing
            overlayText = L["Overlay.Repair"],
            -- floor, not round: 84.9% must never read as the 85% threshold it crossed.
            overlayTextFn = function()
                return REPAIR_LABEL .. "\n" .. floor(BR.GameContext.Equipment.GetLowestDurability() * 100) .. "%"
            end,
            customCheck = function()
                return BR.GameContext.Equipment.GetLowestDurability()
                    < (BR.Config.Get("defaults.repairThreshold", 20) / 100)
            end,
            combatVisibility = BR.BuffGateSettings.RepairCombat,
        },
        {
            key = "tracking",
            name = L["Buff.Tracking"],
            spellID = TRACKING_SPELL_IDS,
            icons = {
                spells = { 2383, 2580, 1494 },
                dynamic = function()
                    local spellID = BR.Tracking.Pick()
                    return spellID and BR.Icons.GetBuffTexture(spellID)
                end,
            },
            overlayText = L["Overlay.NoTracking"],
            subChoices = TRACKING_ROW,
            clickSpell = function()
                return BR.Tracking.Pick()
            end,
            customCheck = function()
                return BR.Tracking.Pick() ~= nil and not BR.GameContext.Spells.IsTrackingActive()
            end,
            combatVisibility = "hideInCombat",
        },
    },
}

-- The happiness reminder exists only on a client with pet happiness.
if C_PetInfo and C_PetInfo.GetPetHappiness then
    table.insert(BUFF_TABLES.pet, 1, PET_HAPPINESS)
end

---@type BuffData
BR.BuffData = {
    buffTables = BUFF_TABLES,
    dkRuneforges = {},
    instanceContent = INSTANCE_CONTENT,
    petSpells = PET_SPELLS,
    stanceRules = STANCE_RULES,
    poisonDefaults = DEFAULT_POISON_PREFERENCES,
    poisonColumns = POISON_COLUMNS,
    repairSources = { mounts = {}, items = {} },
    isRestingInBag = IsRestingInBag,
}
