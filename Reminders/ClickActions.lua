local _, ns = ...
---@class BR
local BR = ns

-- What a click casts and on whom, and the action that the display wires for it.

local AsSpellList = BR.GameContext.Spells.AsList
local FirstOwnedItem = BR.GameContext.Items.FirstOwned
local RaidCategory = BR.RaidCategory
local HandSlot = BR.HandSlot
local GetMissingUnits = RaidCategory.GetMissingUnits
local GetRenewTargets = RaidCategory.GetRenewTargets
local GetChoiceState = RaidCategory.GetChoiceState
local BuffTargets = BR.BuffTargets
local ChatRequest = BR.ChatRequest
local IsCategoryClickable = BR.Config.IsCategoryClickable
local IsCountdownEntry = BR.Reminders.IsCountdownEntry
local PLAYER_CLASS = BR.GameContext.PLAYER_CLASS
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
local FitRank = Reach.FitRank
local IsKnown = BR.GameContext.Spells.IsKnown
local FirstKnown = BR.GameContext.Spells.FirstKnown
local KnowsAny = BR.GameContext.Spells.KnowsAny
local GetWeaponSubclass = BR.GameContext.Equipment.GetWeaponSubclass
local RepairUsesItem = BR.GameContext.Equipment.RepairUsesItem
local GetPlayerSpecId = BR.GameContext.GetPlayerSpecId
local GetBagItems = BR.ConsumableMemory.GetBagItems
local GetRemembered = BR.ConsumableMemory.GetRemembered
local CONSUMABLE_KIND_OF_BUFF = BR.CONSUMABLE_KIND_OF_BUFF
local GROUP_DEFAULTS = BR.GROUP_DEFAULTS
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
    if target == "allyOrSelf" and BR.GameContext.IsAlone() then
        return "player"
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
    return nil
end

---The unit that a click on the buff casts on, from the target rule of its category.
---@param def BuffDef?
---@param category CategoryName
---@return string? unit nil: default targeting
---@return boolean? blocked The click casts nothing
function ClickActions.GetTarget(def, category)
    local group = GROUP_DEFAULTS[category]
    if def and group then
        return ClickActions.GetCastUnit(def --[[@as GroupBuff]], group.category)
    end
    if category == "self" then
        return "player"
    end
    return nil
end

---Whether a click on the buff casts on one member that the addon picks.
---@param def BuffDef
---@param category CategoryName
---@return boolean
function ClickActions.PicksMember(def, category)
    local group = GROUP_DEFAULTS[category]
    return group ~= nil and BuffTargets.PicksUnit(BuffTargets.Resolve(def, group.category))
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
local function GetCustomItem(buff)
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
---@param buff BuffDef?
---@return BagItem[]? items nil when the bags hold none
function ClickActions.GetConsumableItems(buff)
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

---The spell that a click on the buff casts.
---@param buff BuffDef
---@return number?
function ClickActions.GetCastableSpell(buff)
    if buff.excludeSpellIDs and KnowsAny(buff.excludeSpellIDs) then
        return nil
    end
    if buff.requiresSpellID and not KnowsAny(buff.requiresSpellID) then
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
        if roleSpell and IsKnown(roleSpell) then
            return roleSpell
        end
    end
    local castIDs = buff.castSpellID or buff.spellID
    return castIDs and FirstKnown(AsSpellList(castIDs)) or nil
end

---The known spell that a click on the custom buff casts. A caller resolves macro and item actions first.
---@param buff CustomBuff
---@return number?
local function GetCustomSpell(buff)
    if buff.clickAction == "spell" then
        if buff.castSpellID and IsKnown(buff.castSpellID) then
            return buff.castSpellID
        end
        return nil
    end
    local spellID = buff.spellID
    if type(spellID) == "table" then
        spellID = spellID[1]
    end
    if spellID and IsKnown(spellID) then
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
---@param def BuffDef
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
---@param def BuffDef A buff with a choice row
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
---@param def BuffDef A buff with a choice row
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
-- An unresolved spell name at login is not cached, so the next display cycle retries it.
---@type table<string, string>
local petSummonMacros = {}

---The macro that casts Fel Domination before a pet summon, nil when the summon casts alone.
---@param spellName string
---@return string?
local function PetSummonMacro(spellName)
    if not BR.profile.defaults.useFelDomination or not IsKnown(FEL_DOMINATION_ID) then
        return nil
    end
    local macro = petSummonMacros[spellName]
    if macro then
        return macro
    end
    local felDomName = C_Spell.GetSpellName(FEL_DOMINATION_ID)
    if not felDomName then
        return nil
    end
    macro = "/cast " .. felDomName .. "\n/cast " .. spellName
    petSummonMacros[spellName] = macro
    return macro
end

---Macro lines that run before and after a click uses the item of a buff.
---@param key string Buff key
---@return string? before
---@return string? after
local function GetItemMacroLines(key)
    if key ~= "food" then
        return nil, nil
    end
    local defaults = BR.profile.defaults
    local before, after = defaults.foodMacroBefore, defaults.foodMacroAfter
    return before ~= "" and before or nil, after ~= "" and after or nil
end

-- ============================================================================
-- SECURE ACTIONS
-- ============================================================================
---@alias SecureActionKind "macro"|"item"|"spell"|"none"

---@class BRSecureAction
---@field kind SecureActionKind "none": the left click does nothing
---@field tag string Namespace for the dirty gate. Two actions of one kind from
---different sources must not compare equal.
---@field id any Identity within the tag
---@field macrotext string? Macro text, when it does not depend on live state
---@field itemID number? Item behind the action, also for tooltips and click memory
---@field slot HandSlot? Weapon slot the macro applies the item to
---@field atPlayer boolean? The macro uses the item at the player location
---@field before string? Macro lines that run before the item use
---@field after string? Macro lines that run after the item use
---@field spellID number? kind == "spell"
---@field unit string? Cast target (nil = default targeting)
---@field macroFn function? Builds the macro text, also re-run by PreClick
---@field macroSpellID number? Argument for macroFn
---@field prefix string? Chat channel command in front of chatMsg
---@field chatKey string? Buff key when the action is a chat request
---@field chatMsg string? Request text without the channel prefix
---@field pickDef RaidBuff? PreClick picks the spell and the unit for this buff
---@field spellFn (fun(): number?)? PreClick writes the spell that this function returns
---@field tipSpellID number? Spell that the hover tooltip names, for a macro
---@field tipItemID number? Item that the hover tooltip names, for a macro. With tipSpellID: the repair item

-- Every action constructor fills this one table, and a caller copies what it keeps
-- before the next fill. A resolve runs for every frame on every display cycle, so it
-- must not allocate.
local scratchAction = {}

---@param kind SecureActionKind
---@param tag string
---@param id any
---@return BRSecureAction
local function NewAction(kind, tag, id)
    wipe(scratchAction)
    scratchAction.kind = kind
    scratchAction.tag = tag
    scratchAction.id = id
    return scratchAction
end

---A macro action that depends on live state carries its inputs, not its text, so a
---resolve never pays the concat. The write path builds the text.
---@param action BRSecureAction
---@return string?
function ClickActions.MacroText(action)
    if action.macroFn then
        return action.macroFn(action.macroSpellID)
    end
    if action.prefix then
        return action.prefix .. action.chatMsg
    end
    local use
    if action.slot then
        use = "/use item:" .. action.itemID .. "\n/use " .. action.slot
    elseif action.atPlayer then
        use = "/use [@player] item:" .. action.itemID
    elseif action.before or action.after then
        use = "/use item:" .. action.itemID
    else
        return action.macrotext
    end
    if action.before then
        use = action.before .. "\n" .. use
    end
    if action.after then
        use = use .. "\n" .. action.after
    end
    return use
end

---@param itemID number? nil gives an item action that uses nothing
---@param slot HandSlot? nil for a buff that is not a weapon buff
---@param tag string? Overrides the dirty-gate namespace
---@param unit string? Use target (nil = default targeting)
---@param before string? Macro lines that run before the item use
---@param after string? Macro lines that run after the item use
---@return BRSecureAction
local function ItemAction(itemID, slot, tag, unit, before, after)
    local asMacro = slot or before or after
    local action = NewAction(asMacro and "macro" or "item", tag or (asMacro and "macroitem" or "item"), itemID)
    action.itemID = itemID
    action.slot = slot
    action.unit = unit
    action.before = before
    action.after = after
    return action
end
ClickActions.ItemAction = ItemAction

---@param spellID number
---@param unit string? Cast target (nil = default targeting)
---@return BRSecureAction
local function SpellAction(spellID, unit)
    local action = NewAction("spell", "spell", spellID)
    action.spellID = spellID
    action.unit = unit
    return action
end
ClickActions.SpellAction = SpellAction

---A macro the resolver can spell out in full. The text is then also the identity,
---unless a smaller `id` describes it.
---@param tag string
---@param macrotext string
---@param id any?
---@return BRSecureAction
local function MacroAction(tag, macrotext, id)
    local action = NewAction("macro", tag, id or macrotext)
    action.macrotext = macrotext
    return action
end

---A bag item from the consumable scan. A feast or cauldron drops at the player location when
---the placeAtPlayer setting is on, because a ground target needs a second click.
---@param item BagItem
---@param def BuffDef
---@return BRSecureAction
local function ConsumableItemAction(item, def)
    local before, after = GetItemMacroLines(def.key)
    if item.placed and BR.profile.defaults.placeAtPlayer then
        local action = NewAction("macro", "placeditem", item.itemID)
        action.itemID = item.itemID
        action.atPlayer = true
        action.before = before
        action.after = after
        return action
    end
    return ItemAction(item.itemID, WeaponSlotOf(def), nil, nil, before, after)
end
ClickActions.ConsumableItemAction = ConsumableItemAction

---Summon a pet, wrapped in Fel Domination when the warlock has the option on.
---@param spell string Pet summon spell name
---@return BRSecureAction
local function PetSummonAction(spell)
    local felMacro = PetSummonMacro(spell)
    if felMacro then
        return MacroAction("petmacro", felMacro)
    end
    -- The spell attribute also takes a name.
    return SpellAction(spell --[[@as number]])
end
ClickActions.PetSummonAction = PetSummonAction

---Run a macro whose text depends on state that PreClick reads at click time, such
---as the weapon slot a poison applies to. The identity is the spell, because
---PreClick rebuilds the text on every click.
---@param macroFn function Builds the macro text from a spell ID
---@param spellID number
---@return BRSecureAction
local function ClickMacroAction(macroFn, spellID)
    local action = NewAction("macro", "clickmacro", spellID)
    action.macroFn = macroFn
    action.macroSpellID = spellID
    return action
end

---What a resolve reads from the icon, beside its buff and category.
---@class ClickRequest
---@field key string Buff key of the icon
---@field petSpell? string Pet summon spell name of the icon
---@field isPlayerBuff? boolean The player gives the buff, so a click never asks the group for it
---@field displayName? string Buff name for the chat request

-- Resolve fills this one table, so a resolve does not allocate.
---@type ClickRequest
local request = { key = "" }

---Ask the group for a buff the player cannot cast.
---@param req ClickRequest
---@return BRSecureAction? action nil when the buff resolves no request text
local function ChatAction(req)
    local msg = ChatRequest.ResolveMessage(req.key, req.displayName)
    if not msg then
        return nil
    end
    -- The prefix is compared, not folded into the identity: a group change must
    -- rewrite the macro, and the concat belongs on the write path.
    local action = NewAction("macro", "chat", msg)
    action.prefix = ChatRequest.GetPrefix()
    action.chatKey = req.key
    action.chatMsg = msg
    return action
end

---The cast of a resolved spell, else a chat request. The branch order is the action priority.
---@param req ClickRequest
---@param def BuffDef
---@param category CategoryName
---@param db BRProfile
---@param castableID number?
---@param petSpell string? Pet summon spell name, in place of castableID
---@return BRSecureAction? action nil when the icon has no click action
local function ResolveCastAction(req, def, category, db, castableID, petSpell)
    if (castableID or petSpell) and not def.noClickToCast then
        if petSpell then
            return PetSummonAction(petSpell)
        end
        if castableID then
            if def.clickMacro then
                return ClickMacroAction(def.clickMacro, castableID)
            end
            if def.clickSpell then
                local action = SpellAction(castableID, def.castUnit)
                action.spellFn = def.clickSpell
                return action
            end
            -- A pin blocks only a cast that takes a target, so Create Soulstone still casts.
            local unit, blocked = ClickActions.GetTarget(def, category)
            if blocked and C_Spell.SpellHasRange(castableID) then
                return NewAction("none", "pinblocked", true)
            end
            return SpellAction(castableID, unit)
        end
    end

    if db.requestBuffInChat and def.chatRequestable and not req.isPlayerBuff then
        return ChatAction(req)
    end
    return nil
end

---The macro that summons the vendor mount where it can be summoned, and uses the
---repair item everywhere else. The conditions exclude each other, so one click never
---spends both.
---@return BRSecureAction? action nil when the player owns neither
local function RepairAction()
    local sources = BR.GameContext.Equipment.GetRepairSources()
    local mountName = sources.mountSpellID and BR.GetSpellName(sources.mountSpellID)
    local itemID = sources.itemID
    local macro, tipSpellID, tipItemID
    if mountName and itemID then
        -- Where the mount is blocked, the item takes the whole macro: an area
        -- can block mounts and still read as outdoors, and the conditional
        -- would send the click to a cast that fails.
        tipItemID = itemID
        if BR.GameContext.Equipment.IsRepairMountUsable() then
            macro = "/use [indoors] item:" .. itemID .. "\n/cast [outdoors] " .. mountName
            tipSpellID = sources.mountSpellID
        else
            macro = "/use item:" .. itemID
        end
    elseif mountName then
        macro = "/cast " .. mountName
        tipSpellID = sources.mountSpellID
    elseif itemID then
        macro = "/use item:" .. itemID
        tipItemID = itemID
    else
        return nil
    end
    local action = MacroAction("repair", macro)
    action.tipSpellID = tipSpellID
    action.tipItemID = tipItemID
    return action
end

---@alias ClickResolver fun(req: ClickRequest, def: BuffDef, category: CategoryName, db: BRProfile): BRSecureAction?, BagItem[]?

---The click resolver of a category with no entry in CLICK_RESOLVERS.
---@type ClickResolver
local function ResolveBuffAction(req, def, category, db)
    if req.key == "petPassive" then
        return MacroAction("petassist", "/petassist")
    end

    if req.key == "repairGear" then
        return RepairAction()
    end

    if def.clickMacroText then
        local macrotext = def.clickMacroText()
        return macrotext and MacroAction("clickmacrotext", macrotext) or nil
    end

    local clickItem = def.clickItem
    if clickItem then
        local itemID = clickItem()
        if itemID then
            local unit, blocked = ClickActions.GetTarget(def, category)
            if blocked then
                return NewAction("none", "pinblocked", true)
            end
            return ItemAction(itemID, nil, nil, unit)
        end
    end

    local petSpell = req.petSpell
    if petSpell then
        return ResolveCastAction(req, def, category, db, nil, petSpell)
    end
    return ResolveCastAction(req, def, category, db, ClickActions.GetCastableSpell(def))
end

---@type table<CategoryName, ClickResolver>
local CLICK_RESOLVERS = {
    ---@param def ConsumableBuff
    consumable = function(req, def, _, db)
        local actionItems = ClickActions.GetConsumableItems(def)
        if actionItems then
            return ConsumableItemAction(actionItems[1], def), actionItems
        end
        -- Nothing in the bags. Cast the creation spell if the player knows one.
        if not def.casterClass or def.casterClass == PLAYER_CLASS then
            if def.clickMacro then
                return ClickMacroAction(def.clickMacro, def.castSpellID)
            end
            if def.castSpellID then
                return SpellAction(def.castSpellID)
            end
        end
        -- The player cannot create the consumable and carries none. Ask the
        -- provider class in chat, as raid and presence buffs do.
        if def.chatRequestable and db.requestBuffInChat then
            return ChatAction(req)
        end
        return nil
    end,
    ---@param def CustomBuff
    custom = function(req, def, category, db)
        local clickAction = def.clickAction
        if clickAction == "macro" then
            local castMacro = def.castMacro
            if castMacro and castMacro ~= "" then
                return MacroAction("custommacro", castMacro)
            end
            return nil
        end
        if clickAction == "item" then
            if def.itemIDs then
                return ItemAction(GetCustomItem(def), nil, "customitem")
            end
            return nil
        end
        return ResolveCastAction(req, def, category, db, GetCustomSpell(def))
    end,
    ---@param def RaidBuff
    raid = function(req, def, category, db)
        local castableID = ClickActions.GetCastableSpell(def)
        -- The stored unit is the current pick, for the hover highlight. PreClick
        -- picks again at click time, because the group can change in between.
        if castableID and def.castOnMissing then
            local _, pickUnit, blocked = ClickActions.RaidPickCast(def)
            local action = SpellAction(castableID, not blocked and (pickUnit or "player") or nil)
            action.pickDef = def
            return action
        end
        return ResolveCastAction(req, def, category, db, castableID)
    end,
}

---The click action of a buff icon. Reads buff data and settings only: no frame
---writes, no secure API. The action is the shared scratch table.
---@param key string Buff key of the icon
---@param def BuffDef?
---@param category CategoryName
---@param petSpell string? Pet summon spell name of the icon
---@param isPlayerBuff boolean? The player gives the buff, so a click never asks the group for it
---@param displayName string? Buff name for the chat request
---@return BRSecureAction? action nil when the icon has no click action
---@return BagItem[]? actionItems Consumable items behind the action (consumable category only)
function ClickActions.Resolve(key, def, category, petSpell, isPlayerBuff, displayName)
    -- A click must not spend again the item that started the countdown.
    local entry = BR.Reminders.entries[key]
    if entry and IsCountdownEntry(entry) then
        return nil
    end
    if not def then
        return nil
    end
    request.key = key
    request.petSpell = petSpell
    request.isPlayerBuff = isPlayerBuff
    request.displayName = displayName
    return (CLICK_RESOLVERS[category] or ResolveBuffAction)(request, def, category, BR.profile)
end

---Whether the icons of a category can resolve a click action. A category with click-to-cast
---off still resolves when it can host a chat request: only the resolver knows whether a given
---icon lands on one. A custom buff resolves its own click action.
---@param category CategoryName
---@return boolean
function ClickActions.MayResolve(category)
    return IsCategoryClickable(category) or category == "custom" or ChatRequest.WantsCategory(category)
end

---The spell that a choice button casts on the unit. nil for an item choice.
---@param choice SubChoice
---@param unit string
---@return number?
function ClickActions.ChoiceCast(choice, unit)
    if choice.itemID then
        return nil
    end
    return choice.spellID or FitRank(choice, unit)
end

---@alias TooltipSubjectKind "spell"|"item"

---The spell or item that a resolved click action uses.
---@param action BRSecureAction
---@return TooltipSubjectKind? kind nil for a chat request, which asks for the buff itself
---@return number? id
local function ActionSubject(action)
    if action.chatKey then
        return nil
    end
    if action.tipSpellID and not (action.tipItemID and RepairUsesItem()) then
        return "spell", action.tipSpellID
    end
    local itemID = action.tipItemID or action.itemID
    if itemID then
        return "item", itemID
    end
    local spellID = action.macroSpellID or action.spellID
    if action.pickDef then
        spellID = ClickActions.PickDefCast(action.pickDef, spellID)
    elseif action.spellFn then
        spellID = action.spellFn()
    end
    if spellID then
        return "spell", spellID
    end
    return nil
end

---The spell or item that the tooltip of an icon names: what a click uses, else the spell
---that the icon shows. Out of combat only: the click resolvers read unit state, which
---combat can make secret.
---@param def BuffDef?
---@param action BRSecureAction? The resolved click action of the icon
---@param item BagItem? The consumable item that an extra icon shows
---@param pet PetAction? The pet that the icon summons
---@return TooltipSubjectKind? kind
---@return number? id
function ClickActions.Subject(def, action, item, pet)
    if item then
        return "item", item.itemID
    end
    if pet then
        return "spell", pet.spellID
    end
    if not def then
        return nil
    end
    local tooltipItemID = def.tooltipItemID and def.tooltipItemID()
    if tooltipItemID then
        return "item", tooltipItemID
    end
    if action then
        local kind, id = ActionSubject(action)
        if kind then
            return kind, id
        end
    end
    local spellID = ClickActions.GetCastableSpell(def)
    if not spellID then
        local shown = def.spellID
        if type(shown) == "table" then
            spellID = shown[1]
        else
            spellID = shown
        end
    end
    if spellID then
        return "spell", spellID
    end
    return nil
end

BR.ClickActions = ClickActions
