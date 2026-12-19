local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Rogue poison reminder: the hand that lacks a poison, the poison that the click
-- applies, and the poison that expires first.

local L = BR.L
local Define = BR.BuffCatalog.Define
-- A poison sits in the imbue slot of a weapon, beside an oil in the temporary slot.
---@class PoisonType
---@field items number[] highest rank first
---@field enchants number[] the weapon enchant of each rank

-- The rank 1 spell names the type.
---@type table<number, PoisonType>
local POISONS = {
    [8679] = { -- Instant Poison
        items = { 8928, 8927, 8926, 6950, 6949, 6947 },
        enchants = { 323, 324, 325, 623, 624, 625 },
    },
    [2823] = { -- Deadly Poison
        items = { 20844, 8985, 8984, 2893, 2892 },
        enchants = { 7, 8, 626, 627, 2630 },
    },
    [13219] = { -- Wound Poison
        items = { 10922, 10921, 10920, 10918 },
        enchants = { 703, 704, 705, 706 },
    },
    [3408] = { -- Crippling Poison
        items = { 3776, 3775 },
        enchants = { 22, 603 },
    },
    [5761] = { -- Mind-numbing Poison
        items = { 9186, 6951, 5237 },
        enchants = { 35, 23, 643 },
    },
}
---@type table<number, number> enchant ID -> rank 1 spell of its poison type
local POISON_TYPE_BY_ENCHANT = {}
for spellID, poison in pairs(POISONS) do
    for _, enchantID in ipairs(poison.enchants) do
        POISON_TYPE_BY_ENCHANT[enchantID] = spellID
    end
end
local POISONS_SKILL = 2842

---@class PoisonHand
---@field slot HandSlot
---@field column PoisonColumnKey

---@type PoisonHand[]
local POISON_HANDS =
    { { slot = BR.HandSlot.MainHand, column = "mainHand" }, { slot = BR.HandSlot.OffHand, column = "offHand" } }

---@type table<HandSlot, table<number, SubChoiceItem>> slot -> item ID -> the choice that applies the item there
local POISON_CHOICES = {}
for _, hand in ipairs(POISON_HANDS) do
    local choices = {}
    for _, poison in pairs(POISONS) do
        for _, itemID in ipairs(poison.items) do
            choices[itemID] = { itemID = itemID, slot = hand.slot }
        end
    end
    POISON_CHOICES[hand.slot] = choices
end

---First enabled poison of the hand that the bags hold, as its highest rank item.
---@param column PoisonColumnKey
---@param from? number First position in the priority list to read. nil: the top
---@return number? itemID
---@return number? spellID rank 1 spell of the poison type
---@return number? position Position of the poison in the priority list
local function PickPoison(column, from)
    local FirstOwned = BR.GameContext.Items.FirstOwned
    local list = BR.PoisonPreferences.List(column)
    for i = from or 1, #list do
        local entry = list[i]
        local poison = entry.enabled and POISONS[entry.spellID]
        local itemID = poison and FirstOwned(poison.items)
        if itemID then
            return itemID, entry.spellID, i
        end
    end
    return nil
end

---@param column PoisonColumnKey
---@return boolean
local function HasEnabledPoison(column)
    for _, entry in ipairs(BR.PoisonPreferences.List(column)) do
        if entry.enabled and POISONS[entry.spellID] then
            return true
        end
    end
    return false
end

---Whether the imbue of the hand is a poison that its column enables.
---@param hand PoisonHand
---@return boolean
local function HoldsEnabledPoison(hand)
    local imbueID = BR.GameContext.Weapons.GetImbue(hand.slot)
    if not imbueID then
        return false
    end
    local poisonType = POISON_TYPE_BY_ENCHANT[imbueID]
    -- An imbue that no poison type maps to cannot be turned off, so it counts as applied.
    if not poisonType then
        return true
    end
    for _, entry in ipairs(BR.PoisonPreferences.List(hand.column)) do
        if entry.spellID == poisonType then
            return entry.enabled
        end
    end
    return false
end

---First hand with a weapon, an enabled poison, and no enabled poison applied.
---@return PoisonHand?
local function HandMissingPoison()
    for _, hand in ipairs(POISON_HANDS) do
        if
            BR.GameContext.Equipment.HoldsWeapon(hand.slot)
            and HasEnabledPoison(hand.column)
            and not HoldsEnabledPoison(hand)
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
        if BR.GameContext.Equipment.HoldsWeapon(hand.slot) then
            local id, remaining = BR.GameContext.Weapons.GetImbue(hand.slot)
            if id and remaining and (not soonest or remaining < soonest) then
                soonest = remaining
            end
        end
    end
    return soonest
end

---The hand that the click poisons: a hand with no poison first, else the soonest to expire.
---@return PoisonHand?
local function PoisonTargetHand()
    local hand = HandMissingPoison()
    if hand then
        return hand
    end
    local soonest
    for _, h in ipairs(POISON_HANDS) do
        local id, remaining = BR.GameContext.Weapons.GetImbue(h.slot)
        if
            BR.GameContext.Equipment.HoldsWeapon(h.slot)
            and id
            and remaining
            and (not soonest or remaining < soonest)
        then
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

---The poison type that the click applies, while the choice row is on.
---@return number? spellID
---@return string? unit
local function PickPoisonType()
    if not BR.profile.defaults.poisonChoiceRow then
        return nil
    end
    local hand = PoisonTargetHand()
    if not hand then
        return nil
    end
    local _, spellID = PickPoison(hand.column)
    if not spellID then
        return nil
    end
    return spellID, "player"
end

---@return number? itemID The poison item that the click uses
local function PickPoisonItem()
    local hand = PoisonTargetHand()
    return hand and (PickPoison(hand.column)) or nil
end

local poisonChoices = {}

---The other enabled poisons of the target hand that the bags hold, in priority order.
---@param spellID number The poison type that the click applies
---@return SubChoiceItem[]
local function OtherPoisons(_, _, spellID)
    wipe(poisonChoices)
    local hand = PoisonTargetHand()
    if not hand then
        return poisonChoices
    end
    local choices = POISON_CHOICES[hand.slot]
    local itemID, typeID, position = PickPoison(hand.column)
    while itemID do
        if typeID ~= spellID then
            tinsert(poisonChoices, choices[itemID])
        end
        itemID, typeID, position = PickPoison(hand.column, position + 1)
    end
    return poisonChoices
end

---@type SelfBuff
local ROGUE_POISONS = {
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
    subChoices = {
        pick = PickPoisonType,
        others = OtherPoisons,
        pickItem = PickPoisonItem,
    },
}
Define(ROGUE_POISONS)
