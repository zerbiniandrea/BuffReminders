local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- TEXT ANCHORS
-- ============================================================================
-- Anchors a text region to a zone of a buff icon. Display code must anchor through
-- Apply(), not SetPoint, so the user can move overlapping text in the options.
-- ICON_TEXTS lists the texts of an icon, for the code that treats them all alike.

BR.TextAnchors = {}

local abs = math.abs
local floor = math.floor
local max = math.max

---@class TextZoneAnchor
---@field point string
---@field relPoint? string The anchor point of the zone, from TextPositions
---@field dx number Baseline nudge that keeps the text off the icon edge
---@field dy number
---@field inside? true
---@field artX? number Direction from the anchored edge toward the icon art
---@field artY? number
---@field side? IconSide The side of the icon that an outside zone lies on

---@type table<TextZone, TextZoneAnchor>
local ZONES = {
    INSIDE_TL = { point = "TOPLEFT", dx = 2, dy = -2, inside = true },
    INSIDE_T = { point = "TOP", dx = 0, dy = -2, inside = true },
    INSIDE_TR = { point = "TOPRIGHT", dx = -2, dy = -2, inside = true },
    INSIDE_L = { point = "LEFT", dx = 2, dy = 0, inside = true },
    INSIDE_C = { point = "CENTER", dx = 0, dy = 0 },
    INSIDE_R = { point = "RIGHT", dx = -2, dy = 0, inside = true },
    INSIDE_BL = { point = "BOTTOMLEFT", dx = 2, dy = 2, inside = true },
    INSIDE_B = { point = "BOTTOM", dx = 0, dy = 2, inside = true },
    INSIDE_BR = { point = "BOTTOMRIGHT", dx = -2, dy = 2, inside = true },
    ABOVE_L = { point = "BOTTOMLEFT", dx = 0, dy = 4 },
    ABOVE_C = { point = "BOTTOM", dx = 0, dy = 4 },
    ABOVE_R = { point = "BOTTOMRIGHT", dx = 0, dy = 4 },
    BELOW_L = { point = "TOPLEFT", dx = 0, dy = -4 },
    BELOW_C = { point = "TOP", dx = 0, dy = -4 },
    BELOW_R = { point = "TOPRIGHT", dx = 0, dy = -4 },
}

for zone, z in pairs(ZONES) do
    local rel = BR.TextPositions.AnchorPoint(zone)
    z.relPoint = rel
    z.artX = rel:find("LEFT") and 1 or (rel:find("RIGHT") and -1 or 0)
    z.artY = rel:find("TOP") and -1 or (rel:find("BOTTOM") and 1 or 0)
    z.side = BR.TextPositions.Side(zone)
end

---@class IconText
---@field field string The text field of the buff frame
---@field label IconLabel The label that the text belongs to. CountLabel gives the label of the count

-- The pet family and Spirit Beast lines hang under the pet name, so they belong to its label.
---@type IconText[]
local ICON_TEXTS = {
    { field = "count", label = "count" },
    { field = "stackCount", label = "stackCount" },
    { field = "statLabel", label = "itemDetails" },
    { field = "badgeLabel", label = "badge" },
    { field = "caption", label = "caption" },
    { field = "_br_pet_name_text", label = "caption" },
    { field = "_br_pet_family_text", label = "caption" },
    { field = "_br_pet_extra_text", label = "caption" },
}
BR.TextAnchors.ICON_TEXTS = ICON_TEXTS

-- The first text field of each label.
---@type table<IconLabel, string>
local FIELD_OF_LABEL = {}
for i = #ICON_TEXTS, 1, -1 do
    FIELD_OF_LABEL[ICON_TEXTS[i].label] = ICON_TEXTS[i].field
end

---@class LabelStyle
---@field zone TextZone
---@field x number
---@field y number
---@field size? number nil where the category stores no label of the kind, so it never shows the text
---@field shown boolean The settings of the scope show the label

-- The gap between two labels that stack on one side of the icon.
local STACK_GAP = 1

---The label of the current text of the count: a word belongs to the status word.
---@param frame BuffFrame
---@return IconLabel
local function CountLabel(frame)
    return frame._br_count_word and "statusWord" or "count"
end
BR.TextAnchors.CountLabel = CountLabel

---Hide or show one text of a frame by the row state that SetRowCover stored.
---@param frame BuffFrame
---@param text FontString
---@param label IconLabel
local function Cover(frame, text, label)
    local category = frame.buffCategory or "main"
    local covered = frame._br_rowOpen and BR.TextPositions.RowCovers(category, (BR.TextPositions.Get(category, label)))
    text:SetAlpha(covered and 0 or 1)
end

---Hide each text of a frame whose zone lies on the side of an open sub-icon row, because
---the row draws over it. Show every other text.
---@param frame BuffFrame
---@param open boolean A row of the frame is open
function BR.TextAnchors.SetRowCover(frame, open)
    frame._br_rowOpen = open or nil
    for _, entry in ipairs(ICON_TEXTS) do
        local text = frame[entry.field]
        if text then
            Cover(frame, text, entry.field == "count" and CountLabel(frame) or entry.label)
        end
    end
    if frame.countdown then
        Cover(frame, frame.countdown:GetCountdownFontString(), "timer")
    end
end

---The text that anchors a label to its zone, and the height that the label takes.
---@param frame BuffFrame
---@param label IconLabel
---@param shown boolean The settings show the label
---@return FontString? text nil when the frame has no such text
---@return number height 0 while the label shows nothing
local function LabelText(frame, label, shown)
    local text
    if label == "statusWord" or label == "count" then
        if label ~= CountLabel(frame) then
            return nil, 0
        end
        text = frame.count
    elseif label == "timer" then
        local countdown = frame.countdown
        if not countdown then
            return nil, 0
        end
        -- SetHideCountdownNumbers hides the number, so the setting decides the height.
        text = countdown:GetCountdownFontString()
        return text, shown and countdown:IsShown() and text:GetStringHeight() or 0
    elseif label ~= "caption" then
        text = frame[FIELD_OF_LABEL[label]]
    else
        local name = frame._br_pet_name_text
        if name and name:IsShown() then
            local height = name:GetStringHeight()
            local family, extra = frame._br_pet_family_text, frame._br_pet_extra_text
            if family and family:IsShown() then
                height = height + STACK_GAP + family:GetStringHeight()
            end
            if extra and extra:IsShown() then
                height = height + STACK_GAP + extra:GetStringHeight()
            end
            return name, height
        end
        text = frame.caption
    end
    if not text then
        return nil, 0
    end
    return text, text:IsShown() and text:GetStringHeight() or 0
end

---Anchor each label of a frame to its zone. The labels in the zones of one side outside the
---icon stack outward, in label order. Call after the texts are set and shown. The count goes
---to the label of its current text, and takes the row cover of that label.
---@param frame BuffFrame
---@param placements table<IconLabel, LabelStyle>
function BR.TextAnchors.AnchorLabels(frame, placements)
    Cover(frame, frame.count, CountLabel(frame))
    local above, below = 0, 0
    for _, label in ipairs(BR.TextPositions.LABELS) do
        local p = placements[label]
        local text, height = LabelText(frame, label, p.shown)
        if text then
            local side = ZONES[p.zone].side
            local y = p.y
            if side == "TOP" then
                y = y + above
            elseif side == "BOTTOM" then
                y = y - below
            end
            BR.TextAnchors.Apply(text, frame, p.zone, p.x, y)
            if height > 0 then
                if side == "TOP" then
                    above = above + height + STACK_GAP
                elseif side == "BOTTOM" then
                    below = below + height + STACK_GAP
                end
            end
        end
    end
    frame._br_labelsAbove, frame._br_labelsBelow = above, below
end

---Anchor a region to a zone of the icon, plus the user nudge.
---@param region FontString|Texture
---@param frame BuffFrame|SubIconButton
---@param zone TextZone
---@param offsetX number?
---@param offsetY number?
function BR.TextAnchors.Apply(region, frame, zone, offsetX, offsetY)
    local z = ZONES[zone]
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
