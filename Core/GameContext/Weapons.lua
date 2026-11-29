local _, ns = ...
---@class BR
local BR = ns

-- Weapon enchant facts of the player.

local AuraList = BR.Secret.AuraList
local AuraField = BR.Secret.AuraField

local Weapons = {}

-- Expirations are in milliseconds.
---@class WeaponEnchantSnapshot
---@field mainHandID number? The imbue if present, else the temporary enchant
---@field mainHandExpiration number?
---@field offHandID number? The imbue if present, else the temporary enchant
---@field offHandExpiration number?
---@field mainHandTempID number? Stones and oils. Any enchant on a client with no imbue slot
---@field mainHandTempExpiration number?
---@field offHandTempID number? Stones and oils. Any enchant on a client with no imbue slot
---@field offHandTempExpiration number?
---@field mainHandImbueID number? Poisons and shaman imbues. Always nil on a client with no imbue slot
---@field mainHandImbueExpiration number?
---@field offHandImbueID number? Poisons and shaman imbues. Always nil on a client with no imbue slot
---@field offHandImbueExpiration number?

---@type WeaponEnchantSnapshot
local currentWeaponEnchants = {}
-- A temporary enchant expires with no event, so a frame that asks reads the snapshot again.
---@type number?
local snapshotTime

---@param enchantID number|table<number, true> One enchant ID, or a set of accepted IDs
---@param id number?
---@return boolean
local function EnchantMatches(enchantID, id)
    if type(enchantID) == "number" then
        return id == enchantID
    end
    return id ~= nil and enchantID[id] == true
end

-- The per-slot enchant list exists only on a client where one weapon holds a
-- temporary enchant and an imbue together. The legacy GetWeaponEnchantInfo
-- reports only the imbue then. Nil on a client without the list.
---@type (fun(weaponSlot: number): number?, number?, number?, number?)?
local ReadWeaponEnchantSlots
do
    local GetWeaponEnchantList = C_Item.GetWeaponEnchantInfo
    local ENCHANT_TYPE_IMBUE = Enum.ItemEnchantType and Enum.ItemEnchantType.Imbue
    if GetWeaponEnchantList then
        ---@return number? tempID, number? tempExpirationMs, number? imbueID, number? imbueExpirationMs
        ReadWeaponEnchantSlots = function(weaponSlot)
            local tempID, tempExp, imbueID, imbueExp
            for _, info in ipairs(AuraList(GetWeaponEnchantList(weaponSlot))) do
                if AuraField(info, "hasEnchant") then
                    if AuraField(info, "enchantType") == ENCHANT_TYPE_IMBUE then
                        imbueID, imbueExp = AuraField(info, "enchantID"), AuraField(info, "timeLeft")
                    else
                        tempID, tempExp = AuraField(info, "enchantID"), AuraField(info, "timeLeft")
                    end
                end
            end
            return tempID, tempExp, imbueID, imbueExp
        end
    end
end

---The weapon enchants of both hands, read at most once per frame.
---@return WeaponEnchantSnapshot
local function Current()
    local we = currentWeaponEnchants
    local now = GetTime()
    if snapshotTime == now then
        return we
    end
    snapshotTime = now
    if ReadWeaponEnchantSlots then
        local mhTemp, mhTempExp, mhImbue, mhImbueExp = ReadWeaponEnchantSlots(Enum.WeaponSlot.MainHand)
        local ohTemp, ohTempExp, ohImbue, ohImbueExp = ReadWeaponEnchantSlots(Enum.WeaponSlot.OffHand)
        we.mainHandTempID, we.mainHandTempExpiration = mhTemp, mhTempExp
        we.mainHandImbueID, we.mainHandImbueExpiration = mhImbue, mhImbueExp
        we.offHandTempID, we.offHandTempExpiration = ohTemp, ohTempExp
        we.offHandImbueID, we.offHandImbueExpiration = ohImbue, ohImbueExp
        we.mainHandID = mhImbue or mhTemp
        we.mainHandExpiration = mhImbue and mhImbueExp or mhTempExp
        we.offHandID = ohImbue or ohTemp
        we.offHandExpiration = ohImbue and ohImbueExp or ohTempExp
    else
        local hasMain, mainExp, _, mainID, hasOff, offExp, _, offID = GetWeaponEnchantInfo()
        we.mainHandID = mainID
        we.mainHandExpiration = mainExp
        we.offHandID = offID
        we.offHandExpiration = offExp
        we.mainHandTempID = hasMain and (mainID or 0) or nil
        we.mainHandTempExpiration = mainExp
        we.offHandTempID = hasOff and (offID or 0) or nil
        we.offHandTempExpiration = offExp
    end
    return we
end

---Whether either hand carries the enchant.
---@param enchantID number|table<number, true> One enchant ID, or a set of accepted IDs
---@return boolean
function Weapons.HasEnchant(enchantID)
    local we = Current()
    return EnchantMatches(enchantID, we.mainHandID) or EnchantMatches(enchantID, we.offHandID)
end

---Seconds left on a temporary weapon enchant, from whichever hand carries it.
---Weapon enchant info is not an aura read, so it is safe in restricted contexts.
---@param enchantID number|table<number, true> One enchant ID, or a set of accepted IDs
---@return number? remaining nil when neither hand carries the enchant
function Weapons.GetEnchantRemaining(enchantID)
    local we, expiration = Current(), nil
    if EnchantMatches(enchantID, we.mainHandID) then
        expiration = we.mainHandExpiration
    elseif EnchantMatches(enchantID, we.offHandID) then
        expiration = we.offHandExpiration
    end
    return expiration and expiration / 1000 or nil
end

---The enchant in the temporary slot of a weapon.
---@param slot number INVSLOT_MAINHAND or INVSLOT_OFFHAND
---@return number? tempID 0 when the legacy API reports an enchant with no ID
---@return number? remaining seconds
function Weapons.GetTempEnchant(slot)
    local we = Current()
    local id, exp
    if slot == INVSLOT_MAINHAND then
        id, exp = we.mainHandTempID, we.mainHandTempExpiration
    else
        id, exp = we.offHandTempID, we.offHandTempExpiration
    end
    return id, exp and exp / 1000 or nil
end

---The off-hand enchant ID.
---@return number|nil
function Weapons.GetOffHandEnchantID()
    return Current().offHandID
end

---The imbue on a weapon slot. Always nil on a client with no imbue slot.
---@param slot number INVSLOT_MAINHAND or INVSLOT_OFFHAND
---@return number? imbueID
---@return number? remaining seconds
function Weapons.GetImbue(slot)
    local we = Current()
    local id, exp
    if slot == INVSLOT_MAINHAND then
        id, exp = we.mainHandImbueID, we.mainHandImbueExpiration
    else
        id, exp = we.offHandImbueID, we.offHandImbueExpiration
    end
    return id, exp and exp / 1000 or nil
end

-- Slot -> permanent enchant ID, or false for none. A missing key is unread.
---@type table<number, number|false>
local cachedPermanentEnchants = {}

---Get the permanent enchant ID on a weapon slot (cached)
---@param slot number INVSLOT_MAINHAND or INVSLOT_OFFHAND
---@return number|nil
function Weapons.GetPermanentEnchantID(slot)
    local cached = cachedPermanentEnchants[slot]
    if cached ~= nil then
        return cached or nil
    end
    local link = GetInventoryItemLink("player", slot)
    if not link then
        -- An equipped item reads no link until its data loads, so only an empty slot is cached.
        if not GetInventoryItemID("player", slot) then
            cachedPermanentEnchants[slot] = false
        end
        return nil
    end
    local id = tonumber(link:match("item:%d+:(%d+)"))
    cachedPermanentEnchants[slot] = id or false
    return id
end

local function InvalidatePermanentEnchantCache()
    wipe(cachedPermanentEnchants)
end

BR.GameContext.Weapons = Weapons

BR.GameContext.RegisterCache("permanentEnchant", InvalidatePermanentEnchantCache)
BR.GameContext.RegisterCache("weaponEnchant", function()
    snapshotTime = nil
end)
