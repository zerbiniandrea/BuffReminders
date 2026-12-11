local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Layout
-- ============================================================================
-- One row: the split-frame toggle, then the growth direction and the reset-position
-- button. Both apply to a split frame only, so they hide, not dim, while the category
-- is not split. The stacking order of the categories is on the Layout page.
-- The direction inherits on its own: nil follows the Defaults page, independent of the
-- Appearance override.

local L = BR.L
local Components = BR.Components
local CreateButton = BR.CreateButton
local Helpers = BR.Options.Helpers

local IsCategorySplit = BR.Helpers.IsCategorySplit

local ResetCategoryFramePosition = BR.Display.ResetCategoryFramePosition

local LayoutSectionHeader = Helpers.LayoutSectionHeader
local SetCategorySetting = Helpers.SetCategorySetting

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

local DIRECTION_DEFAULT = "DEFAULT"

local function Build(ctx, layout)
    local category = ctx.category
    local parent = ctx.content
    local defaults = BR.defaults

    LayoutSectionHeader(layout, parent, L["Options.Layout"])

    local splitHolder = Components.Checkbox(parent, {
        label = L["Options.SplitFrame"],
        get = function()
            return IsCategorySplit(category)
        end,
        tooltip = {
            title = L["Options.SplitFrame"],
            desc = L["Options.SplitFrame.Desc"],
        },
        onChange = function(checked)
            SetCategorySetting(category, "split", checked)
            -- Controls on this tab and on the Layout page read the split state.
            Components.RefreshAll()
        end,
    })
    layout:Add(splitHolder, nil, COMPONENT_GAP)

    local directionHolder = Components.Dropdown(parent, {
        label = L["Direction.Label"],
        width = 110,
        options = {
            { label = L["Options.Direction.Default"], value = DIRECTION_DEFAULT },
            { label = L["Direction.Left"], value = "LEFT" },
            { label = L["Direction.Center"], value = "CENTER" },
            { label = L["Direction.Right"], value = "RIGHT" },
            { label = L["Direction.Up"], value = "UP" },
            { label = L["Direction.Down"], value = "DOWN" },
        },
        tooltip = { title = L["Direction.Label"], desc = L["Options.Direction.Desc"] },
        get = function()
            local catSettings = BR.profile.categorySettings and BR.profile.categorySettings[category]
            return catSettings and catSettings.layoutDirection or DIRECTION_DEFAULT
        end,
        onChange = function(dir)
            SetCategorySetting(category, "layoutDirection", dir ~= DIRECTION_DEFAULT and dir or nil)
            Components.RefreshAll()
        end,
    })
    directionHolder:SetPoint("LEFT", splitHolder.infoIcon or splitHolder.label, "RIGHT", 20, 0)

    local resetBtn = CreateButton(parent, L["Options.ResetPosition"], function()
        local catDefaults = defaults.categorySettings[category]
        if catDefaults and catDefaults.position then
            ResetCategoryFramePosition(category, catDefaults.position.x, catDefaults.position.y)
        end
    end)
    resetBtn:SetPoint("LEFT", directionHolder, "RIGHT", 4, 0)

    local WRAP_ROW_H = 26
    local wrapRow = CreateFrame("Frame", nil, parent)
    wrapRow:SetSize(ctx.contentWidth, WRAP_ROW_H)

    local function GetEffectiveGrowDirection()
        local catSettings = BR.profile.categorySettings and BR.profile.categorySettings[category]
        return (catSettings and catSettings.layoutDirection)
            or (BR.profile.defaults and BR.profile.defaults.growDirection)
            or defaults.defaults.growDirection
    end

    local function GetEffectiveIconsPerRow()
        local catSettings = BR.profile.categorySettings and BR.profile.categorySettings[category]
        if catSettings and catSettings.iconsPerRow ~= nil then
            return catSettings.iconsPerRow
        end
        return (BR.profile.defaults and BR.profile.defaults.iconsPerRow) or 0
    end

    local iconsPerRowHolder = Components.Slider(wrapRow, {
        label = L["Options.IconsPerRow"],
        min = -1,
        max = 20,
        step = 1,
        get = function()
            local catSettings = BR.profile.categorySettings and BR.profile.categorySettings[category]
            if catSettings and catSettings.iconsPerRow ~= nil then
                return catSettings.iconsPerRow
            end
            return -1
        end,
        formatValue = function(val)
            if val < 0 then
                return L["Options.Direction.Default"]
            elseif val == 0 then
                return L["Options.Off"]
            end
            return tostring(val)
        end,
        tooltip = { title = L["Options.IconsPerRow"], desc = L["Options.IconsPerRow.SplitDesc"] },
        onChange = function(val)
            SetCategorySetting(category, "iconsPerRow", val >= 0 and val or nil)
            Components.RefreshAll()
        end,
    })
    iconsPerRowHolder:SetPoint("LEFT", wrapRow, "LEFT", 0, 0)

    local horizontalWrapOptions = {
        { label = L["Options.Direction.Default"], value = DIRECTION_DEFAULT },
        { label = L["Direction.Down"], value = "DOWN" },
        { label = L["Direction.Up"], value = "UP" },
    }
    local verticalWrapOptions = {
        { label = L["Options.Direction.Default"], value = DIRECTION_DEFAULT },
        { label = L["Direction.Right"], value = "RIGHT" },
        { label = L["Direction.Left"], value = "LEFT" },
    }
    local function IsCategoryVertical()
        local dir = GetEffectiveGrowDirection()
        return dir == "UP" or dir == "DOWN"
    end
    local lastWrapVertical = IsCategoryVertical()
    local wrapDirHolder = Components.Dropdown(wrapRow, {
        label = L["Options.WrapDirection"],
        width = 110,
        options = lastWrapVertical and verticalWrapOptions or horizontalWrapOptions,
        tooltip = { title = L["Options.WrapDirection"], desc = L["Options.WrapDirection.SplitDesc"] },
        get = function()
            local catSettings = BR.profile.categorySettings and BR.profile.categorySettings[category]
            local saved = catSettings and catSettings.wrapDirection
            if not saved then
                return DIRECTION_DEFAULT
            end
            return BR.Display.NormalizeWrapDirection(GetEffectiveGrowDirection(), saved)
        end,
        enabled = function()
            return GetEffectiveIconsPerRow() > 0
        end,
        onChange = function(dir)
            SetCategorySetting(category, "wrapDirection", dir ~= DIRECTION_DEFAULT and dir or nil)
        end,
    })
    wrapDirHolder:SetPoint("LEFT", iconsPerRowHolder, "RIGHT", 16, 0)

    local baseWrapRefresh = wrapDirHolder.Refresh
    function wrapDirHolder:Refresh()
        local isVert = IsCategoryVertical()
        if isVert ~= lastWrapVertical then
            lastWrapVertical = isVert
            self.dropdown:SetOptions(isVert and verticalWrapOptions or horizontalWrapOptions)
        end
        baseWrapRefresh(self)
    end

    layout:AddDynamic(wrapRow, function()
        return IsCategorySplit(category) and (WRAP_ROW_H + COMPONENT_GAP) or 0
    end, 0)

    local lastSplit = IsCategorySplit(category)
    local splitDependents = CreateFrame("Frame", nil, parent)
    function splitDependents:Refresh()
        local split = IsCategorySplit(category)
        directionHolder:SetShown(split)
        resetBtn:SetShown(split)
        wrapRow:SetShown(split)
        if split ~= lastSplit then
            lastSplit = split
            if ctx.relayout then
                ctx.relayout()
            end
        end
    end
    splitDependents:Refresh()
    table.insert(BR.RefreshableComponents, splitDependents)
end

BR.Options.BuffSections.Layout = Build
