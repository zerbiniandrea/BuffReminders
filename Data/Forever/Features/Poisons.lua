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
-- Poison items per type, highest rank first. The rank 1 spell names the type.
local POISON_ITEMS = {
    [8679] = { 8928, 8927, 8926, 6950, 6949, 6947 }, -- Instant Poison
    [2823] = { 20844, 8985, 8984, 2893, 2892 }, -- Deadly Poison
    [13219] = { 10922, 10921, 10920, 10918 }, -- Wound Poison
    [3408] = { 3776, 3775 }, -- Crippling Poison
    [5761] = { 9186, 6951, 5237 }, -- Mind-numbing Poison
}
local POISONS_SKILL = 2842

---@class PoisonHand
---@field slot number INVSLOT_MAINHAND or INVSLOT_OFFHAND
---@field column PoisonColumnKey

---@type PoisonHand[]
local POISON_HANDS =
    { { slot = INVSLOT_MAINHAND, column = "mainHand" }, { slot = INVSLOT_OFFHAND, column = "offHand" } }

---@param column PoisonColumnKey
---@return PoisonPreference[]
local function PoisonList(column)
    local list = BR.profile.roguePoisonPreferences[column]
    if #list == 0 then
        list = BR.BuffData.poisonDefaults[column]
    end
    return list
end

---First enabled poison of the hand that the bags hold, as its highest rank item.
---@param column PoisonColumnKey
---@return number? itemID
---@return number? spellID rank 1 spell of the poison type
local function PickPoison(column)
    local FirstOwned = BR.GameContext.Items.FirstOwned
    for _, entry in ipairs(PoisonList(column)) do
        local items = entry.enabled and POISON_ITEMS[entry.spellID]
        local itemID = items and FirstOwned(items)
        if itemID then
            return itemID, entry.spellID
        end
    end
    return nil
end

---@param column PoisonColumnKey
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
---@return PoisonHand?
local function HandMissingPoison()
    for _, hand in ipairs(POISON_HANDS) do
        if
            BR.GameContext.Equipment.HoldsWeapon(hand.slot)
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
}
Define(ROGUE_POISONS)
