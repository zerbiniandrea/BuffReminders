local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Item filters (consumable category only)
-- ============================================================================
-- The Items subsection of Visibility.

local L = BR.L
local Components = BR.Components

local SectionLayout = BR.Options.SectionLayout

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

---@param ctx SectionContext
---@param layout VerticalLayout
local function BuildFilters(ctx, layout)
    local parent = ctx.content

    SectionLayout.SubsectionHeader(layout, parent, L["Options.ItemFilters"])

    local missingItemsHolder = Components.Dropdown(parent, {
        label = L["Options.MissingItems"],
        labelWidth = ctx.columns:LabelWidth(),
        width = ctx.columns:FieldWidth(),
        options = {
            { label = L["Common.Always"], value = "always" },
            { label = L["Options.MissingItems.ReadyCheck"], value = "readyCheck" },
            { label = L["Common.Never"], value = "never" },
        },
        tooltip = { title = L["Options.MissingItems"], desc = L["Options.MissingItems.Desc"] },
        get = function()
            return BR.profile.defaults.missingItems
        end,
        onChange = function(value)
            BR.Config.Set("defaults.missingItems", value)
        end,
    })
    layout:Add(missingItemsHolder, nil, COMPONENT_GAP)

    if BR.ConsumableData.features.delveFood then
        local delveFoodOnlyHolder = Components.Checkbox(parent, {
            label = L["Options.DelveFoodOnly"],
            get = function()
                return BR.profile.defaults.delveFoodOnly
            end,
            onChange = function(checked)
                BR.Config.Set("defaults.delveFoodOnly", checked)
            end,
        })
        layout:Add(delveFoodOnlyHolder, nil, COMPONENT_GAP)
    end

    if BR.ConsumableData.features.legacyItems then
        local hideLegacyHolder = Components.Checkbox(parent, {
            label = L["Options.HideLegacyConsumables"],
            get = function()
                return BR.profile.defaults.hideLegacyConsumables
            end,
            tooltip = {
                title = L["Options.HideLegacyConsumables"],
                desc = L["Options.HideLegacyConsumables.Desc"],
            },
            onChange = function(checked)
                BR.Config.Set("defaults.hideLegacyConsumables", checked)
            end,
        })
        layout:Add(hideLegacyHolder, nil, COMPONENT_GAP)
    end
end

---@return ColumnTracks
local function FiltersColumns()
    return {
        name = Components.DropdownLabelWidth(L["Options.MissingItems"]),
        field = Components.DropdownWidth({
            L["Common.Always"],
            L["Options.MissingItems.ReadyCheck"],
            L["Common.Never"],
        }, 60),
    }
end

BR.Options.BuffSections.ConsumableFilters = BuildFilters
BR.Options.BuffSections.ConsumableFiltersColumns = FiltersColumns
