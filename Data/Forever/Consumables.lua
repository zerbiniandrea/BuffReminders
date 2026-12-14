local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- The food list holds every food of any level that gives a food buff.
-- Dragonbreath Chili is absent: its aura stacks with Well Fed.
---@type table<string, table<number, ConsumableItemInfo|boolean>>
local ITEMS = {
    food = {
        [724] = true, -- Goretusk Liver Pie
        [733] = true, -- Westfall Stew
        [787] = true, -- Slitherskin Mackerel
        [1017] = true, -- Seasoned Wolf Kabob
        [1082] = true, -- Redridge Goulash
        [2680] = true, -- Spiced Wolf Meat
        [2681] = true, -- Roasted Boar Meat
        [2682] = true, -- Cooked Crab Claw
        [2683] = true, -- Crab Cake
        [2684] = true, -- Coyote Steak
        [2685] = true, -- Succulent Pork Ribs
        [2687] = true, -- Dry Pork Ribs
        [2888] = true, -- Beer Basted Boar Ribs
        [3220] = true, -- Blood Sausage
        [3662] = true, -- Crocolisk Steak
        [3663] = true, -- Murloc Fin Soup
        [3664] = true, -- Crocolisk Gumbo
        [3665] = true, -- Curiously Tasty Omelet
        [3666] = true, -- Gooey Spider Cake
        [3726] = true, -- Big Bear Steak
        [3727] = true, -- Hot Lion Chops
        [3728] = true, -- Tasty Lion Steak
        [3729] = true, -- Soothing Turtle Bisque
        [4457] = true, -- Barbecued Buzzard Wing
        [4592] = true, -- Longjaw Mud Snapper
        [4593] = true, -- Bristle Whisker Catfish
        [4594] = true, -- Rockscale Cod
        [5095] = true, -- Rainbow Fin Albacore
        [5472] = true, -- Kaldorei Spider Kabob
        [5474] = true, -- Roasted Kodo Meat
        [5476] = true, -- Fillet of Frenzy
        [5477] = true, -- Strider Stew
        [5479] = true, -- Crispy Lizard Tail
        [5480] = true, -- Lean Venison
        [5525] = true, -- Boiled Clams
        [5526] = true, -- Clam Chowder
        [5527] = true, -- Goblin Deviled Clams
        [6038] = true, -- Giant Clam Scorcho
        [6290] = true, -- Brilliant Smallfish
        [6316] = true, -- Loch Frenzy Delight
        [6887] = true, -- Spotted Yellowtail
        [6888] = true, -- Herb Baked Egg
        [6890] = true, -- Smoked Bear Meat
        [7806] = true, -- Lollipop
        [7807] = true, -- Candy Bar
        [7808] = true, -- Chocolate Square
        [8364] = true, -- Mithril Head Trout
        [8957] = true, -- Spinefin Halibut
        [10841] = true, -- Goldthorn Tea
        [11584] = true, -- Cactus Apple Surprise
        [11950] = true, -- Windblossom Berries
        [12209] = true, -- Lean Wolf Steak
        [12210] = true, -- Roast Raptor
        [12212] = true, -- Jungle Stew
        [12213] = true, -- Carrion Surprise
        [12214] = true, -- Mystery Stew
        [12215] = true, -- Heavy Kodo Stew
        [12216] = true, -- Spiced Chili Crab
        [12218] = true, -- Monster Omelet
        [12224] = true, -- Crispy Bat Wing
        [13810] = true, -- Blessed Sunfruit
        [13813] = true, -- Blessed Sunfruit Juice
        [13851] = true, -- Hot Wolf Ribs
        [13927] = true, -- Cooked Glossy Mightfish
        [13928] = true, -- Grilled Squid
        [13929] = true, -- Hot Smoked Bass
        [13930] = true, -- Filet of Redgill
        [13931] = true, -- Nightfin Soup
        [13932] = true, -- Poached Sunscale Salmon
        [13933] = true, -- Lobster Stew
        [13934] = true, -- Mightfish Steak
        [13935] = true, -- Baked Salmon
        [16766] = true, -- Undermine Clam Chowder
        [16971] = true, -- Clamlette Surprise
        [17197] = true, -- Gingerbread Cookie
        [17198] = true, -- Egg Nog
        [17222] = true, -- Spider Sausage
        [18045] = true, -- Tender Wolf Steak
        [18254] = true, -- Runn Tum Tuber Surprise
        [20074] = true, -- Heavy Crocolisk Stew
        [20452] = true, -- Smoked Desert Dumplings
        [21023] = true, -- Dirge's Kickin' Chimaerok Chops
        [21072] = true, -- Smoked Sagefish
        [21217] = true, -- Sagefish Delight
        [206177] = true, -- Pine Nut Butter
        [238638] = true, -- Filet o' Flank
        [249865] = true, -- Peace Tea
        [249866] = true, -- Royal Tea
        [249867] = true, -- Root Tea
        [249868] = true, -- Triage Tea
        [249869] = true, -- Sunny Tea
        [249870] = true, -- Sage's Tea
        [249871] = true, -- Venomous Smoothie
        [249872] = true, -- Slimy Smoothie
        [249873] = true, -- Mrrggl Smrrthle
        [249874] = true, -- Calcified Smoothie
        [249875] = true, -- Spicy Smoothie
        [249876] = true, -- Wicked Smoothie
        [250065] = true, -- Savory Stag Sliders
        [250066] = true, -- Soaring Pamplona
        [250067] = true, -- Bat Hachee
        [250068] = true, -- Savory Turtle Stew
        [250069] = true, -- Flank au Poivre
        [250070] = true, -- Bear Bruscitti
        [250071] = true, -- Steaming Stag Steak
        [250072] = true, -- Swiftstrike Steak
        [250073] = true, -- Raging Raptor Ribs
        [250074] = true, -- Bear Brisket
        [250075] = true, -- Prehistoric Pulled Raptor
        [250076] = true, -- Raptor Rouladen
        [250077] = true, -- Twice-Spiced Raptor Slice
        [250078] = true, -- Giant Scrambled Eggs
        [250079] = true, -- Tasty Raptor Bites
        [250080] = true, -- Breakfast Omelette
        [250081] = true, -- Clam Linguine
        [263509] = true, -- Skywall Souffle
        [263512] = true, -- Pincer Bites
        [267341] = true, -- Sweetpaw Jam
        [268912] = true, -- Expiring Crab Cake
        [268913] = true, -- Expiring Crocolisk Steak
        [274971] = true, -- Briny Seafood Stew
        [274976] = true, -- Plain Ol' Paletusk
        [286152] = true, -- Plated Armorfish
        [287973] = true, -- Tender Wolf Steak
        [287974] = true, -- Grilled Squid
    },
    -- Flask of Petrification is absent: a click must never petrify the player.
    flask = {
        [13510] = true, -- Flask of the Titans
        [13511] = true, -- Flask of Distilled Wisdom
        [13512] = true, -- Flask of Supreme Power
        [13513] = true, -- Flask of Chromatic Resistance
        [274273] = true, -- Flask of Natural Accuracy
        [274274] = true, -- Flask of Natural Aggression
        [274275] = true, -- Flask of Natural Precision
        [274276] = true, -- Flask of Natural Swiftness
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
        [20744] = true, -- Minor Wizard Oil
        [20746] = true, -- Lesser Wizard Oil
        [20750] = true, -- Wizard Oil
        [20749] = true, -- Brilliant Wizard Oil
        [23123] = true, -- Blessed Wizard Oil
        [20745] = true, -- Minor Mana Oil
        [20747] = true, -- Lesser Mana Oil
        [20748] = true, -- Brilliant Mana Oil
        [3824] = true, -- Shadow Oil
        [3829] = true, -- Frost Oil
    },
}

-- Highest item level first. The Bloodkelp elixirs come last: dodge and resistance suit few fights.
-- An elixir with no beneficiaries key helps every class through at least one stat.
---@type { [1]: number, [2]?: BeneficiaryKey }[]
local ELIXIRS_BEST_FIRST = {
    { 20004 }, -- Major Troll's Blood Elixir
    { 13454, "intellect" }, -- Greater Arcane Elixir
    { 13452 }, -- Elixir of the Mongoose
    { 13453 }, -- Elixir of Brute Force
    { 250328 }, -- Elixir of Cunning
    { 250329 }, -- Elixir of the Phalanx
    { 250333, "intellect" }, -- Greater Cleric's Elixir
    { 250335 }, -- Elixir of Greater Fortitude
    { 250336 }, -- Elixir of Wicked Regeneration
    { 250337 }, -- Elixir of the Owl
    { 250338 }, -- Elixir of Sages
    { 250341, "intellect" }, -- Greater Mageblood Elixir
    { 250343, "intellect" }, -- Elixir of Nature Power
    { 250347, "spirit" }, -- Elixir of Greater Spirit
    { 250348 }, -- Elixir of the Whale
    { 250350, "attackPower" }, -- Elixir of Ferocity
    { 250351 }, -- Elixir of the Grizzly
    { 13445 }, -- Elixir of Greater Defense
    { 9264, "intellect" }, -- Elixir of Shadow Power
    { 20007, "intellect" }, -- Mageblood Elixir
    { 21546, "intellect" }, -- Elixir of Holy Power
    { 9187, "attackPower" }, -- Elixir of Greater Agility
    { 9206, "attackPower" }, -- Elixir of Greater Strength
    { 9155, "intellect" }, -- Arcane Elixir
    { 9179, "intellect" }, -- Elixir of Greater Intellect
    { 250332, "intellect" }, -- Cleric's Elixir
    { 250334 }, -- Elixir of Fortitude
    { 250346, "spirit" }, -- Elixir of Spirit
    { 250349, "attackPower" }, -- Elixir of Strength
    { 250354, "intellect" }, -- Elixir of Intellect
    { 13447, "intellect" }, -- Elixir of the Sages
    { 8951 }, -- Elixir of Defense
    { 17708, "intellect" }, -- Elixir of Frost Power
    { 217398, "intellect" }, -- Lesser Arcane Elixir
    { 8949, "attackPower" }, -- Elixir of Agility
    { 3826 }, -- Troll's Blood Elixir
    { 3825 }, -- Elixir of Lesser Fortitude
    { 3391, "attackPower" }, -- Elixir of Ogre Strength
    { 3390, "attackPower" }, -- Elixir of Lesser Agility
    { 6373, "intellect" }, -- Elixir of Fire Power
    { 3389 }, -- Elixir of Lesser Defense
    { 3388 }, -- Lesser Troll's Blood Elixir
    { 250331, "intellect" }, -- Lesser Cleric's Elixir
    { 250340, "intellect" }, -- Lesser Mageblood Elixir
    { 250342, "intellect" }, -- Lesser Arcane Elixir
    { 250345, "spirit" }, -- Elixir of Lesser Spirit
    { 250353, "intellect" }, -- Elixir of Lesser Intellect
    { 3383, "intellect" }, -- Elixir of Wisdom
    { 2457, "attackPower" }, -- Elixir of Minor Agility
    { 2458 }, -- Elixir of Minor Fortitude
    { 3382 }, -- Minor Troll's Blood Elixir
    { 2454, "attackPower" }, -- Elixir of Minor Strength
    { 5997 }, -- Elixir of Minor Defense
    { 247754, "intellect" }, -- Minor Arcane Elixir
    { 247755, "attackPower" }, -- Elixir of Minor Force
    { 250330, "intellect" }, -- Minor Cleric's Elixir
    { 250339, "intellect" }, -- Minor Mageblood Elixir
    { 250344, "spirit" }, -- Elixir of Minor Spirit
    { 22192 }, -- Bloodkelp Elixir of Dodging
    { 22193 }, -- Bloodkelp Elixir of Resistance
}

---@param bestFirst { [1]: number, [2]?: BeneficiaryKey }[]
---@return table<number, ConsumableItemInfo>
local function RankItems(bestFirst)
    local items = {}
    for rank, entry in ipairs(bestFirst) do
        items[entry[1]] = { priority = rank, beneficiaries = entry[2] }
    end
    return items
end

ITEMS.elixir = RankItems(ELIXIRS_BEST_FIRST)

---@type { [1]: number, [2]?: BeneficiaryKey }[]
local MISC_BEST_FIRST = {
    { 20079 }, -- Spirit of Zanza
    { 12451, "attackPower" }, -- Juju Power
    { 12460, "attackPower" }, -- Juju Might
    { 12820, "attackPower" }, -- Winterfall Firewater
    { 246948, "attackPower" }, -- Distilled Firewater
    { 9088 }, -- Gift of Arthas
    { 21151 }, -- Rumsey Rum Black Label
    { 21114 }, -- Rumsey Rum Dark
    { 287972 }, -- Rumsey Rum Dark
    { 17048 }, -- Rumsey Rum
    { 18269 }, -- Gordok Green Grog
    { 20709 }, -- Rumsey Rum Light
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
            { itemID = 13510, count = 2, icon = 134842 }, -- Flask of the Titans
            { itemID = 13511, count = 1, icon = 134877 }, -- Flask of Distilled Wisdom
            { itemID = 13512, count = 3, icon = 134821 }, -- Flask of Supreme Power
        },
        food = {
            { itemID = 13931, count = 6, icon = 132804 }, -- Nightfin Soup
            { itemID = 20452, count = 4, icon = 134020 }, -- Smoked Desert Dumplings
        },
        weapon = {
            { itemID = 12404, count = 2, icon = 135252 }, -- Dense Sharpening Stone
        },
    },
    -- Forever items have no crafted quality, stat labels, Delve food or legacy tier.
    features = { itemLabels = false, delveFood = false, legacyItems = false, placedItems = false },
}
