local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Low ammo reminder: the shots left in the bags for the ranged weapon.

local L = BR.L
local AMMO_LABEL = L["Overlay.AmmoLabel"]
local AMMO_TEXT = L["Overlay.Ammo"]
local AMMO_EQUIP_TEXT = L["Overlay.EquipAmmo"]
local Define = BR.BuffCatalog.Define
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

---@type UtilityBuff
local LOW_AMMO = {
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
}
Define(LOW_AMMO)
