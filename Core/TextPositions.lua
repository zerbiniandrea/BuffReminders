local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- TEXT POSITIONS
-- ============================================================================
-- The stored placement of each text item on a buff icon: a zone plus an optional
-- pixel nudge, and the size of the icon-overlay items.

---Saved format of `defaults.textPositions[item].zone`.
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

---Text items that the user can move. `count` also carries countdowns and status labels.
---@alias TextItem
---| "count"
---| "buffReminder"
---| "statLabel"
---| "badge"
---| "stackCount"
---| "petLabel" # The pet name. The other pet texts follow it.

BR.TextPositions = {}

---@type table<TextItem, TextZone>
local DEFAULT_ZONES = {
    count = "INSIDE_C",
    stackCount = "INSIDE_BR",
    statLabel = "INSIDE_TL",
    badge = "INSIDE_L",
    buffReminder = "BELOW_C",
    petLabel = "BELOW_C",
}

-- Icon-overlay text items that carry an independent size in screen pixels.
local SIZED_ITEMS = {
    statLabel = true,
    badge = true,
    stackCount = true,
}

---Stored size override for an item, or nil while the item follows the base.
---@param item TextItem?
---@return number?
function BR.TextPositions.GetSizeOverride(item)
    if not item or not SIZED_ITEMS[item] then
        return nil
    end
    local defaults = BR.profile and BR.profile.defaults
    local sizes = defaults and defaults.textSizes
    return sizes and sizes[item]
end

---Effective size in screen pixels of an icon-overlay text item.
---@param item TextItem? nil returns the shared base
---@return number pixels
function BR.TextPositions.GetSizePixels(item)
    local own = BR.TextPositions.GetSizeOverride(item)
    if own then
        return own
    end
    local defaults = BR.profile and BR.profile.defaults
    return (defaults and defaults.itemTextSize) or BR.defaults.defaults.itemTextSize --[[@as number]]
end

---Look up the effective text-position config for an item.
---@param item TextItem
---@return TextZone zone
---@return number offsetX
---@return number offsetY
function BR.TextPositions.Get(item)
    local db = BR.profile
    if not db then
        return DEFAULT_ZONES[item] or "INSIDE_C", 0, 0
    end

    local defaults = db.defaults
    if defaults and defaults.textPositions and defaults.textPositions[item] then
        local cfg = defaults.textPositions[item]
        return cfg.zone or DEFAULT_ZONES[item] or "INSIDE_C", cfg.offsetX or 0, cfg.offsetY or 0
    end

    return DEFAULT_ZONES[item] or "INSIDE_C", 0, 0
end
