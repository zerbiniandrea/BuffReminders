local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- The drinks that restore mana, without alcohol and event drinks.
---@type DrinkTier[]
local DRINK_TIERS = {
    {
        level = 55,
        conjured = 8079, -- Conjured Crystal Water
        items = {
            18300, -- Hyjal Nectar
            19318, -- Bottled Alterac Spring Water
            231778, -- Mountain Spring Water
        },
    },
    {
        level = 45,
        conjured = 8078, -- Conjured Sparkling Water
        items = {
            8766, -- Morning Glory Dew
            13813, -- Blessed Sunfruit Juice
            23161, -- Freshly-Squeezed Lemonade
        },
    },
    {
        level = 35,
        conjured = 8077, -- Conjured Mineral Water
        items = {
            1645, -- Moonberry Juice
            19300, -- Bottled Winterspring Water
        },
    },
    {
        level = 25,
        conjured = 3772, -- Conjured Spring Water
        items = {
            1708, -- Sweet Nectar
            4791, -- Enchanted Water
            17405, -- Green Garden Tea
        },
    },
    {
        level = 15,
        conjured = 2136, -- Conjured Purified Water
        items = {
            1205, -- Melon Juice
            9451, -- Bubbling Water
            19299, -- Fizzy Faire Drink
        },
    },
    {
        level = 5,
        conjured = 2288, -- Conjured Fresh Water
        items = {
            1179, -- Ice Cold Milk
            17404, -- Blended Bean Brew
            252027, -- Gustberry Juice
        },
    },
    {
        level = 1,
        conjured = 5350, -- Conjured Water
        items = {
            159, -- Refreshing Spring Water
            252031, -- Crisp Spring Water
        },
    },
}

---@type number[]
local conjuredDrinks = {}
for _, tier in ipairs(DRINK_TIERS) do
    if tier.conjured then
        conjuredDrinks[#conjuredDrinks + 1] = tier.conjured
    end
end

BR.DRINK_TIERS = DRINK_TIERS
BR.CONJURED_DRINKS = conjuredDrinks
