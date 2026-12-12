local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Interaction
-- ============================================================================
-- What the mouse does.

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers

local LayoutSectionHeader = Helpers.LayoutSectionHeader

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT

local GROUP_CAST_OPTIONS = {
    { label = L["Options.Off"], value = "off" },
    { label = L["Options.GroupCast.Free"], value = "free" },
    { label = L["Options.GroupCast.Always"], value = "always" },
}

---A category with an item row sets the side of its alternatives in its display section instead.
---@param category CategoryName
---@return boolean
local function SetsSideHere(category)
    return BR.CHOICE_ROW_CATEGORIES[category] == true and not BR.ITEM_ROW_MODE_KEYS[category]
end

---@return boolean
local function HasGroupRanks()
    for _, buff in ipairs(BR.BuffData.buffTables.raid) do
        if buff.groupCast then
            return true
        end
        for _, choice in ipairs(buff.classChoices and buff.classChoices.choices or {}) do
            if choice.groupCast then
                return true
            end
        end
    end
    return false
end

local function Build(ctx, layout)
    local category = ctx.category
    local parent = ctx.content
    local scope = Helpers.SectionScope(category)

    local function isClickable()
        return scope.read("clickable")
    end

    LayoutSectionHeader(layout, parent, L["Options.Interaction"])

    local clickableHolder = Components.Checkbox(parent, {
        label = L["Options.ClickToCast"],
        override = scope.markToggle("clickable", L["Options.ClickToCast"]),
        get = isClickable,
        tooltip = {
            title = L["Options.ClickToCast"],
            desc = category == "custom" and L["Options.ClickToCast.Custom.Desc"] or L["Options.ClickToCast.DescFull"],
        },
        onChange = function(checked)
            scope.write("clickable", checked)
        end,
    })
    layout:Add(clickableHolder, nil, COMPONENT_GAP)

    local baseX = layout:GetX()
    layout:SetX(baseX + DEPENDENT_INDENT)
    local highlightHolder = Components.Checkbox(parent, {
        label = L["Options.HoverHighlight"],
        override = scope.markToggle("clickableHighlight", L["Options.HoverHighlight"]),
        get = function()
            return scope.read("clickableHighlight")
        end,
        enabled = isClickable,
        disabledReason = L["DisabledReason.ClickToCast"],
        onChange = function(checked)
            scope.set("clickableHighlight", checked)
        end,
    })
    layout:Add(highlightHolder, nil, COMPONENT_GAP)

    -- A global key outside the override: it applies wherever pet clicks are on.
    if category == "pet" then
        local specIconHolder = Components.Checkbox(parent, {
            label = L["Options.PetSpecIcon"],
            get = function()
                return BR.Config.Get("defaults.petSpecIconOnHover")
            end,
            enabled = isClickable,
            disabledReason = L["DisabledReason.ClickToCast"],
            tooltip = {
                title = L["Options.PetSpecIcon"],
                desc = L["Options.PetSpecIcon.Desc"],
            },
            onChange = function(checked)
                BR.Config.Set("defaults.petSpecIconOnHover", checked)
            end,
        })
        layout:Add(specIconHolder, nil, COMPONENT_GAP)
    end
    if category == "raid" and HasGroupRanks() then
        local groupCastHolder = Components.Dropdown(parent, {
            label = L["Options.GroupCast"],
            labelWidth = ctx.columns:LabelWidth(DEPENDENT_INDENT),
            width = ctx.columns:FieldWidth(),
            options = GROUP_CAST_OPTIONS,
            get = function()
                return BR.Config.Get("defaults.groupCastMode")
            end,
            enabled = isClickable,
            disabledReason = L["DisabledReason.ClickToCast"],
            tooltip = { title = L["Options.GroupCast"], desc = L["Options.GroupCast.Desc"] },
            onChange = function(value)
                BR.Config.Set("defaults.groupCastMode", value)
            end,
        })
        layout:Add(groupCastHolder, nil, COMPONENT_GAP)
    end
    if category and SetsSideHere(category) then
        local sideHolder = Helpers.SubIconSideDropdown(
            parent,
            category,
            ctx.columns:LabelWidth(DEPENDENT_INDENT),
            ctx.columns:FieldWidth(),
            "dim",
            L["DisabledReason.ClickToCast"]
        )
        layout:Add(sideHolder, nil, COMPONENT_GAP)
    end
    layout:SetX(baseX)

    -- The hover tooltip works on the icon frame itself, not on the click overlay.
    -- Thus click to cast does not gate it.
    local tooltipsHolder = Components.Checkbox(parent, {
        label = L["Options.ShowDescriptionTooltips"],
        override = scope.markToggle("showDescriptionTooltips", L["Options.ShowDescriptionTooltips"]),
        get = function()
            return scope.read("showDescriptionTooltips")
        end,
        tooltip = {
            title = L["Options.ShowDescriptionTooltips"],
            desc = L["Options.ShowDescriptionTooltips.Desc"],
        },
        onChange = function(checked)
            scope.set("showDescriptionTooltips", checked)
        end,
    })
    layout:Add(tooltipsHolder, nil, COMPONENT_GAP)
end

---@return ColumnTracks
local function Columns()
    local side = { name = 0, field = 0 }
    for category in pairs(BR.CHOICE_ROW_CATEGORIES) do
        if SetsSideHere(category) then
            side = Helpers.SubIconSideColumns()
            break
        end
    end
    if not HasGroupRanks() then
        return side
    end
    local labels = {}
    for i, option in ipairs(GROUP_CAST_OPTIONS) do
        labels[i] = option.label
    end
    return {
        name = math.max(
            side.name,
            DEPENDENT_INDENT
                + Components.MeasureSharedLabelWidth({ L["Options.GroupCast"] }, "GameFontHighlightSmall", 0)
        ),
        field = math.max(side.field, Components.DropdownWidth(labels, 60)),
    }
end

BR.Options.BuffSections.ClickToCast = Build
BR.Options.BuffSections.ClickToCastColumns = Columns
