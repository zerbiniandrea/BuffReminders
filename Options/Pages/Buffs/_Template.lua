local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE TEMPLATE (orchestrator)
-- ============================================================================
-- The only builder of a category body, so every category body gets the same top padding
-- and section rhythm. The template picks the sections of a category. A per-category branch goes in
-- the section file.
-- Three bands group the sections: how the reminder looks, how it behaves, and where its
-- frame sits.
-- Each section is a separate file, because Lua 5.1 caps a closure at 60 upvalues.

local Components = BR.Components
local Helpers = BR.Options.Helpers
local L = BR.L

local COL_PADDING = BR.Options.Constants.COL_PADDING
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING

local Template = {}

local columns ---@type ColumnGrid?

---The column lines of every scope. The tracks fit every section of every scope, so the lines stay
---when the scope changes.
---@param contentWidth number
---@return ColumnGrid
local function Columns(contentWidth)
    if columns then
        return columns
    end
    local Sections = BR.Options.BuffSections
    local tracks = {} ---@type ColumnTracks
    for _, demand in ipairs({
        Sections.ItemDisplayColumns(),
        Sections.PetDisplayColumns(),
        Sections.AppearanceColumns(),
        Sections.LabelsColumns(),
        Sections.GlowColumns(),
        Sections.LayoutColumns(),
        Sections.TimingColumns(),
        Sections.ConsumableFiltersColumns(),
        Sections.TrackerAppearanceColumns(),
    }) do
        for track, width in pairs(demand) do
            tracks[track] = math.max(tracks[track] or 0, width)
        end
    end
    columns = BR.Options.Helpers.PageColumns(contentWidth, tracks)
    return columns
end

---The section context and the layout of a body. The body sizes its frame after its last section and
---after every relayout, then calls onResize so the page can grow.
---@param content table Frame the sections render into
---@param scrollFrame table Owning scroll container, for the content width
---@param category? string nil is All categories or an aura tracker
---@param padding number Room under the last section
---@param onResize? fun()
---@return table ctx
---@return table layout
---@return fun() fitHeight
function Template.NewContext(content, scrollFrame, category, padding, onResize)
    -- Every scope reserves the mark gutter, so the rows stay in place when the scope changes.
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING, marked = true })

    local function FitHeight()
        content:SetHeight(math.abs(layout:GetY()) + padding)
        if onResize then
            onResize()
        end
    end

    local contentWidth = scrollFrame:GetContentWidth()
    local ctx = {
        category = category,
        content = content,
        scrollFrame = scrollFrame,
        -- A row with controls side by side places them on these lines, from the x of its section rows.
        columns = Columns(contentWidth),
        -- A section that changes the height of a block calls this, so the
        -- sections below it move.
        relayout = function()
            layout:Reflow()
            FitHeight()
        end,
    }
    return ctx, layout, FitHeight
end

---@param content table Frame the sections render into (the tab frame)
---@param scrollFrame table Owning scroll container (for content width)
---@param category string Category key driving the section set
---@param opts? table { appearancePadding?: number, onAppearanceResize?: fun() }
---        The template sizes the tab frame after the last section and after every
---        relayout, then calls onAppearanceResize so the page can grow.
function Template.Build(content, scrollFrame, category, opts)
    opts = opts or {}
    local ctx, layout, FitHeight =
        Template.NewContext(content, scrollFrame, category, opts.appearancePadding or 30, opts.onAppearanceResize)

    local Sections = BR.Options.BuffSections
    local userAuthored = BR.VIRTUAL_CATEGORIES[category] == true

    -- Look: what the reminder shows and how it is drawn.
    Helpers.LayoutBandHeader(layout, content, L["Band.Look"])
    if category == "pet" then
        Sections.PetDisplay(ctx, layout)
    end
    if category == "consumable" then
        Sections.ItemDisplay(ctx, layout)
    end
    Sections.Appearance(ctx, layout)
    Sections.Labels(ctx, layout)
    Sections.Glow(ctx, layout)

    -- Behavior: when the reminder shows and what the mouse does. The user-authored
    -- categories carry styling only. Their entry lists have their own pages.
    local hasClick = category ~= "loadout"
    if not userAuthored or hasClick then
        Helpers.LayoutBandHeader(layout, content, L["Band.Behavior"])
    end
    if not userAuthored then
        Sections.Visibility(ctx, layout)
        if Helpers.HasExpiration(category) then
            Sections.Timing(ctx, layout)
        end
        if category == "consumable" then
            Sections.ConsumableFilters(ctx, layout)
            Sections.FreeConsumables(ctx, layout)
        end
    end
    if hasClick then
        Sections.ClickToCast(ctx, layout)
    end

    -- Frame: where the icons sit.
    Helpers.LayoutBandHeader(layout, content, L["Band.Frame"])
    Sections.Layout(ctx, layout)

    FitHeight()
end

BR.Options.Pages.BuffTemplate = Template
