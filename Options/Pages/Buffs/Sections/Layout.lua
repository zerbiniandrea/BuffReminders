local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Layout
-- ============================================================================
-- In All categories: the frame layout rows of the main frame, which each own frame follows until it
-- stores its own value.
-- In a category: where the category shows, then the same rows for its own frame, which collapse
-- while the category shows in the main frame. The stacking order is on the Frames page.

local L = BR.L
local Components = BR.Components
local CreateButton = BR.CreateButton
local Helpers = BR.Options.Helpers

local IsCategorySplit = BR.Helpers.IsCategorySplit

local ResetCategoryFramePosition = BR.Display.ResetCategoryFramePosition

local LayoutSectionHeader = Helpers.LayoutSectionHeader
local SetCategorySetting = Helpers.SetCategorySetting

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT
local SHOWS_IN_FIELD_W = 130
local DIRECTION_FIELD_W = 110

---@alias CategoryFrameChoice "main"|"own"

local DIRECTION_OPTIONS = Helpers.DirectionOptions(true)

---@param get CascadeRead
---@return string
local function DirectionFormat(get)
    return Components.OptionLabel(DIRECTION_OPTIONS, get("layoutDirection")) or ""
end

local ICONS_PER_ROW_MAX = 20
local LINE_SPACING_MAX = 64

---@param value IconsPerRow
---@return string
local function FormatIconsPerRow(value)
    return value == "off" and L["Options.Off"] or tostring(value)
end

---The wrap directions of a frame, as dropdown options named along its growth axis.
---@param direction LayoutDirection
---@return DropdownOption[]
local function WrapDirectionOptions(direction)
    if BR.Config.IsVerticalDirection(direction) then
        return {
            { label = L["Direction.Right"], value = "forward" },
            { label = L["Direction.Left"], value = "backward" },
        }
    end
    return {
        { label = L["Direction.Down"], value = "forward" },
        { label = L["Direction.Up"], value = "backward" },
    }
end

---@param get CascadeRead
---@return string
local function IconsPerRowFormat(get)
    return FormatIconsPerRow(get("iconsPerRow"))
end

---The wrap direction as its dropdown names it, along the growth axis of the scope.
---@param get CascadeRead
---@return string
local function WrapFormat(get)
    return Components.OptionLabel(WrapDirectionOptions(get("layoutDirection")), get("wrapDirection")) or ""
end

---@param get CascadeRead
---@return string
local function LineSpacingFormat(get)
    return Components.UnitText(get("lineSpacing"), "px")
end

---The frame layout rows of the scope, with every field on line 1.
---@param ctx table
---@param layout table
---@param scope SectionScope
---@param indent number The indent of the rows
---@param add fun(holder: table) Adds one row at the x of the layout
local function AddFrameRows(ctx, layout, scope, indent, add)
    local parent = ctx.content
    local columns = ctx.columns
    local fieldWidth = columns:FieldWidth()
    local read, write = scope.read, scope.write
    local x = layout:GetX()

    layout:SetX(x + indent)
    add(Components.Dropdown(parent, {
        label = L["Direction.Label"],
        labelWidth = columns:LabelWidth(indent),
        width = fieldWidth,
        options = DIRECTION_OPTIONS,
        tooltip = not scope.category and { title = L["Direction.Label"], desc = L["Options.Direction.Desc"] } or nil,
        get = function()
            return read("layoutDirection")
        end,
        onChange = function(dir)
            write("layoutDirection", dir)
        end,
        override = scope.mark({ "layoutDirection" }, L["Direction.Label"], { format = DirectionFormat }),
    }))

    add(Components.Slider(parent, {
        label = L["Options.IconsPerRow"],
        tooltip = { title = L["Options.IconsPerRow"], desc = L["Options.IconsPerRow.Desc"] },
        labelWidth = columns:LabelWidth(indent),
        width = columns:RowWidth(indent),
        sliderWidth = fieldWidth,
        min = 0,
        max = ICONS_PER_ROW_MAX,
        formatValue = function(position)
            return FormatIconsPerRow(position == 0 and "off" or position)
        end,
        get = function()
            local value = read("iconsPerRow")
            return value == "off" and 0 or value
        end,
        onChange = function(position)
            write("iconsPerRow", position == 0 and "off" or position)
        end,
        override = scope.mark({ "iconsPerRow" }, L["Options.IconsPerRow"], { format = IconsPerRowFormat }),
    }))

    local wrapIndent = indent + DEPENDENT_INDENT
    layout:SetX(x + wrapIndent)
    local wrapHolder = Components.Dropdown(parent, {
        label = L["Options.WrapDirection"],
        tooltip = { title = L["Options.WrapDirection"], desc = L["Options.WrapDirection.Desc"] },
        labelWidth = columns:LabelWidth(wrapIndent),
        width = fieldWidth,
        options = WrapDirectionOptions(read("layoutDirection")),
        get = function()
            return read("wrapDirection")
        end,
        onChange = function(value)
            write("wrapDirection", value)
        end,
        enabled = function()
            return read("iconsPerRow") ~= "off"
        end,
        disabledReason = L["DisabledReason.IconsPerRowOff"],
        override = scope.mark({ "wrapDirection" }, L["Options.WrapDirection"], { format = WrapFormat }),
    })
    local refreshWrap = wrapHolder.Refresh
    function wrapHolder:Refresh()
        self.dropdown:SetOptions(WrapDirectionOptions(read("layoutDirection")))
        refreshWrap(self)
    end
    add(wrapHolder)

    add(Components.Slider(parent, {
        label = L["Options.LineSpacing"],
        tooltip = { title = L["Options.LineSpacing"], desc = L["Options.LineSpacing.Desc"] },
        labelWidth = columns:LabelWidth(wrapIndent),
        width = columns:RowWidth(wrapIndent),
        sliderWidth = fieldWidth,
        min = 0,
        max = LINE_SPACING_MAX,
        unit = "px",
        get = function()
            return read("lineSpacing")
        end,
        onChange = function(val)
            scope.set("lineSpacing", val)
        end,
        enabled = function()
            return read("iconsPerRow") ~= "off"
        end,
        disabledReason = L["DisabledReason.IconsPerRowOff"],
        override = scope.mark({ "lineSpacing" }, L["Options.LineSpacing"], { format = LineSpacingFormat }),
    }))
    layout:SetX(x)
end

---The layout of the own frame, in a category.
---@param ctx table
---@param layout table
local function BuildCategory(ctx, layout)
    local category = ctx.category
    local parent = ctx.content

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
    layout:Add(showsInHolder, nil, COMPONENT_GAP)

    local resetBtn = CreateButton(parent, L["Options.ResetPosition"], function()
        local catDefaults = BR.defaults.categorySettings[category]
        if catDefaults and catDefaults.position then
            ResetCategoryFramePosition(category, catDefaults.position.x, catDefaults.position.y)
        end
    end)
    resetBtn:SetPoint("LEFT", showsInHolder, "LEFT", ctx.columns:X(3), 0)

    local split = IsCategorySplit(category)
    local rows = {}
    AddFrameRows(ctx, layout, Helpers.SectionScope(category), DEPENDENT_INDENT, function(holder)
        local height = holder:GetHeight()
        rows[#rows + 1] = holder
        layout:AddDynamic(holder, function()
            return split and height + COMPONENT_GAP or 0
        end, 0)
    end)

    local splitDependents = CreateFrame("Frame", nil, parent)
    function splitDependents:Refresh()
        local now = IsCategorySplit(category)
        if now ~= split then
            split = now
            ctx.relayout()
        end
        resetBtn:SetShown(split)
        for _, row in ipairs(rows) do
            row:SetShown(split)
        end
    end
    splitDependents:Refresh()
    table.insert(BR.RefreshableComponents, splitDependents)
end

---@param ctx table
---@param layout table
local function Build(ctx, layout)
    LayoutSectionHeader(layout, ctx.content, L["Options.Layout"])
    if ctx.category then
        BuildCategory(ctx, layout)
    else
        AddFrameRows(ctx, layout, Helpers.SectionScope(nil), 0, function(holder)
            layout:Add(holder, nil, COMPONENT_GAP)
        end)
    end
end

---@return ColumnTracks
local function Columns()
    local fieldLabels = {}
    for _, direction in ipairs({ "LEFT", "UP" }) do
        for _, option in ipairs(WrapDirectionOptions(direction)) do
            fieldLabels[#fieldLabels + 1] = option.label
        end
    end
    for _, option in ipairs(DIRECTION_OPTIONS) do
        fieldLabels[#fieldLabels + 1] = option.label
    end
    return {
        name = math.max(
            Components.DropdownLabelWidth(L["Options.ShowsIn"]),
            Components.MeasureSharedLabelWidth({ L["Direction.Label"], L["Options.IconsPerRow"] }) + DEPENDENT_INDENT,
            Components.MeasureSharedLabelWidth({ L["Options.WrapDirection"], L["Options.LineSpacing"] })
                + DEPENDENT_INDENT * 2
        ),
        mid1 = Components.DropdownHolderWidth(0, SHOWS_IN_FIELD_W),
        field = Components.DropdownWidth(fieldLabels, DIRECTION_FIELD_W),
        tail = Components.ButtonWidth(L["Options.ResetPosition"]),
    }
end

BR.Options.BuffSections.Layout = Build
BR.Options.BuffSections.LayoutColumns = Columns
