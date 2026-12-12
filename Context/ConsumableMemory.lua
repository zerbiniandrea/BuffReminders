local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- CONSUMABLE MEMORY
-- ============================================================================
-- Tracks which consumable the player last used per spec, and scans the bags for
-- consumable items. Items used outside the addon have no event, so the scan detects
-- them from count deltas.

local GetItemSpell = C_Item.GetItemSpell

-- Categories whose memory comes from item count deltas. The remembered spell is the
-- use spell of the item.
local COUNT_TRACKED = { food = true, weapon = true }

---@param category string
---@return boolean
local function IsCountTracked(category)
    return COUNT_TRACKED[category] == true
end

-- ============================================================================
-- UNREMEMBERED FLASKS
-- ============================================================================
-- Fleeting flasks and cauldrons sort first by numeric priority. The module must
-- not remember them, because they overwrite the regular flask preference.

---Check if the module must not remember an item.
---@param itemID number
---@return boolean
local function IsUnrememberedItem(itemID)
    return BR.ConsumableData.unrememberedFlasks[itemID] or false
end

local unrememberedSpellIDs = nil

---Check if the module must not remember a spell.
---@param spellID number
---@return boolean
local function IsUnrememberedSpell(spellID)
    if not unrememberedSpellIDs then
        unrememberedSpellIDs = {}
        for itemID in pairs(BR.ConsumableData.unrememberedFlasks) do
            local ok, _, sid = pcall(GetItemSpell, itemID)
            if ok and sid then
                unrememberedSpellIDs[sid] = true
            end
        end
    end
    return unrememberedSpellIDs[spellID] or false
end

-- ============================================================================
-- REMEMBER / READ
-- ============================================================================

---Remember a consumable spell for the current spec.
---@param specId number?
---@param category string
---@param spellID number
---@param updateOnly? boolean When true, only update an existing entry of the spec and category
local function Remember(specId, category, spellID, updateOnly)
    specId = BR.GameContext.GetMemoryKey(specId)
    if not specId or not category or not spellID then
        return
    end
    local db = BR.profile
    local mem = db.rememberedConsumables
    if mem and mem[specId] and mem[specId][category] == spellID then
        return
    end
    -- Passive buff detection must not leak preferences across spec switches.
    if updateOnly and not (mem and mem[specId] and mem[specId][category]) then
        return
    end
    if not mem then
        mem = {}
        db.rememberedConsumables = mem
    end
    if not mem[specId] then
        mem[specId] = {}
    end
    mem[specId][category] = spellID
end

---Get the remembered spell ID for a category and spec.
---@param specId number?
---@param category string
---@return number? spellID
local function GetRemembered(specId, category)
    specId = BR.GameContext.GetMemoryKey(specId)
    if not specId then
        return nil
    end
    local mem = BR.profile.rememberedConsumables
    return mem and mem[specId] and mem[specId][category]
end

-- ============================================================================
-- CLICK-TO-CAST REMEMBER (PostClick path)
-- ============================================================================

---Remember a consumable that the player clicked on an addon action button.
---@param itemID number?
---@param buffFrame table?
local function RememberChoice(itemID, buffFrame)
    if not itemID or not buffFrame or buffFrame.buffCategory ~= "consumable" then
        return
    end
    if IsUnrememberedItem(itemID) then
        return
    end
    local ok, _, useSpellID = pcall(GetItemSpell, itemID)
    if not ok or not useSpellID then
        return
    end
    local resolvedFrame = buffFrame.mainFrame or buffFrame
    local cat = BR.BUFF_KEY_TO_CATEGORY[resolvedFrame.key]
    local specId = BR.GameContext.GetMemoryKey(BR.GameContext.GetPlayerSpecId())
    if not cat or not specId then
        return
    end
    Remember(specId, cat, useSpellID)
end

-- ============================================================================
-- COUNT-DELTA TRACKING (food and weapon enchants used outside the addon)
-- ============================================================================

---@type table<string, table<number, { count: number, useSpellID: number? }>>
local previousCounts = {}

---Remember the use spell of each food or weapon item whose count dropped since the last snapshot.
---@param buckets BagBuckets
---@param specId number?
local function DetectConsumedItems(buckets, specId)
    specId = BR.GameContext.GetMemoryKey(specId)
    if not specId then
        return
    end
    local isEating = BR.GameContext.Eating.IsEating()
    for category, oldItems in pairs(previousCounts) do
        if IsCountTracked(category) then
            for itemID, old in pairs(oldItems) do
                if old.useSpellID then
                    local newBucket = buckets[category] and buckets[category][itemID]
                    local newCount = newBucket and newBucket.count or 0
                    if newCount < old.count then
                        -- A food count drop outside of eating is a sale or a discard.
                        if category ~= "food" or isEating then
                            Remember(specId, category, old.useSpellID)
                        end
                    end
                end
            end
        end
    end
end

---Store the counts for the next DetectConsumedItems. The snapshot tables are reused to limit garbage.
---@param buckets BagBuckets
local function SnapshotCounts(buckets)
    for category, catTable in pairs(previousCounts) do
        if not buckets[category] then
            previousCounts[category] = nil
        else
            wipe(catTable)
        end
    end
    for category, entries in pairs(buckets) do
        if not previousCounts[category] then
            previousCounts[category] = {}
        end
        local catTable = previousCounts[category]
        for itemID, item in pairs(entries) do
            local prev = catTable[itemID]
            if prev then
                prev.count = item.count
                prev.useSpellID = item.useSpellID
            else
                catTable[itemID] = { count = item.count, useSpellID = item.useSpellID }
            end
        end
    end
end

-- ============================================================================
-- BAG SCAN
-- ============================================================================

---@class BagItem
---@field itemID number
---@field count number
---@field icon? number
---@field statLabel? string
---@field badge? string
---@field weaponClass? "edged"|"blunt"
---@field qualityAtlas? string
---@field useSpellID? number
---@field permanent? boolean
---@field placed? boolean

---@alias BagBuckets table<string, table<number, BagItem>> Consumable category -> item ID -> bag item

-- A scan makes a new table, so a reader detects a new scan by table identity.
---@type BagBuckets
local bagBuckets = {}
local bagScanDirty = true

local function InvalidateBagScan()
    bagScanDirty = true
end

---@param itemID number
---@return boolean
local function IsItemIgnored(itemID)
    return BR.profile.defaults.ignoredConsumableItems[itemID] == true
end

-- An ignored item leaves the scan. Without the snapshot reset, the count tracker reads
-- the drop to zero as a use of the item.
local function OnIgnoredItemsChanged()
    wipe(previousCounts)
    InvalidateBagScan()
end
BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
    if path == "defaults.ignoredConsumableItems" then
        OnIgnoredItemsChanged()
    end
end)
BR.CallbackRegistry:RegisterCallback("ProfileChanged", OnIgnoredItemsChanged)

---@param entry ConsumableItemInfo|boolean
---@return boolean
local function PlayerBenefits(entry)
    local key = type(entry) == "table" and entry.beneficiaries
    return not key or BR.ClassBenefits(key, BR.GameContext.PLAYER_CLASS)
end

local function ScanBags()
    if not C_Container or not C_Container.GetContainerNumSlots then
        bagBuckets = {}
        return
    end

    local itemSets = BR.ConsumableData.items
    ---@type BagBuckets
    local buckets = {}
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID and not IsItemIgnored(itemID) then
                for category, allowedSet in pairs(itemSets) do
                    local allowedEntry = allowedSet[itemID]
                    if
                        allowedEntry
                        and PlayerBenefits(allowedEntry)
                        and not (buckets[category] and buckets[category][itemID])
                    then
                        if not buckets[category] then
                            buckets[category] = {}
                        end
                        -- A failed count skips the item until the next bag scan.
                        local ok, count = pcall(C_Item.GetItemCount, itemID, false, true)
                        count = (ok and count) or 0
                        if count > 0 then
                            local info = C_Container.GetContainerItemInfo(bag, slot)
                            local icon = info and info.iconFileID or nil
                            ---@type BagItem
                            local bucket = {
                                itemID = itemID,
                                count = count,
                                icon = icon,
                            }
                            if type(allowedEntry) == "table" then
                                bucket.statLabel = allowedEntry.label
                                bucket.badge = allowedEntry.badge
                                bucket.weaponClass = allowedEntry.weaponClass
                                bucket.permanent = allowedEntry.permanent or nil
                                bucket.placed = allowedEntry.placed or nil
                            end
                            -- The item link carries the crafted quality tier.
                            local hyperlink = info and info.hyperlink
                            if hyperlink then
                                local suffix = hyperlink:match("Quality%-[%w%-]*Tier%d")
                                if suffix then
                                    bucket.qualityAtlas = "Professions-Icon-" .. suffix
                                end
                            end
                            -- The memory looks the item up by the spell it casts.
                            local okSpell, _, useSpellID = pcall(GetItemSpell, itemID)
                            if okSpell and useSpellID then
                                bucket.useSpellID = useSpellID
                            end
                            buckets[category][itemID] = bucket
                        end
                    end
                end
            end
        end
    end

    DetectConsumedItems(buckets, BR.GameContext.GetPlayerSpecId())
    SnapshotCounts(buckets)
    bagBuckets = buckets
end

---The consumable items in the bags, without the ignored items. The bags are scanned on the first read after an invalidation.
---@return BagBuckets
local function GetBagItems()
    if bagScanDirty then
        bagScanDirty = false
        ScanBags()
    end
    return bagBuckets
end

BR.GameContext.RegisterCache("consumables", InvalidateBagScan)

-- ============================================================================
-- EXPORT
-- ============================================================================

BR.ConsumableMemory = {
    Remember = Remember,
    GetRemembered = GetRemembered,
    IsUnrememberedSpell = IsUnrememberedSpell,
    IsUnrememberedItem = IsUnrememberedItem,
    IsCountTracked = IsCountTracked,
    RememberChoice = RememberChoice,
    GetBagItems = GetBagItems,
}
