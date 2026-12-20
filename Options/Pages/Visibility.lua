local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- VISIBILITY PAGE
-- ============================================================================
-- The global hide rules and the buff tracking mode, which decides the auras that count
-- as missing. The content visibility of each category is on the Categories page.
-- The Hide When list shows the showOnlyInGroup key as a "When alone" entry. A checked
-- key still means "show only in a group", that is, hide when alone.

local L = BR.L
local Components = BR.Components
local SectionLayout = BR.Options.SectionLayout

local function MakeProfileGetter(key)
    return function()
        return BR.profile[key]
    end
end

local function MakeProfileSetter(key)
    return function(value)
        BR.Config.Set(key, value)
    end
end

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local COL_PADDING = BR.Options.Constants.COL_PADDING
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING

-- One declarative row per HideWhen toggle. `shown = false` leaves out a row that cannot
-- apply on this client.
local HIDE_WHEN_ROWS = {
    {
        key = "showOnlyInGroup",
        labelKey = "Options.HideWhen.Alone",
    },
    {
        key = "hideInCombat",
        labelKey = "Options.HideWhen.Combat",
        extraOnChange = function()
            Components.RefreshAll()
        end,
    },
    {
        key = "hideExpiringInCombat",
        labelKey = "Options.HideWhen.Expiring",
        tooltipDesc = BR.ByClient({
            retail = "Options.HideWhen.Expiring.Desc",
            forever = "Options.HideWhen.Expiring.Desc.Forever",
        }),
        enabled = function()
            return BR.profile.hideInCombat ~= true
        end,
        disabledReason = "DisabledReason.ExpiringInCombat",
    },
    {
        key = "hideWhileMounted",
        labelKey = "Options.HideWhen.Mounted",
    },
    {
        key = "hideOnTaxi",
        labelKey = "Options.HideWhen.Taxi",
    },
    {
        key = "hideAllInVehicle",
        labelKey = "Options.HideWhen.Vehicle",
        tooltipDesc = "Options.HideWhen.Vehicle.Desc",
    },
    {
        key = "hideWhileResting",
        labelKey = "Options.HideWhen.Resting",
        tooltipDesc = "Options.HideWhen.Resting.Desc",
    },
    {
        key = "hideInLegacyInstances",
        shown = BR.BuffData.instanceContent.legacyLoot,
        labelKey = "Options.HideWhen.Legacy",
        tooltipDesc = "Options.HideWhen.Legacy.Desc",
    },
    {
        key = "hideWhileLeveling",
        labelKey = "Options.HideWhen.Leveling",
        extraOnChange = function()
            Components.RefreshAll()
        end,
    },
}

local function BuildHideWhenSection(content, layout)
    SectionLayout.Header(layout, content, L["Options.HideWhen"])

    for _, row in ipairs(HIDE_WHEN_ROWS) do
        if row.shown ~= false then
            local baseSetter = MakeProfileSetter(row.key)
            local onChange = row.extraOnChange
                    and function(checked)
                        baseSetter(checked)
                        row.extraOnChange()
                    end
                or baseSetter

            local cfg = {
                label = L[row.labelKey],
                get = MakeProfileGetter(row.key),
                onChange = onChange,
                enabled = row.enabled,
                disabledReason = row.disabledReason and L[row.disabledReason] or nil,
            }
            if row.tooltipDesc then
                cfg.tooltip = { title = cfg.label, desc = L[row.tooltipDesc] }
            end
            local holder = Components.Checkbox(content, cfg)
            layout:Add(holder, nil, COMPONENT_GAP)
        end
    end
end

local FIELD_W = 220

---@param contentWidth number
---@return ColumnGrid
local function Columns(contentWidth)
    return SectionLayout.PageColumns(contentWidth, {
        name = Components.MeasureSharedLabelWidth({
            L["Options.BuffTracking"],
            L["Options.BuffTracking.Override.OutsideInstances"],
            L["Options.BuffTracking.Override.Combat"],
            L["Options.BuffTracking.Override.PvPMatch"],
            L["Options.BuffTracking.Override.Leveling"],
        }),
        field = FIELD_W,
    })
end

---@param columns ColumnGrid
local function BuildTrackingSection(content, layout, columns)
    SectionLayout.Header(layout, content, L["Section.Tracking"])

    local trackingModeHolder = Components.Dropdown(content, {
        label = L["Options.BuffTracking"],
        labelWidth = columns:LabelWidth(),
        width = columns:FieldWidth(),
        options = {
            {
                value = "all",
                label = L["Options.BuffTracking.All"],
                desc = L["Options.BuffTracking.All.Desc"],
            },
            {
                value = "my_buffs",
                label = L["Options.BuffTracking.MyBuffs"],
                desc = L["Options.BuffTracking.MyBuffs.Desc"],
            },
            {
                value = "personal",
                label = L["Options.BuffTracking.OnlyMine"],
                desc = L["Options.BuffTracking.OnlyMine.Desc"],
            },
            {
                value = "self_only",
                label = L["Options.BuffTracking.SelfOnly"],
                desc = L["Options.BuffTracking.SelfOnly.Desc"],
            },
            {
                value = "smart",
                label = L["Options.BuffTracking.Smart"],
                desc = BR.ByClient({
                    retail = L["Options.BuffTracking.Smart.Desc"],
                    forever = L["Options.BuffTracking.Smart.Desc.Forever"],
                }),
            },
        },
        get = function()
            return BR.profile.buffTrackingMode
        end,
        tooltip = {
            title = L["Options.BuffTracking"],
            desc = L["Options.BuffTracking.Mode.Desc"],
        },
        onChange = function(val)
            BR.Config.Set("buffTrackingMode", val)
            Components.RefreshAll()
        end,
    })
    layout:Add(trackingModeHolder, nil, COMPONENT_GAP)
end

-- An override only narrows the base mode, so the wider modes ("all"/"smart")
-- are absent from this list.
local function OverrideOptions()
    return {
        { value = "default", label = L["Options.BuffTracking.Override.Default"] },
        {
            value = "my_buffs",
            label = L["Options.BuffTracking.MyBuffs"],
            desc = L["Options.BuffTracking.MyBuffs.Desc"],
        },
        {
            value = "personal",
            label = L["Options.BuffTracking.OnlyMine"],
            desc = L["Options.BuffTracking.OnlyMine.Desc"],
        },
        {
            value = "self_only",
            label = L["Options.BuffTracking.SelfOnly"],
            desc = L["Options.BuffTracking.SelfOnly.Desc"],
        },
    }
end

---@param columns ColumnGrid
local function BuildTrackingOverridesSection(content, layout, columns)
    SectionLayout.Header(layout, content, L["Section.TrackingOverrides"])
    SectionLayout.Note(layout, content, L["Section.TrackingOverrides.Desc"])

    local function OverrideDropdown(cfg)
        local holder = Components.Dropdown(content, {
            label = cfg.label,
            labelWidth = columns:LabelWidth(),
            width = columns:FieldWidth(),
            options = OverrideOptions(),
            tooltip = cfg.tooltip,
            get = function()
                return BR.Config.Get(cfg.path)
            end,
            enabled = cfg.enabled,
            disabledReason = cfg.disabledReason,
            onChange = function(val)
                BR.Config.Set(cfg.path, val)
            end,
        })
        layout:Add(holder, nil, COMPONENT_GAP)
    end

    OverrideDropdown({
        label = L["Options.BuffTracking.Override.OutsideInstances"],
        path = "outsideInstancesMode",
        tooltip = {
            title = L["Options.BuffTracking.Override.OutsideInstances"],
            desc = L["Options.BuffTracking.Override.OutsideInstances.Desc"],
        },
    })

    OverrideDropdown({
        label = L["Options.BuffTracking.Override.Combat"],
        path = "combatMode",
        tooltip = {
            title = L["Options.BuffTracking.Override.Combat"],
            desc = L["Options.BuffTracking.Override.Combat.Desc"],
        },
        -- Narrowing in combat has no effect if the display already hides in combat.
        enabled = function()
            return BR.profile.hideInCombat ~= true
        end,
        disabledReason = L["DisabledReason.CombatOverride"],
    })

    OverrideDropdown({
        label = L["Options.BuffTracking.Override.PvPMatch"],
        path = "pvpMatchMode",
        tooltip = {
            title = L["Options.BuffTracking.Override.PvPMatch"],
            desc = L["Options.BuffTracking.Override.PvPMatch.Desc"],
        },
    })

    OverrideDropdown({
        label = L["Options.BuffTracking.Override.Leveling"],
        path = "levelingMode",
        -- The same applies while leveling: the display already hides.
        enabled = function()
            return BR.profile.hideWhileLeveling ~= true
        end,
        disabledReason = L["DisabledReason.LevelingOverride"],
    })
end

---@param content Frame
---@param scrollFrame ScrollableContainerFrame
local function Build(content, scrollFrame)
    local columns = Columns(scrollFrame:GetContentWidth())
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING })

    BuildHideWhenSection(content, layout)
    BuildTrackingSection(content, layout, columns)
    BuildTrackingOverridesSection(content, layout, columns)

    content:SetHeight(math.abs(layout:GetY()) + 20)
end

BR.Options.Pages.visibility = {
    title = L["Page.Visibility"],
    Build = Build,
}
