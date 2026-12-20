local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Layout (category scopes only)
-- ============================================================================
-- The group that shows the category. A group is no cascaded value, so the row draws no mark.

local L = BR.L
local Components = BR.Components
local GroupChoices = BR.Options.GroupChoices
local SectionLayout = BR.Options.SectionLayout
local Groups = BR.Groups

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local GROUP_FIELD_MIN_W = 140

---@param ctx SectionContext
---@param layout VerticalLayout
local function Build(ctx, layout)
    local category = ctx.category ---@type CategoryName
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
end

---@return ColumnTracks
local function Columns()
    return {
        name = Components.MeasureSharedLabelWidth({ L["Groups.Group"] }),
        field = Components.DropdownWidth({ L["Groups.Main"], L["Groups.NewGroupEntry"] }, GROUP_FIELD_MIN_W),
        tail = Components.TextLinkWidth(L["Groups.EditLink"]),
    }
end

BR.Options.BuffSections.Layout = Build
BR.Options.BuffSections.LayoutColumns = Columns
