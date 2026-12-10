local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Tracker Appearance
-- ============================================================================
-- The whole tab body of the aura tracker scope in `ctx.scope`. A tracker has no
-- categorySettings entry and no reminder entries, so no other section applies.
-- The section offers no visibility, no click to cast, and no centered direction:
-- the client controls visibility, a forbidden button cannot cast, and the
-- container layout grows in four directions only.
-- Each icon key follows the global defaults through BR.GetTrackerSetting until the scope
-- stores its own value. Direction, text and tooltips have no `defaults` counterpart.

local L = BR.L
local Components = BR.Components

local Helpers = BR.Options.Helpers
local LayoutSectionHeader = Helpers.LayoutSectionHeader

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

local CASTER_NAME_OFFSET_MAX = 50

---The reads and paths of one tracker scope, shared by the builders of its tab.
---@param scope AuraTrackerScope
local function NewModel(scope)
    local m = {}
    m.defaults = BR.defaults[scope]
    function m.Setting(key)
        return BR.GetTrackerSetting(scope, key)
    end
    ---@param keys string[]
    ---@param _ string The name of the control
    ---@param text MarkText
    ---@return OverrideState
    function m.Mark(keys, _, text)
        return Helpers.MarkOverride(scope, keys, text)
    end
    function m.IsCasterNameShown()
        return m.Setting("showCasterName")
    end
    ---@param key string
    ---@return string
    function m.Path(key)
        return scope .. "." .. key
    end
    return m
end

---@param columns ColumnGrid
local function BuildLayout(parent, layout, m, columns)
    LayoutSectionHeader(layout, parent, L["Options.Layout"])

    local dirHolder = Components.Dropdown(parent, {
        label = L["Direction.Label"],
        labelWidth = columns:LabelWidth(),
        width = columns:FieldWidth(),
        options = {
            { label = L["Direction.Right"], value = "RIGHT" },
            { label = L["Direction.Left"], value = "LEFT" },
            { label = L["Direction.Up"], value = "UP" },
            { label = L["Direction.Down"], value = "DOWN" },
        },
        get = function()
            return m.Setting("growDirection")
        end,
        onChange = function(dir)
            BR.Config.Set(m.Path("growDirection"), dir)
        end,
    })
    layout:Add(dirHolder, nil, COMPONENT_GAP)
end

---@param columns ColumnGrid
local function BuildAppearance(parent, layout, m, columns)
    LayoutSectionHeader(layout, parent, L["Options.Appearance"])

    Helpers.LayoutSubsectionHeader(layout, parent, L["Options.Icons"])
    local gridFrame = CreateFrame("Frame", nil, parent)
    layout:Add(gridFrame, 0)
    local grid = Components.AppearanceGrid(gridFrame, {
        get = m.Setting,
        set = function(key, value)
            BR.Config.Set(m.Path(key), value)
        end,
        setMulti = function(changes)
            local prefixed = {}
            for k, v in pairs(changes) do
                prefixed[m.Path(k)] = v
            end
            BR.Config.SetMulti(prefixed)
        end,
        isLinked = function()
            return m.Setting("squareIcon") == true
        end,
        mark = m.Mark,
        labelWidth = columns:LabelWidth(),
        column2X = columns:X(2),
        column2LabelWidth = columns:Line2LabelWidth(),
        onLink = function()
            BR.Config.Set(m.Path("squareIcon"), true)
            Components.RefreshAll()
        end,
        onUnlink = function()
            BR.Config.SetMulti({
                [m.Path("squareIcon")] = false,
                [m.Path("iconWidth")] = m.Setting("iconSize"),
            })
            Components.RefreshAll()
        end,
        zoomMax = 40,
        spacingMin = 0,
    })
    gridFrame:SetSize(grid.frame:GetWidth(), grid.height)
    layout:Space(grid.height)
end

local function BuildOverlays(parent, layout, m)
    LayoutSectionHeader(layout, parent, L["Options.TextOverlays"])

    local labelWidth = Components.MeasureSharedLabelWidth({
        L["Tracker.Countdown"],
        L["Tracker.CasterName"],
    })

    local _, countdownLast = Helpers.LayoutTextRow(layout, parent, {
        label = L["Tracker.Countdown"],
        labelWidth = labelWidth,
        sizes = {
            {
                label = L["Options.TextPositions.Size"],
                min = 8,
                max = 32,
                unit = "px",
                get = function()
                    return m.Setting("durationSize")
                end,
                set = function(value)
                    BR.Config.Set(m.Path("durationSize"), value)
                end,
            },
        },
    })

    Helpers.LayoutTextRow(layout, parent, {
        label = L["Tracker.CasterName"],
        labelWidth = labelWidth,
        toggle = {
            get = m.IsCasterNameShown,
            set = function(checked)
                BR.Config.Set(m.Path("showCasterName"), checked)
                Components.RefreshAll()
            end,
            kinds = {
                options = {
                    { label = L["Options.SubIconSide.Bottom"], value = "BOTTOM" },
                    { label = L["Options.SubIconSide.Top"], value = "TOP" },
                    { label = L["Options.SubIconSide.Left"], value = "LEFT" },
                    { label = L["Options.SubIconSide.Right"], value = "RIGHT" },
                },
                get = function()
                    return m.Setting("casterNamePosition")
                end,
                set = function(value)
                    BR.Config.Set(m.Path("casterNamePosition"), value)
                end,
            },
        },
        tooltip = { title = L["Tracker.CasterName"], desc = L["Tracker.CasterName.Desc"] },
        sizes = {
            {
                label = L["Options.TextPositions.Size"],
                min = 6,
                max = 40,
                unit = "px",
                get = function()
                    return m.Setting("casterNameSize")
                end,
                set = function(value)
                    BR.Config.Set(m.Path("casterNameSize"), value)
                end,
            },
        },
        offsets = {
            title = L["Tracker.CasterName"],
            keys = { x = "casterNameOffsetX", y = "casterNameOffsetY" },
            max = CASTER_NAME_OFFSET_MAX,
            read = m.Setting,
            write = function(key, value)
                BR.Config.Set(m.Path(key), value)
                Components.RefreshAll()
            end,
            reset = function()
                BR.Config.SetMulti({
                    [m.Path("casterNameOffsetX")] = m.defaults.casterNameOffsetX,
                    [m.Path("casterNameOffsetY")] = m.defaults.casterNameOffsetY,
                })
                Components.RefreshAll()
            end,
        },
    })

    -- The swipe belongs to the countdown, so it shares the countdown row.
    local swipeHolder = Components.Checkbox(parent, {
        label = L["Tracker.ShowSwipe"],
        get = function()
            return m.Setting("showSwipe")
        end,
        onChange = function(checked)
            BR.Config.Set(m.Path("showSwipe"), checked)
        end,
    })
    swipeHolder:SetPoint("LEFT", countdownLast, "RIGHT", 14, 0)
end

local function BuildInteraction(parent, layout, m)
    LayoutSectionHeader(layout, parent, L["Options.Interaction"])

    local tooltipHolder = Components.Checkbox(parent, {
        label = L["Tracker.ShowTooltips"],
        tooltip = { title = L["Tracker.ShowTooltips"], desc = L["Tracker.ShowTooltips.Desc"] },
        get = function()
            return m.Setting("showTooltips")
        end,
        onChange = function(checked)
            BR.Config.Set(m.Path("showTooltips"), checked)
        end,
    })
    layout:Add(tooltipHolder, nil, COMPONENT_GAP)
end

local function Build(ctx, layout)
    local parent = ctx.content
    local m = NewModel(ctx.scope)

    BuildLayout(parent, layout, m, ctx.columns)
    BuildAppearance(parent, layout, m, ctx.columns)
    BuildOverlays(parent, layout, m)
    BuildInteraction(parent, layout, m)
end

---@return ColumnTracks
local function Columns()
    return { name = Components.DropdownLabelWidth(L["Direction.Label"]) }
end

BR.Options.BuffSections.TrackerAppearance = Build
BR.Options.BuffSections.TrackerAppearanceColumns = Columns
