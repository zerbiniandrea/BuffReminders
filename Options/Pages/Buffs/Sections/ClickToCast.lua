local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Interaction
-- ============================================================================
-- What the mouse does. Each value follows the All categories scope until the category stores its own.

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers

local LayoutSectionHeader = Helpers.LayoutSectionHeader

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT

local function Build(ctx, layout)
    local category = ctx.category
    local parent = ctx.content
    local prefix = "categorySettings." .. category .. "."

    local function getEffective(key)
        return BR.Config.GetCategorySetting(category, key)
    end

    local function isClickable()
        return getEffective("clickable") == true
    end

    ---@param key string
    ---@return OverrideState
    local function ToggleOverride(key)
        return Helpers.MarkOverride(category, { key }, { format = Helpers.ToggleFormat(key) })
    end

    LayoutSectionHeader(layout, parent, L["Options.Interaction"])

    local clickableHolder = Components.Checkbox(parent, {
        label = L["Options.ClickToCast"],
        override = ToggleOverride("clickable"),
        get = isClickable,
        tooltip = {
            title = L["Options.ClickToCast"],
            desc = category == "custom" and L["Options.ClickToCast.Custom.Desc"] or L["Options.ClickToCast.DescFull"],
        },
        onChange = function(checked)
            BR.Config.Set(prefix .. "clickable", checked)
            Components.RefreshAll()
        end,
    })
    layout:Add(clickableHolder, nil, COMPONENT_GAP)

    local baseX = layout:GetX()
    layout:SetX(baseX + DEPENDENT_INDENT)
    local highlightHolder = Components.Checkbox(parent, {
        label = L["Options.HoverHighlight"],
        override = ToggleOverride("clickableHighlight"),
        get = function()
            return getEffective("clickableHighlight") ~= false
        end,
        enabled = isClickable,
        disabledReason = L["DisabledReason.ClickToCast"],
        onChange = function(checked)
            BR.Config.Set(prefix .. "clickableHighlight", checked)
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
    layout:SetX(baseX)

    -- The hover tooltip works on the icon frame itself, not on the click overlay.
    -- Thus click to cast does not gate it.
    local tooltipsHolder = Components.Checkbox(parent, {
        label = L["Options.ShowDescriptionTooltips"],
        override = ToggleOverride("showDescriptionTooltips"),
        get = function()
            return getEffective("showDescriptionTooltips") == true
        end,
        tooltip = {
            title = L["Options.ShowDescriptionTooltips"],
            desc = L["Options.ShowDescriptionTooltips.Desc"],
        },
        onChange = function(checked)
            BR.Config.Set(prefix .. "showDescriptionTooltips", checked)
        end,
    })
    layout:Add(tooltipsHolder, nil, COMPONENT_GAP)
end

BR.Options.BuffSections.ClickToCast = Build
