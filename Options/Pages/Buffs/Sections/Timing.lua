local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Expiration (subsection of Visibility)
-- ============================================================================

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

local function Build(ctx, layout)
    local category = ctx.category
    local parent = ctx.content

    Helpers.LayoutSubsectionHeader(layout, parent, L["Options.Expiration"])

    local thresholdHolder = Components.Slider(parent, {
        label = L["Options.ExpirationWarning"],
        labelWidth = ctx.columns:LabelWidth(),
        width = ctx.columns:RowWidth(),
        sliderWidth = ctx.columns:FieldWidth(),
        min = 0,
        max = 45,
        step = 1,
        formatValue = Helpers.FormatMinutes,
        get = function()
            return BR.Config.GetCategorySetting(category, "expirationThreshold")
        end,
        override = Helpers.MarkOverride(category, { "expirationThreshold" }, {
            format = function(read)
                return Helpers.FormatMinutes(read("expirationThreshold"))
            end,
        }),
        onChange = function(val)
            BR.Config.Set("categorySettings." .. category .. ".expirationThreshold", val)
        end,
    })
    layout:Add(thresholdHolder, nil, COMPONENT_GAP)
end

---@return ColumnTracks
local function Columns()
    return { name = Components.MeasureSharedLabelWidth({ L["Options.ExpirationWarning"] }) }
end

BR.Options.BuffSections.Timing = Build
BR.Options.BuffSections.TimingColumns = Columns
