local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Item Display (consumable category only)
-- ============================================================================
-- The display mode and the quality icon. The file also exports the item filters (the Items subsection
-- of Visibility).

local L = BR.L
local Components = BR.Components

local SectionLayout = BR.Options.SectionLayout
local SubIcons = BR.Options.SubIcons

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

---@param ctx SectionContext
---@param layout VerticalLayout
local function Build(ctx, layout)
    local parent = ctx.content

    SectionLayout.Header(layout, parent, L["Options.ItemDisplay"])
    layout:Space(COMPONENT_GAP)

    SubIcons.LayoutIconDisplayModeRow(layout, parent, {
        tooltipDesc = L["Options.ItemDisplay.Mode.Desc"],
        setting = "defaults.consumableDisplayMode",
        category = "consumable",
        columns = ctx.columns,
        descs = {
            icon_only = L["Options.ItemDisplay.IconOnlyDesc"],
            sub_icons = L["Options.ItemDisplay.SubIconsDesc"],
            expanded = L["Options.ItemDisplay.ExpandedDesc"],
        },
    })

    if BR.ConsumableData.features.itemVariants then
        local qualityIconHolder = Components.Checkbox(parent, {
            label = L["Options.ShowQualityIcon"],
            get = function()
                return BR.profile.categorySettings.consumable.showQualityIcon
            end,
            tooltip = { title = L["Options.ShowQualityIcon"], desc = L["Options.ShowQualityIcon.Desc"] },
            onChange = function(checked)
                BR.Config.Set("categorySettings.consumable.showQualityIcon", checked)
            end,
        })
        layout:Add(qualityIconHolder, nil, COMPONENT_GAP)
    end
end

---Items subsection of Visibility: which consumables show.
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
            { label = L["Options.MissingItems.Never"], value = "never" },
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
            L["Options.MissingItems.Never"],
        }, 60),
    }
end

BR.Options.BuffSections.ItemDisplay = Build
BR.Options.BuffSections.ItemDisplayColumns = SubIcons.IconDisplayModeColumns
BR.Options.BuffSections.ConsumableFilters = BuildFilters
BR.Options.BuffSections.ConsumableFiltersColumns = FiltersColumns
