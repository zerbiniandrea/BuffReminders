local _, ns = ...
---@class BR
local BR = ns

-- What a click casts and on whom.

local AsSpellList = BR.GameContext.Spells.AsList
local FirstOwnedItem = BR.GameContext.Items.FirstOwned
local RaidCategory = BR.RaidCategory
local HandSlot = BR.HandSlot
local GetMissingUnits = RaidCategory.GetMissingUnits
local GetRenewTargets = RaidCategory.GetRenewTargets
local GetChoiceState = RaidCategory.GetChoiceState
local BuffTargets = BR.BuffTargets
local TargetMemory = BR.TargetMemory
local CustomItemMode = BR.CustomCategory.ItemMode
local Roster = BR.GameContext.Roster
local CastRange = Roster.CastRange
local Plain = BR.Secret.Plain
local Reach = BR.Reach
local KnownRank = Reach.KnownRank
local GroupCastMin = Reach.GroupCastMin
local GroupCastRank = Reach.GroupCastRank
local PickGroupTarget = Reach.PickGroupTarget
local IsSpellKnown = C_SpellBook.IsSpellKnown
local GetWeaponSubclass = BR.GameContext.Equipment.GetWeaponSubclass
local GetPlayerSpecId = BR.GameContext.GetPlayerSpecId
local GetBagItems = BR.ConsumableMemory.GetBagItems
local GetRemembered = BR.ConsumableMemory.GetRemembered
local BUFF_KEY_TO_CATEGORY = BR.BUFF_KEY_TO_CATEGORY
local tsort = table.sort
local pairs = pairs
local wipe = wipe

---@class ClickActions
local ClickActions = {}

---The group unit of a character name: a roster name, else a name that the game
---resolves, such as a pin typed without its realm.
---@param name string
---@return string?
local function ValidUnitOfName(name)
    local units = Roster.GetValidUnits()
    for _, data in ipairs(units) do
        if data.name == name then
            return data.unit
        end
    end
    if Plain(UnitExists(name)) ~= true then
        return nil
    end
    for _, data in ipairs(units) do
        if Plain(UnitIsUnit(data.unit, name)) == true then
            return data.unit
        end
    end
    return nil
end

---The first player in the group with the role, who can receive a cast.
---@param role RoleType
---@return string?
local function ValidUnitOfRole(role)
    for _, data in ipairs(Roster.GetValidUnits()) do
        if data.isPlayer and not data.isPhased and Roster.GetUnitRole(data) == role then
            return data.unit
        end
    end
    return nil
end

---The unit in range whose renewal ends first, else the seed, which is not range-checked.
---@param units string[]
---@param remaining table<string, number>
---@param seed string?
---@param spellID number?
---@return string? soonest
---@return string? unmeasured The unit with an unmeasured range whose renewal ends first
local function SoonestInRange(units, remaining, seed, spellID)
    local soonest, unmeasured = seed, nil
    for i = 1, #units do
        local unit = units[i]
        local reach = CastRange(unit, spellID)
        if reach == true then
            if not soonest or remaining[unit] < remaining[soonest] then
                soonest = unit
            end
        elseif reach == nil and (not unmeasured or remaining[unit] < remaining[unmeasured]) then
            unmeasured = unit
        end
    end
    return soonest, unmeasured
end

---The player if listed, else the first missing member in range, else the renewal in
---range that ends first, else the first missing member whose range is unmeasured, else
---the renewal with an unmeasured range that ends first.
---@param buff GroupBuff
---@return string? unit nil: no member who lacks the buff or needs a renewal is in range
local function MissingUnit(buff)
    local units = GetMissingUnits(buff.key)
    local renew = GetRenewTargets(buff.key)
    local renewUnits = renew and renew.units
    if not units or not (units[1] or (renewUnits and renewUnits[1])) then
        return "player"
    end
    for i = 1, #units do
        if units[i] == "player" then
            return "player"
        end
    end
    local spellID = KnownRank(buff)
    local unmeasured
    for i = 1, #units do
        local reach = CastRange(units[i], spellID)
        if reach then
            return units[i]
        elseif reach == nil and not unmeasured then
            unmeasured = units[i]
        end
    end
    if not (renew and renewUnits) then
        return unmeasured
    end
    local soonest, unmeasuredRenew = SoonestInRange(renewUnits, renew.remaining, nil, spellID)
    return soonest or unmeasured or unmeasuredRenew
end

---Out of combat only: a pin or memory name compare reads unit identity.
---@param buff GroupBuff
---@param category GroupBuffCategory
---@return string? unit nil: default targeting
---@return boolean? blocked No valid target: the pin is not in the group, or no member who needs the buff is in range
function ClickActions.GetCastUnit(buff, category)
    local target = BuffTargets.Resolve(buff, category)
    if target == "group" then
        if not buff.castOnMissing then
            return "player"
        end
        local unit = MissingUnit(buff)
        if unit then
            return unit
        end
        return nil, true
    end
    if target == "self" then
        return "player"
    end
    if target == "anyone" then
        return nil
    end
    local pinned = buff.pinnedTarget and buff.pinnedTarget()
    if pinned then
        local unit = ValidUnitOfName(pinned)
        if unit then
            return unit
        end
        -- A dead or offline member is still in the group. The cast fails, but on the pin only.
        if Plain(UnitExists(pinned)) == true then
            return pinned
        end
        return nil, true
    end
    local name = TargetMemory.Get(buff.key)
    local unit = name and ValidUnitOfName(name)
    if unit then
        return unit
    end
    if target == "tankOrSelf" then
        return "player"
    end
    unit = buff.fallbackRole and ValidUnitOfRole(buff.fallbackRole)
    if unit then
        return unit
    end
    if target == "allyOrSelf" and BR.GameContext.IsAlone() then
        return "player"
    end
    return nil
end

---The unit that a click on the buff casts on, from the target rule of its category.
---@param def BuffDef?
---@param category string
---@return string? unit nil: default targeting
---@return boolean? blocked The click casts nothing
function ClickActions.GetTarget(def, category)
    if def and BuffTargets.DEFAULT_TARGET[category] then
        return ClickActions.GetCastUnit(def --[[@as GroupBuff]], category)
    end
    if category == "self" then
        return "player"
    end
    return nil
end

---Whether a click on the buff casts on one member that the addon picks.
---@param def BuffDef
---@param category string
---@return boolean?
function ClickActions.PicksMember(def, category)
    return BuffTargets.DEFAULT_TARGET[category]
        and BuffTargets.PicksUnit(BuffTargets.Resolve(def, category --[[@as GroupBuffCategory]]))
end

-- Range of each listed member, read once per pick.
---@type table<string, boolean>
local inRange = {}
-- The missing members, then the members who need a renewal, reused on each pick.
---@type string[]
local listedUnits = {}

---A member of the largest set of listed members who share a class and want the same
---choice. Members in range come first.
---@param key string
---@param withRenewals boolean The members who need a renewal are listed too
---@return string? unit
---@return StanceChoice? choice
---@return number count Members in the set
local function PickChoiceTarget(key, withRenewals)
    local units = GetMissingUnits(key)
    local state = GetChoiceState(key)
    if not units or not state then
        return nil, nil, 0
    end
    wipe(listedUnits)
    for i = 1, #units do
        listedUnits[i] = units[i]
    end
    if withRenewals then
        local renewUnits = state.renewUnits
        for i = 1, #renewUnits do
            listedUnits[#listedUnits + 1] = renewUnits[i]
        end
    end
    local total = #listedUnits
    if total == 0 then
        return nil, nil, 0
    end
    local wanted, renewChoices, classes = state.wanted, state.renewChoices, state.classes
    wipe(inRange)
    local anyInRange = false
    for i = 1, total do
        local unit = listedUnits[i]
        local unitInRange = CastRange(unit) == true
        inRange[unit] = unitInRange
        anyInRange = anyInRange or unitInRange
    end
    local bestUnit, bestChoice, bestCount = nil, nil, 0
    for i = 1, total do
        local unit = listedUnits[i]
        if inRange[unit] or not anyInRange then
            local choice = wanted[unit] or renewChoices[unit]
            local count = 0
            for j = 1, total do
                local other = listedUnits[j]
                if
                    (inRange[other] or not anyInRange)
                    and (wanted[other] or renewChoices[other]) == choice
                    and classes[other] == classes[unit]
                then
                    count = count + 1
                end
            end
            if count > bestCount then
                bestUnit, bestChoice, bestCount = unit, choice, count
            end
        end
    end
    return bestUnit, bestChoice, bestCount
end

---Single-target cast of a click on a classChoices buff: the picked choice and its
---target. With no member missing, it renews the expiring choice that ends first on a
---member in range, else on one whose range is unmeasured. If the target of a missing choice is unknown, only the choice
---that the player lacks is cast. nil = the click casts nothing.
---@param buff RaidBuff
---@return number? spellID
---@return string? unit
function ClickActions.GetChoiceCast(buff)
    local state = GetChoiceState(buff.key)
    if not state then
        return nil
    end
    local unit, choice = PickChoiceTarget(buff.key, false)
    if unit and choice then
        return buff.classChoices.castID(choice), unit
    end
    if state.missing > 0 then
        if not state.selfWanted then
            return nil
        end
        return buff.classChoices.castID(state.selfWanted), "player"
    end
    local soonest, unmeasured = SoonestInRange(state.renewUnits, state.renewRemaining, unit)
    unit = soonest or unmeasured
    if not unit then
        return nil
    end
    return buff.classChoices.castID(state.renewChoices[unit]), unit
end

---Highest group rank of the buff that the player knows and can cast, and
---its target, when the group cast mode allows it and enough members that the rank
---reaches lack the buff or need a renewal. A classChoices buff casts the Greater rank of the picked choice
---on a member of its class, because that rank reaches the whole class. Every counted
---member of the class must want the choice, because the Greater rank replaces the
---choice that the player gives each of them.
---@param buff RaidBuff
---@return number? spellID
---@return string? unit
---@return number? group The raid subgroup that the rank reaches. nil outside a raid and for a classChoices buff
function ClickActions.GetGroupCast(buff)
    local missingUnits = GetMissingUnits(buff.key)
    if not missingUnits then
        return nil
    end
    if buff.classChoices then
        local minCount = GroupCastMin()
        local state = GetChoiceState(buff.key)
        if not minCount or not state or #missingUnits + #state.renewUnits < minCount then
            return nil
        end
        local unit, choice, count = PickChoiceTarget(buff.key, true)
        if not unit or not choice or count < minCount or state.classWant[state.classes[unit]] ~= choice then
            return nil
        end
        local spellID = GroupCastRank(choice.groupCast)
        if not spellID then
            return nil
        end
        return spellID, unit
    end
    local spellID, minCount = GroupCastRank(buff.groupCast)
    if not spellID or not minCount then
        return nil
    end
    local renew = GetRenewTargets(buff.key)
    if #missingUnits + (renew and #renew.units or 0) < minCount then
        return nil
    end
    local unit, group = PickGroupTarget(missingUnits, renew, spellID, minCount)
    if not unit then
        return nil
    end
    return spellID, unit, group
end

---@param units string[]?
---@param unit string
---@return boolean
local function IsListed(units, unit)
    if not units then
        return false
    end
    for i = 1, #units do
        if units[i] == unit then
            return true
        end
    end
    return false
end

---Whether the unit lacked the buff at the last refresh, or its classChoices choice from the player is in
---its warning window.
---@param key string
---@param unit string
---@return boolean
local function NeedsBuff(key, unit)
    local state = GetChoiceState(key)
    return IsListed(GetMissingUnits(key), unit) or IsListed(state and state.renewUnits, unit)
end

---The item that a click on the custom buff uses.
---@param buff CustomBuff
---@return number?
function ClickActions.GetCustomItem(buff)
    local items = buff.itemIDs
    if not items then
        return nil
    end
    return FirstOwnedItem(items, CustomItemMode(buff)) or AsSpellList(items)[1]
end

local GetConsumableSpell = BR.ConsumableCategory.GetActiveSpell
local GetCoveredSlots = BR.ConsumableCategory.GetCoveredSlots
local IsStackBlocked = BR.ConsumableCategory.IsStackBlocked

-- Bag items in click order per consumable category, built from the bag scan in clickOrderSource.
---@type table<string, BagItem[]>
local clickOrder = {}
---@type BagBuckets?
local clickOrderSource = nil
local clickOrderDirty = false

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
BR.CallbackRegistry:RegisterCallback("ActiveConsumableChanged", function()
    clickOrderDirty = true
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
            local activeSpell = GetConsumableSpell(category)
            tsort(items, function(a, b)
                local aPlaced = a.placed == true
                if aPlaced ~= (b.placed == true) then
                    return aPlaced == placedFirst
                end
                -- A lower priority value sorts first.
                local aPri = allowedSet and allowedSet[a.itemID]
                local bPri = allowedSet and allowedSet[b.itemID]
                local aNum = type(aPri) == "number" and aPri or (type(aPri) == "table" and aPri.priority) or nil
                local bNum = type(bPri) == "number" and bPri or (type(bPri) == "table" and bPri.priority) or nil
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

-- Filtered weapon item list per hand slot. It is rebuilt when the click order makes a
-- new list or the weapon in the hand changes.
---@type table<HandSlot, { source: BagItem[], subclass: number|false, list: BagItem[] }>
local weaponFitCache = {}

---Drop the items that do not fit the weapon in the hand. The order of the sorted list stays.
---@param items BagItem[] Weapon category items in click order
---@param slot HandSlot
---@return BagItem[]
local function FilterForWeapon(items, slot)
    local subclass = GetWeaponSubclass(slot) or false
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
---@type table<string, { source: BagItem[], covered: table, list: BagItem[] }>
local stackFitCache = {}

---Drop the items that an active aura blocks. With every item blocked, the whole list stays, so
---that a click on an expiring reminder still drinks.
---@param buffKey string
---@param stackSlots table<number, ConsumableStackSlot[]>
---@param items BagItem[]
---@return BagItem[]
local function FilterStackBlocked(buffKey, stackSlots, items)
    local covered = GetCoveredSlots(buffKey)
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
---@param buff BuffDef
---@return BagItem[]? items nil when the bags hold none
function ClickActions.GetConsumableItems(buff)
    if not buff then
        return nil
    end
    local category = BUFF_KEY_TO_CATEGORY[buff.key]
    if not category then
        return nil
    end
    local buckets = GetBagItems()
    if clickOrderDirty or buckets ~= clickOrderSource then
        BuildClickOrder(buckets)
    end
    local items = clickOrder[category]
    local slot = buff.checkWeaponEnchant and HandSlot.MainHand or buff.checkWeaponEnchantOH and HandSlot.OffHand or nil
    if items and slot then
        items = FilterForWeapon(items, slot)
    end
    local stackSlots = buff.stackSlots
    if items and stackSlots then
        items = FilterStackBlocked(buff.key, stackSlots, items)
    end
    return items and #items > 0 and items or nil
end

-- Refresh item list per buff, rebuilt when its source list changes.
---@type table<string, { source: BagItem[], list: BagItem[] }>
local refreshItemsCache = {}

---The items that refresh an expiring consumable: items[1] and the other items that cast its use spell,
---in click order.
---@param buffKey string
---@param items BagItem[]
---@return BagItem[]
function ClickActions.GetRefreshItems(buffKey, items)
    local cached = refreshItemsCache[buffKey]
    if cached and cached.source == items then
        return cached.list
    end
    local first = items[1]
    local list = { first }
    local spellID = first and first.useSpellID
    if spellID then
        for i = 2, #items do
            if items[i].useSpellID == spellID then
                list[#list + 1] = items[i]
            end
        end
    end
    refreshItemsCache[buffKey] = { source = items, list = list }
    return list
end

---@param spellIDs number|number[]|nil
---@return number?
local function GetCastableSpellID(spellIDs)
    if spellIDs == nil then
        return nil
    end
    if type(spellIDs) ~= "table" then
        return IsSpellKnown(spellIDs) and spellIDs or nil
    end
    for _, id in ipairs(spellIDs) do
        if IsSpellKnown(id) then
            return id
        end
    end
    return nil
end

---The spell that a click on the buff casts.
---@param buff BuffDef
---@return number?
function ClickActions.GetCastableSpell(buff)
    if buff.excludeSpellIDs and GetCastableSpellID(buff.excludeSpellIDs) then
        return nil
    end
    if buff.requiresSpellID and not GetCastableSpellID(buff.requiresSpellID) then
        return nil
    end
    if buff.requireSpecId then
        local specId = BR.GameContext.GetPlayerSpecId()
        if specId and specId ~= buff.requireSpecId then
            return nil
        end
    end
    -- Prefer the role spell so the cast matches the icon the player sees.
    if not buff.castSpellID and buff.icons and buff.icons.byRole then
        local role = BR.GameContext.GetPlayerRole()
        local roleSpell = role and buff.icons.byRole[role]
        if roleSpell and IsSpellKnown(roleSpell) then
            return roleSpell
        end
    end
    return GetCastableSpellID(buff.castSpellID or buff.spellID)
end

---The known spell that a click on the custom buff casts. A caller resolves macro and item actions first.
---@param buff CustomBuff
---@return number?
function ClickActions.GetCustomSpell(buff)
    if buff.clickAction == "spell" then
        if buff.castSpellID and IsSpellKnown(buff.castSpellID) then
            return buff.castSpellID
        end
        return nil
    end
    local spellID = buff.spellID
    if type(spellID) == "table" then
        spellID = spellID[1]
    end
    if spellID and IsSpellKnown(spellID) then
        return spellID
    end
    return nil
end

---Click to cast governs casting. A chat request and a custom buff with its own click action
---answer their own settings, so both stay clickable where click-to-cast is off.
---@param category string?
---@param def BuffDef?
---@param hasChatRequest boolean
---@return boolean
function ClickActions.KeepsClickWhenCastOff(category, def, hasChatRequest)
    if hasChatRequest then
        return true
    end
    return category == "custom" and def ~= nil and def.clickAction ~= nil
end

-- The single-target ranks of each group-cast buff, highest first. The buff data is static.
---@type table<string, number[]>
local singleRanksByKey = {}
local variantChoices = {}
-- One reused table per list of group ranks, so a sync pass does not allocate.
---@type table<GroupCastRank[], SubChoiceSpell>
local groupChoiceByRanks = {}

---@param def RaidBuff
---@return number[]
local function SingleRanks(def)
    local ranks = singleRanksByKey[def.key]
    if ranks then
        return ranks
    end
    local isGroup = {}
    for _, rank in ipairs(def.groupCast) do
        isGroup[rank.spellID] = true
    end
    ranks = {}
    local ids = def.spellID
    if type(ids) ~= "table" then
        ids = { ids }
    end
    ---@cast ids number[]
    for _, id in ipairs(ids) do
        if not isGroup[id] then
            ranks[#ranks + 1] = id
        end
    end
    singleRanksByKey[def.key] = ranks
    return ranks
end

---The version of a buff that the main click does not cast: the single ranks after a group rank, else the
---group rank that the player can cast.
---@param groupRanks GroupCastRank[]
---@param singleRanks number[] Highest rank first
---@param spellID number The cast of the main click
---@return SubChoice?
function ClickActions.OtherVersion(groupRanks, singleRanks, spellID)
    for _, rank in ipairs(groupRanks) do
        if rank.spellID == spellID then
            return singleRanks
        end
    end
    local groupID = Reach.GroupRank(groupRanks)
    if not groupID then
        return nil
    end
    local choice = groupChoiceByRanks[groupRanks]
    if choice then
        choice.spellID = groupID
    else
        choice = { spellID = groupID }
        groupChoiceByRanks[groupRanks] = choice
    end
    return choice
end

-- A raid buff with a group version offers the variant that the main click does not
-- cast, on a member who lacks the buff.
---@type SubChoiceRow
local GROUP_VARIANT_ROW = {
    choiceUnit = function(def)
        return ClickActions.GetCastUnit(def, "raid") or "player"
    end,
    pick = function(def)
        local groupID, groupUnit = ClickActions.GetGroupCast(def)
        if groupID then
            return groupID, groupUnit or "player"
        end
        local spellID = ClickActions.GetCastableSpell(def)
        return spellID, spellID and ClickActions.GetCastUnit(def, "raid")
    end,
    others = function(def, _, spellID)
        wipe(variantChoices)
        variantChoices[1] = ClickActions.OtherVersion(def.groupCast, SingleRanks(def), spellID)
        return variantChoices
    end,
}

---The choice row of a buff: its own row, or the group variant of a group-cast raid buff.
---@param def BuffDef?
---@return SubChoiceRow?
function ClickActions.RowOf(def)
    if not def or not BR.HasChoiceRow(def) then
        return nil
    end
    return def.subChoices or GROUP_VARIANT_ROW
end

---The last pick that a read made while the buff was held.
---@class PickRecord
---@field held boolean The cursor is on the icon of the buff or on its row
---@field spellID? number
---@field unit? string
---@field guid? string

-- The pick record of each buff, by buff key.
---@type table<string, PickRecord>
local pickByKey = {}

---Keep the pick of the buff while it stays valid, so that the click casts on the
---person that the tooltip names. Pair every call with ReleasePick.
---@param key string
function ClickActions.HoldPick(key)
    local record = pickByKey[key]
    if record then
        record.held = true
    else
        pickByKey[key] = { held = true }
    end
end

---@param key string
function ClickActions.ReleasePick(key)
    local record = pickByKey[key]
    if record then
        record.held, record.spellID, record.unit = false, nil, nil
    end
end

---Drop the pick after a click. A held buff picks again on the next read.
---@param key string
function ClickActions.ForgetPick(key)
    local record = pickByKey[key]
    if record then
        record.unit = nil
    end
end

---The remembered pick, while its unit is the same player and still lacks or
---renews the buff, is in range and is not phased. Only a classChoices buff keeps
---a pick, because its pick can change with range.
---@param def RaidBuff|UtilityBuff
---@return number? spellID
---@return string? unit
local function RememberedPick(def)
    local record = pickByKey[def.key]
    local unit = record and record.unit
    local guid = record and record.guid
    if not def.classChoices or not unit or not guid or Plain(UnitGUID(unit)) ~= guid then
        return nil
    end
    if not NeedsBuff(def.key, unit) then
        return nil
    end
    if unit ~= "player" and (CastRange(unit) ~= true or Plain(UnitPhaseReason(unit)) ~= nil) then
        return nil
    end
    return record.spellID, unit
end

---The cast of the main icon: the remembered pick, else a new pick. A held buff records the new pick.
---@param def RaidBuff|UtilityBuff A buff with a choice row
---@return number? spellID
---@return string? unit
function ClickActions.CurrentPick(def)
    local spellID, unit = RememberedPick(def)
    if spellID then
        return spellID, unit
    end
    spellID, unit = ClickActions.RowOf(def).pick(def)
    local record = pickByKey[def.key]
    if record and record.held then
        local guid = unit and Plain(UnitGUID(unit))
        if spellID ~= record.spellID or unit ~= record.unit or guid ~= record.guid then
            record.spellID, record.unit, record.guid = spellID, unit, guid
            BR.CallbackRegistry:TriggerEvent("ClickPickChanged", def.key)
        end
    end
    return spellID, unit
end

---The target of the choice buttons of a buff.
---@param def RaidBuff|UtilityBuff A buff with a choice row
---@return string? unit
function ClickActions.ChoiceUnit(def)
    local row = ClickActions.RowOf(def)
    if row and row.choiceUnit then
        return row.choiceUnit(def)
    end
    local _, unit = ClickActions.CurrentPick(def)
    return unit
end

---The cast of a click on a castOnMissing buff, read at click time. The stored action
---of a classChoices buff holds any known spell: the member that the click picks names
---the spell.
---@param pickDef RaidBuff
---@param spellID number? The spell of the stored action
---@return number? spellID nil casts nothing
---@return string? unit
---@return boolean? blocked No member who needs the buff is in range
---@return number? group The raid subgroup that a group rank reaches
function ClickActions.PickDefCast(pickDef, spellID)
    if pickDef.subChoices then
        return ClickActions.CurrentPick(pickDef)
    end
    local groupSpellID, groupUnit, group = ClickActions.GetGroupCast(pickDef)
    if groupSpellID then
        return groupSpellID, groupUnit, nil, group
    end
    if pickDef.classChoices then
        return ClickActions.GetChoiceCast(pickDef)
    end
    local unit, blocked = ClickActions.GetCastUnit(pickDef, "raid")
    if blocked then
        return nil, nil, true
    end
    return spellID, unit
end

---The cast that a click on a castOnMissing raid buff picks now.
---@param def RaidBuff
---@return number? spellID nil casts nothing
---@return string? unit
---@return boolean? blocked No member who needs the buff is in range
function ClickActions.RaidPickCast(def)
    local storedID = ClickActions.GetCastableSpell(def)
    if not storedID then
        return nil
    end
    local spellID, unit, blocked = ClickActions.PickDefCast(def, storedID)
    return spellID, unit, blocked
end

local FEL_DOMINATION_ID = BR.BuffData.petSpells.felDomination
ClickActions.FEL_DOMINATION_ID = FEL_DOMINATION_ID

---Whether a pet summon casts Fel Domination first.
---@return boolean?
function ClickActions.UsesFelDomination()
    return (BR.profile.defaults or {}).useFelDomination and IsSpellKnown(FEL_DOMINATION_ID)
end

---Macro lines that run before and after a click uses the item of a buff.
---@param key string Buff key
---@return string? before
---@return string? after
function ClickActions.GetItemMacroLines(key)
    if key ~= "food" then
        return nil, nil
    end
    local defaults = BR.profile.defaults
    local before, after = defaults.foodMacroBefore, defaults.foodMacroAfter
    return before ~= "" and before or nil, after ~= "" and after or nil
end

BR.ClickActions = ClickActions
