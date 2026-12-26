local _, ns = ...
---@class BR
local BR = ns

-- The text row of the options pages and the Offset link of a text.

local L = BR.L
local Components = BR.Components
local Cascade = BR.Options.Cascade
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local Theme = BR.Theme

---@class OptionsTextRows
local TextRows = {}

local OFFSET_NAME = L["Options.TextPositions.Offset"]

---@alias OffsetKeys { x: string, y: string }

---The X and Y offsets of a text, which a row opens in the drawer.
---@class OffsetLinkConfig
---@field title string The drawer title: the name of the row
---@field keys OffsetKeys
---@field max number Each field takes -max to max
---@field read fun(key: string): number
---@field write fun(key: string, value: number) Stores the value, then refreshes the panel
---@field reset fun()
---@field canReset? fun(): boolean Default: while an offset is not 0
---@field unit? OverrideState The mark of the offset unit, for the link and the fields. Absent where the scope inherits no key

---The state of the row that holds the link.
---@class OffsetLinkGate
---@field enabled? fun(): boolean
---@field shown? fun(): boolean
---@field disabledReason? string|fun(): string

---@param n number
---@return string
local function Signed(n)
    return n == 0 and "0" or ("%+d"):format(n)
end

---The offsets as the link and the mark tooltip print them.
---@param keys OffsetKeys
---@return CascadeFormat
function TextRows.OffsetFormat(keys)
    return function(read)
        return Cascade.JoinParts({ Signed(read(keys.x)), Signed(read(keys.y)) })
    end
end

---The width of the link at its widest values, for the tail demand of a page grid.
---@param max number
---@return number
function TextRows.OffsetLinkWidth(max)
    return Components.TextLinkWidth(TextRows.OffsetFormat({ x = "x", y = "y" })(function()
        return -max
    end))
end

---@param config OffsetLinkConfig
---@return boolean
local function HasOffset(config)
    return config.read(config.keys.x) ~= 0 or config.read(config.keys.y) ~= 0
end

---@param config OffsetLinkConfig
---@param anchor Frame
local function OpenOffsetDrawer(config, anchor)
    local Drawer = BR.Options.Dialogs.Drawer
    local fields = {
        {
            key = config.keys.x,
            name = L["Options.TextPositions.OffsetX"],
            desc = L["Options.TextPositions.OffsetX.Desc"],
        },
        {
            key = config.keys.y,
            name = L["Options.TextPositions.OffsetY"],
            desc = L["Options.TextPositions.OffsetY.Desc"],
        },
    }
    Drawer.Open(config.title, nil, anchor, function(surface)
        local layout, body = surface.layout, surface.body
        layout:SetX(Components.MARK_GUTTER)
        local labelWidth =
            Components.MeasureSharedLabelWidth({ fields[1].name, fields[2].name }, "GameFontHighlightSmall", 0)
        for _, spec in ipairs(fields) do
            local key = spec.key
            local field = Components.NumberField(body, {
                label = spec.name,
                labelWidth = labelWidth,
                min = -config.max,
                max = config.max,
                unit = "px",
                tooltip = { title = spec.name, desc = spec.desc },
                get = function()
                    return config.read(key)
                end,
                onChange = function(value)
                    config.write(key, value)
                end,
                override = config.unit,
            })
            Drawer.Track(field)
            layout:Add(field, nil, COMPONENT_GAP)
        end
        local reset = BR.CreateButton(body, L["Options.Labels.ResetOffset"], config.reset)
        reset:BindEnabled(config.canReset or function()
            return HasOffset(config)
        end)
        Drawer.Track(reset)
        layout:Add(reset, nil, COMPONENT_GAP)
    end)
end

---The link that opens the offsets of a text in the drawer. The caller places it.
---@param parent Frame
---@param config OffsetLinkConfig
---@param gate? OffsetLinkGate
---@return TextLink
function TextRows.OffsetLink(parent, config, gate)
    gate = gate or {}
    local format = TextRows.OffsetFormat(config.keys)
    return Components.TextLink(parent, {
        text = function()
            if HasOffset(config) then
                return format(config.read)
            end
            return OFFSET_NAME
        end,
        isSet = function()
            return HasOffset(config)
        end,
        onClick = function(anchor)
            OpenOffsetDrawer(config, anchor)
        end,
        enabled = gate.enabled,
        shown = gate.shown,
        disabledReason = gate.disabledReason,
        name = OFFSET_NAME,
        override = config.unit,
    })
end

-- Rows of one element type share their label width, so their controls line up.

local TEXT_ROW_HEIGHT = 26
local TEXT_ROW_LIST_W = 92
local TEXT_ROW_GAP = 14
local TEXT_ROW_INNER_GAP = 4

---@class TextRowField
---@field label string
---@field min number
---@field max number
---@field step? number
---@field unit? string
---@field get fun(): number
---@field set fun(value: number)

---@class TextRowList
---@field options DropdownEntry[]
---@field get fun(): string
---@field set fun(value: string)

---The checkbox at the start of a row. Unticked, it hides every other control of the row.
---@class TextRowToggle
---@field get fun(): boolean
---@field set fun(checked: boolean)
---@field kinds? TextRowList The kinds of "on", in a dropdown beside the checkbox

---@class TextRowBase: MarkConfig
---@field label string
---@field labelWidth number Shared by the rows of one element type
---@field enabled? fun(): boolean
---@field disabledReason? string|fun(): string
---@field tooltip? TooltipText

---A number field of a text row.
---@param frame Frame
---@param labelWidth number
---@param spec TextRowField
---@param opts TextRowBase
---@return NumberFieldHolder
local function NewTextField(frame, labelWidth, spec, opts)
    return Components.NumberField(frame, {
        label = spec.label,
        labelWidth = labelWidth,
        min = spec.min,
        max = spec.max,
        step = spec.step or 1,
        unit = spec.unit,
        get = spec.get,
        onChange = spec.set,
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
    })
end

---@param label string
---@return number
local function FieldLabelWidth(label)
    return Components.MeasureSharedLabelWidth({ label }, "GameFontHighlightSmall", 0) + TEXT_ROW_INNER_GAP
end

---The checkbox at the start of a row, at its left edge, and the dropdown of `toggle.kinds` in the list column.
---@param row Frame
---@param opts TextRowBase
---@param toggle TextRowToggle
---@param tooltip? TooltipText
---@return CheckboxHolder check
---@return LabeledDropdownHolder? dropdown
local function NewRowHead(row, opts, toggle, tooltip)
    local check = Components.Checkbox(row, {
        label = opts.label,
        labelWidth = opts.labelWidth,
        holderWidth = opts.labelWidth + TEXT_ROW_GAP + 10,
        tooltip = tooltip,
        get = toggle.get,
        onChange = toggle.set,
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
    })
    check:SetPoint("LEFT", row, "LEFT", 0, 0)

    local listX = check.labelOffset + opts.labelWidth + TEXT_ROW_GAP
    local kinds = toggle.kinds
    local dropdown
    if kinds then
        dropdown = Components.Dropdown(row, {
            label = "",
            labelWidth = 0,
            width = TEXT_ROW_LIST_W,
            options = kinds.options,
            get = kinds.get,
            onChange = kinds.set,
            enabled = opts.enabled,
            disabledReason = opts.disabledReason,
        })
        dropdown:SetPoint("LEFT", row, "LEFT", listX, 0)
    end
    return check, dropdown
end

---@class TextRowOpts: TextRowBase
---@field toggle? TextRowToggle
---@field sizes? TextRowField[]
---@field offsets? OffsetLinkConfig

---One text row with every control on its line, added to the layout. A row with marks is one
---cascade unit: one dot covers all its controls.
---@param layout VerticalLayout
---@param parent Frame
---@param opts TextRowOpts
---@return ComponentHolder row
---@return Region last The rightmost control, for a caller that appends one
function TextRows.Layout(layout, parent, opts)
    local row = CreateFrame("Frame", nil, parent) --[[@as ComponentHolder]]
    row:SetSize(parent:GetWidth(), TEXT_ROW_HEIGHT)

    local toggle = opts.toggle
    local tooltip = opts.tooltip
    local check, dropdown, label, position
    if toggle then
        check, dropdown = NewRowHead(row, opts, toggle, tooltip)
        position = check
    else
        label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetWidth(opts.labelWidth)
        label:SetJustifyH("LEFT")
        label:SetText(opts.label)
        -- A checkbox carries its own tooltip. A plain label gets one over it.
        label:SetPoint("LEFT", row, "LEFT", 0, 0)
        if tooltip then
            Components.LabelTooltip(row, label, tooltip)
        end
        position = label
    end

    local controls = {} ---@type Frame[]
    local last = position ---@type Region
    ---@param control Frame
    ---@param gap number
    local function Append(control, gap)
        control:SetPoint("LEFT", last, "RIGHT", gap, 0)
        controls[#controls + 1] = control
        last = control
    end
    local function LineField(spec, gap)
        Append(NewTextField(row, FieldLabelWidth(spec.label), spec, opts), gap)
    end
    local firstGap = 5
    if dropdown then
        controls[#controls + 1] = dropdown
        last = dropdown
        firstGap = TEXT_ROW_GAP
    end
    for _, size in ipairs(opts.sizes or {}) do
        LineField(size, firstGap)
        firstGap = TEXT_ROW_GAP
    end

    local offsets = opts.offsets
    if offsets then
        local link = TextRows.OffsetLink(row, offsets, {
            enabled = opts.enabled,
            shown = toggle and toggle.get,
            disabledReason = opts.disabledReason,
        })
        link:SetPoint("LEFT", last, "RIGHT", TEXT_ROW_GAP, 0)
        last = link
    end

    if toggle or opts.enabled then
        function row:Refresh()
            local shown = not toggle or toggle.get()
            for _, control in ipairs(controls) do
                control:SetShown(shown)
            end
            -- A checkbox head dims itself.
            if label then
                local color = (not opts.enabled or opts.enabled()) and Theme.text or Theme.textDisabled
                BR.SetThemeTextColor(label, color)
            end
        end
        row:Refresh()
        table.insert(BR.RefreshableComponents, row)
    end
    Components.AttachMark(row, opts)

    layout:Add(row, TEXT_ROW_HEIGHT, COMPONENT_GAP)
    return row, last
end

BR.Options.TextRows = TextRows
