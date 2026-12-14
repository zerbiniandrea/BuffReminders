local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- TEXT POSITIONS
-- ============================================================================
-- The labels of a buff icon, and the stored placement of each label in a scope:
-- a zone plus a pixel nudge.

---Saved format of the `<label>Zone` settings.
---@alias TextZone
---| "INSIDE_TL"
---| "INSIDE_T"
---| "INSIDE_TR"
---| "INSIDE_L"
---| "INSIDE_C"
---| "INSIDE_R"
---| "INSIDE_BL"
---| "INSIDE_B"
---| "INSIDE_BR"
---| "ABOVE_L"
---| "ABOVE_C"
---| "ABOVE_R"
---| "BELOW_L"
---| "BELOW_C"
---| "BELOW_R"

---@alias IconLabel
---| "count" # A count like 17/20
---| "timer" # The countdown of a buff that runs out
---| "statusWord" # A word like NO PET
---| "caption" # A name, or BUFF! on a raid buff of the player
---| "stackCount" # A bag stack or a progress like 1/3
---| "itemDetails" # The stat label of an item
---| "badge" # The colored quality letter of an item, like H for Hearty

---@alias CaptionContent
---| "name"
---| "ownBuff" # BUFF! on a raid buff that the player gives

BR.TextPositions = {}

-- Outside labels of one side stack outward in this order.
---@type IconLabel[]
BR.TextPositions.LABELS = { "count", "timer", "statusWord", "stackCount", "itemDetails", "badge", "caption" }

---The setting keys of a label, the same in every scope.
---@class IconLabelKeys
---@field show string
---@field size string
---@field zone string
---@field x string
---@field y string

---@param prefix string The prefix of the zone and offset keys
---@param show string
---@param size string
---@return IconLabelKeys
local function LabelKeys(prefix, show, size)
    return { show = show, size = size, zone = prefix .. "Zone", x = prefix .. "X", y = prefix .. "Y" }
end

---@type table<IconLabel, IconLabelKeys>
BR.TextPositions.KEYS = {
    count = LabelKeys("count", "showCount", "countTextSize"),
    timer = LabelKeys("timer", "showTimer", "timerTextSize"),
    statusWord = LabelKeys("statusWord", "showStatusWord", "statusWordTextSize"),
    caption = LabelKeys("caption", "showCaption", "captionTextSize"),
    stackCount = LabelKeys("stackCount", "showStackCount", "stackCountTextSize"),
    itemDetails = LabelKeys("itemDetails", "showItemDetails", "itemDetailsTextSize"),
    badge = LabelKeys("badge", "showBadge", "badgeTextSize"),
}
local KEYS = BR.TextPositions.KEYS

---@alias SubIconLabel "stackCount"|"badge"

-- The labels that the sub-icons of a consumable draw. Their keys are category keys of consumable.
---@type table<SubIconLabel, IconLabelKeys>
BR.TextPositions.SUB_KEYS = {
    stackCount = LabelKeys("subStackCount", "showSubStackCount", "subStackCountTextSize"),
    badge = LabelKeys("subBadge", "showSubBadge", "subBadgeTextSize"),
}

---@type table<string, IconLabel>
local LABEL_OF_KEY = {}
for label, keys in pairs(KEYS) do
    for _, key in pairs(keys) do
        LABEL_OF_KEY[key] = label
    end
end

-- The labels that only some categories draw, with those categories. Each of them stores the
-- label itself, so All categories stores no value of it.
---@type table<IconLabel, table<CategoryName, true>>
BR.TextPositions.CATEGORY_LABELS = {
    count = { raid = true, consumable = true },
    stackCount = { consumable = true, utility = true, custom = true },
    itemDetails = { consumable = true },
    badge = { consumable = true },
}
local CATEGORY_LABELS = BR.TextPositions.CATEGORY_LABELS

---@type CaptionContent[]
local RAID_CAPTION_CHOICES = { "name", "ownBuff" }

---Whether the icons of a scope can draw a label. All categories has every label but the labels
---that only some categories draw.
---@param category? string nil is All categories
---@param label IconLabel
---@return boolean
function BR.TextPositions.HasLabel(category, label)
    if label == "badge" and not BR.ConsumableData.features.itemVariants then
        return false
    end
    -- A consumable counts only its charges.
    if label == "count" and category == "consumable" and not BR.CHARGED_CONSUMABLE then
        return false
    end
    local categories = CATEGORY_LABELS[label]
    if categories then
        return category ~= nil and categories[category] == true
    end
    if label == "statusWord" then
        return category ~= "raid"
    end
    if label == "timer" then
        -- A loadout icon shows only its status word.
        return category ~= "loadout"
    end
    return true
end

---Whether a scope uses a setting key. A key of a label that the scope lacks is unused.
---@param category? string nil is All categories
---@param key string
---@return boolean
function BR.TextPositions.UsesKey(category, key)
    local label = LABEL_OF_KEY[key]
    return not label or BR.TextPositions.HasLabel(category, label)
end

---The caption contents that a category lets the user choose from. Callers must not change the list.
---@param category? string nil is All categories
---@return CaptionContent[]? nil where the caption always shows the name
function BR.TextPositions.CaptionChoices(category)
    if category == "raid" then
        return RAID_CAPTION_CHOICES
    end
    return nil
end

---What the caption of a category shows. Only raid stores a choice.
---@param category? string nil is All categories
---@return CaptionContent
function BR.TextPositions.CaptionContent(category)
    if category == "raid" then
        return BR.profile.categorySettings.raid.captionContent
    end
    return "name"
end

---What the caption of a category shows on its icons.
---@param category? string nil is All categories
---@return CaptionContent? nil when the caption is off
function BR.TextPositions.ShownCaption(category)
    if not BR.TextPositions.IsShown(category, "caption") then
        return nil
    end
    return BR.TextPositions.CaptionContent(category)
end

---@type table<TextZone, IconSide>
local OUTSIDE_SIDES = {
    ABOVE_L = "TOP",
    ABOVE_C = "TOP",
    ABOVE_R = "TOP",
    BELOW_L = "BOTTOM",
    BELOW_C = "BOTTOM",
    BELOW_R = "BOTTOM",
}

---The side of the icon that a zone outside the icon lies on.
---@param zone TextZone
---@return IconSide? side nil for a zone inside the icon
function BR.TextPositions.Side(zone)
    return OUTSIDE_SIDES[zone]
end

-- The point of the icon that each zone anchors to.
---@type table<TextZone, string>
local ANCHOR_POINTS = {
    INSIDE_TL = "TOPLEFT",
    INSIDE_T = "TOP",
    INSIDE_TR = "TOPRIGHT",
    INSIDE_L = "LEFT",
    INSIDE_C = "CENTER",
    INSIDE_R = "RIGHT",
    INSIDE_BL = "BOTTOMLEFT",
    INSIDE_B = "BOTTOM",
    INSIDE_BR = "BOTTOMRIGHT",
    ABOVE_L = "TOPLEFT",
    ABOVE_C = "TOP",
    ABOVE_R = "TOPRIGHT",
    BELOW_L = "BOTTOMLEFT",
    BELOW_C = "BOTTOM",
    BELOW_R = "BOTTOMRIGHT",
}

---A stored zone, or the center of the icon for a value that no control writes, for example
---from an import.
---@param zone any
---@return TextZone
function BR.TextPositions.KnownZone(zone)
    return ANCHOR_POINTS[zone] and zone or "INSIDE_C"
end

---A stored zone on the icon, or the center for any other value. A sub-icon draws no label outside
---itself, because the next sub-icon or the host sits there.
---@param zone any
---@return TextZone
function BR.TextPositions.KnownInsideZone(zone)
    local known = BR.TextPositions.KnownZone(zone)
    return OUTSIDE_SIDES[known] and "INSIDE_C" or known
end

---The point of the icon that a zone anchors to, for example "BOTTOMRIGHT".
---@param zone TextZone
---@return string
function BR.TextPositions.AnchorPoint(zone)
    return ANCHOR_POINTS[BR.TextPositions.KnownZone(zone)]
end

---The placement of a label in a scope.
---@param category? string nil is All categories
---@param label IconLabel
---@return TextZone zone
---@return number offsetX
---@return number offsetY
function BR.TextPositions.Get(category, label)
    local keys = KEYS[label]
    local Read = BR.Config.GetScopeSetting
    return BR.TextPositions.KnownZone(Read(category, keys.zone)), Read(category, keys.x), Read(category, keys.y)
end

---The font size of a label in a scope.
---@param category? string nil is All categories
---@param label IconLabel
---@return number size
function BR.TextPositions.Size(category, label)
    return BR.Config.GetScopeSetting(category, KEYS[label].size)
end

---Whether the settings of a scope show a label. The label still needs content on the icon.
---@param category? string nil is All categories
---@param label IconLabel
---@return boolean
function BR.TextPositions.IsShown(category, label)
    if not BR.TextPositions.HasLabel(category, label) then
        return false
    end
    return BR.Config.GetScopeSetting(category, KEYS[label].show) == true
end

---The placement, size and toggle of a label on the sub-icons of a category. Only consumable
---draws labels on its sub-icons, so any other category shows none.
---@param category CategoryName
---@param label SubIconLabel
---@return TextZone zone
---@return number offsetX
---@return number offsetY
---@return number? size
---@return boolean shown
function BR.TextPositions.GetSub(category, label)
    if category ~= "consumable" then
        return "INSIDE_C", 0, 0, nil, false
    end
    local keys = BR.TextPositions.SUB_KEYS[label]
    local Read = BR.Config.GetCategorySetting
    local shown = BR.TextPositions.IsShown(category, label) and Read(category, keys.show) == true
    return BR.TextPositions.KnownInsideZone(Read(category, keys.zone)),
        Read(category, keys.x),
        Read(category, keys.y),
        Read(category, keys.size),
        shown
end

---Whether an open row of sub-icons draws over a zone. The row opens on the side that the
---subIconSide setting of the category names.
---@param category string
---@param zone TextZone
---@return boolean
function BR.TextPositions.RowCovers(category, zone)
    local side = OUTSIDE_SIDES[zone]
    return side ~= nil and side == BR.profile.categorySettings[category].subIconSide
end
