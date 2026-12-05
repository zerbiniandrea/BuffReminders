local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Pet happiness reminder of a hunter: the food that the pet eats, and the feed click.

local L = BR.L
local floor = math.floor
local Plain = BR.Secret.Plain
local CooldownsRestricted = BR.Restrictions.CooldownsRestricted
local GetSpellCooldown = C_Spell.GetSpellCooldown
local Define = BR.BuffCatalog.Define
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
    if CooldownsRestricted() then
        return macro
    end
    local info = GetSpellCooldown(FEED_PET)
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
Define(PET_HAPPINESS)
