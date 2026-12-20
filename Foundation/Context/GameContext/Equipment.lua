local _, ns = ...
---@class BR
local BR = ns

-- Cached equipment facts of the player.

local Plain = BR.Secret.Plain
local HasInBags = BR.GameContext.Items.HasInBags
local REPAIR_SOURCES = BR.BuffData.repairSources
local HandSlot = BR.HandSlot

local Equipment = {}

local cachedOffHandType = nil -- nil = unresolved, "weapon" | "shield" | "none"

-- Weapon subclass per hand slot, false for no weapon. Cleared with the off-hand cache.
---@type table<number, number|false>
local cachedWeaponSubclass = {}

---@type number|nil
local cachedLowestDurability = nil

-- Holds only a positive answer.
---@type { mountSpellID: number?, mountID: number?, itemID: number? }|nil
local cachedRepairSources = nil

local function ResolveOffHandType()
    if cachedOffHandType ~= nil then
        return
    end
    local offhandItemID = GetInventoryItemID("player", HandSlot.OffHand)
    if not offhandItemID then
        -- Right after a loading screen or a swap, the off hand can read nil for a dual-wielder,
        -- and a cached "none" stays wrong for the session. A readable main hand proves
        -- that the inventory is loaded.
        if GetInventoryItemID("player", HandSlot.MainHand) then
            cachedOffHandType = "none"
        end
        return
    end
    local _, _, _, _, _, itemClassID, itemSubClassID = C_Item.GetItemInfoInstant(offhandItemID)
    if not itemClassID then
        -- Item data can be unavailable right after a login. The next refresh retries.
        return
    end
    if itemClassID == Enum.ItemClass.Weapon then
        cachedOffHandType = "weapon"
    elseif itemClassID == Enum.ItemClass.Armor and itemSubClassID == Enum.ItemArmorSubclass.Shield then
        cachedOffHandType = "shield"
    else
        cachedOffHandType = "none"
    end
end

---Check if off-hand slot has a weapon (cached)
---@return boolean
function Equipment.HasOffHandWeapon()
    ResolveOffHandType()
    return cachedOffHandType == "weapon"
end

---Check if off-hand slot has a shield (cached)
---@return boolean
function Equipment.HasShield()
    ResolveOffHandType()
    return cachedOffHandType == "shield"
end

---Weapon subclass (Enum.ItemWeaponSubclass) of the item in a weapon slot (cached).
---@param slot HandSlot|integer a hand, or BR.RANGED_SLOT
---@return number? subclassID nil when the slot holds no weapon or the item data is not loaded
function Equipment.GetWeaponSubclass(slot)
    local cached = cachedWeaponSubclass[slot]
    if cached ~= nil then
        return cached or nil
    end
    local itemID = GetInventoryItemID("player", slot)
    if not itemID then
        return nil
    end
    local _, _, _, _, _, itemClassID, itemSubClassID = C_Item.GetItemInfoInstant(itemID)
    if not itemClassID then
        return nil
    end
    cachedWeaponSubclass[slot] = itemClassID == 2 and itemSubClassID or false
    return cachedWeaponSubclass[slot] or nil
end

local FISHING_POLE = Enum.ItemWeaponSubclass.Fishingpole

---Whether a hand holds a weapon that takes an imbue or an enchant. A fishing pole does not.
---@param slot HandSlot
---@return boolean
function Equipment.HoldsWeapon(slot)
    if slot == HandSlot.OffHand then
        return Equipment.HasOffHandWeapon()
    end
    local subclass = Equipment.GetWeaponSubclass(HandSlot.MainHand)
    return subclass ~= nil and subclass ~= FISHING_POLE
end

local function InvalidateOffHandCache()
    cachedOffHandType = nil
    wipe(cachedWeaponSubclass)
end

---Lowest durability ratio of the equipped items, from 0 to 1. 1 when nothing is damaged.
---@return number
function Equipment.GetLowestDurability()
    if cachedLowestDurability ~= nil then
        return cachedLowestDurability
    end
    local lowest = 1
    local readable = false
    for slot = 1, 18 do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 then
            readable = true
            local pct = cur / max
            if pct < lowest then
                lowest = pct
            end
        end
    end
    -- Only a readable answer is cached: a zone change answers nil for every slot
    -- while the inventory resolves, and a frozen "nothing is damaged" hides the
    -- repair reminder until the next durability event.
    if readable then
        cachedLowestDurability = lowest
    end
    return lowest
end

local function InvalidateDurabilityCache()
    cachedLowestDurability = nil
end

---Repair sources for the click of the repair reminder: a collected repair mount, a
---usable repair item, or both.
---@return { mountSpellID: number?, mountID: number?, itemID: number? }
function Equipment.GetRepairSources()
    if cachedRepairSources then
        return cachedRepairSources
    end
    local sources = {}
    for _, spellID in ipairs(REPAIR_SOURCES.mounts) do
        local mountID = C_MountJournal.GetMountFromSpell(spellID)
        if mountID then
            local _, _, _, _, _, _, _, _, _, _, isCollected = C_MountJournal.GetMountInfoByID(mountID)
            if isCollected then
                sources.mountSpellID = spellID
                sources.mountID = mountID
                break
            end
        end
    end
    for _, itemID in ipairs(REPAIR_SOURCES.items) do
        if HasInBags(itemID) then
            -- A retired use effect must not arm a dead click. If the item info is not
            -- cached yet, ownership decides.
            local ok, usable = pcall(C_Item.IsUsableItem, itemID)
            if not ok or usable ~= false then
                sources.itemID = itemID
                break
            end
        end
    end
    -- Only a positive resolution is cached: the mount journal is not always
    -- populated at login, and a frozen "owns nothing" leaves the icon inert for the
    -- whole session. An empty answer resolves again on the next arming pass.
    if sources.mountSpellID or sources.itemID then
        cachedRepairSources = sources
    end
    return sources
end

---Whether the collected repair mount can be summoned where the player stands.
---The `[outdoors]` macro conditional also matches an outdoor area that blocks mounts.
---The answer follows the subzone, so it is not cached.
---@return boolean
function Equipment.IsRepairMountUsable()
    local mountID = Equipment.GetRepairSources().mountID
    if not mountID then
        return false
    end
    return C_MountJournal.GetMountUsabilityByID(mountID, IsIndoors()) == true
end

---Whether the repair macro uses the item, not the mount, where the player stands. With both
---sources and a usable mount, the macro uses the item indoors only. The answer follows the
---subzone, so it is not cached.
---@return boolean
function Equipment.RepairUsesItem()
    local sources = Equipment.GetRepairSources()
    if not sources.itemID then
        return false
    end
    if not Equipment.IsRepairMountUsable() then
        return true
    end
    if IsIndoors() then
        return true
    end
    return false
end

local function InvalidateRepairSourceCache()
    cachedRepairSources = nil
end

local InvalidateAmmoCache
do
    local ammoID, ammoCount -- false = read and empty, nil = not read

    ---Equipped ammo item and its count (cached). nil when the client has no ammo slot or it is empty.
    ---@return number? itemID
    ---@return number count
    function Equipment.GetEquippedAmmo()
        if not INVSLOT_AMMO then
            return nil, 0
        end
        if ammoID == nil then
            ammoID = Plain(GetInventoryItemID("player", INVSLOT_AMMO)) or false
            ammoCount = ammoID and Plain(GetInventoryItemCount("player", INVSLOT_AMMO)) or 0
        end
        return ammoID or nil, ammoCount or 0
    end

    function InvalidateAmmoCache()
        ammoID, ammoCount = nil, nil
    end
end

BR.GameContext.Equipment = Equipment

BR.GameContext.RegisterCache("offHand", InvalidateOffHandCache)
BR.GameContext.RegisterCache("durability", InvalidateDurabilityCache)
BR.GameContext.RegisterCache("repairSource", InvalidateRepairSourceCache)
BR.GameContext.RegisterCache("ammo", InvalidateAmmoCache)
