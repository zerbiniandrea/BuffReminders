local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- ============================================================================
-- BUFF PAGE SECTION: Tracker Appearance
-- ============================================================================
-- The whole body of the tab of one aura tracker scope, which `ctx.scope` names. A tracker
-- has no categorySettings entry and no reminder entries, so this section stands alone,
-- in the section order of the template.
-- Blizzard controls the visibility, click to cast is impossible on a forbidden button,
-- and the container flow layout grows in four directions only, with no center.
-- An Override checkbox gates the icon keys. While it is off, they inherit the global
-- defaults through BR.GetTrackerSetting. Direction, text and tooltips have no
-- `defaults` counterpart, so they ignore the override.
-- The section owns the height of the tab frame.

local L = BR.L
local Components = BR.Components

local Helpers = BR.Options.Helpers
local LayoutSectionHeader = Helpers.LayoutSectionHeader
local LayoutSectionNote = Helpers.LayoutSectionNote

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

-- Keys copied into the scope table when the override turns on.
local SNAPSHOT_KEYS = { "iconSize", "iconWidth", "iconZoom", "borderSize", "iconAlpha", "spacing" }

-- Room after the caster name label for the what's-new dot.
local DOT_ROOM = 14

local NONE_TRACKED = {
    externals = L["Externals.NoneTracked"],
    combatBuffs = L["CombatBuffs.NoneTracked"],
}

---The reads and paths of one tracker scope, shared by the builders of its tab.
---@param scope AuraTrackerScope
local function NewModel(scope)
    local m = { scope = scope, noneTracked = NONE_TRACKED[scope] }
    function m.Setting(key)
        return BR.GetTrackerSetting(scope, key)
    end
    function m.IsEnabled()
        return BR.IsTrackerEnabled(scope)
    end
    function m.IsOverriding()
        return BR.GetTrackerSettings(scope).useCustomAppearance == true
    end
    function m.InheritedEnabled()
        return m.IsEnabled() and m.IsOverriding()
    end
    function m.IsInheriting()
        return not m.IsOverriding()
    end
    function m.IsCasterNameShown()
        return m.Setting("showCasterName") == true
    end
    ---@param key string
    ---@return string
    function m.Path(key)
        return scope .. "." .. key
    end
    return m
end

local function BuildLayout(parent, layout, m)
    LayoutSectionHeader(layout, parent, L["Options.Layout"])
    LayoutSectionNote(layout, parent, L["Externals.AppearanceNote"])

    local dirHolder = Components.Dropdown(parent, {
        label = L["Direction.Label"],
        options = {
            { label = L["Direction.Right"], value = "RIGHT" },
            { label = L["Direction.Left"], value = "LEFT" },
            { label = L["Direction.Up"], value = "UP" },
            { label = L["Direction.Down"], value = "DOWN" },
        },
        enabled = m.IsEnabled,
        disabledReason = m.noneTracked,
        get = function()
            return m.Setting("growDirection")
        end,
        onChange = function(dir)
            BR.Config.Set(m.Path("growDirection"), dir)
        end,
    })
    layout:Add(dirHolder, nil, COMPONENT_GAP)
end

local function BuildAppearance(parent, layout, m)
    LayoutSectionHeader(layout, parent, L["Options.Appearance"])

    Helpers.AddOverrideRow(parent, layout, {
        get = m.IsOverriding,
        desc = L["Options.Override.Externals.Desc"],
        defaultsLink = true,
        enabled = m.IsEnabled,
        disabledReason = m.noneTracked,
        onChange = function(checked)
            if checked then
                -- Snapshot the effective values before the flag flips, so the
                -- display does not jump. The category nil-fill pattern does not
                -- work here: the tracker keys are always seeded, so a stored
                -- value is not proof of a deliberate customization.
                local snapshot = {}
                for _, key in ipairs(SNAPSHOT_KEYS) do
                    snapshot[key] = m.Setting(key)
                end
                BR.Config.Set(m.Path("iconWidth"), snapshot.iconWidth) -- nil = square
                BR.Config.SetMulti({
                    [m.Path("iconSize")] = snapshot.iconSize,
                    [m.Path("iconZoom")] = snapshot.iconZoom,
                    [m.Path("borderSize")] = snapshot.borderSize,
                    [m.Path("iconAlpha")] = snapshot.iconAlpha,
                    [m.Path("spacing")] = snapshot.spacing,
                })
            end
            BR.Config.Set(m.Path("useCustomAppearance"), checked)
            Components.RefreshAll()
        end,
    })

    Helpers.LayoutSubsectionHeader(layout, parent, L["Options.Icons"])
    local gridFrame = CreateFrame("Frame", nil, parent)
    layout:Add(gridFrame, 0)
    local grid = Components.AppearanceGrid(gridFrame, {
        get = function(key, default)
            local value = m.Setting(key)
            if value == nil then
                return default
            end
            return value
        end,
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
            return m.Setting("iconWidth") == nil
        end,
        onLink = function()
            BR.Config.Set(m.Path("iconWidth"), nil)
            Components.RefreshAll()
        end,
        onUnlink = function()
            BR.Config.Set(m.Path("iconWidth"), m.Setting("iconSize"))
            Components.RefreshAll()
        end,
        enabled = m.InheritedEnabled,
        inherited = m.IsInheriting,
        disabledReason = function()
            if not m.IsEnabled() then
                return m.noneTracked
            end
            return L["DisabledReason.OverrideSection"]
        end,
        zoomMax = 40,
        spacingMin = 0,
    })
    gridFrame:SetSize(480, grid.height)
    layout:Space(grid.height)
end

local function BuildOverlays(parent, layout, m)
    LayoutSectionHeader(layout, parent, L["Options.TextOverlays"])

    local labelWidth = Components.MeasureSharedLabelWidth({
        L["Externals.Countdown"],
        L["Externals.CasterName"],
    }) + DOT_ROOM

    local _, _, countdownLast = Helpers.LayoutTextRow(layout, parent, {
        label = L["Externals.Countdown"],
        labelWidth = labelWidth,
        enabled = m.IsEnabled,
        disabledReason = m.noneTracked,
        size = {
            min = 8,
            max = 32,
            suffix = "px",
            get = function()
                return m.Setting("durationSize")
            end,
            set = function(value)
                BR.Config.Set(m.Path("durationSize"), value)
            end,
        },
    })

    -- "Off" stands for showCasterName = false, so the row needs no checkbox.
    local _, sideHolder = Helpers.LayoutTextRow(layout, parent, {
        label = L["Externals.CasterName"],
        labelWidth = labelWidth,
        list = {
            options = {
                { label = L["Options.Off"], value = "OFF" },
                { label = L["Options.SubIconSide.Bottom"], value = "BOTTOM" },
                { label = L["Options.SubIconSide.Top"], value = "TOP" },
                { label = L["Options.SubIconSide.Left"], value = "LEFT" },
                { label = L["Options.SubIconSide.Right"], value = "RIGHT" },
            },
            get = function()
                if not m.IsCasterNameShown() then
                    return "OFF"
                end
                return m.Setting("casterNamePosition")
            end,
            set = function(value)
                if value == "OFF" then
                    BR.Config.Set(m.Path("showCasterName"), false)
                else
                    BR.Config.SetMulti({
                        [m.Path("showCasterName")] = true,
                        [m.Path("casterNamePosition")] = value,
                    })
                end
                Components.RefreshAll()
            end,
        },
        tooltip = { title = L["Externals.CasterName"], desc = L["Externals.CasterName.Desc"] },
        isOff = function()
            return not m.IsCasterNameShown()
        end,
        enabled = m.IsEnabled,
        disabledReason = m.noneTracked,
        size = {
            min = 6,
            max = 40,
            suffix = "px",
            get = function()
                return m.Setting("casterNameSize")
            end,
            set = function(value)
                BR.Config.Set(m.Path("casterNameSize"), value)
            end,
        },
        offsets = {
            min = -50,
            max = 50,
            getX = function()
                return m.Setting("casterNameOffsetX")
            end,
            setX = function(value)
                BR.Config.Set(m.Path("casterNameOffsetX"), value)
            end,
            getY = function()
                return m.Setting("casterNameOffsetY")
            end,
            setY = function(value)
                BR.Config.Set(m.Path("casterNameOffsetY"), value)
            end,
        },
    })
    if m.scope == "externals" then
        BR.Options.WhatsNew.AttachDot(sideHolder.label, "externals.casterName")
    end

    -- The swipe belongs to the countdown, so it shares the countdown row.
    local swipeHolder = Components.Checkbox(parent, {
        label = L["Externals.ShowSwipe"],
        tooltip = { title = L["Externals.ShowSwipe"], desc = L["Externals.ShowSwipe.Desc"] },
        enabled = m.IsEnabled,
        disabledReason = m.noneTracked,
        get = function()
            return m.Setting("showSwipe") ~= false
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
        label = L["Externals.ShowTooltips"],
        tooltip = { title = L["Externals.ShowTooltips"], desc = L["Externals.ShowTooltips.Desc"] },
        enabled = m.IsEnabled,
        disabledReason = m.noneTracked,
        get = function()
            return m.Setting("showTooltips") == true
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

    BuildLayout(parent, layout, m)
    BuildAppearance(parent, layout, m)
    BuildOverlays(parent, layout, m)
    BuildInteraction(parent, layout, m)

    parent:SetHeight(math.abs(layout:GetY()) + (ctx.appearancePadding or 30))
    if ctx.onAppearanceResize then
        ctx.onAppearanceResize()
    end
end

BR.Options.BuffSections.TrackerAppearance = Build

BR.Options.WhatsNew.Register({ cohort = "6.10.0", pageId = "categories", key = "externals.casterName" })
