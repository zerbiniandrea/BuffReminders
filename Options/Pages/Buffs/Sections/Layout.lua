local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Layout
-- ============================================================================
-- One row: where the category shows, then the direction and the reset-position button of
-- its own frame. Both apply to its own frame only, so they hide, not dim, while the
-- category shows in the main frame. The stacking order is on the Frames page.

local L = BR.L
local Components = BR.Components
local CreateButton = BR.CreateButton
local Helpers = BR.Options.Helpers

local IsCategorySplit = BR.Helpers.IsCategorySplit

local ResetCategoryFramePosition = BR.Display.ResetCategoryFramePosition

local LayoutSectionHeader = Helpers.LayoutSectionHeader
local SetCategorySetting = Helpers.SetCategorySetting

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local SHOWS_IN_FIELD_W = 130

---@alias CategoryFrameChoice "main"|"own"

local function Build(ctx, layout)
    local category = ctx.category
    local parent = ctx.content
    local defaults = BR.defaults

    LayoutSectionHeader(layout, parent, L["Options.Layout"])

    local showsInHolder = Components.Dropdown(parent, {
        label = L["Options.ShowsIn"],
        labelWidth = ctx.columns:LabelWidth(),
        width = SHOWS_IN_FIELD_W,
        options = {
            { label = L["Options.ShowsIn.Main"], value = "main" },
            { label = L["Options.ShowsIn.Own"], value = "own" },
        },
        get = function()
            return IsCategorySplit(category) and "own" or "main"
        end,
        ---@param choice CategoryFrameChoice
        onChange = function(choice)
            SetCategorySetting(category, "split", choice == "own")
            -- Controls on this tab and on the Frames page read the split state.
            Components.RefreshAll()
        end,
    })
    local directionOptions = Helpers.DirectionOptions()
    local directionHolder = Components.Dropdown(parent, {
        label = L["Direction.Label"],
        width = 110,
        options = directionOptions,
        get = function()
            return BR.Config.GetCategoryDirection(category)
        end,
        onChange = function(dir)
            SetCategorySetting(category, "layoutDirection", dir)
        end,
        override = Helpers.MarkOverride(category, { "layoutDirection" }, {
            format = function(read)
                return Components.OptionLabel(directionOptions, read("layoutDirection")) or ""
            end,
            wider = function()
                return BR.Config.GetCategoryDirection("main")
            end,
            widerName = L["Override.Mark.MainFrame"],
        }),
    })
    local x = layout:GetX()
    layout:AddRow({ { showsInHolder, x }, { directionHolder, x + ctx.columns:X(2) } }, COMPONENT_GAP)

    local resetBtn = CreateButton(parent, L["Options.ResetPosition"], function()
        local catDefaults = defaults.categorySettings[category]
        if catDefaults and catDefaults.position then
            ResetCategoryFramePosition(category, catDefaults.position.x, catDefaults.position.y)
        end
    end)
    resetBtn:SetPoint("LEFT", directionHolder, "RIGHT", 4, 0)

    local splitDependents = CreateFrame("Frame", nil, parent)
    function splitDependents:Refresh()
        local split = IsCategorySplit(category)
        directionHolder:SetShown(split)
        resetBtn:SetShown(split)
    end
    splitDependents:Refresh()
    table.insert(BR.RefreshableComponents, splitDependents)
end

---@return ColumnTracks
local function Columns()
    return {
        name = Components.DropdownLabelWidth(L["Options.ShowsIn"]),
        mid1 = Components.DropdownHolderWidth(0, SHOWS_IN_FIELD_W),
    }
end

BR.Options.BuffSections.Layout = Build
BR.Options.BuffSections.LayoutColumns = Columns
