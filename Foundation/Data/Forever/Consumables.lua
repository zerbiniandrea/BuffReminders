local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end
local L = BR.L

-- The food list holds every food of any level that gives a food buff.
-- Dragonbreath Chili is absent: its aura stacks with Well Fed.
---@type table<string, table<number, ConsumableItemInfo|boolean>>
local ITEMS = {
    food = {
        [724] = { label = L["Label.Strength"] }, -- Goretusk Liver Pie
        [733] = { label = L["Label.Speed"] }, -- Westfall Stew
        [787] = { label = L["Label.AttackPower"] }, -- Slitherskin Mackerel
        [1017] = { label = L["Label.Agility"] }, -- Seasoned Wolf Kabob
        [1082] = { label = L["Label.Intellect"] }, -- Redridge Goulash
        [2680] = { label = L["Label.Agility"] }, -- Spiced Wolf Meat
        [2681] = { label = L["Label.Strength"] }, -- Roasted Boar Meat
        [2682] = { label = L["Label.Intellect"] }, -- Cooked Crab Claw
        [2683] = { label = L["Label.Intellect"] }, -- Crab Cake
        [2684] = { label = L["Label.Agility"] }, -- Coyote Steak
        [2685] = { label = L["Label.Strength"] }, -- Succulent Pork Ribs
        [2687] = { label = L["Label.Strength"] }, -- Dry Pork Ribs
        [2888] = { label = L["Label.Strength"] }, -- Beer Basted Boar Ribs
        [3220] = { label = L["Label.Strength"] }, -- Blood Sausage
        [3662] = { label = L["Label.Agility"] }, -- Crocolisk Steak
        [3663] = { label = L["Label.Stamina"] }, -- Murloc Fin Soup
        [3664] = { label = L["Label.Agility"] }, -- Crocolisk Gumbo
        [3665] = { label = L["Label.Stamina"] }, -- Curiously Tasty Omelet
        [3666] = { label = L["Label.Stamina"] }, -- Gooey Spider Cake
        [3726] = { label = L["Label.Strength"] }, -- Big Bear Steak
        [3727] = { label = L["Label.Agility"] }, -- Hot Lion Chops
        [3728] = { label = L["Label.Agility"] }, -- Tasty Lion Steak
        [3729] = { label = L["Label.Stamina"] }, -- Soothing Turtle Bisque
        [4457] = { label = L["Label.Intellect"] }, -- Barbecued Buzzard Wing
        [4592] = { label = L["Label.AttackPower"] }, -- Longjaw Mud Snapper
        [4593] = { label = L["Label.Fishing"] }, -- Bristle Whisker Catfish
        [4594] = { label = L["Label.Fishing"] }, -- Rockscale Cod
        [5095] = { label = L["Label.SpellPower"] }, -- Rainbow Fin Albacore
        [5472] = { label = L["Label.Stamina"] }, -- Kaldorei Spider Kabob
        [5474] = { label = L["Label.Stamina"] }, -- Roasted Kodo Meat
        [5476] = { label = L["Label.Fishing"] }, -- Fillet of Frenzy
        [5477] = { label = L["Label.Intellect"] }, -- Strider Stew
        [5479] = { label = L["Label.Stamina"] }, -- Crispy Lizard Tail
        [5480] = { label = L["Label.Strength"] }, -- Lean Venison
        [5525] = { label = L["Label.Stamina"] }, -- Boiled Clams
        [5526] = { label = L["Label.Stamina"] }, -- Clam Chowder
        [5527] = { label = L["Label.Stamina"] }, -- Goblin Deviled Clams
        [6038] = { label = L["Label.Stamina"] }, -- Giant Clam Scorcho
        [6290] = { label = L["Label.AttackPower"] }, -- Brilliant Smallfish
        [6316] = { label = L["Label.Fishing"] }, -- Loch Frenzy Delight
        [6887] = { label = L["Label.SpellPower"] }, -- Spotted Yellowtail
        [6888] = { label = L["Label.Stamina"] }, -- Herb Baked Egg
        [6890] = { label = L["Label.Strength"] }, -- Smoked Bear Meat
        [7806] = { label = L["Label.StaminaSpirit"] }, -- Lollipop
        [7807] = { label = L["Label.StaminaSpirit"] }, -- Candy Bar
        [7808] = { label = L["Label.StaminaSpirit"] }, -- Chocolate Square
        [8364] = { label = L["Label.AttackPower"] }, -- Mithril Head Trout
        [8957] = { label = L["Label.Fishing"] }, -- Spinefin Halibut
        [10841] = { label = L["Label.Herbalism"] }, -- Goldthorn Tea
        [11584] = { label = L["Label.StaminaSpirit"] }, -- Cactus Apple Surprise
        [11950] = { label = L["Label.Stamina"] }, -- Windblossom Berries
        [12209] = { label = L["Label.Agility"] }, -- Lean Wolf Steak
        [12210] = { label = L["Label.Intellect"] }, -- Roast Raptor
        [12212] = { label = L["Label.Agility"] }, -- Jungle Stew
        [12213] = { label = L["Label.Stamina"] }, -- Carrion Surprise
        [12214] = { label = L["Label.Stamina"] }, -- Mystery Stew
        [12215] = { label = L["Label.Stamina"] }, -- Heavy Kodo Stew
        [12216] = { label = L["Label.Intellect"] }, -- Spiced Chili Crab
        [12218] = { label = L["Label.Stamina"] }, -- Monster Omelet
        [12224] = { label = L["Label.Intellect"] }, -- Crispy Bat Wing
        [13810] = { label = L["Label.Strength"] }, -- Blessed Sunfruit
        [13813] = { label = L["Label.Spirit"] }, -- Blessed Sunfruit Juice
        [13851] = { label = L["Label.Agility"] }, -- Hot Wolf Ribs
        [13927] = { label = L["Label.AttackPower"] }, -- Cooked Glossy Mightfish
        [13928] = { label = L["Label.Crit"] }, -- Grilled Squid
        [13929] = { label = L["Label.Crit"] }, -- Hot Smoked Bass
        [13930] = { label = L["Label.Fishing"] }, -- Filet of Redgill
        [13931] = { label = L["Label.SpellPower"] }, -- Nightfin Soup
        [13932] = { label = L["Label.AttackPower"] }, -- Poached Sunscale Salmon
        [13933] = { label = L["Label.SpellPower"] }, -- Lobster Stew
        [13934] = { label = L["Label.AttackPower"] }, -- Mightfish Steak
        [13935] = { label = L["Label.SpellPower"] }, -- Baked Salmon
        [16766] = { label = L["Label.Stamina"] }, -- Undermine Clam Chowder
        [16971] = { label = L["Label.StaminaSpirit"] }, -- Clamlette Surprise
        [17197] = { label = L["Label.StaminaSpirit"] }, -- Gingerbread Cookie
        [17198] = { label = L["Label.StaminaSpirit"] }, -- Egg Nog
        [17222] = { label = L["Label.Stamina"] }, -- Spider Sausage
        [18045] = { label = L["Label.Agility"] }, -- Tender Wolf Steak
        [18254] = { label = L["Label.Intellect"] }, -- Runn Tum Tuber Surprise
        [20074] = { label = L["Label.Agility"] }, -- Heavy Crocolisk Stew
        [20452] = { label = L["Label.Strength"] }, -- Smoked Desert Dumplings
        [20516] = { label = L["Label.StaminaSpirit"] }, -- Bobbing Apple
        [21023] = { label = L["Label.Stamina"] }, -- Dirge's Kickin' Chimaerok Chops
        [21072] = { label = L["Label.SpellPower"] }, -- Smoked Sagefish
        [21217] = { label = L["Label.SpellPower"] }, -- Sagefish Delight
        [21254] = { label = L["Label.StaminaSpirit"] }, -- Winter Veil Cookie
        [206177] = { label = L["Label.StaminaSpirit"] }, -- Pine Nut Butter
        [232436] = { label = L["Label.SpellPower"] }, -- Darkclaw Bisque
        [232438] = { label = L["Label.Healing"] }, -- Smoked Redgill
        [238637] = { label = L["Label.StaminaStr"] }, -- Prowler Steak
        [238638] = { label = L["Label.StaminaAgi"] }, -- Filet o' Flank
        [238639] = { label = L["Label.SpellPower"] }, -- Sunrise Omelette
        [249865] = { label = L["Label.Healing"] }, -- Peace Tea
        [249866] = { label = L["Label.Healing"] }, -- Royal Tea
        [249867] = { label = L["Label.Healing"] }, -- Root Tea
        [249868] = { label = L["Label.Healing"] }, -- Triage Tea
        [249869] = { label = L["Label.Healing"] }, -- Sunny Tea
        [249870] = { label = L["Label.Healing"] }, -- Sage's Tea
        [249871] = { label = L["Label.Spirit"] }, -- Venomous Smoothie
        [249872] = { label = L["Label.Spirit"] }, -- Slimy Smoothie
        [249873] = { label = L["Label.Spirit"] }, -- Mrrggl Smrrthle
        [249874] = { label = L["Label.Spirit"] }, -- Calcified Smoothie
        [249875] = { label = L["Label.Spirit"] }, -- Spicy Smoothie
        [249876] = { label = L["Label.Spirit"] }, -- Wicked Smoothie
        [250065] = { label = L["Label.Strength"] }, -- Savory Stag Sliders
        [250066] = { label = L["Label.Intellect"] }, -- Soaring Pamplona
        [250067] = { label = L["Label.Intellect"] }, -- Bat Hachee
        [250068] = { label = L["Label.Stamina"] }, -- Savory Turtle Stew
        [250069] = { label = L["Label.Agility"] }, -- Flank au Poivre
        [250070] = { label = L["Label.Strength"] }, -- Bear Bruscitti
        [250071] = { label = L["Label.Strength"] }, -- Steaming Stag Steak
        [250072] = { label = L["Label.Agility"] }, -- Swiftstrike Steak
        [250073] = { label = L["Label.Intellect"] }, -- Raging Raptor Ribs
        [250074] = { label = L["Label.Strength"] }, -- Bear Brisket
        [250075] = { label = L["Label.Intellect"] }, -- Prehistoric Pulled Raptor
        [250076] = { label = L["Label.Intellect"] }, -- Raptor Rouladen
        [250077] = { label = L["Label.Intellect"] }, -- Twice-Spiced Raptor Slice
        [250078] = { label = L["Label.Stamina"] }, -- Giant Scrambled Eggs
        [250079] = { label = L["Label.Intellect"] }, -- Tasty Raptor Bites
        [250080] = { label = L["Label.Stamina"] }, -- Breakfast Omelette
        [250081] = { label = L["Label.Stamina"] }, -- Clam Linguine
        [263509] = { label = L["Label.Stamina"] }, -- Skywall Souffle
        [263512] = { label = L["Label.Intellect"] }, -- Pincer Bites
        [267341] = { label = L["Label.Speed"] }, -- Sweetpaw Jam
        [268912] = { label = L["Label.Stamina"] }, -- Expiring Crab Cake
        [268913] = { label = L["Label.Stamina"] }, -- Expiring Crocolisk Steak
        [274971] = { label = L["Label.SpellPower"] }, -- Briny Seafood Stew
        [274976] = { label = L["Label.Strength"] }, -- Plain Ol' Paletusk
        [286152] = { label = L["Label.Armor"] }, -- Plated Armorfish
        [287973] = { label = L["Label.Agility"] }, -- Tender Wolf Steak
        [287974] = { label = L["Label.Crit"] }, -- Grilled Squid
    },
    -- Flask of Petrification is absent: a click must never petrify the player.
    flask = {
        [13510] = { label = L["Label.Health"] }, -- Flask of the Titans
        [13511] = { label = L["Label.Mana"], beneficiaries = "intellect" }, -- Flask of Distilled Wisdom
        [13512] = { label = L["Label.SpellPower"], beneficiaries = "intellect" }, -- Flask of Supreme Power
        [13513] = { label = L["Label.Resistance"] }, -- Flask of Chromatic Resistance
        [274273] = { label = L["Label.Hit"] }, -- Flask of Natural Accuracy
        [274274] = { label = L["Label.Crit"] }, -- Flask of Natural Aggression
        [274275] = { label = L["Label.Expertise"] }, -- Flask of Natural Precision
        [274276] = { label = L["Label.Haste"] }, -- Flask of Natural Swiftness
    },
    weapon = {
        -- Sharpening stones. Elemental and Consecrated fit any melee weapon.
        [2862] = { weaponClass = "edged" }, -- Rough Sharpening Stone
        [2863] = { weaponClass = "edged" }, -- Coarse Sharpening Stone
        [2871] = { weaponClass = "edged" }, -- Heavy Sharpening Stone
        [7964] = { weaponClass = "edged" }, -- Solid Sharpening Stone
        [12404] = { weaponClass = "edged" }, -- Dense Sharpening Stone
        [18262] = true, -- Elemental Sharpening Stone
        [23122] = true, -- Consecrated Sharpening Stone
        -- Weightstones
        [3239] = { weaponClass = "blunt" }, -- Rough Weightstone
        [3240] = { weaponClass = "blunt" }, -- Coarse Weightstone
        [3241] = { weaponClass = "blunt" }, -- Heavy Weightstone
        [7965] = { weaponClass = "blunt" }, -- Solid Weightstone
        [12643] = { weaponClass = "blunt" }, -- Dense Weightstone
        -- Oils
        [20744] = { beneficiaries = "intellect" }, -- Minor Wizard Oil
        [20746] = { beneficiaries = "intellect" }, -- Lesser Wizard Oil
        [20750] = { beneficiaries = "intellect" }, -- Wizard Oil
        [20749] = { beneficiaries = "intellect" }, -- Brilliant Wizard Oil
        [23123] = { beneficiaries = "intellect" }, -- Blessed Wizard Oil
        [20745] = { beneficiaries = "intellect" }, -- Minor Mana Oil
        [20747] = { beneficiaries = "intellect" }, -- Lesser Mana Oil
        [20748] = { beneficiaries = "intellect" }, -- Brilliant Mana Oil
        [3824] = true, -- Shadow Oil
        [3829] = true, -- Frost Oil
    },
}

---@alias RankedItem { [1]: number, [2]: string, [3]?: BeneficiaryKey } Item ID, stat label, beneficiaries

-- Highest item level first. The Bloodkelp elixirs come last: dodge and resistance suit few fights.
-- An elixir with no beneficiaries key helps every class through at least one stat.
---@type RankedItem[]
local ELIXIRS_BEST_FIRST = {
    { 20004, L["Label.HealthRegen"] }, -- Major Troll's Blood Elixir
    { 13454, L["Label.SpellPower"], "intellect" }, -- Greater Arcane Elixir
    { 13452, L["Label.AgilityCrit"] }, -- Elixir of the Mongoose
    { 13453, L["Label.StaminaStr"] }, -- Elixir of Brute Force
    { 250328, L["Label.AgilityIntellect"] }, -- Elixir of Cunning
    { 250329, L["Label.HealthArmor"] }, -- Elixir of the Phalanx
    { 250333, L["Label.Healing"], "intellect" }, -- Greater Cleric's Elixir
    { 250335, L["Label.Health"] }, -- Elixir of Greater Fortitude
    { 250336, L["Label.Regeneration"] }, -- Elixir of Wicked Regeneration
    { 250337, L["Label.IntellectCrit"] }, -- Elixir of the Owl
    { 250338, L["Label.SpiritCrit"] }, -- Elixir of Sages
    { 250341, L["Label.ManaRegen"], "intellect" }, -- Greater Mageblood Elixir
    { 250343, L["Label.Nature"], "intellect" }, -- Elixir of Nature Power
    { 250347, L["Label.Spirit"], "spirit" }, -- Elixir of Greater Spirit
    { 250348, L["Label.SpiritCrit"] }, -- Elixir of the Whale
    { 250350, L["Label.StrengthAgility"], "attackPower" }, -- Elixir of Ferocity
    { 250351, L["Label.StrengthCrit"] }, -- Elixir of the Grizzly
    { 13445, L["Label.Armor"] }, -- Elixir of Greater Defense
    { 9264, L["Label.Shadow"], "intellect" }, -- Elixir of Shadow Power
    { 20007, L["Label.ManaRegen"], "intellect" }, -- Mageblood Elixir
    { 21546, L["Label.Holy"], "intellect" }, -- Elixir of Holy Power
    { 9187, L["Label.Agility"], "attackPower" }, -- Elixir of Greater Agility
    { 9206, L["Label.Strength"], "attackPower" }, -- Elixir of Greater Strength
    { 9155, L["Label.SpellPower"], "intellect" }, -- Arcane Elixir
    { 9179, L["Label.Intellect"], "intellect" }, -- Elixir of Greater Intellect
    { 250332, L["Label.Healing"], "intellect" }, -- Cleric's Elixir
    { 250334, L["Label.Health"] }, -- Elixir of Fortitude
    { 250346, L["Label.Spirit"], "spirit" }, -- Elixir of Spirit
    { 250349, L["Label.Strength"], "attackPower" }, -- Elixir of Strength
    { 250354, L["Label.Intellect"], "intellect" }, -- Elixir of Intellect
    { 13447, L["Label.IntellectSpirit"], "intellect" }, -- Elixir of the Sages
    { 8951, L["Label.Armor"] }, -- Elixir of Defense
    { 17708, L["Label.Frost"], "intellect" }, -- Elixir of Frost Power
    { 217398, L["Label.SpellPower"], "intellect" }, -- Lesser Arcane Elixir
    { 8949, L["Label.Agility"], "attackPower" }, -- Elixir of Agility
    { 3826, L["Label.HealthRegen"] }, -- Troll's Blood Elixir
    { 3825, L["Label.Health"] }, -- Elixir of Lesser Fortitude
    { 3391, L["Label.Strength"], "attackPower" }, -- Elixir of Ogre Strength
    { 3390, L["Label.Agility"], "attackPower" }, -- Elixir of Lesser Agility
    { 6373, L["Label.Fire"], "intellect" }, -- Elixir of Fire Power
    { 3389, L["Label.Armor"] }, -- Elixir of Lesser Defense
    { 3388, L["Label.HealthRegen"] }, -- Lesser Troll's Blood Elixir
    { 250331, L["Label.Healing"], "intellect" }, -- Lesser Cleric's Elixir
    { 250340, L["Label.ManaRegen"], "intellect" }, -- Lesser Mageblood Elixir
    { 250342, L["Label.SpellPower"], "intellect" }, -- Lesser Arcane Elixir
    { 250345, L["Label.Spirit"], "spirit" }, -- Elixir of Lesser Spirit
    { 250353, L["Label.Intellect"], "intellect" }, -- Elixir of Lesser Intellect
    { 3383, L["Label.Intellect"], "intellect" }, -- Elixir of Wisdom
    { 2457, L["Label.Agility"], "attackPower" }, -- Elixir of Minor Agility
    { 2458, L["Label.Health"] }, -- Elixir of Minor Fortitude
    { 3382, L["Label.HealthRegen"] }, -- Minor Troll's Blood Elixir
    { 2454, L["Label.Strength"], "attackPower" }, -- Elixir of Minor Strength
    { 5997, L["Label.Armor"] }, -- Elixir of Minor Defense
    { 247754, L["Label.SpellPower"], "intellect" }, -- Minor Arcane Elixir
    { 247755, L["Label.WeaponDamage"], "attackPower" }, -- Elixir of Minor Force
    { 250330, L["Label.Healing"], "intellect" }, -- Minor Cleric's Elixir
    { 250339, L["Label.ManaRegen"], "intellect" }, -- Minor Mageblood Elixir
    { 250344, L["Label.Spirit"], "spirit" }, -- Elixir of Minor Spirit
    { 22192, L["Label.Dodge"] }, -- Bloodkelp Elixir of Dodging
    { 22193, L["Label.Resistance"] }, -- Bloodkelp Elixir of Resistance
}

---@param bestFirst RankedItem[]
---@return table<number, ConsumableItemInfo>
local function RankItems(bestFirst)
    local items = {}
    for rank, entry in ipairs(bestFirst) do
        items[entry[1]] = { priority = rank, label = entry[2], beneficiaries = entry[3] }
    end
    return items
end

ITEMS.elixir = RankItems(ELIXIRS_BEST_FIRST)

---@type RankedItem[]
local MISC_BEST_FIRST = {
    { 20079, L["Label.StaminaSpirit"] }, -- Spirit of Zanza
    { 12451, L["Label.Strength"], "attackPower" }, -- Juju Power
    { 12460, L["Label.AttackPower"], "attackPower" }, -- Juju Might
    { 12820, L["Label.AttackPower"], "attackPower" }, -- Winterfall Firewater
    { 246948, L["Label.AttackPower"], "attackPower" }, -- Distilled Firewater
    { 9088, L["Label.Resistance"] }, -- Gift of Arthas
    { 21151, L["Label.Stamina"] }, -- Rumsey Rum Black Label
    { 21114, L["Label.Stamina"] }, -- Rumsey Rum Dark
    { 287972, L["Label.Stamina"] }, -- Rumsey Rum Dark
    { 17048, L["Label.Stamina"] }, -- Rumsey Rum
    { 18269, L["Label.Stamina"] }, -- Gordok Green Grog
    { 20709, L["Label.Stamina"] }, -- Rumsey Rum Light
}
ITEMS.misc = RankItems(MISC_BEST_FIRST)

-- Petrification is a short stun shield, not the flask that the player runs.
local UNREMEMBERED_FLASKS = {
    [13506] = true, -- Flask of Petrification
}

---@type ConsumableData
BR.ConsumableData = {
    items = ITEMS,
    unrememberedFlasks = UNREMEMBERED_FLASKS,
    badgeColors = {},
    previewItems = {
        flask = {
            { itemID = 13510, count = 2, icon = 134842, statLabel = L["Label.Health"] }, -- Flask of the Titans
            { itemID = 13511, count = 1, icon = 134877, statLabel = L["Label.Mana"] }, -- Flask of Distilled Wisdom
            { itemID = 13512, count = 3, icon = 134821, statLabel = L["Label.SpellPower"] }, -- Flask of Supreme Power
        },
        food = {
            { itemID = 13931, count = 6, icon = 132804, statLabel = L["Label.SpellPower"] }, -- Nightfin Soup
            { itemID = 20452, count = 4, icon = 134020, statLabel = L["Label.Strength"] }, -- Smoked Desert Dumplings
        },
        weapon = {
            { itemID = 12404, count = 2, icon = 135252 }, -- Dense Sharpening Stone
        },
    },
    features = { itemVariants = false, delveFood = false, legacyItems = false, placedItems = false },
}
