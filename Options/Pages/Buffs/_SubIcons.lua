local _, ns = ...
---@class BR
local BR = ns

-- The display mode row of a category, and the dropdown of the side where its alternatives open.

local L = BR.L
local Components = BR.Components
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

---@class OptionsSubIcons
local SubIcons = {}

local SIDE_LABEL = L["Options.SubIconSide"]

---@return number
local function SideFieldWidth()
    local names = {}
    for i, option in ipairs(Components.ICON_SIDE_OPTIONS) do
        names[i] = option.label
    end
    return Components.DropdownWidth(names, 60)
end

---The track demands of SubIcons.SideDropdown, indented under its gate.
---@return ColumnTracks
function SubIcons.SideColumns()
    return {
        name = BR.Options.Constants.DEPENDENT_INDENT + Components.DropdownLabelWidth(SIDE_LABEL),
        field = SideFieldWidth(),
    }
end

---@alias GatedStyle "dim"|"hide"

---A dropdown of the side where the row of alternatives of a category opens.
---@param parent table
---@param category CategoryName
---@param labelWidth number
---@param width number
---@param gate GatedStyle How the dropdown shows while the row cannot open
---@param disabledReason? string The reason of a dimmed dropdown
---@return LabeledDropdownHolder
function SubIcons.SideDropdown(parent, category, labelWidth, width, gate, disabledReason)
    local function canOpen()
        return BR.Config.CanOpenRow(category)
    end
    local enabled, shown
    if gate == "dim" then
        enabled = canOpen
    else
        shown = canOpen
    end
    return Components.Dropdown(parent, {
        label = SIDE_LABEL,
        labelWidth = labelWidth,
        width = width,
        options = Components.ICON_SIDE_OPTIONS,
        get = function()
            return BR.profile.categorySettings[category].subIconSide
        end,
        enabled = enabled,
        disabledReason = disabledReason,
        shown = shown,
        onChange = function(value)
            BR.Config.Set("categorySettings." .. category .. ".subIconSide", value)
        end,
    })
end

---@class IconDisplayModeRowOpts
---@field tooltipDesc? string
---@field setting string Path of the IconDisplayMode setting under BR.Config
---@field category CategoryName Owns the side of the alternatives
---@field descs table<IconDisplayMode, string>
---@field columns ColumnGrid

local DISPLAY_MODE_LABELS = {
    { value = "sub_icons", key = "Options.DisplayMode.SubIcons" },
    { value = "icon_only", key = "Options.DisplayMode.IconOnly" },
    { value = "expanded", key = "Options.DisplayMode.Expanded" },
}

local DISPLAY_MODE_FIELD_W = 130

local DISPLAY_MODE_LABEL = L["Options.DisplayMode"]

---@return number
local function DisplayModeFieldWidth()
    local names = {}
    for i, mode in ipairs(DISPLAY_MODE_LABELS) do
        names[i] = L[mode.key]
    end
    return Components.DropdownWidth(names, DISPLAY_MODE_FIELD_W)
end

---The track demands of SubIcons.LayoutIconDisplayModeRow.
---@return ColumnTracks
function SubIcons.IconDisplayModeColumns()
    return {
        name = Components.DropdownLabelWidth(DISPLAY_MODE_LABEL),
        mid1 = Components.DropdownHolderWidth(0, DisplayModeFieldWidth()),
        name2 = Components.MeasureSharedLabelWidth({ SIDE_LABEL }, "GameFontHighlightSmall", 0),
    }
end

---The row of the icon display mode, with the side of the alternatives on line 2.
---@param layout VerticalLayout
---@param parent table
---@param opts IconDisplayModeRowOpts
function SubIcons.LayoutIconDisplayModeRow(layout, parent, opts)
    local columns = opts.columns
    local options = {}
    for i, mode in ipairs(DISPLAY_MODE_LABELS) do
        options[i] = { value = mode.value, label = L[mode.key], desc = opts.descs[mode.value] }
    end
    local modeHolder = Components.Dropdown(parent, {
        label = DISPLAY_MODE_LABEL,
        labelWidth = columns:LabelWidth(),
        width = DisplayModeFieldWidth(),
        get = function()
            return BR.Config.Get(opts.setting)
        end,
        options = options,
        tooltip = opts.tooltipDesc and { title = DISPLAY_MODE_LABEL, desc = opts.tooltipDesc },
        onChange = function(val)
            BR.Config.Set(opts.setting, val)
            Components.RefreshAll()
        end,
    })
    local sideHolder = SubIcons.SideDropdown(parent, opts.category, columns:Line2LabelWidth(), SideFieldWidth(), "hide")
    local x = layout:GetX()
    layout:AddRow({ { modeHolder, x }, { sideHolder, x + columns:X(2) } }, COMPONENT_GAP)
end

BR.Options.SubIcons = SubIcons
