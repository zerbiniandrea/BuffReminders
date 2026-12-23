local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Layout
-- ============================================================================
-- The group that shows the category, how it shows its other items, and the side where its alternatives
-- open. Only the side is a cascaded value, so All categories shows no other row.

local L = BR.L
local Cascade = BR.Options.Cascade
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
---@field label string
---@field tooltip? string
---@field descs table<IconDisplayMode, string>

-- One entry per category with an itemRowModeKey.
---@type table<CategoryName, DisplayModeTexts>
local MODE_TEXTS = {
    pet = {
        label = L["Options.PetDisplay.Mode"],
        descs = {
            icon_only = L["Options.PetDisplay.IconOnlyDesc"],
            sub_icons = L["Options.PetDisplay.SubIconsDesc"],
            expanded = L["Options.PetDisplay.ExpandedDesc"],
        },
    },
    consumable = {
        label = L["Options.ItemDisplay.Mode"],
        tooltip = L["Options.ItemDisplay.Mode.Desc"],
        descs = {
            icon_only = L["Options.ItemDisplay.IconOnlyDesc"],
            sub_icons = L["Options.ItemDisplay.SubIconsDesc"],
            expanded = L["Options.ItemDisplay.ExpandedDesc"],
        },
    },
}

---The reason of a control that needs the sub_icons mode.
---@param category CategoryName A category with an itemRowModeKey
---@return string
local function SubIconsModeReason(category)
    return L["DisabledReason.DisplayMode"]:format(
        MODE_TEXTS[category].label,
        L["Options.DisplayMode.SubIcons"],
        L["Options.Layout"]
    )
end

---@return string
local function NoAlternativesReason()
    return L["DisabledReason.NoAlternatives"]:format(
        MODE_TEXTS.pet.label,
        BR.CATEGORIES.pet.label,
        MODE_TEXTS.consumable.label,
        BR.CATEGORIES.consumable.label,
        L["Options.DisplayMode.SubIcons"]
    )
end

---@return boolean
local function AnyCategoryOpensRow()
    for _, category in ipairs(BR.AvailableCategories()) do
        if BR.Config.CanOpenRow(category) then
            return true
        end
    end
    return false
end

---The side tooltip of All categories: the categories that use the side, and those where it has no effect now.
---@return string
local function SharedSideDesc()
    local users, closed = {}, {}
    for _, category in ipairs(BR.AvailableCategories()) do
        local info = BR.CATEGORIES[category]
        if info.opensRow then
            users[#users + 1] = info.label
            if not BR.Config.CanOpenRow(category) then
                closed[#closed + 1] = info.label
            end
        end
    end
    local separator = L["Keep.Own.Separator"]
    local text = L["Options.SubIconSide.Desc"]
        .. "\n\n"
        .. L["Options.SubIconSide.UsedBy"]:format(table.concat(users, separator))
    if #closed > 0 then
        text = text .. "\n" .. L["Options.SubIconSide.ClosedIn"]:format(table.concat(closed, separator))
    end
    return text
end

---@param read CascadeRead
---@return string
local function SideFormat(read)
    local side = read("subIconSide")
    return Components.OptionLabel(Components.ICON_SIDE_OPTIONS, side) or side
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
        label = texts.label,
        labelWidth = ctx.columns:LabelWidth(),
        width = ctx.columns:FieldWidth(),
        options = options,
        tooltip = texts.tooltip and { title = texts.label, desc = texts.tooltip },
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
---@param indent number
---@param disabledReason string
local function BuildSide(ctx, layout, indent, disabledReason)
    local category = ctx.category
    local scope = Cascade.SectionScope(category)
    local baseX = layout:GetX()
    layout:SetX(baseX + indent)
    local holder = Components.Dropdown(ctx.content, {
        label = L["Options.SubIconSide"],
        labelWidth = ctx.columns:LabelWidth(indent),
        width = ctx.columns:FieldWidth(),
        options = Components.ICON_SIDE_OPTIONS,
        tooltip = {
            title = L["Options.SubIconSide"],
            desc = category and L["Options.SubIconSide.Desc"] or SharedSideDesc,
        },
        get = function()
            return scope.read("subIconSide")
        end,
        enabled = function()
            if category then
                return BR.Config.CanOpenRow(category)
            end
            return AnyCategoryOpensRow()
        end,
        disabledReason = disabledReason,
        override = scope.mark({ "subIconSide" }, L["Options.SubIconSide"], { format = SideFormat }),
        onChange = function(value)
            scope.write("subIconSide", value)
        end,
    })
    layout:Add(holder, nil, COMPONENT_GAP)
    layout:SetX(baseX)
end

---@param ctx SectionContext
---@param layout VerticalLayout
local function Build(ctx, layout)
    local parent = ctx.content
    local columns = ctx.columns
    local category = ctx.category
    SectionLayout.Header(layout, parent, L["Options.Layout"])

    if not category then
        BuildSide(ctx, layout, 0, NoAlternativesReason())
        return
    end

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
        BuildSide(ctx, layout, DEPENDENT_INDENT, SubIconsModeReason(category))
    elseif BR.CATEGORIES[category].opensRow then
        BuildSide(ctx, layout, 0, L["DisabledReason.ClickToCast"])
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
            Components.DropdownLabelWidth(L["Options.PetDisplay.Mode"]),
            Components.DropdownLabelWidth(L["Options.ItemDisplay.Mode"]),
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
