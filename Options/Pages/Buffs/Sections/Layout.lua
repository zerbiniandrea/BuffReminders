local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Layout (category scopes only)
-- ============================================================================
-- The group that shows the category, how it shows its other items, and the side where its alternatives
-- open. None is a cascaded value, so the rows draw no mark.

local L = BR.L
local Components = BR.Components
local GroupChoices = BR.Options.GroupChoices
local SectionLayout = BR.Options.SectionLayout
local Groups = BR.Groups

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT
local GROUP_FIELD_MIN_W = 140
local SIDE_FIELD_MIN_W = 60
local MODE_FIELD_MIN_W = 130

---@type { value: IconDisplayMode, label: string }[]
local MODES = {
    { value = "sub_icons", label = L["Options.DisplayMode.SubIcons"] },
    { value = "icon_only", label = L["Options.DisplayMode.IconOnly"] },
    { value = "expanded", label = L["Options.DisplayMode.Expanded"] },
}

---@class DisplayModeTexts
---@field tooltip? string
---@field descs table<IconDisplayMode, string>

-- One entry per category with an itemRowModeKey.
---@type table<CategoryName, DisplayModeTexts>
local MODE_TEXTS = {
    pet = {
        descs = {
            icon_only = L["Options.PetDisplay.IconOnlyDesc"],
            sub_icons = L["Options.PetDisplay.SubIconsDesc"],
            expanded = L["Options.PetDisplay.ExpandedDesc"],
        },
    },
    consumable = {
        tooltip = L["Options.ItemDisplay.Mode.Desc"],
        descs = {
            icon_only = L["Options.ItemDisplay.IconOnlyDesc"],
            sub_icons = L["Options.ItemDisplay.SubIconsDesc"],
            expanded = L["Options.ItemDisplay.ExpandedDesc"],
        },
    },
}

---The reason of a control that needs the sub_icons mode.
---@return string
local function SubIconsModeReason()
    return L["DisabledReason.DisplayMode"]:format(L["Options.DisplayMode.SubIcons"], L["Options.Layout"])
end

---@param ctx SectionContext
---@param layout VerticalLayout
---@param category CategoryName
---@param modeKey string
local function BuildMode(ctx, layout, category, modeKey)
    local texts = MODE_TEXTS[category]
    local options = {}
    for i, mode in ipairs(MODES) do
        options[i] = { value = mode.value, label = mode.label, desc = texts.descs[mode.value] }
    end
    local holder = Components.Dropdown(ctx.content, {
        label = L["Options.DisplayMode"],
        labelWidth = ctx.columns:LabelWidth(),
        width = ctx.columns:FieldWidth(),
        options = options,
        tooltip = texts.tooltip and { title = L["Options.DisplayMode"], desc = texts.tooltip },
        get = function()
            return BR.profile.defaults[modeKey]
        end,
        onChange = function(value)
            BR.Config.Set("defaults." .. modeKey, value)
            Components.RefreshAll()
        end,
    })
    layout:Add(holder, nil, COMPONENT_GAP)
end

---@param ctx SectionContext
---@param layout VerticalLayout
---@param category CategoryName
---@param indent number
---@param disabledReason string
local function BuildSide(ctx, layout, category, indent, disabledReason)
    local baseX = layout:GetX()
    layout:SetX(baseX + indent)
    local holder = Components.Dropdown(ctx.content, {
        label = L["Options.SubIconSide"],
        labelWidth = ctx.columns:LabelWidth(indent),
        width = ctx.columns:FieldWidth(),
        options = Components.ICON_SIDE_OPTIONS,
        get = function()
            return BR.profile.categorySettings[category].subIconSide
        end,
        enabled = function()
            return BR.Config.CanOpenRow(category)
        end,
        disabledReason = disabledReason,
        onChange = function(value)
            BR.Config.Set("categorySettings." .. category .. ".subIconSide", value)
        end,
    })
    layout:Add(holder, nil, COMPONENT_GAP)
    layout:SetX(baseX)
end

---@param ctx SectionContext
---@param layout VerticalLayout
---@param category CategoryName
local function Build(ctx, layout, category)
    local parent = ctx.content
    local columns = ctx.columns
    SectionLayout.Header(layout, parent, L["Options.Layout"])

    local holder = GroupChoices.Dropdown(parent, { kind = "category", category = category }, {
        label = L["Groups.Group"],
        labelWidth = columns:LabelWidth(),
        width = columns:FieldWidth(),
    })
    layout:Add(holder, nil, COMPONENT_GAP)

    local link = Components.TextLink(parent, {
        text = function()
            return L["Groups.EditLink"]
        end,
        onClick = function()
            BR.Options.Groups.Open(Groups.OfCategory(category))
        end,
        tooltip = {
            title = L["Groups.EditLink"],
            desc = function()
                return BR.Options.Groups.LayoutSummary(Groups.OfCategory(category))
            end,
        },
    })
    link:SetPoint("LEFT", holder, "LEFT", columns:X(3), 0)

    local modeKey = BR.CATEGORIES[category].itemRowModeKey
    if modeKey then
        BuildMode(ctx, layout, category, modeKey)
        BuildSide(ctx, layout, category, DEPENDENT_INDENT, SubIconsModeReason())
    elseif BR.defaults.categorySettings[category].subIconSide ~= nil then
        BuildSide(ctx, layout, category, 0, L["DisabledReason.ClickToCast"])
    end
end

---@return ColumnTracks
local function Columns()
    local modes, sides = {}, {}
    for i, mode in ipairs(MODES) do
        modes[i] = mode.label
    end
    for i, option in ipairs(Components.ICON_SIDE_OPTIONS) do
        sides[i] = option.label
    end
    return {
        name = math.max(
            Components.MeasureSharedLabelWidth({ L["Groups.Group"] }),
            Components.DropdownLabelWidth(L["Options.DisplayMode"]),
            DEPENDENT_INDENT + Components.DropdownLabelWidth(L["Options.SubIconSide"])
        ),
        field = math.max(
            Components.DropdownWidth({ L["Groups.Main"], L["Groups.NewGroupEntry"] }, GROUP_FIELD_MIN_W),
            Components.DropdownWidth(modes, MODE_FIELD_MIN_W),
            Components.DropdownWidth(sides, SIDE_FIELD_MIN_W)
        ),
        tail = Components.TextLinkWidth(L["Groups.EditLink"]),
    }
end

BR.Options.BuffSections.Layout = Build
BR.Options.BuffSections.LayoutColumns = Columns
BR.Options.BuffSections.SubIconsModeReason = SubIconsModeReason
