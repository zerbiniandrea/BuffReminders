local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- Death Knight runeforge reminders: the rune that the spec accepts on each hand, and the
-- rune that the weapon holds.

local L = BR.L
local Define = BR.BuffCatalog.Define

---@alias RuneforgeHand "mainhand"|"dw_mainhand"|"dw_offhand"

---@param hand RuneforgeHand
---@return table<number, boolean>? accepted Enchant ID -> true, nil when the spec has no runes set
local function AcceptedRunes(hand)
    local specPrefs = BR.profile.dkRunePreferences[BR.GameContext.Spec.GetPlayerSpecId()]
    return specPrefs and specPrefs[hand]
end

---@return RuneforgeHand
local function MainHand()
    return BR.GameContext.Equipment.HasOffHandWeapon() and "dw_mainhand" or "mainhand"
end

---@param hand RuneforgeHand
---@return number? texture The first accepted rune
local function RuneIcon(hand)
    local accepted = AcceptedRunes(hand)
    if accepted then
        for _, rune in ipairs(BR.BuffData.dkRuneforges) do
            if accepted[rune.enchantID] then
                return BR.Icons.GetBuffTexture(rune.spellID)
            end
        end
    end
    return nil
end

---@param hand RuneforgeHand
---@param slot HandSlot
---@return boolean? wrong nil when the spec accepts no rune on the hand
local function HoldsWrongRune(hand, slot)
    local accepted = AcceptedRunes(hand)
    if not accepted or not next(accepted) then
        return nil
    end
    return not accepted[BR.GameContext.Weapons.GetPermanentEnchantID(slot)]
end

---@type SelfBuff
local MAIN_HAND = {
    icons = {
        textures = { 237523 }, -- Runeforging icon (menu fallback)
        dynamic = function()
            return RuneIcon(MainHand())
        end,
    },
    key = "dkRuneMH",
    name = L["Buff.RuneforgeMH"],
    class = "DEATHKNIGHT",
    overlayText = L["Overlay.DKWrongRune"],
    expiryWarning = "never",
    groupId = "dkRunes",
    customCheck = function(isAuraRestricted)
        if isAuraRestricted then
            return nil
        end
        return HoldsWrongRune(MainHand(), BR.HandSlot.MainHand)
    end,
}
Define(MAIN_HAND)

-- Dual-wield only.
---@type SelfBuff
local OFF_HAND = {
    icons = {
        textures = { 237523 }, -- Runeforging icon. The options show it once for both hands.
        dynamic = function()
            return RuneIcon("dw_offhand")
        end,
    },
    key = "dkRuneOH",
    name = L["Buff.RuneforgeOH"],
    class = "DEATHKNIGHT",
    overlayText = L["Overlay.DKWrongRuneOH"],
    expiryWarning = "never",
    groupId = "dkRunes",
    customCheck = function(isAuraRestricted)
        if isAuraRestricted or not BR.GameContext.Equipment.HasOffHandWeapon() then
            return nil
        end
        return HoldsWrongRune("dw_offhand", BR.HandSlot.OffHand)
    end,
}
Define(OFF_HAND)
