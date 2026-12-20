local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

---@type table<string, BuffGroup>
local BuffGroups = {
    beacons = { displayName = L["Group.Beacons"] },
    dkRunes = { displayName = L["Group.DKRunes"] },
    shamanImbues = { displayName = L["Group.ShamanImbues"] },
    paladinRites = { displayName = L["Group.PaladinRites"] },
    pets = { displayName = L["Group.Pets"] },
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

---@type CategoryName[]
local USER_CATEGORIES = { "custom", "loadout" }

---@param def BuffDef
---@param category CategoryName
---@return BuffIndexEntry
local function UserEntryOf(def, category)
    return { def = def, category = category, settingKey = def.key, name = def.name }
end

---@param key string
---@return BuffIndexEntry?
local function UserEntry(key)
    for _, category in ipairs(USER_CATEGORIES) do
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

local buffKeyToCategory = {}
for _, buff in ipairs(BR.BuffData.buffTables.consumable) do
    if buff.consumableCategory then
        buffKeyToCategory[buff.key] = buff.consumableCategory
    end
end
BR.BUFF_KEY_TO_CATEGORY = buffKeyToCategory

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

---Whether a buff offers a row of choice icons: its own subChoices, or the variant of a group-cast
---buff that the main click does not cast.
---@param def BuffDef
---@return boolean
local function HasChoiceRow(def)
    return def.subChoices ~= nil or (def.groupCast ~= nil and def.castOnMissing == true)
end

---@type table<string, true>
local choiceRowCategories = {}
for category, buffs in pairs(BR.BuffData.buffTables) do
    for _, buff in ipairs(buffs) do
        if HasChoiceRow(buff) then
            choiceRowCategories[category] = true
        end
    end
end

---The categories whose icons can open a row of alternatives: an item row or a choice row.
---@type table<CategoryName, true>
local subIconCategories = {}
for category in pairs(BR.ITEM_ROW_MODE_KEYS) do
    subIconCategories[category] = true
end
for category in pairs(choiceRowCategories) do
    subIconCategories[category] = true
end

---The consumable whose icon counts its charges. nil when no consumable of the client has charges.
---@type BuffDef?
local chargedConsumable
for _, buff in ipairs(BR.BuffData.buffTables.consumable) do
    if buff.itemMaxCharges then
        chargedConsumable = buff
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

---The count of a charged item on its icon: its charges of a full item.
---@param charges number
---@param maxCharges number
---@return string
local function ChargeCountText(charges, maxCharges)
    return charges .. "/" .. maxCharges
end

BR.BuffGroups = BuffGroups
BR.BuffIndex = BuffIndex
BR.HasChoiceRow = HasChoiceRow
BR.GroupCountText = GroupCountText
BR.ChargeCountText = ChargeCountText
BR.OverlayTextOf = OverlayTextOf
BR.IsMissingPetReminder = IsMissingPetReminder
BR.CHOICE_ROW_CATEGORIES = choiceRowCategories
BR.SUB_ICON_CATEGORIES = subIconCategories
BR.CHARGED_CONSUMABLE = chargedConsumable
-- A low stock alerts like a buff that runs out.
---@type AlertKind
BR.LOW_STOCK_ALERT = "expiring"
