local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- TEXT ANCHORS
-- ============================================================================
-- Anchors a text region to a zone of a buff icon. Display code must anchor through
-- Apply(), not SetPoint, so the user can move overlapping text in the options.

BR.TextAnchors = {}

local abs = math.abs
local floor = math.floor
local max = math.max

---@class TextZoneAnchor
---@field point string
---@field relPoint string
---@field dx number Baseline nudge that keeps the text off the icon edge
---@field dy number
---@field inside? true
---@field artX? number Direction from the anchored edge toward the icon art
---@field artY? number

---@type table<TextZone, TextZoneAnchor>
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

for _, z in pairs(ZONES) do
    local rel = z.relPoint
    z.artX = rel:find("LEFT") and 1 or (rel:find("RIGHT") and -1 or 0)
    z.artY = rel:find("TOP") and -1 or (rel:find("BOTTOM") and 1 or 0)
end

---Anchor a region to a zone of the icon, plus the user nudge.
---@param region FontString|Texture
---@param frame BuffFrame
---@param zone TextZone
---@param offsetX number?
---@param offsetY number?
function BR.TextAnchors.Apply(region, frame, zone, offsetX, offsetY)
    local z = ZONES[zone] or ZONES.INSIDE_C
    local dx, dy = z.dx, z.dy
    -- Frame art covers the icon edge, so an inside nudge scales with the icon.
    local ratio = z.inside and frame._br_textInsetRatio
    if ratio then
        local width, height = frame:GetSize()
        if dx ~= 0 then
            dx = (dx > 0 and 1 or -1) * max(abs(dx), floor(width * ratio + 0.5))
        end
        if dy ~= 0 then
            dy = (dy > 0 and 1 or -1) * max(abs(dy), floor(height * ratio + 0.5))
        end
    end
    -- Zones place text relative to the icon art, which a border insets from the frame edge.
    local borderInset = frame._br_borderInset or 0
    dx = dx + z.artX * borderInset
    dy = dy + z.artY * borderInset
    region:ClearAllPoints()
    region:SetPoint(z.point, frame, z.relPoint, dx + (offsetX or 0), dy + (offsetY or 0))
end
