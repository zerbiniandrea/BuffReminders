local _, ns = ...
---@class BR
local BR = ns

-- What a click casts and on whom.

local AsSpellList = BR.GameContext.Spells.AsList
local FirstOwnedItem = BR.GameContext.Items.FirstOwned
local RaidCategory = BR.RaidCategory
local GetMissingUnits = RaidCategory.GetMissingUnits
local GetRenewTargets = RaidCategory.GetRenewTargets
local GetChoiceState = RaidCategory.GetChoiceState
local BuffTargets = BR.BuffTargets
local TargetMemory = BR.TargetMemory
local CustomItemMode = BR.CustomCategory.ItemMode
local Roster = BR.GameContext.Roster
local CastRange = Roster.CastRange
local GetRaidSubgroups = Roster.GetRaidSubgroups
local Plain = BR.Secret.Plain
local IsInRaid = IsInRaid
local IsSpellKnown = C_SpellBook.IsSpellKnown
local IsPlayerSpellKnown = BR.GameContext.Spells.IsKnown
local GetWeaponSubclass = BR.GameContext.Equipment.GetWeaponSubclass
local GetPlayerSpecId = BR.GameContext.GetPlayerSpecId
local GetBagItems = BR.ConsumableMemory.GetBagItems
local GetRemembered = BR.ConsumableMemory.GetRemembered
local BUFF_KEY_TO_CATEGORY = BR.BUFF_KEY_TO_CATEGORY
local INVSLOT_MAINHAND = INVSLOT_MAINHAND
local INVSLOT_OFFHAND = INVSLOT_OFFHAND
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

---@param ranks GroupCastRank[]
---@return number?
local function GroupRank(ranks)
    local groupRank = BR.Ranks and BR.Ranks.GroupRank
    return groupRank and groupRank(ranks)
end

---The first rank of the buff that the player knows. The ranks share one range.
---@param buff GroupBuff
---@return number?
local function KnownRank(buff)
    for _, id in ipairs(AsSpellList(buff.spellID)) do
        if IsPlayerSpellKnown(id) then
            return id
        end
    end
    return nil
end

---The unit in range whose renewal ends first, else the seed, which is not range-checked.
---@param units string[]
---@param remaining table<string, number>
---@param seed string?
---@param spellID number?
---@return string?
local function SoonestInRange(units, remaining, seed, spellID)
    local soonest = seed
    for i = 1, #units do
        local unit = units[i]
        if (not soonest or remaining[unit] < remaining[soonest]) and CastRange(unit, spellID) == true then
            soonest = unit
        end
    end
    return soonest
end

---The player if listed, else the first missing member in range, else the renewal in
---range that ends first, else the first missing member whose range is unmeasured.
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
    local soonest = renew and renewUnits and SoonestInRange(renewUnits, renew.remaining, nil, spellID)
    return soonest or unmeasured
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
    -- The memory of a tankOrSelf buff holds the tank that lacks it. With none, the player.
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

---A member of the largest set of listed members who share a class and want the same
---choice. Members in range come first.
---@param key string
---@return string? unit
---@return StanceChoice? choice
---@return number count Members in the set
local function PickChoiceTarget(key)
    local units = GetMissingUnits(key)
    local state = GetChoiceState(key)
    if not units or not units[1] or not state then
        return nil, nil, 0
    end
    local wanted, classes = state.wanted, state.classes
    wipe(inRange)
    local anyInRange = false
    for i = 1, #units do
        local unitInRange = CastRange(units[i]) == true
        inRange[units[i]] = unitInRange
        anyInRange = anyInRange or unitInRange
    end
    local bestUnit, bestCount = nil, 0
    for i = 1, #units do
        local unit = units[i]
        if inRange[unit] or not anyInRange then
            local count = 0
            for j = 1, #units do
                local other = units[j]
                if
                    (inRange[other] or not anyInRange)
                    and wanted[other] == wanted[unit]
                    and classes[other] == classes[unit]
                then
                    count = count + 1
                end
            end
            if count > bestCount then
                bestUnit, bestCount = unit, count
            end
        end
    end
    return bestUnit, bestUnit and wanted[bestUnit], bestCount
end

---Single-target cast of a click on a classChoices buff: the picked choice and its
---target. With no member missing, it renews the expiring choice that ends first on a
---member in range. If the target of a missing choice is unknown, only the choice
---that the player lacks is cast. nil = the click casts nothing.
---@param buff RaidBuff
---@return number? spellID
---@return string? unit
function ClickActions.GetChoiceCast(buff)
    local state = GetChoiceState(buff.key)
    if not state then
        return nil
    end
    local unit, choice = PickChoiceTarget(buff.key)
    if unit and choice then
        return buff.classChoices.castID(choice), unit
    end
    if state.missing > 0 then
        if not state.selfWanted then
            return nil
        end
        return buff.classChoices.castID(state.selfWanted), "player"
    end
    unit = SoonestInRange(state.renewUnits, state.renewRemaining, unit)
    if not unit then
        return nil
    end
    return buff.classChoices.castID(state.renewChoices[unit]), unit
end

---@type fun(missing: string[], renew: RenewTargets?, spellID: number, minCount: number): string?, number?
local PickGroupTarget
do
    -- Scratch tables by raid subgroup, reused on each pick.
    local counts, targets = {}, {}

    ---The target of a group rank: the player in a party. In a raid, the rank reaches the
    ---subgroup of its target, so the target is a member in range of the subgroup with the
    ---most members in range who lack the buff or need a renewal. The player's subgroup
    ---wins a tie, then the lowest subgroup.
    ---@param missing string[]
    ---@param renew RenewTargets?
    ---@param spellID number The group rank
    ---@param minCount number
    ---@return string? unit nil when no subgroup has minCount such members
    ---@return number? group nil outside a raid
    PickGroupTarget = function(missing, renew, spellID, minCount)
        local renewUnits = renew and renew.units or missing
        local missingCount = #missing
        local total = missingCount + (renew and #renewUnits or 0)
        local subgroups = IsInRaid() and GetRaidSubgroups()
        local playerGroup = subgroups and subgroups.player
        if subgroups and not playerGroup then
            return nil
        end
        wipe(counts)
        wipe(targets)
        for i = 1, total do
            local member = i <= missingCount and missing[i] or renewUnits[i - missingCount]
            -- Outside a raid, every member is in the party of the player: subgroup 0.
            local group = 0 ---@type number?
            if subgroups then
                group = subgroups[member]
            end
            if group and CastRange(member, spellID) == true then
                counts[group] = (counts[group] or 0) + 1
                targets[group] = targets[group] or member
            end
        end
        local best
        for group, count in pairs(counts) do
            local bestCount = best and counts[best]
            if
                count >= minCount
                and (
                    not bestCount
                    or count > bestCount
                    or (count == bestCount and best ~= playerGroup and (group == playerGroup or group < best))
                )
            then
                best = group
            end
        end
        if not best then
            return nil
        end
        if not subgroups then
            return "player"
        end
        return best == playerGroup and "player" or targets[best], best
    end
end

---Highest group rank of the buff that the player knows and has the reagent for, and
---its target, when the user turned on the group cast and enough members in range lack
---the buff or need a renewal. A group rank reaches the party of its target, which in a
---raid is its subgroup. A classChoices buff casts the Greater rank of the picked choice
---on a member of its class, because that rank reaches the whole class. Every counted
---member of the class must want the choice, because the Greater rank replaces the
---choice that the player gives each of them.
---@param buff RaidBuff
---@return number? spellID
---@return string? unit
---@return number? group The raid subgroup that the rank reaches. nil outside a raid and for a classChoices buff
function ClickActions.GetGroupCast(buff)
    local enabled = BR.profile.groupCast
    local missingUnits = GetMissingUnits(buff.key)
    local defaults = BR.profile.defaults
    local minCount = defaults and defaults.groupCastMin or 2
    if not (enabled and enabled[buff.key]) or not missingUnits then
        return nil
    end
    if buff.classChoices then
        if #missingUnits < minCount then
            return nil
        end
        local unit, choice, count = PickChoiceTarget(buff.key)
        local state = GetChoiceState(buff.key)
        if
            not unit
            or not choice
            or count < minCount
            or not state
            or state.classWant[state.classes[unit]] ~= choice
        then
            return nil
        end
        local spellID = choice.groupCast and GroupRank(choice.groupCast)
        if not spellID then
            return nil
        end
        return spellID, unit
    end
    local renew = GetRenewTargets(buff.key)
    if #missingUnits + (renew and #renew.units or 0) < minCount then
        return nil
    end
    local spellID = buff.groupCast and GroupRank(buff.groupCast)
    if not spellID then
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
function ClickActions.NeedsBuff(key, unit)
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

ClickActions.GetConsumableSpell = BR.ConsumableCategory.GetActiveSpell

-- Bag items in click order per consumable category, built from the bag scan in clickOrderSource.
---@type table<string, BagItem[]>
local clickOrder = {}
---@type BagBuckets?
local clickOrderSource = nil
local clickOrderDirty = false

-- The sort reads these settings and the running consumable.
BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
    if path == "defaults.hideLegacyConsumables" or path == "defaults.preferReusableRunes" then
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
    local defs = BR.profile and BR.profile.defaults or {}
    local hideLegacy = defs.hideLegacyConsumables ~= false
    local preferReusableRunes = defs.preferReusableRunes == true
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
            local activeSpell = ClickActions.GetConsumableSpell(category)
            -- The stat label spans the regular and fleeting forms of one consumable. An
            -- unlabeled category, such as runes, keeps its priority order: every rune
            -- grants the same effect, so no item is "the same" one to refresh.
            local activeLabel
            if activeSpell then
                for _, item in ipairs(items) do
                    if item.useSpellID == activeSpell then
                        activeLabel = item.statLabel
                        break
                    end
                end
            end
            tsort(items, function(a, b)
                -- The stat of the running aura sorts first, so a refresh keeps the stat
                -- and the main icon shows the aura it extends.
                if activeLabel then
                    local aAct = a.statLabel == activeLabel
                    local bAct = b.statLabel == activeLabel
                    if aAct ~= bAct then
                        return aAct
                    end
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
---@type table<number, { source: BagItem[], subclass: number|false, list: BagItem[] }>
local weaponFitCache = {}

---Drop the items that do not fit the weapon in the hand. The order of the sorted list stays.
---@param items BagItem[] Weapon category items in click order
---@param slot number INVSLOT_MAINHAND or INVSLOT_OFFHAND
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
    local slot = buff.checkWeaponEnchant and INVSLOT_MAINHAND or buff.checkWeaponEnchantOH and INVSLOT_OFFHAND or nil
    if items and slot then
        items = FilterForWeapon(items, slot)
    end
    return items and #items > 0 and items or nil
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

---The rank that the level of the unit accepts, else the highest known rank.
---@param ranks number[] Highest rank first
---@param unit string
---@return number?
function ClickActions.FitRank(ranks, unit)
    local fit = BR.Ranks and BR.Ranks.Fit
    local rank = fit and fit(ranks, Plain(UnitLevel(unit)) or -1)
    if rank then
        return rank
    end
    for _, id in ipairs(ranks) do
        if IsPlayerSpellKnown(id) then
            return id
        end
    end
    return nil
end

---Only for a buff with groupCast.
---@param buff RaidBuff
---@return number?
function ClickActions.GetGroupRank(buff)
    return GroupRank(buff.groupCast)
end

local FEL_DOMINATION_ID = BR.BuffData.petSpells.felDomination
ClickActions.FEL_DOMINATION_ID = FEL_DOMINATION_ID

---Whether a pet summon casts Fel Domination first.
---@return boolean?
function ClickActions.UsesFelDomination()
    return (BR.profile.defaults or {}).useFelDomination and IsSpellKnown(FEL_DOMINATION_ID)
end

BR.ClickActions = ClickActions
