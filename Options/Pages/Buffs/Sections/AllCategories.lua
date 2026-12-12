local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: All categories
-- ============================================================================
-- The body of the "All categories" scope edits the values that every category inherits.

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers

local LayoutSectionHeader = Helpers.LayoutSectionHeader

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT

---@param ctx table
---@param layout table
local function Build(ctx, layout)
    local content = ctx.content

    Helpers.LayoutBandHeader(layout, content, L["Band.Look"])

    local Sections = BR.Options.BuffSections
    Sections.Appearance(ctx, layout)
    Sections.Layout(ctx, layout)
    Sections.Labels(ctx, layout)
    Sections.Glow(ctx, layout)

    Helpers.LayoutBandHeader(layout, content, L["Band.Behavior"])

    Sections.Visibility(ctx, layout)
    Sections.Timing(ctx, layout)

    LayoutSectionHeader(layout, content, L["Options.Interaction"])

    local isClickable = Helpers.MakeDefaultsGetter("clickable")

    Helpers.CascadeUnit({ "clickable" }, L["Options.ClickToCast"], Helpers.ToggleFormat("clickable"))
    local clickableHolder = Components.Checkbox(content, {
        label = L["Options.ClickToCast"],
        tooltip = { title = L["Options.ClickToCast"], desc = L["Options.ClickToCast.DescFull"] },
        get = isClickable,
        onChange = function(checked)
            BR.Config.Set("defaults.clickable", checked)
            Components.RefreshAll()
        end,
    })
    layout:Add(clickableHolder, nil, COMPONENT_GAP)

    layout:SetX(layout:GetX() + DEPENDENT_INDENT)
    Helpers.CascadeUnit(
        { "clickableHighlight" },
        L["Options.HoverHighlight"],
        Helpers.ToggleFormat("clickableHighlight")
    )
    local highlightHolder = Components.Checkbox(content, {
        label = L["Options.HoverHighlight"],
        get = Helpers.MakeDefaultsGetter("clickableHighlight"),
        enabled = isClickable,
        disabledReason = L["DisabledReason.ClickToCast"],
        onChange = function(checked)
            BR.Config.Set("defaults.clickableHighlight", checked)
        end,
    })
    layout:Add(highlightHolder, nil, COMPONENT_GAP)
    layout:SetX(layout:GetX() - DEPENDENT_INDENT)

    Helpers.CascadeUnit(
        { "showDescriptionTooltips" },
        L["Options.ShowDescriptionTooltips"],
        Helpers.ToggleFormat("showDescriptionTooltips")
    )
    local tooltipsHolder = Components.Checkbox(content, {
        label = L["Options.ShowDescriptionTooltips"],
        tooltip = { title = L["Options.ShowDescriptionTooltips"], desc = L["Options.ShowDescriptionTooltips.Desc"] },
        get = Helpers.MakeDefaultsGetter("showDescriptionTooltips"),
        onChange = Helpers.MakeDefaultsSetter("showDescriptionTooltips"),
    })
    layout:Add(tooltipsHolder, nil, COMPONENT_GAP)
end

BR.Options.BuffSections.AllCategories = Build
