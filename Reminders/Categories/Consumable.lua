local _, ns = ...
---@class BR
local BR = ns

-- Consumables: the auras, weapon enchants and bag items that the player uses up, and
-- the free or reusable items that share their reminders.

local Reminders = BR.Reminders
local ExpiryWanted = Reminders.CategoryAPI.ExpiryWanted
local VisibleForEveryBuff = Reminders.CategoryAPI.VisibleForEveryBuff
local GameContext = BR.GameContext
local AsSpellList = GameContext.Spells.AsList
local GetItemCountCached = GameContext.Items.Count
local GetTempWeaponEnchant = GameContext.Weapons.GetTempEnchant
local HasCasterForBuff = GameContext.Roster.HasCasterForBuff
local GetPlayerSpecId = GameContext.GetPlayerSpecId
local EatingCountdown = GameContext.Eating.Countdown
local ConsumableMemory = BR.ConsumableMemory
local RememberConsumable = ConsumableMemory.Remember
local IsCountTracked = ConsumableMemory.IsCountTracked
local IsUnrememberedSpell = ConsumableMemory.IsUnrememberedSpell
local GetBagItems = ConsumableMemory.GetBagItems
local GetRemembered = ConsumableMemory.GetRemembered
local CONSUMABLE_KIND_OF_BUFF = BR.CONSUMABLE_KIND_OF_BUFF
local GetWeaponSubclass = GameContext.Equipment.GetWeaponSubclass
local IsCategoryVisibleForContent = BR.Visibility.IsCategoryVisibleForContent
local HandSlot = BR.HandSlot
local IsFreeConsumableVisible = BR.Visibility.IsFreeConsumableVisible
local HAS_FREE_CONSUMABLE_FILTER = BR.HAS_FREE_CONSUMABLE_FILTER
local GetContentType = GameContext.GetContentType
local NarrowedContent = BR.NarrowedContent
local SettingKeyOf = BR.BuffIndex.SettingKeyOf
local ChargeCountText = BR.ChargeCountText
local Auras = BR.Auras
local UnitHasBuff = Auras.Has
local PlayerAuraByIcon = Auras.PlayerAuraByIcon
local LeadOf = BR.WarningLead.Of
local AuraField = BR.Secret.AuraField
local GetTime = GetTime
local ipairs = ipairs
local pairs = pairs
local type = type
local tsort = table.sort
local wipe = wipe

---Check if a consumable buff is free or reusable (freeConsumable flag, or a permanent item of its category in bags)
---@param buff ConsumableBuff
---@return boolean
local function IsFreeConsumable(buff)
    if buff.freeConsumable then
        return true
    end
    local entries = buff.consumableCategory and GetBagItems()[buff.consumableCategory]
    if entries then
        for _, item in pairs(entries) do
            if item.permanent then
                return true
            end
        end
    end
    return false
end

-- Bag items in click order per consumable category, built from the bag scan in clickOrderSource.
---@type table<string, BagItem[]>
local clickOrder = {}
---@type BagBuckets?
local clickOrderSource = nil
local clickOrderDirty = false

-- Aura spell of the consumable the player runs now, per consumable category.
---@type table<string, number>
local activeConsumableSpells = {}

local function SetActiveConsumableSpell(category, spellID)
    if activeConsumableSpells[category] == spellID then
        return
    end
    activeConsumableSpells[category] = spellID
    clickOrderDirty = true
end

-- Stack slots that the active auras take, per buff key.
---@type table<string, table<ConsumableStackSlot, true>>
local coveredSlots = {}
-- Item use spells that an active aura outranks, per buff key.
---@type table<string, table<number, true>>
local outrankedSpells = {}

---@param buff ConsumableBuff
---@param stackSlots table<number, ConsumableStackSlot[]>
local function UpdateStackBlocks(buff, stackSlots)
    local covered = {}
    for spellID, slots in pairs(stackSlots) do
        if UnitHasBuff("player", spellID) then
            for _, slot in ipairs(slots) do
                covered[slot] = true
            end
        end
    end
    coveredSlots[buff.key] = covered
    local outranked = {}
    local outrankedBy = buff.outrankedBy
    if outrankedBy then
        for useSpellID, auras in pairs(outrankedBy) do
            for _, id in ipairs(auras) do
                if UnitHasBuff("player", id) then
                    outranked[useSpellID] = true
                    break
                end
            end
        end
    end
    outrankedSpells[buff.key] = outranked
end

---True when an active aura takes a slot of the item or outranks it. An item with no slots is never blocked.
---@param buffKey string
---@param stackSlots table<number, ConsumableStackSlot[]>
---@param item BagItem
---@return boolean
local function IsStackBlocked(buffKey, stackSlots, item)
    local covered = coveredSlots[buffKey]
    local useSpellID = item.useSpellID
    local slots = covered and useSpellID and stackSlots[useSpellID]
    if slots then
        if outrankedSpells[buffKey][useSpellID] then
            return true
        end
        for _, slot in ipairs(slots) do
            if covered[slot] then
                return true
            end
        end
    end
    return false
end

---@param buff ConsumableBuff
---@param stackSlots table<number, ConsumableStackSlot[]>
---@return boolean hasAny The bags hold an item of the category
---@return boolean hasUnblocked The bags hold an item that IsStackBlocked passes
local function StackableItems(buff, stackSlots)
    local entries = GetBagItems()[buff.consumableCategory]
    if not entries then
        return false, false
    end
    local hasAny = false
    for _, item in pairs(entries) do
        hasAny = true
        if not IsStackBlocked(buff.key, stackSlots, item) then
            return true, true
        end
    end
    return hasAny, false
end

-- The sort reads these settings and the running consumable.
BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
    if
        path == "defaults.hideLegacyConsumables"
        or path == "defaults.preferReusableRunes"
        or path == "defaults.placedItemOrder"
    then
        clickOrderDirty = true
    end
end)

---@param buckets BagBuckets
local function BuildClickOrder(buckets)
    local specId = GetPlayerSpecId()
    local itemSets = BR.ConsumableData.items
    local defs = BR.profile.defaults
    local hideLegacy = defs.hideLegacyConsumables
    local preferReusableRunes = defs.preferReusableRunes
    local placedFirst = defs.placedItemOrder == "first"
    wipe(clickOrder)
    for category, entries in pairs(buckets) do
        ---@type BagItem[]
        local items = {}
        local allowedSet = itemSets[category]
        local runeFallback = preferReusableRunes and category == "rune" and {} or nil
        for itemID, item in pairs(entries) do
            local entry = allowedSet and allowedSet[itemID]
            if not (hideLegacy and type(entry) == "table" and entry.legacy) then
                if runeFallback and not item.permanent then
                    runeFallback[#runeFallback + 1] = item
                else
                    items[#items + 1] = item
                end
            end
        end
        -- The preference must never leave the player with nothing to click. With no
        -- reusable rune in the bags, the consumed runes come back.
        if runeFallback and #items == 0 then
            items = runeFallback
        end
        if #items > 0 then
            local rememberedSpell = GetRemembered(specId, category)
            local activeSpell = activeConsumableSpells[category]
            tsort(items, function(a, b)
                local aPlaced = a.placed == true
                if aPlaced ~= (b.placed == true) then
                    return aPlaced == placedFirst
                end
                -- A lower priority value sorts first.
                local aPri = allowedSet and allowedSet[a.itemID]
                local bPri = allowedSet and allowedSet[b.itemID]
                local aNum = type(aPri) == "table" and aPri.priority or nil
                local bNum = type(bPri) == "table" and bPri.priority or nil
                if (aNum ~= nil) ~= (bNum ~= nil) then
                    return aNum ~= nil
                end
                if aNum and bNum and aNum ~= bNum then
                    return aNum < bNum
                end
                -- Within a priority, the item of the running aura sorts first, so a refresh extends it.
                if activeSpell then
                    local aAct = a.useSpellID == activeSpell
                    local bAct = b.useSpellID == activeSpell
                    if aAct ~= bAct then
                        return aAct
                    end
                end
                if rememberedSpell then
                    local aRem = a.useSpellID == rememberedSpell
                    local bRem = b.useSpellID == rememberedSpell
                    if aRem ~= bRem then
                        return aRem
                    end
                end
                if a.count == b.count then
                    return a.itemID < b.itemID
                end
                return a.count > b.count
            end)
            clickOrder[category] = items
        end
    end
    clickOrderSource = buckets
    clickOrderDirty = false
end

-- Weapon subclasses that each weaponClass accepts.
local WEAPON = Enum.ItemWeaponSubclass
---@type table<WeaponClass, table<number, true>>
local WEAPON_CLASS_SUBCLASSES = {
    edged = {
        [WEAPON.Axe1H] = true,
        [WEAPON.Axe2H] = true,
        [WEAPON.Polearm] = true,
        [WEAPON.Sword1H] = true,
        [WEAPON.Sword2H] = true,
        [WEAPON.Dagger] = true,
    },
    blunt = { [WEAPON.Mace1H] = true, [WEAPON.Mace2H] = true, [WEAPON.Staff] = true, [WEAPON.Unarmed] = true },
}

---The hand whose temporary enchant the buff tracks.
---@param def BuffDef
---@return HandSlot? slot nil for a buff that is not a weapon buff
local function WeaponSlotOf(def)
    if def.checkWeaponEnchant then
        return HandSlot.MainHand
    end
    if def.checkWeaponEnchantOH then
        return HandSlot.OffHand
    end
    return nil
end

-- Filtered weapon item list per hand slot. It is rebuilt when the click order makes a
-- new list or the weapon in the hand changes.
---@type table<HandSlot, { source: BagItem[], subclass: number?, list: BagItem[] }>
local weaponFitCache = {}

---Drop the items that do not fit the weapon in the hand. The order of the sorted list stays.
---@param items BagItem[] Weapon category items in click order
---@param slot HandSlot
---@return BagItem[]
local function FilterForWeapon(items, slot)
    local subclass = GetWeaponSubclass(slot)
    local cached = weaponFitCache[slot]
    if cached and cached.source == items and cached.subclass == subclass then
        return cached.list
    end
    local list = {}
    for _, item in ipairs(items) do
        local accepted = item.weaponClass and WEAPON_CLASS_SUBCLASSES[item.weaponClass]
        if not accepted or (subclass and accepted[subclass]) then
            list[#list + 1] = item
        end
    end
    weaponFitCache[slot] = { source = items, subclass = subclass, list = list }
    return list
end

-- Unblocked item list of a stacking buff, rebuilt when the click order changes or a compute runs.
---@type table<string, { source: BagItem[], covered: table<ConsumableStackSlot, true>, list: BagItem[] }>
local stackFitCache = {}

---Drop the items that an active aura blocks. With every item blocked, the whole list stays, so
---that a click on an expiring reminder still drinks.
---@param buffKey string
---@param stackSlots table<number, ConsumableStackSlot[]>
---@param items BagItem[]
---@return BagItem[]
local function FilterStackBlocked(buffKey, stackSlots, items)
    local covered = coveredSlots[buffKey]
    if not covered then
        return items
    end
    local cached = stackFitCache[buffKey]
    if cached and cached.source == items and cached.covered == covered then
        return cached.list
    end
    local list = {}
    for _, item in ipairs(items) do
        if not IsStackBlocked(buffKey, stackSlots, item) then
            list[#list + 1] = item
        end
    end
    if #list == 0 then
        list = items
    end
    stackFitCache[buffKey] = { source = items, covered = covered, list = list }
    return list
end

---The bag items that a click on the consumable buff uses, in click order.
---@param buff BuffDef?
---@return BagItem[]? items nil when the bags hold none
local function GetClickItems(buff)
    if not buff then
        return nil
    end
    local category = CONSUMABLE_KIND_OF_BUFF[buff.key]
    if not category then
        return nil
    end
    local buckets = GetBagItems()
    if clickOrderDirty or buckets ~= clickOrderSource then
        BuildClickOrder(buckets)
    end
    local items = clickOrder[category]
    local slot = WeaponSlotOf(buff)
    if items and slot then
        items = FilterForWeapon(items, slot)
    end
    local stackSlots = buff.stackSlots
    if items and stackSlots then
        items = FilterStackBlocked(buff.key, stackSlots, items)
    end
    return items and #items > 0 and items or nil
end

---Check if player is missing a consumable buff, weapon enchant, or inventory item (returns true if missing)
---@param buff ConsumableBuff
---@return boolean shouldShow
---@return number? remainingTime seconds remaining if buff is present and has a duration
---@return number? activeSpellID the specific spell ID that matched (for multi-spell consumables)
---@return number? itemCount total count of items in inventory (for item-based consumables)
---@return number? duration Full duration of the matched aura. A weapon enchant reports nil
local function ShouldShowConsumableBuff(buff)
    if buff.customCheck then
        return buff.customCheck()
    end
    if buff.spellID then
        local category = buff.consumableCategory
        local stackSlots = buff.stackSlots
        if stackSlots then
            UpdateStackBlocks(buff, stackSlots)
        end
        for _, id in ipairs(AsSpellList(buff.spellID)) do
            local hasBuff, remaining, _, duration = UnitHasBuff("player", id)
            if hasBuff then
                -- A count-tracked category remembers the item use spell, which can
                -- differ from the aura (a food applies Well Fed).
                if category and not IsCountTracked(category) and not IsUnrememberedSpell(id) then
                    RememberConsumable(GetPlayerSpecId(), category, id, true)
                end
                if category then
                    SetActiveConsumableSpell(category, id)
                end
                if stackSlots then
                    local _, hasUnblocked = StackableItems(buff, stackSlots)
                    if hasUnblocked then
                        return true
                    end
                end
                return false, remaining, id, nil, duration
            end
        end
        if category then
            SetActiveConsumableSpell(category, nil)
        end
        -- A drink that the game refuses would leave the reminder up for good.
        if stackSlots then
            local hasAny, hasUnblocked = StackableItems(buff, stackSlots)
            if hasAny and not hasUnblocked then
                return false
            end
        end
    end

    -- Match by icon, for example icon 136000 of every food buff
    if buff.buffIconID then
        local auraData = PlayerAuraByIcon(buff.buffIconID)
        if auraData then
            local remaining = nil
            local exp = AuraField(auraData, "expirationTime")
            if exp and exp > 0 then
                remaining = exp - GetTime()
            end
            return false, remaining, nil, nil, AuraField(auraData, "duration")
        end
    end

    local weaponSlot = WeaponSlotOf(buff)
    if weaponSlot then
        local tempID, remaining = GetTempWeaponEnchant(weaponSlot)
        if tempID then
            return false, remaining
        end
    end

    local itemID = buff.itemID
    if itemID then
        local live = buff.itemHasCharges
        local totalCount
        if type(itemID) == "table" then
            totalCount = 0
            for _, id in ipairs(itemID) do
                totalCount = totalCount + GetItemCountCached(id, live)
            end
        else
            totalCount = GetItemCountCached(itemID, live)
        end
        if totalCount > 0 then
            return false, nil, nil, totalCount
        end
    end

    -- Nothing to check: report not missing.
    if not buff.spellID and not buff.buffIconID and not weaponSlot and not buff.itemID then
        return false, nil
    end

    return true, nil
end

---@class ConsumableRefresh
---@field visible boolean
---@field visibleNoReadyCheck boolean
---@field freeVisible boolean
---@field delveFoodOnly? boolean
---@field contentType ContentType
---@field narrowed? table<string, ConsumableContent>

---@type ConsumableRefresh
local refresh = { visible = false, visibleNoReadyCheck = false, freeVisible = false, contentType = "openWorld" }

-- A scenario reads the dungeon row of a grid, so the narrowing matches the content type, not the row.
---@type table<ConsumableContent, table<ContentType, true>>
local NARROWED_CONTENT = {}
for content, rows in pairs(BR.CONSUMABLE_CONTENT_ROWS) do
    NARROWED_CONTENT[content] = {}
    for _, row in ipairs(rows) do
        NARROWED_CONTENT[content][row] = true
    end
end

---Whether the Missing items choice hides the reminder of a bag-item consumable that the bags lack.
---@param buff ConsumableBuff
---@param db BRProfile
---@return boolean
local function HiddenWithoutItems(buff, db)
    local mode = db.defaults.missingItems
    if mode == "always" or (mode == "readyCheck" and GameContext.IsInReadyCheck()) then
        return false
    end
    return buff.consumableCategory ~= nil and GetClickItems(buff) == nil
end

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.consumable,
    visibility = VisibleForEveryBuff,
    prepare = function(ctx)
        local db = ctx.db
        refresh.visible = IsCategoryVisibleForContent("consumable")
        local visibleNoReadyCheck = IsCategoryVisibleForContent("consumable", true)
        refresh.visibleNoReadyCheck = visibleNoReadyCheck
        refresh.delveFoodOnly = db.defaults.delveFoodOnly and GameContext.IsInDelve()
        refresh.contentType = GetContentType()
        refresh.narrowed = db.consumableContent
        if HAS_FREE_CONSUMABLE_FILTER and db.defaults.freeConsumableMode == "override" then
            refresh.freeVisible = IsFreeConsumableVisible(db)
        else
            refresh.freeVisible = visibleNoReadyCheck
        end
    end,
    ---@param buff ConsumableBuff
    gate = function(buff)
        local visible
        if IsFreeConsumable(buff) then
            visible = refresh.freeVisible
        else
            visible = buff.ignoresReadyCheckFilter and refresh.visibleNoReadyCheck or refresh.visible
            local content = NarrowedContent(refresh.narrowed, SettingKeyOf(buff.key))
            if content and not NARROWED_CONTENT[content][refresh.contentType] then
                return false
            end
        end
        if not visible then
            return false
        end
        return (not buff.casterClass or HasCasterForBuff(buff.casterClass))
            and not (refresh.delveFoodOnly and buff.key ~= "delveFood")
    end,
    ---@param buff ConsumableBuff
    detect = function(buff, ctx, out)
        local db = ctx.db
        local shouldShow, remainingTime, activeSpellID, itemCount, auraDuration = ShouldShowConsumableBuff(buff)
        if buff.consumableCategory == "food" then
            out.countdownEnd, out.countdownDuration, out.progressText, out.countdownIcon = EatingCountdown()
        end
        if shouldShow then
            if out.countdownEnd or not HiddenWithoutItems(buff, db) then
                out.state = "missing"
            end
        elseif buff == BR.CHARGED_CONSUMABLE and itemCount and db.defaults.healthstoneLowStock then
            if itemCount <= db.defaults.healthstoneThreshold then
                out.state, out.text = "lowStock", ChargeCountText(itemCount, buff.itemMaxCharges)
            end
        else
            out.state, out.remaining = "present", remainingTime
            if ExpiryWanted("consumable", buff) then
                out.lead = LeadOf(auraDuration or buff.enchantDuration, ctx.threshold, ctx.floor, ctx.share)
                if type(buff.spellID) == "table" and activeSpellID then
                    out.icon = BR.Icons.GetBuffTexture(activeSpellID)
                end
            end
        end
    end,
}

Reminders.RegisterCategory("consumable", handler)

BR.ConsumableCategory = {
    GetClickItems = GetClickItems,
    WeaponSlotOf = WeaponSlotOf,
}
