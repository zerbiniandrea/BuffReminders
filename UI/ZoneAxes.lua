local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- ZONE AXES
-- ============================================================================
-- Converts a zone to the two axes of the picker dropdowns and back.

---@alias ZoneRow "ABOVE"|"TOP"|"MIDDLE"|"BOTTOM"|"BELOW"
---@alias ZoneColumn "L"|"C"|"R"

BR.ZoneAxes = {}

---@type { value: ZoneRow, labelKey: string }[]
BR.ZoneAxes.VERTICAL_OPTIONS = {
    { value = "ABOVE", labelKey = "Options.TextPositions.Vertical.Above" },
    { value = "TOP", labelKey = "Options.TextPositions.Vertical.InsideTop" },
    { value = "MIDDLE", labelKey = "Options.TextPositions.Vertical.InsideMiddle" },
    { value = "BOTTOM", labelKey = "Options.TextPositions.Vertical.InsideBottom" },
    { value = "BELOW", labelKey = "Options.TextPositions.Vertical.Below" },
}

---@type { value: ZoneColumn, labelKey: string }[]
BR.ZoneAxes.ALIGN_OPTIONS = {
    { value = "L", labelKey = "Options.TextPositions.Align.Left" },
    { value = "C", labelKey = "Options.TextPositions.Align.Center" },
    { value = "R", labelKey = "Options.TextPositions.Align.Right" },
}

---@type table<ZoneRow, table<ZoneColumn, TextZone>>
local ZONE_FROM_VA = {
    ABOVE = { L = "ABOVE_L", C = "ABOVE_C", R = "ABOVE_R" },
    TOP = { L = "INSIDE_TL", C = "INSIDE_T", R = "INSIDE_TR" },
    MIDDLE = { L = "INSIDE_L", C = "INSIDE_C", R = "INSIDE_R" },
    BOTTOM = { L = "INSIDE_BL", C = "INSIDE_B", R = "INSIDE_BR" },
    BELOW = { L = "BELOW_L", C = "BELOW_C", R = "BELOW_R" },
}

---@type table<TextZone, { vertical: ZoneRow, align: ZoneColumn }>
local VA_FROM_ZONE = {}
for v, row in pairs(ZONE_FROM_VA) do
    for a, z in pairs(row) do
        VA_FROM_ZONE[z] = { vertical = v, align = a }
    end
end

---Decompose a zone string into (row, column). Falls back to INSIDE_C
---components for unknown zones.
---@param zone TextZone?
---@return ZoneRow vertical
---@return ZoneColumn align
function BR.ZoneAxes.ToVA(zone)
    local va = VA_FROM_ZONE[zone] or VA_FROM_ZONE.INSIDE_C
    return va.vertical, va.align
end

---Recompose a zone from (row, column). An unknown row reads as MIDDLE, an unknown column as C.
---@param vertical ZoneRow
---@param align ZoneColumn
---@return TextZone zone
function BR.ZoneAxes.FromVA(vertical, align)
    local row = ZONE_FROM_VA[vertical] or ZONE_FROM_VA.MIDDLE
    return row[align] or row.C
end
