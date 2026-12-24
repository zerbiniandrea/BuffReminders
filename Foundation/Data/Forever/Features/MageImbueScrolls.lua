local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Mage imbue scroll reminder: the best scroll in the bags that fits the main hand weapon.

local L = BR.L
local Define = BR.BuffCatalog.Define
local MAIN_HAND = BR.HandSlot.MainHand
local WEAPON = Enum.ItemWeaponSubclass

-- Weapon subclass -> scroll items, best first.
---@type table<number, number[]>
local SCROLLS = {
    [WEAPON.Staff] = {
        277502, -- Precision
        277500, -- Greater Flame
        277501, -- Greater Frost
        277494, -- Accuracy
        277497, -- Flame
        277485, -- Frost
        277486, -- Striking
        274947, -- Lesser Flame
        277503, -- Spellbreak
        277496, -- Balefrost
        277487, -- Baleflame
        277495, -- Quickening
    },
    [WEAPON.Dagger] = {
        277498, -- Manablade
        277488, -- Iceknife
        275067, -- Chillknife
    },
    [WEAPON.Sword1H] = {
        277489, -- Spark
    },
}

---@return number? itemID
local function PickScroll()
    local scrolls = SCROLLS[BR.GameContext.Equipment.GetWeaponSubclass(MAIN_HAND)]
    if not scrolls then
        return nil
    end
    for _, itemID in ipairs(scrolls) do
        -- A scroll above the level of the player is not usable.
        if BR.GameContext.Items.Has(itemID) and C_Item.IsUsableItem(itemID) then
            return itemID
        end
    end
    return nil
end

---@type SelfBuff
local MAGE_IMBUE_SCROLL = {
    key = "mageImbueScroll",
    name = L["Buff.MageImbueScroll"],
    class = "MAGE",
    overlayText = L["Overlay.NoImbue"],
    icons = {
        textures = { 134938 },
        dynamic = function()
            local itemID = PickScroll()
            return itemID and BR.GameContext.Items.Icon(itemID)
        end,
    },
    combatVisibility = "hideInCombat",
    customCheck = function()
        if not PickScroll() then
            return nil
        end
        return BR.GameContext.Weapons.GetImbue(MAIN_HAND) == nil
    end,
    getExpirationInfo = function()
        local _, remaining = BR.GameContext.Weapons.GetImbue(MAIN_HAND)
        return remaining
    end,
    enchantDuration = 3600, -- seconds
    weaponSlot = MAIN_HAND,
    clickItem = PickScroll,
}
Define(MAGE_IMBUE_SCROLL)
