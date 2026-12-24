local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: All categories
-- ============================================================================
-- The body of the "All categories" scope edits the values that every category inherits.

local L = BR.L
local SectionLayout = BR.Options.SectionLayout

---@param ctx SectionContext
---@param layout VerticalLayout
---@return FontString interactionHeader
local function Build(ctx, layout)
    local content = ctx.content

    SectionLayout.BandHeader(layout, content, L["Band.Look"])

    local Sections = BR.Options.BuffSections
    Sections.Appearance(ctx, layout)
    Sections.Layout(ctx, layout)
    Sections.Labels(ctx, layout)
    Sections.Alerts(ctx, layout)

    SectionLayout.BandHeader(layout, content, L["Band.Behavior"])

    Sections.Visibility(ctx, layout)
    Sections.Timing(ctx, layout)

    return Sections.ClickToCast(ctx, layout)
end

BR.Options.BuffSections.AllCategories = Build
