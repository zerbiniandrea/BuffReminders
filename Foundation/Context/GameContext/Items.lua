local _, ns = ...
---@class BR
local BR = ns

-- Cached item facts of the player.

local Spells = BR.GameContext.Spells
local AsList = Spells.AsList

local Items = {}

---@type table<string, table<number, boolean>>
local cachedItemOwnership = {}

---@param itemID number
---@return number
local function CountEquipped(itemID)
    local ok, equipped = pcall(C_Item.IsEquippedItem, itemID)
    if ok and equipped == false then
        return 0
    end
    local count = 0
    for slot = 1, 19 do
        if GetInventoryItemID("player", slot) == itemID then
            count = count + 1
        end
    end
    return count
end

---@param itemID number
---@return boolean
local function HasEquipped(itemID)
    return CountEquipped(itemID) > 0
end

---Check if player has an item in bags (excludes equipped items)
---@param itemID number
---@return boolean
function Items.HasInBags(itemID)
    local ok, count = pcall(C_Item.GetItemCount, itemID)
    if not ok or not count or count <= 0 then
        return false
    end
    -- GetItemCount also counts the equipped copies.
    return count - CountEquipped(itemID) > 0
end
local HasInBags = Items.HasInBags

-- owned: in the bags or equipped.
---@alias ItemMode "owned"|"equipped"|"bags"

---@param itemID number
---@param mode? ItemMode
---@return boolean
function Items.Has(itemID, mode)
    mode = mode or "owned"
    local byItem = cachedItemOwnership[mode]
    if not byItem then
        byItem = {}
        cachedItemOwnership[mode] = byItem
    end
    local cached = byItem[itemID]
    if cached ~= nil then
        return cached
    end
    local result
    if mode == "equipped" then
        result = HasEquipped(itemID)
    elseif mode == "bags" then
        result = HasInBags(itemID)
    else -- "owned" (default)
        local ok, count = pcall(C_Item.GetItemCount, itemID)
        result = (ok and count ~= nil and count > 0) or HasEquipped(itemID)
    end
    byItem[itemID] = result
    return result
end
local Has = Items.Has

---@param items number|number[]
---@param mode? ItemMode
---@return number? itemID The first item in list order that the player has
function Items.FirstOwned(items, mode)
    for _, itemID in ipairs(AsList(items)) do
        if Has(itemID, mode) then
            return itemID
        end
    end
    return nil
end

---The usable check reads live: the level of the player and the place where they stand change the answer.
---@param items number[]
---@return number? itemID The first item in list order that the player has and can use
function Items.FirstUsable(items)
    for _, itemID in ipairs(items) do
        if Has(itemID) and C_Item.IsUsableItem(itemID) then
            return itemID
        end
    end
    return nil
end

---@type table<number, number>
local cachedItemCounts = {}

---Item count of the player, charges included. A charge change in the same slot fires
---no bag event, so a caller must read a charged item live.
---@param itemID number
---@param live? boolean skip the cache
---@return number
function Items.Count(itemID, live)
    if not live then
        local count = cachedItemCounts[itemID]
        if count ~= nil then
            return count
        end
    end
    local ok, c = pcall(C_Item.GetItemCount, itemID, false, true)
    if ok and c then
        if not live then
            cachedItemCounts[itemID] = c
        end
        return c
    end
    -- A failed read stays uncached, so the next refresh retries.
    return 0
end

-- An item keeps its icon for the session, so no event clears this cache.
---@type table<number, number>
local cachedItemIcons = {}

---@param itemID number
---@return number?
function Items.Icon(itemID)
    local icon = cachedItemIcons[itemID]
    if icon then
        return icon
    end
    -- pcall: the ID is user-entered and an invalid ID can throw.
    local ok, fileID = pcall(C_Item.GetItemIconByID, itemID)
    if ok and fileID then
        cachedItemIcons[itemID] = fileID
        return fileID
    end
    return nil
end

---The item name, or the item ID as text until the item data loads.
---@param itemID number
---@return string
function Items.Name(itemID)
    return C_Item.GetItemNameByID(itemID) or tostring(itemID)
end

---@param itemID number
---@return boolean valid
---@return string? name
---@return number? iconID
function Items.Validate(itemID)
    local ok, name = pcall(C_Item.GetItemNameByID, itemID)
    if not ok or not name then
        return false
    end
    return true, name, Items.Icon(itemID)
end

---Run `callback` when the name of the item loads. A name that is already loaded runs nothing.
---@param itemID number
---@param callback fun()
function Items.OnNameLoad(itemID, callback)
    if not C_Item.GetItemNameByID(itemID) then
        Item:CreateFromItemID(itemID):ContinueOnItemLoad(callback)
    end
end

function Items.Invalidate()
    cachedItemOwnership = {}
    cachedItemCounts = {}
end

local GetItemCooldown = C_Item.GetItemCooldown
local InvalidateItemCooldownCache
---@type CooldownStateFn
Items.CooldownState, InvalidateItemCooldownCache, Items.GetCooldown = Spells.CooldownCache(function(itemID)
    -- pcall: the ID can be user-entered, and an invalid ID can throw.
    local ok, start, duration, enabled = pcall(GetItemCooldown, itemID)
    if ok then
        return start, duration, enabled
    end
end)
local CooldownState = Items.CooldownState

---false on an unknown cooldown, so a reminder fails closed.
---@param itemID number
---@return boolean
function Items.IsOffCooldown(itemID)
    return CooldownState(itemID) == "ready"
end

BR.GameContext.Items = Items

BR.GameContext.RegisterCache("item", Items.Invalidate)
BR.GameContext.RegisterCache("itemCooldown", InvalidateItemCooldownCache)
