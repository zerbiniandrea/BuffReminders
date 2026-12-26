local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- GLOW DRAWER
-- ============================================================================
-- The glow tuning values of one alert kind in one scope, in the shared drawer.
-- The stage of All categories shows no expiring icon, so the drawer keeps its own sample.

local L = BR.L
local Components = BR.Components
local Glow = BR.Glow
local GlowType = Glow.Type
local Theme = BR.Theme

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local MARK_GUTTER = Components.MARK_GUTTER
local COLUMN_MIN_GAP = Components.COLUMN_MIN_GAP
local DEFAULT_BORDER_SIZE = BR.DEFAULT_BORDER_SIZE
local FONT = "GameFontHighlightSmall"
local WHITE8 = "Interface\\Buttons\\WHITE8x8"

local SAMPLE_SIZE = 40
local SAMPLE_PAD = 8
local SAMPLE_KEY = "BR_drawerSample"
local SAMPLE_SPELL = 1459

---A glow tuning value of an alert kind.
---@class GlowFieldBase
---@field name string
---@field key string The setting key after the prefix of the kind
---@field desc? string

---A glow tuning value that a checkbox edits.
---@class GlowToggleField : GlowFieldBase
---@field kind "toggle"
---@field default boolean The value that the glow draws while the key is unset

---A glow tuning value that a stepper edits.
---@class GlowAmountField : GlowFieldBase
---@field kind "amount"
---@field default number The value that the glow draws while the key is unset
---@field min number
---@field max number
---@field step? number
---@field fmt? string The format of a fractional value
---@field unit? string

---@alias GlowField GlowToggleField|GlowAmountField

---@type GlowAmountField
local SIZE = {
    kind = "amount",
    name = L["Options.Glow.Size"],
    key = "Size",
    min = 1,
    max = 10,
    default = BR.defaults.defaults.glowSize,
    unit = "px",
}

---@type GlowAmountField[]
local OFFSETS = {
    {
        kind = "amount",
        name = L["Options.Glow.XOffset"],
        key = "XOffset",
        min = -10,
        max = 10,
        default = 0,
        unit = "px",
    },
    {
        kind = "amount",
        name = L["Options.Glow.YOffset"],
        key = "YOffset",
        min = -10,
        max = 10,
        default = 0,
        unit = "px",
    },
}

---@type table<integer, GlowField[]>
local TYPE_FIELDS = {
    [GlowType.Pixel] = {
        SIZE,
        { kind = "amount", name = L["Options.Glow.Lines"], key = "PixelLines", min = 1, max = 20, default = 8 },
        {
            kind = "amount",
            name = L["Options.Glow.Frequency"],
            key = "PixelFrequency",
            min = 0.01,
            max = 1,
            step = 0.01,
            default = 0.25,
            fmt = "%.2f",
        },
        { kind = "amount", name = L["Options.Glow.Length"], key = "PixelLength", min = 1, max = 20, default = 10 },
    },
    [GlowType.AutoCast] = {
        {
            kind = "amount",
            name = L["Options.Glow.Scale"],
            key = "AutocastScale",
            min = 1,
            max = 3,
            step = 0.1,
            default = 1,
            fmt = "%.1f",
        },
        {
            kind = "amount",
            name = L["Options.Glow.Particles"],
            key = "AutocastParticles",
            min = 1,
            max = 8,
            default = 4,
        },
        {
            kind = "amount",
            name = L["Options.Glow.Frequency"],
            key = "AutocastFrequency",
            min = 0.01,
            max = 1,
            step = 0.01,
            default = 0.125,
            fmt = "%.2f",
        },
    },
    [GlowType.Border] = {
        SIZE,
        {
            kind = "amount",
            name = L["Options.Glow.Speed"],
            key = "BorderFrequency",
            min = 0.1,
            max = 2,
            step = 0.1,
            default = 0.6,
            fmt = "%.1f",
        },
    },
    [GlowType.Proc] = {
        {
            kind = "amount",
            name = L["Options.Glow.Duration"],
            key = "ProcDuration",
            min = 0.1,
            max = 3,
            step = 0.1,
            default = 1,
            fmt = "%.1f",
        },
        { kind = "toggle", name = L["Options.Glow.StartAnimation"], key = "ProcStartAnim", default = false },
        {
            kind = "toggle",
            name = L["Options.UseCustomColor"],
            key = "ProcUseCustomColor",
            default = false,
            desc = L["Options.UseCustomColor.Desc"],
        },
    },
}

-- The fields of each type, then the offsets: every value that the drawer of the type edits.
---@type table<integer, GlowField[]>
local TUNING = {}
for typeIndex, fields in ipairs(TYPE_FIELDS) do
    local all = {}
    for _, field in ipairs(fields) do
        all[#all + 1] = field
    end
    for _, field in ipairs(OFFSETS) do
        all[#all + 1] = field
    end
    TUNING[typeIndex] = all
end

---@param field GlowAmountField
---@param value number
---@return string
local function AmountText(field, value)
    if field.fmt then
        return field.fmt:format(value)
    end
    return Components.UnitText(value, field.unit)
end

---@param scope GlowScope
---@param field GlowToggleField
---@return boolean
local function Toggled(scope, field)
    local value = scope.section.read(scope.prefix .. field.key)
    if value == nil then
        return field.default
    end
    return value
end

---@param scope GlowScope
---@param field GlowAmountField
---@return number
local function Amount(scope, field)
    local value = scope.section.read(scope.prefix .. field.key)
    if value == nil then
        return field.default
    end
    return value
end

---The tuning values of the scope that differ from their defaults, one per line, or nil for none.
---@param scope GlowScope
---@return string?
local function Tuned(scope)
    local lines = {}
    for _, field in ipairs(TUNING[Glow.ResolveLook(scope.section.read, scope.prefix)]) do
        local text
        if field.kind == "toggle" then
            local value = Toggled(scope, field)
            if value ~= field.default then
                text = value and L["Common.On"] or L["Common.Off"]
            end
        else
            -- A stepper stores the float error of its step, so a value within half a step counts as the default.
            local value = Amount(scope, field)
            if math.abs(value - field.default) > (field.step or 1) / 2 then
                text = AmountText(field, value)
            end
        end
        if text then
            lines[#lines + 1] = L["Options.TunedValue"]:format(field.name, text)
        end
    end
    if #lines == 0 then
        return nil
    end
    return table.concat(lines, "\n")
end

---@return number
local function SharedLabelWidth()
    local names = {}
    for _, fields in ipairs(TUNING) do
        for _, field in ipairs(fields) do
            if field.kind == "amount" then
                names[#names + 1] = field.name
            end
        end
    end
    return Components.MeasureSharedLabelWidth(names, FONT, 0)
end

---The bounds of every number field of every type, so all the wells share one width.
---@return string[]
local function WellTexts()
    local texts = {}
    for _, fields in ipairs(TUNING) do
        for _, field in ipairs(fields) do
            if field.kind == "amount" then
                texts[#texts + 1] = AmountText(field, field.min)
                texts[#texts + 1] = AmountText(field, field.max)
            end
        end
    end
    return texts
end

---The widest field of every type, so the drawer keeps its width when the type changes.
---@param labelWidth number
---@param wellTexts string[]
---@return number
local function WidestField(labelWidth, wellTexts)
    local widest = math.max(
        Components.ButtonWidth(L["Options.Glow.ResetTuning"]),
        Components.NumberFieldWidth(labelWidth, wellTexts)
    )
    for _, fields in ipairs(TUNING) do
        for _, field in ipairs(fields) do
            if field.kind == "toggle" then
                widest = math.max(
                    widest,
                    Components.CHECKBOX_LABEL_X + Components.MeasureSharedLabelWidth({ field.name }, FONT, 0)
                )
            end
        end
    end
    return widest
end

---@param labelWidth number
---@param wellTexts string[]
---@return CheckboxHolder|NumberFieldHolder
local function NewField(parent, scope, field, labelWidth, wellTexts)
    local key = scope.prefix .. field.key
    local tooltip = field.desc and { title = field.name, desc = field.desc } or nil
    if field.kind == "toggle" then
        return Components.Checkbox(parent, {
            label = field.name,
            holderWidth = Components.CHECKBOX_LABEL_X + Components.MeasureSharedLabelWidth({ field.name }, FONT, 0),
            tooltip = tooltip,
            get = function()
                return Toggled(scope, field)
            end,
            onChange = function(checked)
                scope.section.write(key, checked)
            end,
            override = scope.override,
        })
    end
    local fmt = field.fmt
    return Components.NumberField(parent, {
        label = field.name,
        labelWidth = labelWidth,
        wellTexts = wellTexts,
        min = field.min,
        max = field.max,
        step = field.step,
        unit = field.unit,
        formatValue = fmt and function(value)
            return fmt:format(value)
        end or nil,
        tooltip = tooltip,
        get = function()
            return Amount(scope, field)
        end,
        onChange = function(value)
            scope.section.write(key, value)
        end,
        override = scope.override,
    })
end

---@class GlowSample : ComponentHolder, BackdropTemplate
---@field Refresh fun(self: GlowSample) Restarts the glow with the values of the scope

---A buff icon on a well, with the glow of the scope.
---@param parent Frame
---@param scope GlowScope
---@return GlowSample well
local function NewSample(parent, scope)
    local well = CreateFrame("Frame", nil, parent, "BackdropTemplate") --[[@as GlowSample]]
    well:SetSize(SAMPLE_SIZE + SAMPLE_PAD * 2, SAMPLE_SIZE + SAMPLE_PAD * 2)
    BR.SetThemeBackdrop(well, { bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 })
    BR.SetThemeBackdropColors(well, Theme.cell.well, Theme.cell.wellEdge)

    local sample = CreateFrame("Frame", nil, well)
    sample:SetSize(SAMPLE_SIZE, SAMPLE_SIZE)
    sample:SetPoint("CENTER")
    local icon = BR.CreateBuffIcon(sample, SAMPLE_SIZE, BR.Icons.GetBuffTexture(SAMPLE_SPELL))
    icon:SetAllPoints()
    local border = sample:CreateTexture(nil, "BACKGROUND")
    border:SetPoint("TOPLEFT", -DEFAULT_BORDER_SIZE, DEFAULT_BORDER_SIZE)
    border:SetPoint("BOTTOMRIGHT", DEFAULT_BORDER_SIZE, -DEFAULT_BORDER_SIZE)
    border:SetColorTexture(0, 0, 0, 1)

    local read, prefix = scope.section.read, scope.prefix
    -- BuildAdvancedParams reads a settings table, so the proxy answers with the values of the scope.
    local source = setmetatable({}, {
        __index = function(_, key)
            return read(key)
        end,
    })
    function well:Refresh()
        Glow.StopAll(sample, SAMPLE_KEY)
        if not well:IsVisible() then
            return
        end
        local typeIndex, color = Glow.ResolveLook(read, scope.prefix)
        local xOffset = DEFAULT_BORDER_SIZE + Amount(scope, OFFSETS[1])
        local yOffset = DEFAULT_BORDER_SIZE + Amount(scope, OFFSETS[2])
        local params = Glow.BuildAdvancedParams(source, typeIndex, prefix)
        Glow.Start(sample, typeIndex, color, SAMPLE_KEY, Amount(scope, SIZE), xOffset, yOffset, params)
    end
    well:SetScript("OnHide", function()
        Glow.StopAll(sample, SAMPLE_KEY)
    end)
    tinsert(BR.RefreshableComponents, well)
    return well
end

---The tuning keys of the current type that the scope stores.
---@param scope GlowScope
---@return string[]
local function StoredTuning(scope)
    local keys = {}
    for _, field in ipairs(TUNING[Glow.ResolveLook(scope.section.read, scope.prefix)]) do
        local key = scope.prefix .. field.key
        if scope.section.stores(key) then
            keys[#keys + 1] = key
        end
    end
    return keys
end

---Open the glow drawer of an alert kind beside its link.
---@param scope GlowScope
---@param anchor Frame
local function Show(scope, anchor)
    local Drawer = BR.Options.Dialogs.Drawer
    local labelWidth = SharedLabelWidth()
    local wellTexts = WellTexts()
    local sampleWidth = SAMPLE_SIZE + SAMPLE_PAD * 2
    local width = math.max(
        Drawer.WIDTH,
        MARK_GUTTER + WidestField(labelWidth, wellTexts) + COLUMN_MIN_GAP + sampleWidth + Drawer.BODY_INSET * 2
    )
    Drawer.Open(scope.name, nil, anchor, function(surface)
        local layout, body = surface.layout, surface.body
        layout:SetX(MARK_GUTTER)

        local sample = NewSample(body, scope)
        sample:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, 0)
        Drawer.Track(sample)

        -- One block per type. The block of the current type shows, so a type change swaps the fields.
        for typeIndex, fields in ipairs(TYPE_FIELDS) do
            local block = CreateFrame("Frame", nil, body)
            local blockLayout = Components.VerticalLayout(block, { x = 0, y = 0 })
            for _, field in ipairs(fields) do
                local holder = NewField(block, scope, field, labelWidth, wellTexts)
                Drawer.Track(holder)
                blockLayout:Add(holder, nil, COMPONENT_GAP)
            end
            local height = math.abs(blockLayout:GetY())
            block:SetSize(surface.width - MARK_GUTTER, height)

            local function IsCurrent()
                return Glow.ResolveLook(scope.section.read, scope.prefix) == typeIndex
            end
            function block:Refresh()
                local current = IsCurrent()
                if current ~= self:IsShown() then
                    self:SetShown(current)
                    surface.relayout()
                end
            end
            block:SetShown(IsCurrent())
            tinsert(BR.RefreshableComponents, block)
            Drawer.Track(block)
            layout:AddDynamic(block, function()
                return block:IsShown() and height or 0
            end)
        end

        for _, field in ipairs(OFFSETS) do
            local holder = NewField(body, scope, field, labelWidth, wellTexts)
            Drawer.Track(holder)
            layout:Add(holder, nil, COMPONENT_GAP)
        end

        local reset = BR.CreateButton(body, L["Options.Glow.ResetTuning"], function()
            for _, key in ipairs(StoredTuning(scope)) do
                scope.section.write(key, nil)
            end
        end)
        reset:SetDisabledReason(
            scope.section.category and L["DisabledReason.GlowTuningFollows"] or L["DisabledReason.GlowTuningDefaults"]
        )
        reset:BindEnabled(function()
            if scope.section.category then
                return #StoredTuning(scope) > 0
            end
            return Tuned(scope) ~= nil
        end)
        Drawer.Track(reset)
        layout:Add(reset, nil, COMPONENT_GAP)
    end, width)
end

BR.Options.Dialogs.GlowDrawer = {
    Show = Show,
    Tuned = Tuned,
}
