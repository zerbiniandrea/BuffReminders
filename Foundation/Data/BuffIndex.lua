local _, ns = ...
---@class BR
local BR = ns

local L = BR.L
local CATEGORIES = BR.CATEGORIES

---@type table<string, BuffGroup>
local BuffGroups = {
    beacons = { displayName = L["Group.Beacons"] },
    dkRunes = { displayName = L["Group.DKRunes"] },
    shamanImbues = { displayName = L["Group.ShamanImbues"] },
    paladinRites = { displayName = L["Group.PaladinRites"] },
    pets = { displayName = L["Group.Pets"] },
    priestRacials = { displayName = L["Group.PriestRacials"] },
    shamanShields = { displayName = L["Group.ShamanShields"] },
    -- Consumable groups
    flask = { displayName = L["Buff.Flask"] },
    food = { displayName = L["Buff.Food"] },
    delveFood = { displayName = L["Buff.DelveFood"] },
    healthstone = { displayName = L["Buff.Healthstone"] },
    rune = { displayName = L["Buff.AugmentRune"] },
    weaponBuff = { displayName = L["Group.WeaponBuff"] },
}

---@class BuffIndexEntry
---@field def BuffDef
---@field category CategoryName
---@field settingKey string The groupId of a grouped buff, else its key
---@field name string The group name of a grouped buff, else the name of the buff

-- Static entries only. UserEntry reads a custom buff or a loadout rule from its live list on each call.
---@type table<string, BuffIndexEntry>
local entryByKey = {}
---@type table<string, BuffIndexEntry>
local entryBySettingKey = {}
---@type table<string, true>
local defaultDisabled = {}

for _, category in ipairs(BR.STATIC_CATEGORIES) do
    for _, def in ipairs(BR.BuffData.buffTables[category]) do
        local groupId = def.groupId
        local group = groupId and BuffGroups[groupId]
        local settingKey = groupId or def.key
        local entry = {
            def = def,
            category = category,
            settingKey = settingKey,
            name = group and group.displayName or def.name,
        }
        entryByKey[def.key] = entry
        entryBySettingKey[settingKey] = entryBySettingKey[settingKey] or entry
        if def.defaultEnabled == false then
            defaultDisabled[settingKey] = true
        end
    end
end

---@param def BuffDef
---@param category CategoryName
---@return BuffIndexEntry
local function UserEntryOf(def, category)
    return { def = def, category = category, settingKey = def.key, name = def.name }
end

---@param key string
---@return BuffIndexEntry?
local function UserEntry(key)
    for _, category in ipairs(BR.USER_CATEGORIES) do
        for _, def in ipairs(BR.BuffData.buffTables[category]) do
            if def.key == key then
                return UserEntryOf(def, category)
            end
        end
    end
    return nil
end

local BuffIndex = {}

---@param key string The key of a buff
---@return BuffIndexEntry? nil when no buff of the client or the profile has the key
function BuffIndex.ByKey(key)
    return entryByKey[key] or UserEntry(key)
end

---The first buff of a setting key, in table order.
---@param settingKey string
---@return BuffIndexEntry? nil when no buff of the client or the profile has the setting key
function BuffIndex.BySettingKey(settingKey)
    return entryBySettingKey[settingKey] or UserEntry(settingKey)
end

---The entry of each buff of a category, in table order. A group yields one entry for each member.
---@param category CategoryName
---@return BuffIndexEntry[]
function BuffIndex.EntriesOf(category)
    local entries = {}
    for i, def in ipairs(BR.BuffData.buffTables[category]) do
        entries[i] = entryByKey[def.key] or UserEntryOf(def, category)
    end
    return entries
end

---The setting key of a buff key. Safe to call every render pass.
---@param key string The key of a buff, also of a custom buff or a loadout rule
---@return string
function BuffIndex.SettingKeyOf(key)
    local entry = entryByKey[key]
    return entry and entry.settingKey or key
end

---Whether a setting key starts enabled in a profile that stores no value for it.
---@param settingKey string
---@return boolean
function BuffIndex.IsDefaultEnabled(settingKey)
    return not defaultDisabled[settingKey]
end

---@type table<string, ConsumableCategory>
local consumableKindOfBuff = {}
for _, buff in ipairs(BR.BuffData.buffTables.consumable) do
    if buff.consumableCategory then
        consumableKindOfBuff[buff.key] = buff.consumableCategory
    end
end
BR.CONSUMABLE_KIND_OF_BUFF = consumableKindOfBuff

-- A group is narrowable only while each of its members is.
---@type table<string, true>
local narrowableConsumables = {}
do
    local fixed = {}
    local entries = BuffIndex.EntriesOf("consumable")
    for _, entry in ipairs(entries) do
        local def = entry.def
        if def.freeConsumable or def.ownContentGate then
            fixed[entry.settingKey] = true
        end
    end
    for _, entry in ipairs(entries) do
        local key = entry.settingKey
        if not fixed[key] then
            narrowableConsumables[key] = true
        end
    end
end
---The setting keys of the consumables that a Where choice in consumableContent narrows.
BR.NARROWABLE_CONSUMABLES = narrowableConsumables

---The content that a consumable narrows its category bar to. nil while it follows the bar.
---@param narrowed table<string, ConsumableContent>? The consumableContent table of the profile
---@param key string The setting key of the consumable
---@return ConsumableContent?
function BR.NarrowedContent(narrowed, key)
    if narrowed and narrowableConsumables[key] then
        return narrowed[key]
    end
    return nil
end

---@type ConsumableBuff?
local lowStockConsumable
for _, buff in ipairs(BR.BuffData.buffTables.consumable) do
    if buff.lowStockSetting then
        lowStockConsumable = buff
        break
    end
end

---The status word that a buff shows while it is missing.
---@param def BuffDef
---@return string?
local function OverlayTextOf(def)
    if def.overlayTextFn then
        return def.overlayTextFn()
    end
    return def.overlayText
end

---Whether the icon of a buff can warn that the buff runs out. A utility chore warns only before
---the aura that it gives ends.
---@param category CategoryName
---@param def BuffDef
---@return boolean
local function CanBuffExpire(category, def)
    if not CATEGORIES[category].canExpire or def.expiryWarning == "never" or def.showWhenPresent then
        return false
    end
    return category ~= "utility" or def.renew ~= nil
end

---Whether a buff is a reminder of a missing pet.
---@param def BuffDef
---@return boolean
local function IsMissingPetReminder(def)
    return def.groupId == "pets"
end

---The count of a group buff on its icon: the buffed members of the total, or the missing members alone.
---@param missing number
---@param total number
---@param missingOnly boolean
---@return string
local function GroupCountText(missing, total, missingOnly)
    if missingOnly then
        return tostring(missing)
    end
    return (total - missing) .. "/" .. total
end

---The count of a consumable on its icon: its charges of a full item, or the number of items.
---@param count number
---@param maxCharges? number nil for an item without charges
---@return string
local function StockCountText(count, maxCharges)
    if maxCharges then
        return count .. "/" .. maxCharges
    end
    return tostring(count)
end

---The ranked spells that a raid buff casts: each choice of a classChoices buff, else its own.
---@param buff RaidBuff
---@return RankedChoice[] spells Empty for a buff without ranks
local function RankedSpellsOf(buff)
    if buff.classChoices then
        return buff.classChoices.choices
    end
    return { buff.rankedSpell }
end

BR.RankedSpellsOf = RankedSpellsOf
BR.BuffGroups = BuffGroups
BR.BuffIndex = BuffIndex
BR.GroupCountText = GroupCountText
BR.StockCountText = StockCountText
BR.OverlayTextOf = OverlayTextOf
BR.CanBuffExpire = CanBuffExpire
BR.IsMissingPetReminder = IsMissingPetReminder
---The one consumable of the client that has a lowStockSetting.
BR.LOW_STOCK_CONSUMABLE = assert(lowStockConsumable, "no consumable has lowStockSetting")
-- A low stock alerts like a buff that runs out.
---@type AlertKind
BR.LOW_STOCK_ALERT = "expiring"
