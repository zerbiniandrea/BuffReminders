local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Expiration (subsection of Visibility)
-- ============================================================================

local L = BR.L
local Components = BR.Components
local SectionLayout = BR.Options.SectionLayout
local Cascade = BR.Options.Cascade

local LeadOf = BR.WarningLead.Of

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

local PREVIEW_MINUTES = { 10, 15, 30, 60, 120 }

---The threshold rule, then the warning time of sample buff durations at the threshold.
---@param threshold number Minutes
---@return string
local function DescribeThreshold(threshold)
    local rule = { threshold = threshold, floor = 0, share = BR.profile.defaults.expirationShare }
    local lines = { L["Options.ExpirationWarning.Desc"] }
    if threshold == 0 then
        return lines[1]
    end
    tinsert(lines, "")
    tinsert(lines, L["Options.ExpirationPreview.Header"])
    for _, minutes in ipairs(PREVIEW_MINUTES) do
        local lead = LeadOf(minutes * 60, rule) / 60
        local capped = lead >= threshold
        local lasts = minutes .. " " .. L["Options.Min"]
        if capped then
            lasts = string.format(L["Options.ExpirationPreview.OrMore"], lasts)
        end
        tinsert(lines, string.format(L["Options.ExpirationPreview.Line"], lasts, Cascade.MinutesFormat(lead)))
        if capped then
            break
        end
    end
    return table.concat(lines, "\n")
end

---@param read CascadeRead
---@return string
local function ThresholdFormat(read)
    return Cascade.MinutesFormat(read("expirationThreshold"))
end

---@param ctx SectionContext
---@param layout VerticalLayout
local function Build(ctx, layout)
    local parent = ctx.content
    local scope = Cascade.SectionScope(ctx.category)

    SectionLayout.SubsectionHeader(layout, parent, L["Options.Expiration"])

    local thresholdHolder = Components.Slider(parent, {
        label = L["Options.ExpirationWarning"],
        labelWidth = ctx.columns:LabelWidth(),
        width = ctx.columns:RowWidth(),
        sliderWidth = ctx.columns:FieldWidth(),
        min = 0,
        max = 45,
        step = 1,
        formatValue = Cascade.MinutesFormat,
        tooltip = {
            title = L["Options.ExpirationWarning"],
            desc = function()
                return DescribeThreshold(scope.read("expirationThreshold"))
            end,
        },
        get = function()
            return scope.read("expirationThreshold")
        end,
        override = scope.mark({ "expirationThreshold" }, L["Options.ExpirationWarning"], { format = ThresholdFormat }),
        onChange = function(val)
            scope.set("expirationThreshold", val)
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
