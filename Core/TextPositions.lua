local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- TEXT POSITIONS
-- ============================================================================
-- Resolves the placement of each text item on a buff icon: a zone of ZONES plus an
-- optional pixel nudge. Display code must anchor through Apply(), not SetPoint, so
-- the user can move overlapping text in the options.
--
-- Storage is global only. Each item has one consumer, so no category override exists.

BR.TextPositions = {}

-- Each zone holds the SetPoint args plus a baseline nudge that keeps the text
-- off the icon edge. The user offset adds to that nudge.
local ZONES = {
    INSIDE_TL = { point = "TOPLEFT", relPoint = "TOPLEFT", dx = 2, dy = -2, inside = true },
    INSIDE_T = { point = "TOP", relPoint = "TOP", dx = 0, dy = -2, inside = true },
    INSIDE_TR = { point = "TOPRIGHT", relPoint = "TOPRIGHT", dx = -2, dy = -2, inside = true },
    INSIDE_L = { point = "LEFT", relPoint = "LEFT", dx = 2, dy = 0, inside = true },
    INSIDE_C = { point = "CENTER", relPoint = "CENTER", dx = 0, dy = 0 },
    INSIDE_R = { point = "RIGHT", relPoint = "RIGHT", dx = -2, dy = 0, inside = true },
    INSIDE_BL = { point = "BOTTOMLEFT", relPoint = "BOTTOMLEFT", dx = 2, dy = 2, inside = true },
    INSIDE_B = { point = "BOTTOM", relPoint = "BOTTOM", dx = 0, dy = 2, inside = true },
    INSIDE_BR = { point = "BOTTOMRIGHT", relPoint = "BOTTOMRIGHT", dx = -2, dy = 2, inside = true },
    ABOVE_L = { point = "BOTTOMLEFT", relPoint = "TOPLEFT", dx = 0, dy = 4 },
    ABOVE_C = { point = "BOTTOM", relPoint = "TOP", dx = 0, dy = 4 },
    ABOVE_R = { point = "BOTTOMRIGHT", relPoint = "TOPRIGHT", dx = 0, dy = 4 },
    BELOW_L = { point = "TOPLEFT", relPoint = "BOTTOMLEFT", dx = 0, dy = -4 },
    BELOW_C = { point = "TOP", relPoint = "BOTTOM", dx = 0, dy = -4 },
    BELOW_R = { point = "TOPRIGHT", relPoint = "BOTTOMRIGHT", dx = 0, dy = -4 },
}
BR.TextPositions.Zones = ZONES

-- Direction from the anchored frame edge toward the icon art, per axis.
for _, z in pairs(ZONES) do
    local rel = z.relPoint
    z.artX = rel:find("LEFT") and 1 or (rel:find("RIGHT") and -1 or 0)
    z.artY = rel:find("TOP") and -1 or (rel:find("BOTTOM") and 1 or 0)
end

-- Repositionable text items the UI exposes, in display order. The `count` key
-- name is too narrow: the region also carries countdowns and "NO FLASK"-style
-- labels. The UI calls it "Main text".
BR.TextPositions.Items = {
    "count",
    "buffReminder",
    "statLabel",
    "badge",
    "stackCount",
    "petLabel", -- Anchors the pet name. The family and the extra stack sit below it.
}

-- The UI picks a zone with a "Vertical" and an "Align" dropdown. The zone names are
-- not symmetric ("INSIDE_T" is top center, "INSIDE_TL" is top left), so the maps below
-- hide them from callers.

BR.TextPositions.VERTICAL_OPTIONS = {
    { value = "ABOVE", labelKey = "Options.TextPositions.Vertical.Above" },
    { value = "INSIDE_T", labelKey = "Options.TextPositions.Vertical.InsideTop" },
    { value = "INSIDE_M", labelKey = "Options.TextPositions.Vertical.InsideMiddle" },
    { value = "INSIDE_B", labelKey = "Options.TextPositions.Vertical.InsideBottom" },
    { value = "BELOW", labelKey = "Options.TextPositions.Vertical.Below" },
}

BR.TextPositions.ALIGN_OPTIONS = {
    { value = "L", labelKey = "Options.TextPositions.Align.Left" },
    { value = "C", labelKey = "Options.TextPositions.Align.Center" },
    { value = "R", labelKey = "Options.TextPositions.Align.Right" },
}

local ZONE_FROM_VA = {
    ABOVE = { L = "ABOVE_L", C = "ABOVE_C", R = "ABOVE_R" },
    INSIDE_T = { L = "INSIDE_TL", C = "INSIDE_T", R = "INSIDE_TR" },
    INSIDE_M = { L = "INSIDE_L", C = "INSIDE_C", R = "INSIDE_R" },
    INSIDE_B = { L = "INSIDE_BL", C = "INSIDE_B", R = "INSIDE_BR" },
    BELOW = { L = "BELOW_L", C = "BELOW_C", R = "BELOW_R" },
}

local VA_FROM_ZONE = {}
for v, row in pairs(ZONE_FROM_VA) do
    for a, z in pairs(row) do
        VA_FROM_ZONE[z] = { vertical = v, align = a }
    end
end

---Decompose a zone string into (vertical, align). Falls back to INSIDE_C
---components for unknown zones.
---@param zone string?
---@return string vertical
---@return string align
function BR.TextPositions.ToVA(zone)
    local va = VA_FROM_ZONE[zone] or VA_FROM_ZONE.INSIDE_C
    return va.vertical, va.align
end

---Recompose a zone string from (vertical, align). Falls back to INSIDE_C for a
---missing or unknown axis value.
---@param vertical string
---@param align string
---@return string zone
function BR.TextPositions.FromVA(vertical, align)
    local row = ZONE_FROM_VA[vertical] or ZONE_FROM_VA.INSIDE_M
    return row[align] or row.C or "INSIDE_C"
end

local DEFAULT_ZONES = {
    count = "INSIDE_C",
    stackCount = "INSIDE_BR",
    statLabel = "INSIDE_TL",
    badge = "INSIDE_L",
    buffReminder = "BELOW_C",
    petLabel = "BELOW_C",
}
BR.TextPositions.DefaultZones = DEFAULT_ZONES

-- Icon-overlay text items that carry an independent size in screen pixels. An
-- absent value follows itemTextSize.
local SIZED_ITEMS = {
    statLabel = true,
    badge = true,
    stackCount = true,
}
BR.TextPositions.SizedItems = SIZED_ITEMS

---Stored size override for an item, or nil while the item follows the base.
---@param item string? A key from BR.TextPositions.SizedItems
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
---@param item string? nil returns the shared base
---@return number pixels
function BR.TextPositions.GetSizePixels(item)
    local own = BR.TextPositions.GetSizeOverride(item)
    if own then
        return own
    end
    local defaults = BR.profile and BR.profile.defaults
    return (defaults and defaults.itemTextSize) or BR.defaults.defaults.itemTextSize --[[@as number]]
end

---Resolve a zone name to its SetPoint descriptor. Falls back to INSIDE_C.
---@param zone string?
---@return table {point, relPoint, dx, dy}
function BR.TextPositions.Resolve(zone)
    return ZONES[zone] or ZONES.INSIDE_C
end

---Look up the effective text-position config for an item.
---@param item string A key from BR.TextPositions.Items
---@return string zone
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

---Anchor a region to a zone of the icon, plus the user nudge.
---@param region table A FontString or a Texture
---@param frame table The parent icon frame
---@param zone string Zone name (see ZONES)
---@param offsetX number?
---@param offsetY number?
function BR.TextPositions.Apply(region, frame, zone, offsetX, offsetY)
    local z = ZONES[zone] or ZONES.INSIDE_C
    local dx, dy = z.dx, z.dy
    -- Frame art covers the icon edge, so an inside nudge scales with the icon.
    local ratio = z.inside and frame._br_textInsetRatio
    if ratio then
        local width, height = frame:GetSize()
        if dx ~= 0 then
            dx = (dx > 0 and 1 or -1) * math.max(math.abs(dx), math.floor(width * ratio + 0.5))
        end
        if dy ~= 0 then
            dy = (dy > 0 and 1 or -1) * math.max(math.abs(dy), math.floor(height * ratio + 0.5))
        end
    end
    -- Zones place text relative to the icon art, which a border insets from the frame edge.
    local borderInset = frame._br_borderInset or 0
    dx = dx + z.artX * borderInset
    dy = dy + z.artY * borderInset
    region:ClearAllPoints()
    region:SetPoint(z.point, frame, z.relPoint, dx + (offsetX or 0), dy + (offsetY or 0))
end
