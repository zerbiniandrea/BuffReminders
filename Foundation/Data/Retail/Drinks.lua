local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- The mana drinks of the current expansion.
---@type DrinkTier[]
local DRINK_TIERS = {
    {
        level = 85,
        items = {
            260260, -- Springrunner Sparkling
            260261, -- Bloom Nectar
            260273, -- Tea of Mists and Rain
            260274, -- Denshroom Deep Roast
            260284, -- Lashroom Quencher
            260285, -- Extract of Lightbloom
            260295, -- Purified Storm Water
            260296, -- Shadeleaf Tea
        },
    },
    {
        level = 80,
        conjured = 113509, -- Conjured Mana Bun
        items = {
            265099, -- Conjured Tea
            260258, -- Purified Cordial
            260259, -- Everspring Water
            260271, -- Root Juice
            260272, -- Crisp Bluff Bock
            260282, -- Refreshing Ahl'ua Water
            260283, -- Grotto Gulp
            260293, -- Void Port
            260294, -- Voidwyrm Absinthe
            264981, -- Goldengrove Juice
            264982, -- Wine Not
            264983, -- Sunwell Shot
            264984, -- Darkwell Draft
            264985, -- Dawnmosa
            264987, -- Magister's Mead
            264989, -- Dragonhawk Flight
            264990, -- Fairbreeze Franciacorta
            265664, -- Budding Light
            265665, -- Chanterelle Shandy
            265666, -- World Root Beer
            265667, -- Bright Claw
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
