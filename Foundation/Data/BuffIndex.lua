local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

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
    for _, buff in ipairs(BR.BuffData.buffTables.consumable) do
        if buff.freeConsumable or buff.ownContentGate then
            fixed[buff.groupId or buff.key] = true
        end
    end
    for _, buff in ipairs(BR.BuffData.buffTables.consumable) do
        local key = buff.groupId or buff.key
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

---@type table<string, BuffGroup>
BR.BuffGroups = {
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
