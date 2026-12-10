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
local FormatMinutes = Helpers.FormatMinutes
local AuraLead = BR.Auras.Lead.Of

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT

local PREVIEW_MINUTES = { 10, 15, 30, 60, 120 }

local getThreshold = Helpers.MakeDefaultsGetter("expirationThreshold")
local getShare = Helpers.MakeDefaultsGetter("expirationShare")

---The threshold rule, then the warning time of sample buff durations at the current threshold.
---@return string
local function DescribeThreshold()
    local threshold = getThreshold()
    local share = getShare() / 100
    local lines = { L["Options.ExpirationWarning.Desc"] }
    if threshold == 0 then
        return lines[1]
    end
    tinsert(lines, "")
    tinsert(lines, L["Options.ExpirationPreview.Header"])
    for _, minutes in ipairs(PREVIEW_MINUTES) do
        local lead = AuraLead(minutes * 60, threshold * 60, 0, share) / 60
        local capped = lead >= threshold
        local lasts = minutes .. " " .. L["Options.Min"]
        if capped then
            lasts = string.format(L["Options.ExpirationPreview.OrMore"], lasts)
        end
        tinsert(lines, string.format(L["Options.ExpirationPreview.Line"], lasts, FormatMinutes(lead)))
        if capped then
            break
        end
    end
    return table.concat(lines, "\n")
end

---@param ctx table
---@param layout table
local function Build(ctx, layout)
    local content = ctx.content

    Helpers.LayoutBandHeader(layout, content, L["Band.Look"])

    BR.Options.BuffSections.Appearance(ctx, layout)

    BR.Options.BuffSections.Labels(ctx, layout)

    BR.Options.BuffSections.Glow(ctx, layout)

    Helpers.LayoutBandHeader(layout, content, L["Band.Behavior"])

    BR.Options.BuffSections.Visibility(ctx, layout)

    LayoutSectionHeader(layout, content, L["Options.ExpirationReminder"])

    Helpers.CascadeUnit({ "expirationThreshold" }, L["Options.ExpirationWarning"], function(read)
        return FormatMinutes(read("expirationThreshold"))
    end)
    local defThresholdHolder = Components.Slider(content, {
        label = L["Options.ExpirationWarning"],
        labelWidth = ctx.columns:LabelWidth(),
        width = ctx.columns:RowWidth(),
        sliderWidth = ctx.columns:FieldWidth(),
        min = 0,
        max = 45,
        step = 1,
        get = getThreshold,
        formatValue = FormatMinutes,
        tooltip = {
            title = L["Options.ExpirationWarning"],
            desc = DescribeThreshold,
        },
        onChange = Helpers.MakeDefaultsSetter("expirationThreshold"),
    })
    layout:Add(defThresholdHolder, nil, COMPONENT_GAP)

    LayoutSectionHeader(layout, content, L["Options.Interaction"])

    -- A category can override the next three keys. The keys below them are global only.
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
