local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- FOOD MACRO EDITOR (inline section)
-- ============================================================================
-- Two macro boxes around the food use, and a preview of the macro that a click runs.

local L = BR.L
local Components = BR.Components

local NOTE_GAP = 8
local LABEL_HEIGHT = 16
local BOX_HEIGHT = 80
local COLUMN_GAP = 16
local PREVIEW_GAP = 12
local PREVIEW_HEIGHT = 90

---@param before string
---@param after string
---@return string
local function PreviewText(before, after)
    local lines = {}
    if before ~= "" then
        lines[#lines + 1] = before
    end
    lines[#lines + 1] = "|cff808080" .. L["FoodMacro.FoodLine"] .. "|r"
    if after ~= "" then
        lines[#lines + 1] = after
    end
    return table.concat(lines, "\n")
end

---Render the food macro editor into `parent`. Returns the height consumed (px).
---@param parent table Frame to parent the editor into
---@param opts InlineEditorOpts
---@return number height
local function BuildInline(parent, opts)
    local x, y, width = opts.x, opts.y, opts.width
    local register = opts.registerHolder
    local colWidth = (width - COLUMN_GAP) / 2

    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", x, y)
    note:SetWidth(width)
    note:SetJustifyH("LEFT")
    note:SetText(L["FoodMacro.Note"])
    local noteH = math.max(math.ceil(note:GetStringHeight()), 12)

    local preview
    local boxes = {}
    local function RefreshPreview()
        if preview and boxes.before and boxes.after then
            preview:SetText(PreviewText(strtrim(boxes.before:GetText()), strtrim(boxes.after:GetText())))
        end
    end

    local boxY = y - noteH - NOTE_GAP
    ---@param side "before"|"after"
    ---@param label string
    ---@param boxX number
    local function AddBox(side, label, boxX)
        local path = side == "before" and "defaults.foodMacroBefore" or "defaults.foodMacroAfter"
        local title = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        title:SetPoint("TOPLEFT", boxX, boxY)
        title:SetText(label)
        local box = Components.TextArea(parent, {
            width = colWidth,
            height = BOX_HEIGHT,
            onTextChanged = function(text)
                text = strtrim(text)
                if text ~= BR.Config.Get(path) then
                    BR.Config.Set(path, text)
                end
                RefreshPreview()
            end,
        })
        box:SetPoint("TOPLEFT", parent, "TOPLEFT", boxX, boxY - LABEL_HEIGHT)
        box:SetText(BR.Config.Get(path))
        boxes[side] = box
        register(box)
    end
    AddBox("before", L["FoodMacro.Before"], x)
    AddBox("after", L["FoodMacro.After"], x + colWidth + COLUMN_GAP)

    local previewY = boxY - LABEL_HEIGHT - BOX_HEIGHT - PREVIEW_GAP
    local previewTitle = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    previewTitle:SetPoint("TOPLEFT", x, previewY)
    previewTitle:SetText(L["FoodMacro.Preview"])
    local well = CreateFrame("Frame", nil, parent)
    well:SetSize(width, PREVIEW_HEIGHT)
    well:SetPoint("TOPLEFT", parent, "TOPLEFT", x, previewY - LABEL_HEIGHT)
    BR.PaintSurface(BR.CreateSurface(well), BR.Theme.editBox.disabled)
    preview = well:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    preview:SetPoint("TOPLEFT", 6, -6)
    preview:SetPoint("BOTTOMRIGHT", -6, 6)
    preview:SetJustifyH("LEFT")
    preview:SetJustifyV("TOP")
    RefreshPreview()

    local finalY = previewY - LABEL_HEIGHT - PREVIEW_HEIGHT
    return y - finalY
end

BR.Options.Dialogs.FoodMacro = {
    BuildInline = BuildInline,
    Name = L["FoodMacro.Name"],
    Width = 468,
}
