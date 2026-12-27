local _, ns = ...
---@class BR
local BR = ns

-- The traits of each reminder category. The choice row traits derive from the buff tables, so the
-- file loads after both client folders.

local L = BR.L

---@alias CategoryName "raid"|"presence"|"targeted"|"self"|"pet"|"consumable"|"utility"|"custom"|"loadout"
---@alias GroupBuffCategory "raid"|"presence"|"targeted"

---@class CategoryInfo
---@field name CategoryName
---@field label string
---@field title string The name of its list of reminders, longer than the label
---@field userAuthored boolean Its entries come from the profile, not from BR.BuffData.buffTables
---@field showsInVehicle boolean The category still shows while the player is in a vehicle
---@field canExpire boolean The icons of the category can warn that a buff runs out
---@field ownsClicks boolean The frames of the category take their own mouse and clicks
---@field itemRowModeKey? string The display mode setting of a category whose icons hold an item row
---@field choiceRow boolean A buff of the category offers a row of choice icons
---@field opensRow boolean The icons of the category can open a row of alternatives
---@field labels table<IconLabel, true> The labels that the icons of the category draw
---@field subIconLabels boolean The sub-icons of the category draw labels
---@field captionChoices? CaptionContent[] The caption contents the user can choose from

---@class GroupBuffDefaults
---@field category GroupBuffCategory
---@field target BuffTarget The target of a group buff that names none
---@field copies BuffCopies The copies of a group buff that names none

---Whether a buff offers a row of choice icons: its own subChoices, or the variant of a group-cast
---buff that the main click does not cast.
---@param def BuffDef
---@return boolean
local function HasChoiceRow(def)
    if def.subChoices then
        return true
    end
    local ranked = def.rankedSpell
    return ranked ~= nil and ranked.groupCast ~= nil and def.castOnMissing == true
end

---@class CategoryTraits
---@field userAuthored? boolean
---@field showsInVehicle? boolean
---@field canExpire? boolean Absent means true
---@field ownsClicks? boolean
---@field itemRowModeKey? string
---@field labels? table<IconLabel, true> Absent means ALL_CATEGORIES_LABELS
---@field subIconLabels? boolean Absent means false
---@field captionChoices? CaptionContent[]

-- The label set of All categories (category nil).
---@type table<IconLabel, true>
local ALL_CATEGORIES_LABELS = { timer = true, statusWord = true, caption = true }

---@param labels IconLabel[]
---@return table<IconLabel, true>
local function LabelSet(labels)
    local set = {}
    for _, label in ipairs(labels) do
        set[label] = true
    end
    return set
end

---@param name CategoryName
---@param label string
---@param title string
---@param traits? CategoryTraits
---@return CategoryInfo
local function Category(name, label, title, traits)
    traits = traits or {}
    local choiceRow = false
    for _, def in ipairs(BR.BuffData.buffTables[name]) do
        if HasChoiceRow(def) then
            choiceRow = true
        end
    end
    return {
        name = name,
        label = label,
        title = title,
        userAuthored = traits.userAuthored == true,
        showsInVehicle = traits.showsInVehicle == true,
        canExpire = traits.canExpire ~= false,
        ownsClicks = traits.ownsClicks == true,
        itemRowModeKey = traits.itemRowModeKey,
        choiceRow = choiceRow,
        opensRow = choiceRow or traits.itemRowModeKey ~= nil,
        labels = traits.labels or ALL_CATEGORIES_LABELS,
        subIconLabels = traits.subIconLabels == true,
        captionChoices = traits.captionChoices,
    }
end

-- In display order.
---@type CategoryInfo[]
local CATEGORY_LIST = {
    Category("raid", L["Category.Raid"], L["Category.RaidBuffs"], {
        showsInVehicle = true,
        labels = LabelSet({ "count", "timer", "caption" }),
        captionChoices = { "name", "ownBuff" },
    }),
    Category("presence", L["Category.Presence"], L["Category.PresenceBuffs"], { showsInVehicle = true }),
    Category("targeted", L["Category.Targeted"], L["Category.TargetedBuffs"]),
    Category("self", L["Category.Self"], L["Category.SelfBuffs"]),
    Category(
        "pet",
        L["Category.Pet"],
        L["Category.PetReminders"],
        { itemRowModeKey = "petDisplayMode", canExpire = false }
    ),
    Category("consumable", L["Category.Consumable"], L["Category.Consumables"], {
        itemRowModeKey = "consumableDisplayMode",
        labels = LabelSet({ "count", "timer", "statusWord", "caption", "stackCount", "itemDetails", "badge" }),
        subIconLabels = true,
    }),
    Category("utility", L["Category.Utility"], L["Category.UtilityReminders"], {
        labels = LabelSet({ "timer", "statusWord", "caption", "stackCount" }),
    }),
    Category("custom", L["Category.Custom"], L["Category.CustomBuffs"], {
        userAuthored = true,
        labels = LabelSet({ "timer", "statusWord", "caption", "stackCount" }),
    }),
    Category(
        "loadout",
        L["Category.Loadout"],
        L["Category.LoadoutReminders"],
        { userAuthored = true, canExpire = false, ownsClicks = true, labels = LabelSet({ "statusWord", "caption" }) }
    ),
}

---@type table<GroupBuffCategory, GroupBuffDefaults>
local GROUP_DEFAULTS = {
    raid = { category = "raid", target = "group", copies = "any" },
    presence = { category = "presence", target = "anyone", copies = "any" },
    targeted = { category = "targeted", target = "ally", copies = "own" },
}

---@type table<CategoryName, CategoryInfo>
local CATEGORIES = {}
---@type CategoryName[]
local CATEGORY_ORDER = {}
---@type CategoryName[]
local STATIC_CATEGORIES = {}
---@type CategoryName[]
local USER_CATEGORIES = {}
for i, info in ipairs(CATEGORY_LIST) do
    CATEGORIES[info.name] = info
    CATEGORY_ORDER[i] = info.name
    local list = info.userAuthored and USER_CATEGORIES or STATIC_CATEGORIES
    list[#list + 1] = info.name
end

local LOADOUT_AVAILABLE = BR.ByClient({ retail = true, forever = false })

---A category with nothing to show on this client stays out of the options UI and the movers.
---@param category string
---@return boolean
local function IsCategoryAvailable(category)
    if category == "custom" then
        return true
    end
    if category == "loadout" then
        return LOADOUT_AVAILABLE
    end
    local buffs = BR.BuffData.buffTables[category]
    return buffs ~= nil and buffs[1] ~= nil
end

---The available categories, in display order. Frames, defaults and state keep every category.
---@return CategoryName[]
local function AvailableCategories()
    local available = {}
    for _, category in ipairs(CATEGORY_ORDER) do
        if IsCategoryAvailable(category) then
            available[#available + 1] = category
        end
    end
    return available
end

BR.CATEGORIES = CATEGORIES
BR.CATEGORY_ORDER = CATEGORY_ORDER
BR.ALL_CATEGORIES_LABELS = ALL_CATEGORIES_LABELS
BR.GROUP_DEFAULTS = GROUP_DEFAULTS
BR.STATIC_CATEGORIES = STATIC_CATEGORIES
BR.USER_CATEGORIES = USER_CATEGORIES
BR.HasChoiceRow = HasChoiceRow
BR.IsCategoryAvailable = IsCategoryAvailable
BR.AvailableCategories = AvailableCategories
