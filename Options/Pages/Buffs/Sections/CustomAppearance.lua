local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Appearance
-- ============================================================================
-- The icon grid of a category, or of All categories, which the categories follow.

local L = BR.L
local Components = BR.Components

local SectionLayout = BR.Options.SectionLayout
local Cascade = BR.Options.Cascade

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

---@return string
local function IconStyleBorderReason()
    return L["DisabledReason.IconStyleFrame"]:format(L["Options.IconStyle.Modern"])
end

---@param ctx SectionContext
---@param layout VerticalLayout
local function BuildAppearance(ctx, layout)
    local category = ctx.category
    local parent = ctx.content
    local scope = Cascade.SectionScope(category)
    local path, read = scope.path, scope.read

    SectionLayout.Header(layout, parent, L["Options.Appearance"])

    SectionLayout.SubsectionHeader(layout, parent, L["Options.Icons"])
    local appFrame = CreateFrame("Frame", nil, parent)
    layout:Add(appFrame, 0)
    local grid = Components.AppearanceGrid(appFrame, {
        get = read,
        set = function(key, value)
            BR.Config.Set(path(key), value)
        end,
        setMulti = function(changes)
            local prefixed = {}
            for k, v in pairs(changes) do
                prefixed[path(k)] = v
            end
            BR.Config.SetMulti(prefixed)
        end,
        isLinked = function()
            return read("squareIcon") == true
        end,
        mark = scope.mark,
        labelWidth = ctx.columns:LabelWidth(),
        column2X = ctx.columns:X(2),
        column2LabelWidth = ctx.columns:Line2LabelWidth(),
        onLink = function()
            scope.write("squareIcon", true)
        end,
        onUnlink = function()
            BR.Config.SetMulti({
                [path("squareIcon")] = false,
                [path("iconWidth")] = read("iconSize"),
            })
            Components.RefreshAll()
        end,
        masqueCheck = BR.Masque.IsActive,
        borderBlocked = BR.IconStyle.UsesBlizzardArt,
        borderBlockedReason = IconStyleBorderReason,
    })
    appFrame:SetSize(grid.frame:GetWidth(), grid.height)
    layout:Space(grid.height)

    if category == "consumable" and BR.ConsumableData.features.itemVariants then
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

BR.Options.BuffSections.Appearance = BuildAppearance
BR.Options.BuffSections.AppearanceColumns = Components.AppearanceGridColumns
