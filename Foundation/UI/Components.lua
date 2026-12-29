local _, ns = ...
---@class BR
local BR = ns

-- Every factory paints from BR.Theme through the shared surface helpers.
local Theme = BR.Theme
local CLEAR = BR.THEME_CLEAR
local CreateSurface = BR.CreateSurface
local PaintSurface = BR.PaintSurface
local PaintStyled = BR.PaintStyled
local CreateRing = BR.CreateRing
local PaintRing = BR.PaintRing
local PaintGradient = BR.PaintGradient
local SetTextColor = BR.SetThemeTextColor
local SetColorTexture = BR.SetThemeColorTexture
local SetVertexColor = BR.SetThemeVertexColor

---@param isEnabled boolean
---@param isPressed boolean
---@param isHovered boolean
---@return "normal"|"hover"|"pressed"|"disabled"
local function PressState(isEnabled, isPressed, isHovered)
    if not isEnabled then
        return "disabled"
    elseif isPressed then
        return "pressed"
    elseif isHovered then
        return "hover"
    end
    return "normal"
end

---@param label FontString
---@param enabled boolean
local function SetLabelEnabled(label, enabled)
    SetTextColor(label, enabled and Theme.text or Theme.textDisabled)
end

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---A frame that a component factory returns.
---@class ComponentHolder : Frame
---@field Refresh? fun(self: ComponentHolder) Reads the get, enabled and shown callbacks again

---@class ControlHolder : ComponentHolder
---@field SetEnabled fun(self: ControlHolder, enabled: boolean)
---@field Refresh fun(self: ControlHolder)

---@class ScrollableContainerConfig
---@field contentHeight? number Initial content height
---@field scrollbarWidth? number
---@field width? number Required inside a parent wider than the scroll area, or the content overflows

---@class VerticalLayoutConfig
---@field x? number Start position
---@field y? number Start position
---@field marked? boolean Each :StartRows hangs the mark gutter left of the rows

---@class RowConfig
---@field holderWidth? number
---@field labelWidth? number Truncates the label past this width

---@class ToggleConfig : RowConfig
---@field disabledReason? string|fun(): string Shown on hover while the control is disabled
---@field label string
---@field checked? boolean
---@field get? fun(): boolean
---@field enabled? fun(): boolean
---@field onChange fun(checked: boolean)
---@field tooltip? TooltipText

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local GetCursorPosition = GetCursorPosition

local L = BR.L
local Components = BR.Components
local RefreshableComponents = BR.RefreshableComponents

local activeHolder ---@type Frame?

---A number as every number control prints it, with its unit after a space.
---@param value number|string
---@param unit? string
---@return string
local function UnitText(value, unit)
    if unit then
        return value .. " " .. unit
    end
    return tostring(value)
end
Components.UnitText = UnitText

---The holder whose input writes a setting now. nil outside a write.
---@return Frame?
function Components.ActiveHolder()
    return activeHolder
end

---@param err any
---@return string
local function WithTraceback(err)
    return tostring(err) .. "\n" .. debugstack(2)
end

---@param holder Frame
---@param write fun(...)
local function WriteFrom(holder, write, ...)
    local previous = activeHolder
    activeHolder = holder
    local args, n = { ... }, select("#", ...)
    local ok, err = xpcall(function()
        write(unpack(args, 1, n))
    end, WithTraceback)
    activeHolder = previous
    if not ok then
        error(err, 0)
    end
end

-- ============================================================================
-- TEXT MEASUREMENT
-- ============================================================================
-- Widgets size themselves to measured text, so long locale strings and font replacers fit.
-- All Measure* calls share one hidden FontString. Read it in the same call that sets it,
-- because the next caller overwrites it.

local _measurer
local _measureFS
local function PrepareMeasurer(text, fontObject, width)
    if not _measurer then
        _measurer = CreateFrame("Frame", nil, UIParent)
        _measurer:Hide()
        _measureFS = _measurer:CreateFontString(nil, "BACKGROUND")
    end
    _measureFS:SetFontObject(fontObject or "GameFontHighlightSmall")
    -- With a width of 0, GetStringHeight reports the single-line height.
    _measureFS:SetWidth(width or 0)
    _measureFS:SetText(text)
end

local function MeasureTextWidth(text, fontObject)
    if not text or text == "" then
        return 0
    end
    PrepareMeasurer(text, fontObject)
    return ceil(_measureFS:GetStringWidth())
end

local function MeasureTextHeight(text, fontObject)
    if not text or text == "" then
        return 0
    end
    PrepareMeasurer(text, fontObject)
    return ceil(_measureFS:GetStringHeight())
end

local function MeasureWrappedHeight(text, fontObject, width)
    if not text or text == "" or not width or width <= 0 then
        return 0
    end
    PrepareMeasurer(text, fontObject, width)
    return ceil(_measureFS:GetStringHeight())
end

-- The column left of a control that holds its own-value dot.
local MARK_GUTTER = 12
Components.MARK_GUTTER = MARK_GUTTER

-- The least room between two tracks: 12 px of air, then the mark gutter of the next line.
local COLUMN_MIN_GAP = 12 + MARK_GUTTER
Components.COLUMN_MIN_GAP = COLUMN_MIN_GAP

-- The room between a label column and its control. A control with a label width of 0 has none, so it
-- starts at the left of its holder.
local LABEL_GAP = 5
Components.LABEL_GAP = LABEL_GAP

---@param labelWidth number
---@return number
local function LabelGap(labelWidth)
    return labelWidth > 0 and LABEL_GAP or 0
end

---Pass the result as labelWidth to each widget of the group, so their columns align.
---@param labels string[]
---@param fontObject? string|table
---@param minWidth? number Floor for the result
---@return number
function Components.MeasureSharedLabelWidth(labels, fontObject, minWidth)
    local w = minWidth or 70
    for _, t in ipairs(labels) do
        local m = MeasureTextWidth(t, fontObject) + 4
        if m > w then
            w = m
        end
    end
    return w
end

---@param explicit number? Used as is, so a column stays aligned. MeasureSharedLabelWidth gives one that fits
---@param label string?
---@param minWidth number
---@param emptyWidth number The width with no label
---@return number
local function ResolveLabelWidth(explicit, label, minWidth, emptyWidth)
    if explicit ~= nil then
        return explicit
    end
    if label then
        return Components.MeasureSharedLabelWidth({ label }, "GameFontHighlightSmall", minWidth)
    end
    return emptyWidth
end

-- ============================================================================
-- TOOLTIP UTILITIES
-- ============================================================================

-- With Theme.ownTooltip, the options UI shows its own tooltip frame in the theme colors.
-- The game and every addon share GameTooltip, so the addon never restyles it.
local OWN_TOOLTIP_MAX_WIDTH = 260
local OWN_TOOLTIP_PAD = 8
local OWN_TOOLTIP_ANCHORS = {
    ANCHOR_TOP = { "BOTTOM", "TOP", 0, 4 },
    ANCHOR_BOTTOM = { "TOP", "BOTTOM", 0, -4 },
    ANCHOR_LEFT = { "BOTTOMRIGHT", "TOPLEFT", 0, 0 },
    ANCHOR_RIGHT = { "BOTTOMLEFT", "TOPRIGHT", 0, 0 },
}
local ownTooltip
local GAME_TOOLTIP_TITLE = { 1, 1, 1 }
local GAME_TOOLTIP_DESC = { 0.7, 0.7, 0.7 }

local optionsSurfaces = setmetatable({}, { __mode = "k" }) ---@type table<Frame, true>

---Mark a panel or drawer of the options UI, so that the tooltips over it take the options look.
---@param frame Frame
function BR.MarkOptionsSurface(frame)
    optionsSurfaces[frame] = true
end

---True when the frame sits inside a panel or drawer of the options UI.
---@param frame Region
---@return boolean
local function IsOnOptionsSurface(frame)
    while frame do
        if optionsSurfaces[frame] then
            return true
        end
        frame = frame:GetParent()
    end
    return false
end

local function ShowOwnTooltip(owner, title, desc, anchor)
    if not ownTooltip then
        local style = Theme.tooltip
        ownTooltip = CreateFrame("Frame", nil, UIParent)
        ownTooltip:SetFrameStrata("TOOLTIP")
        ownTooltip:SetClampedToScreen(true)
        PaintSurface(CreateSurface(ownTooltip), style)
        ownTooltip.title = ownTooltip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        ownTooltip.title:SetPoint("TOPLEFT", OWN_TOOLTIP_PAD, -OWN_TOOLTIP_PAD)
        ownTooltip.title:SetJustifyH("LEFT")
        SetTextColor(ownTooltip.title, style.title)
        ownTooltip.desc = ownTooltip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        ownTooltip.desc:SetPoint("TOPLEFT", ownTooltip.title, "BOTTOMLEFT", 0, -4)
        ownTooltip.desc:SetJustifyH("LEFT")
        ownTooltip.desc:SetWordWrap(true)
        SetTextColor(ownTooltip.desc, style.desc)
        -- A hidden owner sends no OnLeave. OnUpdate runs only while the tooltip shows.
        ownTooltip:SetScript("OnUpdate", function(self)
            local tipOwner = self.owner
            if not tipOwner or not tipOwner:IsVisible() then
                self:Hide()
            end
        end)
        ownTooltip:SetScript("OnHide", function(self)
            self.owner = nil
        end)
    end
    local tip = ownTooltip
    tip.owner = owner
    tip.title:SetWidth(0)
    tip.title:SetText(title)
    local width = min(ceil(tip.title:GetStringWidth()), OWN_TOOLTIP_MAX_WIDTH)
    tip.title:SetWidth(width)
    local height = ceil(tip.title:GetStringHeight())
    if desc then
        tip.desc:SetWidth(0)
        tip.desc:SetText(desc)
        width = max(width, min(ceil(tip.desc:GetStringWidth()), OWN_TOOLTIP_MAX_WIDTH))
        tip.title:SetWidth(width)
        tip.desc:SetWidth(width)
        tip.desc:Show()
        height = ceil(tip.title:GetStringHeight()) + 4 + ceil(tip.desc:GetStringHeight())
    else
        tip.desc:Hide()
    end
    tip:SetSize(width + OWN_TOOLTIP_PAD * 2, height + OWN_TOOLTIP_PAD * 2)
    local spec = OWN_TOOLTIP_ANCHORS[anchor or "ANCHOR_RIGHT"] or OWN_TOOLTIP_ANCHORS.ANCHOR_RIGHT
    tip:ClearAllPoints()
    tip:SetPoint(spec[1], owner, spec[2], spec[3], spec[4])
    tip:Show()
end

---@param text? string|fun(): string?
---@return string?
local function ResolveText(text)
    if type(text) == "function" then
        return text()
    end
    return text
end

---@param owner table
---@param title string
---@param desc? string|fun(): string? A function runs at each show. A function that gives nil shows no tooltip
---@param anchor? string
---@param titled? boolean GameTooltip shows the title in the title color and the description in the text color
local function ShowTooltip(owner, title, desc, anchor, titled)
    if type(desc) == "function" then
        desc = desc()
        if desc == nil then
            return
        end
    end
    if Theme.ownTooltip and IsOnOptionsSurface(owner) then
        ShowOwnTooltip(owner, title, desc, anchor)
        return
    end
    local titleColor = titled and Theme.title or GAME_TOOLTIP_TITLE
    local descColor = titled and Theme.text or GAME_TOOLTIP_DESC
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
    GameTooltip:SetText(title, titleColor[1], titleColor[2], titleColor[3])
    if desc then
        GameTooltip:AddLine(desc, descColor[1], descColor[2], descColor[3], true)
    end
    GameTooltip:Show()
end

local function HideTooltip()
    if ownTooltip then
        ownTooltip:Hide()
    end
    GameTooltip:Hide()
end

---Replaces the OnEnter and OnLeave scripts of the widget.
local function SetupTooltip(widget, tooltipTitle, tooltipDesc, anchor)
    widget:SetScript("OnEnter", function(self)
        ShowTooltip(self, tooltipTitle, tooltipDesc, anchor)
    end)
    widget:SetScript("OnLeave", HideTooltip)
end

BR.ShowTooltip = ShowTooltip
BR.HideTooltip = HideTooltip

---Hide the GameTooltip of one owner. A frame that hides under the cursor sends no OnLeave.
---@param owner Frame
function BR.HideTooltipOf(owner)
    if GameTooltip:IsOwned(owner) then
        GameTooltip:Hide()
    end
end

---A GameTooltip that a frame outside the options UI owns stays.
function BR.HideOptionsTooltip()
    if ownTooltip then
        ownTooltip:Hide()
    end
    if IsOnOptionsSurface(GameTooltip:GetOwner()) then
        GameTooltip:Hide()
    end
end
BR.SetupTooltip = SetupTooltip

---Show the tooltip on hover over a label, which takes no mouse itself.
---@param parent Frame
---@param label FontString
---@param tooltip TooltipText
function Components.LabelTooltip(parent, label, tooltip)
    local hover = CreateFrame("Frame", nil, parent)
    hover:SetAllPoints(label)
    hover:EnableMouse(true)
    SetupTooltip(hover, tooltip.title, tooltip.desc, "ANCHOR_TOP")
end

---A one-line text whose tooltip shows the whole text while it is cut, and the extra tooltip lines.
---@param parent Frame
---@param font string
---@return FontString text
---@return fun(tip?: string) setTip Sets the extra tooltip lines, which show also while the text is whole
function Components.TruncatingText(parent, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    local tip ---@type string?
    local hit = CreateFrame("Frame", nil, parent)
    hit:SetAllPoints(text)
    hit:EnableMouse(true)
    hit:SetScript("OnEnter", function()
        if tip or text:IsTruncated() then
            ShowTooltip(hit, text:GetText(), tip, "ANCHOR_TOP")
        end
    end)
    hit:SetScript("OnLeave", HideTooltip)
    return text, function(value)
        tip = value
    end
end

---A small speaker button that plays the current sound.
---@param parent Frame
---@param getFile fun(): string|number|nil The sound file to play, nil plays nothing
---@return Button button
function Components.SoundPreviewButton(parent, getFile)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(16, 16)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetAtlas("chatframe-button-icon-voicechat")
    icon:SetVertexColor(0.72, 0.72, 0.76)

    button:SetScript("OnEnter", function(self)
        icon:SetVertexColor(1, 1, 1)
        ShowTooltip(self, L["Options.Sound.Preview"], nil, "ANCHOR_RIGHT")
    end)
    button:SetScript("OnLeave", function()
        icon:SetVertexColor(0.72, 0.72, 0.76)
        HideTooltip()
    end)
    button:SetScript("OnClick", function()
        local file = getFile()
        if file then
            PlaySoundFile(file, "Master")
        end
    end)

    return button
end

---@param reason string|fun(): string
---@return string
local function ResolveDisabledReason(reason)
    if type(reason) == "function" then
        return reason()
    end
    return reason
end

---The title of the disabled reason: the name of the control, or a generic title for a control with no name.
---@param name? string
---@return string
local function ReasonTitle(name)
    if name and name ~= "" then
        return name
    end
    return L["Component.DisabledReason.Title"]
end

---The name of a control: its tooltip title, else its name, else its label.
---@param config { tooltip?: (TooltipText|fun(): TooltipText), label?: string, name?: string }
---@return string?
local function ControlName(config)
    local tooltip = config.tooltip
    if type(tooltip) == "function" then
        tooltip = tooltip()
    end
    return tooltip and tooltip.title or config.name or config.label
end

---Shows the reason on hover while the control is disabled.
---@param holder Frame
---@param isEnabledFn fun(): boolean The same predicate that drives the enabled state of the control
---@param reason string|fun(): string Why the control is disabled and where to change that
---@param name? string The name of the control
local function AttachDisabledReason(holder, isEnabledFn, reason, name)
    local title = ReasonTitle(name)
    -- The tooltip anchors to the holder, so it stays still while the cursor crosses the parts.
    local reasonShown = false
    local function showReason()
        if isEnabledFn() then
            return
        end
        ShowTooltip(holder, title, ResolveDisabledReason(reason), "ANCHOR_TOP")
        reasonShown = true
    end
    -- The control can turn enabled while the reason shows, so the hide does not ask isEnabledFn.
    local function hideReason()
        if reasonShown then
            reasonShown = false
            HideTooltip()
        end
    end

    holder:EnableMouse(true)
    holder:HookScript("OnEnter", showReason)
    holder:HookScript("OnLeave", hideReason)

    -- A part that takes the mouse (a value box, a slider thumb, a label with its
    -- own tooltip) hides the holder from the cursor. Its own tooltip runs first,
    -- then this hook replaces it with the reason while the control is disabled.
    local function hookParts(frame)
        for _, child in ipairs({ frame:GetChildren() }) do
            if child:IsMouseEnabled() then
                child:HookScript("OnEnter", showReason)
                child:HookScript("OnLeave", hideReason)
            end
            hookParts(child)
        end
        for _, region in ipairs({ frame:GetRegions() }) do
            if region.IsMouseEnabled and region.HookScript and region:IsMouseEnabled() then
                region:HookScript("OnEnter", showReason)
                region:HookScript("OnLeave", hideReason)
            end
        end
    end
    hookParts(holder)
end

---Shows a tooltip while the cursor is over the holder or one of the parts that take the mouse.
---@param holder Frame
---@param parts Frame[]
---@param show fun()
local function HookHoverTooltip(holder, parts, show)
    holder:EnableMouse(true)
    holder:HookScript("OnEnter", show)
    holder:HookScript("OnLeave", HideTooltip)
    for _, part in ipairs(parts) do
        part:HookScript("OnEnter", show)
        part:HookScript("OnLeave", HideTooltip)
    end
end

-- ============================================================================
-- BUTTON
-- ============================================================================

---The width of a BR.CreateButton with this text.
---@param text string
---@return number
function Components.ButtonWidth(text)
    return max(MeasureTextWidth(text, "GameFontHighlightSmall") + 16, 60)
end

---@class PanelButton : Button
---@field text FontString
---@field _disabledReason? string|fun(): string
---@field _enabledGetter? fun(): boolean
---@field _registeredForRefresh? true
---@field SetDisabledReason fun(self: PanelButton, reason: string|fun(): string)
---@field BindEnabled fun(self: PanelButton, enabledFn: fun(): boolean)
---@field Refresh fun(self: PanelButton)

---@param parent Frame
---@param text string
---@param onClick? function
---@param tooltip? TooltipText
---@param styles? table<string, LabeledStyle> Theme.button by default
---@return PanelButton
function BR.CreateButton(parent, text, onClick, tooltip, styles)
    styles = styles or Theme.button

    local btn = CreateFrame("Button", nil, parent) --[[@as PanelButton]]
    local surface = CreateSurface(btn)
    local btnText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btnText:SetPoint("CENTER", 0, 0)
    btnText:SetText(text)
    btn.text = btnText

    btn:SetSize(Components.ButtonWidth(text), 22)

    local isEnabled = true
    local isPressed = false
    local isHovered = false

    local function UpdateVisual()
        PaintStyled(surface, btnText, styles[PressState(isEnabled, isPressed, isHovered)])
    end

    UpdateVisual()

    btn:SetScript("OnEnter", function()
        isHovered = true
        UpdateVisual()
        if not isEnabled and btn._disabledReason then
            ShowTooltip(btn, ReasonTitle(text), ResolveDisabledReason(btn._disabledReason), "ANCHOR_TOP")
        elseif tooltip then
            ShowTooltip(btn, tooltip.title, tooltip.desc, "ANCHOR_TOP")
        end
    end)

    btn:SetScript("OnLeave", function()
        isHovered = false
        isPressed = false
        UpdateVisual()
        if tooltip or btn._disabledReason then
            HideTooltip()
        end
    end)

    btn:SetScript("OnMouseDown", function()
        if isEnabled then
            isPressed = true
            UpdateVisual()
        end
    end)

    btn:SetScript("OnMouseUp", function()
        isPressed = false
        UpdateVisual()
    end)

    -- A click can hide the button under the cursor, and then OnLeave does not fire.
    btn:HookScript("OnHide", function()
        isHovered, isPressed = false, false
        UpdateVisual()
    end)

    btn:SetScript("OnClick", function()
        if isEnabled and onClick then
            onClick(btn)
        end
    end)

    function btn:SetText(newText)
        btnText:SetText(newText)
        local newWidth = btnText:GetStringWidth()
        self:SetSize(max(newWidth + 16, 60), 22)
    end

    function btn:GetText()
        return btnText:GetText()
    end

    function btn:SetEnabled(enabled)
        isEnabled = enabled
        if enabled then
            self:Enable()
        else
            self:Disable()
        end
        -- A disabled button can miss OnLeave, so the hover and press flags can go stale.
        isHovered = enabled and self:IsMouseOver()
        isPressed = isPressed and isHovered
        UpdateVisual()
    end

    -- A disabled Button fires no OnEnter without motion scripts while disabled.
    ---@param reason string|fun(): string Why the button is disabled and where to change that
    function btn:SetDisabledReason(reason)
        btn._disabledReason = reason
        btn:SetMotionScriptsWhileDisabled(true)
    end

    -- Components.RefreshAll() applies enabledFn again.
    function btn:BindEnabled(enabledFn)
        btn._enabledGetter = enabledFn
        btn:SetEnabled(enabledFn() and true or false)
        if not btn._registeredForRefresh then
            btn._registeredForRefresh = true
            tinsert(RefreshableComponents, btn)
        end
    end

    function btn:Refresh()
        if btn._enabledGetter then
            btn:SetEnabled(btn._enabledGetter() and true or false)
        end
    end

    return btn
end

-- ============================================================================
-- ARROW BUTTON
-- ============================================================================

local CHEVRON_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\chevron.tga"
---@alias ArrowDirection "left"|"right"|"up"|"down"
-- The chevron texture points right.
---@type table<ArrowDirection, number>
local CHEVRON_ROTATION = { left = math.pi, right = 0, up = math.rad(90), down = math.rad(-90) }
local CHEVRON_INLINE = 10
local CHEVRON_FIELD = 12
Components.CHEVRON_INLINE = CHEVRON_INLINE
Components.CHEVRON_FIELD = CHEVRON_FIELD

---The chevron glyph in white. The caller places it and tints it with SetVertexColor.
---@param parent Frame
---@param size number
---@param direction ArrowDirection
---@param layer? DrawLayer Default: OVERLAY
---@return Texture
function Components.Chevron(parent, size, direction, layer)
    local glyph = parent:CreateTexture(nil, layer or "OVERLAY")
    glyph:SetSize(size, size)
    glyph:SetTexture(CHEVRON_TEXTURE)
    glyph:SetRotation(CHEVRON_ROTATION[direction])
    return glyph
end

---@class ArrowButtonConfig : ComponentConfig
---@field direction ArrowDirection
---@field label string Titles the hover tooltip and the tooltip of the disabled reason
---@field onClick fun()

---@class ReasonButton : Button
---@field SetDisabledReason fun(self: ReasonButton, reason: string|fun(): string)

---@class ArrowButton : ReasonButton

---Wire the hover paint, the tooltip and the disabled reason of a button that paints in UpdateVisual.
---@param btn ReasonButton
---@param config ComponentConfig
---@param UpdateVisual fun()
---@param tooltip? TooltipText
local function WireButtonHover(btn, config, UpdateVisual, tooltip)
    local disabledReason ---@type (string|fun(): string)?
    -- A disabled Button fires no OnEnter without motion scripts while disabled.
    ---@param reason string|fun(): string Why the button is disabled and where to change that
    function btn:SetDisabledReason(reason)
        disabledReason = reason
        btn:SetMotionScriptsWhileDisabled(true)
    end
    if config.disabledReason then
        btn:SetDisabledReason(config.disabledReason)
    end

    local function showTooltip()
        if disabledReason and not btn:IsEnabled() then
            ShowTooltip(btn, ReasonTitle(ControlName(config)), ResolveDisabledReason(disabledReason), "ANCHOR_TOP")
        elseif tooltip then
            ShowTooltip(btn, tooltip.title, tooltip.desc, "ANCHOR_TOP")
        end
    end
    btn:SetScript("OnEnter", function()
        UpdateVisual()
        showTooltip()
    end)
    btn:SetScript("OnLeave", function()
        UpdateVisual()
        HideTooltip()
    end)
    btn:SetScript("OnEnable", UpdateVisual)
    btn:SetScript("OnDisable", UpdateVisual)
    -- A button can hide under the cursor and show away from it, and then OnLeave does not fire.
    btn:HookScript("OnShow", UpdateVisual)
end

---@class GlyphButtonStyles
---@field normal LabeledStyle
---@field hover LabeledStyle
---@field pressed? LabeledStyle nil = a press keeps the hover style
---@field disabled LabeledStyle

---Paint a ghost button that shows one glyph: the surface, and the glyph in the text color of the state.
---@param btn ReasonButton
---@param glyph Texture A white texture
---@param styles GlyphButtonStyles
---@param config ComponentConfig
---@param tooltip? TooltipText
local function WireGlyphButton(btn, glyph, styles, config, tooltip)
    local surface = CreateSurface(btn)
    local isPressed = false

    local function UpdateVisual()
        local style = styles.normal
        if not btn:IsEnabled() then
            style = styles.disabled
        elseif btn:IsMouseOver() then
            local pressed = styles.pressed
            style = isPressed and pressed or styles.hover
        end
        PaintSurface(surface, style)
        SetVertexColor(glyph, style.text)
        glyph:SetPoint("CENTER", 0, -style.offset)
    end

    WireButtonHover(btn, config, UpdateVisual, tooltip)
    btn:HookScript("OnMouseDown", function()
        isPressed = true
        UpdateVisual()
    end)
    btn:HookScript("OnMouseUp", function()
        isPressed = false
        UpdateVisual()
    end)
    btn:HookScript("OnHide", function()
        isPressed = false
    end)
    UpdateVisual()
end

local ARROW_BUTTON_SIZE = 20

---A ghost button with a chevron, for a step through a list or an order.
---@param parent Frame
---@param config ArrowButtonConfig
---@return ArrowButton
function Components.ArrowButton(parent, config)
    local btn = CreateFrame("Button", nil, parent) --[[@as ArrowButton]]
    btn:SetSize(ARROW_BUTTON_SIZE, ARROW_BUTTON_SIZE)
    local glyph = Components.Chevron(btn, CHEVRON_FIELD, config.direction)
    WireGlyphButton(btn, glyph, Theme.arrowButton, config, { title = config.label })
    local onClick = config.onClick
    btn:SetScript("OnClick", function()
        onClick()
    end)
    return btn
end

-- ============================================================================
-- COORDINATE BUTTON
-- ============================================================================

local PENCIL_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\pencil.tga"

---@class CoordinateButtonConfig : ComponentConfig
---@field label string Titles the hover tooltip
---@field isOpen fun(): boolean True while the editor of the coordinates shows
---@field onClick fun()

---@class CoordinateButton : ReasonButton
---@field Refresh fun(self: CoordinateButton) Call it when the isOpen answer changes
---@field SetCoords fun(self: CoordinateButton, x: number, y: number) Safe to call on every frame

---The coordinates of an object that the player drags on the screen, and a pencil. A click edits them.
---@param parent Frame
---@param config CoordinateButtonConfig
---@return CoordinateButton
function Components.CoordinateButton(parent, config)
    local HEIGHT, PAD, GAP, GLYPH_SIZE = 18, 6, 4, 10
    local styles = Theme.mover.button
    local btn = CreateFrame("Button", nil, parent) --[[@as CoordinateButton]]
    btn:SetHeight(HEIGHT)
    local surface = CreateSurface(btn)
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", PAD, 0)
    local glyph = btn:CreateTexture(nil, "OVERLAY")
    glyph:SetTexture(PENCIL_TEXTURE)
    glyph:SetSize(GLYPH_SIZE, GLYPH_SIZE)
    glyph:SetPoint("RIGHT", -PAD, 0)

    local function UpdateVisual()
        local style = (btn:IsMouseOver() or config.isOpen()) and styles.hover or styles.normal
        PaintSurface(surface, style)
        SetTextColor(text, style.text)
        SetVertexColor(glyph, style.text)
    end
    btn.Refresh = UpdateVisual

    local shownX, shownY ---@type number?, number?
    function btn:SetCoords(x, y)
        if x == shownX and y == shownY then
            return
        end
        shownX, shownY = x, y
        text:SetText(x .. ", " .. y)
        self:SetWidth(PAD + text:GetStringWidth() + GAP + GLYPH_SIZE + PAD)
    end

    WireButtonHover(btn, config, UpdateVisual, { title = config.label })
    btn:SetScript("OnClick", function()
        config.onClick()
    end)
    btn:SetCoords(0, 0)
    UpdateVisual()
    return btn
end

-- ============================================================================
-- ROW HOVER
-- ============================================================================
-- One driver finds the hovered row from the frame under the pointer. So a row turns on no mouse
-- of its children, and a wide child cannot cover the controls beside it.

---@class RowHoverEntry
---@field row Frame
---@field strip Texture
---@field onChange? fun(row: Frame, hovered: boolean)

local GetMouseFoci = GetMouseFoci
local rowHoverEntries = setmetatable({}, { __mode = "k" }) ---@type table<Frame, RowHoverEntry>
local hoveredRow ---@type Frame?
local visibleHoverRows = 0
local hoverDriver = CreateFrame("Frame")
hoverDriver:Hide()

---@param row Frame
---@param hovered boolean
local function PaintRowHover(row, hovered)
    local entry = rowHoverEntries[row]
    if hovered then
        SetColorTexture(entry.strip, Theme.rowHover)
        entry.strip:Show()
    else
        entry.strip:Hide()
    end
    if entry.onChange then
        entry.onChange(row, hovered)
    end
end

---@param row Frame?
local function SetHoveredRow(row)
    if row == hoveredRow then
        return
    end
    local old = hoveredRow
    hoveredRow = row
    if old then
        PaintRowHover(old, false)
    end
    if row then
        PaintRowHover(row, true)
    end
end

hoverDriver:SetScript("OnUpdate", function()
    local foci = GetMouseFoci()
    local frame = foci and foci[1]
    while frame do
        local entry = rowHoverEntries[frame]
        if entry then
            SetHoveredRow(entry.row)
            return
        end
        frame = frame:GetParent()
    end
    SetHoveredRow(nil)
end)

local function OnHoverRowShow()
    visibleHoverRows = visibleHoverRows + 1
    hoverDriver:Show()
end

---@param row Frame
local function OnHoverRowHide(row)
    -- The driver stops with the last visible row, so a hidden row clears its own hover.
    if row == hoveredRow then
        SetHoveredRow(nil)
    end
    visibleHoverRows = visibleHoverRows - 1
    if visibleHoverRows == 0 then
        hoverDriver:Hide()
    end
end

---Paint the list hover strip under a row while the pointer is over the row or one of its children.
---@generic T : Frame
---@param row T
---@param onChange? fun(row: Frame, hovered: boolean) Runs once each time the hover state changes
---@return T
function Components.RowHover(row, onChange)
    local strip = row:CreateTexture(nil, "BACKGROUND")
    strip:SetAllPoints()
    strip:Hide()
    rowHoverEntries[row] = { row = row, strip = strip, onChange = onChange }
    row:EnableMouseMotion(true)
    row:HookScript("OnShow", OnHoverRowShow)
    row:HookScript("OnHide", OnHoverRowHide)
    if row:IsVisible() then
        OnHoverRowShow()
    end
    return row
end

-- ============================================================================
-- TWEEN
-- ============================================================================

local TWEEN_DURATION = 0.13
local tweenByDriver = setmetatable({}, { __mode = "k" }) ---@type table<Frame, PanelTween>

---@class PanelTween
---@field Stop fun(self: PanelTween, finish?: boolean) With finish, runs the last step and onDone

---Run the one motion of the panel: onStep gets the eased progress, 0 to 1, on each frame.
---A new tween on the same driver stops the old one. The tween pauses while the driver hides.
---@param driver Frame Its OnUpdate script belongs to the tween
---@param onStep fun(e: number)
---@param onDone? fun()
---@return PanelTween
function Components.Tween(driver, onStep, onDone)
    local old = tweenByDriver[driver]
    if old then
        old:Stop()
    end
    local tween ---@type PanelTween
    -- An onStep can start a new tween on the driver, and that tween keeps the driver.
    local function Finish()
        if tweenByDriver[driver] ~= tween then
            return
        end
        tweenByDriver[driver] = nil
        driver:SetScript("OnUpdate", nil)
        if onDone then
            onDone()
        end
    end

    tween = {
        Stop = function(self, finish)
            if tweenByDriver[driver] ~= self then
                return
            end
            if finish then
                onStep(1)
                Finish()
            else
                tweenByDriver[driver] = nil
                driver:SetScript("OnUpdate", nil)
            end
        end,
    }
    tweenByDriver[driver] = tween
    local elapsed = 0

    driver:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        local t = min(elapsed / TWEEN_DURATION, 1)
        onStep(1 - (1 - t) * (1 - t))
        if t >= 1 then
            Finish()
        end
    end)
    return tween
end

-- ============================================================================
-- DISCLOSURE
-- ============================================================================

local DISCLOSURE_GAP = 4
---The gap between a label and its inline chevron.
Components.CHEVRON_LABEL_GAP = DISCLOSURE_GAP

---@param textWidth number
---@return number
local function ChevronLabelWidth(textWidth)
    return CHEVRON_INLINE + DISCLOSURE_GAP + ceil(textWidth)
end

---@alias ChevronSide "before"|"after"

---A chevron and a label on a button with no surface, painted from the disclosure tokens.
---@param btn Button
---@param side ChevronSide The side of the label where the chevron sits
---@param isSet? fun(): boolean True while the button shows the set color
---@param idleLabel? RGBA The label color at idle, nil = the idle color of the chevron
---@return Texture glyph
---@return fun(label: string) setLabel Sets the label and fits the button to it
---@return fun() paint
local function BuildChevronLabel(btn, side, isSet, idleLabel)
    local glyph = Components.Chevron(btn, CHEVRON_INLINE, "right")
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if side == "before" then
        glyph:SetPoint("LEFT", 0, 0)
        text:SetPoint("LEFT", glyph, "RIGHT", DISCLOSURE_GAP, 0)
    else
        text:SetPoint("LEFT", 0, 0)
        glyph:SetPoint("LEFT", text, "RIGHT", DISCLOSURE_GAP, 0)
    end

    local function SetLabel(label)
        text:SetText(label)
        btn:SetWidth(ChevronLabelWidth(text:GetStringWidth()))
    end

    local function Paint()
        local tokens = Theme.disclosure
        local c ---@type RGBA?
        if not btn:IsEnabled() then
            c = Theme.textDisabled
        elseif btn:IsMouseOver() then
            c = tokens.hover
        elseif isSet and isSet() then
            c = tokens.set
        end
        SetTextColor(text, c or idleLabel or tokens.idle)
        SetVertexColor(glyph, c or tokens.idle)
    end

    return glyph, SetLabel, Paint
end

---@class DisclosureConfig : ComponentConfig
---@field label string
---@field get fun(): boolean True while the part shows
---@field onToggle fun(open: boolean) The chevron turns at once, unless a motion of the part drives SetProgress
---@field heading? boolean True for a part with a subject of its own. The label takes the title color

---@class Disclosure : ReasonButton
---@field SetProgress fun(self: Disclosure, e: number) Turns the chevron, 0 closed to 1 open, for the motion of the part
---@field Refresh fun(self: Disclosure)

---A chevron before a label, with no surface, that shows or hides a part of the panel.
---@param parent Frame
---@param config DisclosureConfig
---@return Disclosure
function Components.Disclosure(parent, config)
    local btn = CreateFrame("Button", nil, parent) --[[@as Disclosure]]
    btn:SetHeight(22)
    local glyph, setLabel, UpdateVisual =
        BuildChevronLabel(btn, "before", nil, config.heading and Theme.titleText or nil)
    setLabel(config.label)

    local isOpen = false

    function btn:SetProgress(e)
        glyph:SetRotation(CHEVRON_ROTATION.right + (CHEVRON_ROTATION.down - CHEVRON_ROTATION.right) * e)
    end

    local function SetOpen(open)
        isOpen = open
        btn:SetProgress(open and 1 or 0)
    end

    function btn:Refresh()
        SetOpen(config.get())
    end
    btn:Refresh()
    tinsert(RefreshableComponents, btn)

    WireButtonHover(btn, config, UpdateVisual)
    local onToggle = config.onToggle
    btn:SetScript("OnClick", function()
        SetOpen(not isOpen)
        onToggle(isOpen)
    end)
    UpdateVisual()
    return btn
end

---@class TextLinkConfig : ComponentConfig, MarkConfig
---@field text fun(): string Read at build and on Refresh()
---@field isSet? fun(): boolean True while the settings behind the link hold a value. The link then shows the set color
---@field onClick fun(link: TextLink)
---@field enabled? fun(): boolean
---@field shown? fun(): boolean Read at build and on Refresh()
---@field tooltip? TooltipText

---@class TextLink : ReasonButton, ComponentHolder
---@field Refresh fun(self: TextLink)

---The width of a Components.TextLink with this text.
---@param text string
---@return number
function Components.TextLinkWidth(text)
    return ChevronLabelWidth(MeasureTextWidth(text, "GameFontHighlightSmall"))
end

---A text with a right chevron after it, with no surface, that opens settings elsewhere.
---@param parent Frame
---@param config TextLinkConfig
---@return TextLink
function Components.TextLink(parent, config)
    local btn = CreateFrame("Button", nil, parent) --[[@as TextLink]]
    btn:SetHeight(20)
    local _, setLabel, UpdateVisual = BuildChevronLabel(btn, "after", config.isSet)

    function btn:Refresh()
        setLabel(config.text())
        if config.enabled then
            btn:SetEnabled(config.enabled())
        end
        if config.shown then
            btn:SetShown(config.shown())
        end
        UpdateVisual()
    end
    btn:Refresh()
    tinsert(RefreshableComponents, btn)

    WireButtonHover(btn, config, UpdateVisual, config.tooltip)
    local onClick = config.onClick
    btn:SetScript("OnClick", function()
        onClick(btn)
    end)
    Components.AttachMark(btn, config)
    return btn
end

local CLEAR_GLYPH_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\clear.tga"
local CLOSE_SIZE = 22
local CLOSE_GLYPH_SIZE = 10
local CLOSE_INSET = 5

---The close button, unplaced. UIPanelCloseButton does not match the addon chrome.
---@param parent Frame
---@param onClick function
---@param styles? GlyphButtonStyles Theme.closeButton by default
---@param tooltip? TooltipText
---@return ReasonButton button
function BR.CreateCloseButton(parent, onClick, styles, tooltip)
    local btn = CreateFrame("Button", nil, parent) --[[@as ReasonButton]]
    btn:SetSize(CLOSE_SIZE, CLOSE_SIZE)
    local glyph = btn:CreateTexture(nil, "OVERLAY")
    glyph:SetTexture(CLEAR_GLYPH_TEXTURE)
    glyph:SetSize(CLOSE_GLYPH_SIZE, CLOSE_GLYPH_SIZE)
    WireGlyphButton(btn, glyph, styles or Theme.closeButton, {}, tooltip)
    btn:SetScript("OnClick", function()
        onClick(btn)
    end)
    return btn
end

---The close button of every panel and dialog.
---The button centers in a square of the band height at the top right corner of the parent.
---@param parent BandedFrame
---@param onClick? function defaults to parent:Hide()
---@return ReasonButton button
function BR.AddCloseButton(parent, onClick)
    local btn = BR.CreateCloseButton(parent, onClick or function()
        parent:Hide()
    end)
    local band = parent.bandHeight
    local inset = band and (band - CLOSE_SIZE) / 2 or CLOSE_INSET
    btn:SetPoint("TOPRIGHT", -inset, -inset)
    return btn
end

---@type Frame[] The popups that close on Escape, in the order of their last show. Some are hidden now.
local popups = {}
---@type table<Frame, fun(frame: Frame)>
local closePopup = {}

---Close the popup that opened last.
---@return boolean closed false when no popup shows
function BR.CloseTopPopup()
    for i = #popups, 1, -1 do
        local popup = popups[i]
        if popup:IsVisible() then
            closePopup[popup](popup)
            return true
        end
    end
    return false
end

---Close the frame on Escape, and pass every other key to the game.
---A keyboard frame swallows every key until it sets propagation, which combat forbids.
---So a frame that shows in combat takes no keys until it shows again.
---@param frame Frame
---@param onEscape? fun(frame: Frame) defaults to frame:Hide()
function BR.CloseOnEscape(frame, onEscape)
    closePopup[frame] = onEscape or frame.Hide
    frame:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then
            return
        end
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            closePopup[self](self)
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
    local function TakeKeys(self)
        tDeleteItem(popups, self)
        tinsert(popups, self)
        local canPropagate = not InCombatLockdown()
        self:EnableKeyboard(canPropagate)
        if canPropagate then
            self:SetPropagateKeyboardInput(true)
        end
    end
    frame:HookScript("OnShow", TakeKeys)
    -- A frame that is created shown gets no OnShow on its first Show.
    TakeKeys(frame)
end

---@class ComponentConfig
---@field disabledReason? string|fun(): string Shown on hover while the control is disabled: why, and where to change it
---@class SliderConfig : ComponentConfig, MarkConfig
---@field label string
---@field min number
---@field max number
---@field step? number
---@field value? number Deprecated, use get
---@field get? fun(): number Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field unit? string Shown after the number, for example "px"
---@field formatValue? fun(val: number): string Overrides unit
---@field onChange fun(val: number)
---@field tooltip? TooltipText
---@field labelWidth? number
---@field sliderWidth? number
---@field width? number The most width of the holder. The track shrinks to fit it, down to SLIDER_MIN_TRACK

---@class OverrideState
---@field isOwn fun(): boolean True while the scope stores its own value
---@field reset fun() Removes the own value, so that the scope follows a wider one again
---@field values? fun(): string? The own values of the unit in the words of its control, for the reset tooltip
---@field follows? fun(): string What a reset gives, in a sentence for the reset tooltip
---@field settle? fun() Removes the own value while each value of the unit equals the value of the wider scope

---The value of a unit as its control shows it. With `own`, only the parts whose keys `own` accepts,
---or "" when it accepts none.
---@alias CascadeFormat fun(read: CascadeRead, own?: CascadeOwn): string

---The value of a key in the scope.
---@alias CascadeRead fun(key: string): any

---True for a key that the scope stores.
---@alias CascadeOwn fun(key: string): boolean

---True while the unit in the scope shows the value of the wider scope.
---@alias CascadeEqual fun(read: CascadeRead, wider: CascadeRead): boolean

---@class MarkConfig
---@field override? OverrideState The control edits a value that its scope can inherit
---@field name? string The name of the control, where its label shows more than the name. Default: the label

local SWATCH_FORMAT = "|TInterface\\Buttons\\WHITE8X8:10:10:0:0:8:8:0:8:0:8:%d:%d:%d|t"

---A color as an inline swatch, for a line of text. An alpha below 1 follows as a percent.
---@param color number[] RGB
---@param alpha? number
---@return string
function Components.FormatColor(color, alpha)
    local r, g, b = floor(color[1] * 255 + 0.5), floor(color[2] * 255 + 0.5), floor(color[3] * 255 + 0.5)
    local text = SWATCH_FORMAT:format(r, g, b)
    if alpha and alpha < 1 then
        text = text .. " " .. floor(alpha * 100 + 0.5) .. "%"
    end
    return text
end

local RESET_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\reset.tga"
local DOT_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\dot.tga"
local RESET_SIZE = 12

---A round dot in a theme color. The caller places it.
---@param parent Frame
---@param size number
---@param color number[] A color token of BR.Theme
---@param layer? DrawLayer Default: ARTWORK
---@return Texture texture
function Components.Dot(parent, size, color, layer)
    local dot = parent:CreateTexture(nil, layer or "ARTWORK")
    dot:SetSize(size, size)
    dot:SetTexture(DOT_TEXTURE)
    SetVertexColor(dot, color)
    return dot
end

---@class ResetButtonLook
---@field dot? { size: number, color: number[] } Shown at rest in place of the glyph, which then shows only on hover
---@field hover? number[] The glyph color on hover. Default: Theme.cell.resetHover

---A button with the reset glyph: a circular arrow that lights up on hover.
---@param parent Frame
---@param size number
---@param title string Tooltip title
---@param desc? string|fun(): string Tooltip text. A function runs at each show
---@param onClick fun()
---@param onLeave? fun() Runs after the button restores its idle look
---@param look? ResetButtonLook
---@return Button button
function Components.ResetButton(parent, size, title, desc, onClick, onLeave, look)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    local glyph = button:CreateTexture(nil, "ARTWORK")
    glyph:SetTexture(RESET_TEXTURE)
    glyph:SetAllPoints()
    local hover = look and look.hover or Theme.cell.resetHover
    local dotLook = look and look.dot
    local dot
    if dotLook then
        dot = Components.Dot(button, dotLook.size, dotLook.color)
        dot:SetPoint("CENTER")
    end
    local function paint(c)
        SetVertexColor(glyph, c)
    end
    local function rest()
        if dot then
            dot:Show()
            glyph:Hide()
        else
            paint(Theme.cell.reset)
        end
    end
    rest()
    button:SetScript("OnEnter", function(self)
        if dot then
            dot:Hide()
            glyph:Show()
        end
        paint(hover)
        ShowTooltip(self, title, desc, "ANCHOR_TOP")
    end)
    button:SetScript("OnLeave", function()
        rest()
        HideTooltip()
        if onLeave then
            onLeave()
        end
    end)
    if dot then
        button:SetScript("OnShow", rest)
    end
    button:SetScript("OnClick", function()
        HideTooltip()
        if dot then
            rest()
        end
        onClick()
    end)
    return button
end

---@class HolderMark
---@field state OverrideState
---@field mark Button

local holderMarks = setmetatable({}, { __mode = "k" }) ---@type table<Frame, HolderMark>

---@param entry HolderMark
local function PaintMark(entry)
    entry.mark:SetShown(entry.state.isOwn())
end

---A control mark in a section of a marked VerticalLayout.
---@class SectionMark
---@field state OverrideState
---@field holder Frame

---Mark a control that edits a cascading value in a scope that inherits: a dot in the gutter left of
---the control while the scope stores its own value. On hover the dot turns into the reset glyph, and
---a click resets the value. The caller reserves the gutter, for example with a marked VerticalLayout.
---@param holder ComponentHolder Its name is vertically centered
---@param config MarkConfig
---@param anchor? Frame The frame whose left edge the gutter precedes. Default: holder
function Components.AttachMark(holder, config, anchor)
    local state = config.override
    if not state then
        return
    end
    local follows, values = state.follows, state.values
    local function desc()
        local lines = {}
        if follows then
            lines[#lines + 1] = follows()
        end
        local own = values and values()
        if own then
            lines[#lines + 1] = L["Override.Mark.OwnValues"]:format(own)
        end
        return table.concat(lines, "\n\n")
    end
    local style = Theme.overrideMark
    local mark = Components.ResetButton(holder, RESET_SIZE, L["Override.Mark"], desc, function()
        WriteFrom(holder, state.reset)
        Components.RefreshAll()
    end, nil, { dot = { size = style.dotSize, color = style.dot }, hover = style.glyph })
    -- Above the sibling holders of a row, whose mouse area can cover the gutter.
    mark:SetFrameLevel(holder:GetFrameLevel() + 5)
    mark:SetPoint("CENTER", anchor or holder, "LEFT", -MARK_GUTTER / 2, 0)
    local entry = { state = state, mark = mark }
    holderMarks[holder] = entry

    local refresh = holder.Refresh
    function holder:Refresh()
        if refresh then
            refresh(self)
        end
        PaintMark(entry)
    end
    PaintMark(entry)
end

---@class FollowCount : Button
---@field Refresh fun(self: FollowCount)

local followCounts = {} ---@type table<FollowCount, true>

---@class FollowCountConfig
---@field count fun(): number The own units. The control hides at 0
---@field label fun(count: number): string The text at rest
---@field follow fun(): string The text on hover, which names what a click does
---@field desc fun(): string The tooltip text
---@field onClick fun() Writes the settings. The control then refreshes every component

---A count of own values, after a dot. On hover the dot turns into the reset glyph and the text names
---the click. The caller anchors its right edge.
---@param parent Frame
---@param config FollowCountConfig
---@return FollowCount
function Components.FollowCount(parent, config)
    local style = Theme.overrideMark
    local button = CreateFrame("Button", nil, parent) --[[@as FollowCount]]
    local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("RIGHT")
    text:SetWordWrap(false)
    BR.ApplyNoteColor(text)
    local glyph = button:CreateTexture(nil, "ARTWORK")
    glyph:SetTexture(RESET_TEXTURE)
    glyph:SetSize(RESET_SIZE, RESET_SIZE)
    SetVertexColor(glyph, style.glyph)
    glyph:SetPoint("LEFT")
    local dot = Components.Dot(button, style.dotSize, style.dot)
    dot:SetPoint("CENTER", glyph)

    local hovered = false
    local function Paint()
        local count = config.count()
        button:SetShown(count > 0)
        if count == 0 then
            return
        end
        text:SetText(hovered and config.follow() or config.label(count))
        glyph:SetShown(hovered)
        dot:SetShown(not hovered)
        button:SetSize(RESET_SIZE + 4 + ceil(text:GetStringWidth()), max(RESET_SIZE, ceil(text:GetStringHeight())))
    end
    button:SetScript("OnEnter", function(self)
        hovered = true
        Paint()
        ShowTooltip(self, config.follow(), config.desc, "ANCHOR_TOP")
    end)
    button:SetScript("OnLeave", function()
        hovered = false
        Paint()
        HideTooltip()
    end)
    -- The button hides under the cursor after a click, and then OnLeave does not fire.
    button:SetScript("OnShow", function()
        if hovered and not button:IsMouseOver() then
            hovered = false
            Paint()
        end
    end)
    button:SetScript("OnClick", function()
        HideTooltip()
        hovered = false
        WriteFrom(button, config.onClick)
        Components.RefreshAll()
    end)

    button.Refresh = Paint
    tinsert(RefreshableComponents, button)
    followCounts[button] = true
    Paint()
    return button
end

local settling = false

---After an edit through a marked control, a unit that equals the wider scope follows it again.
local function SettleEditedUnit()
    local frame = activeHolder
    local entry = frame and holderMarks[frame]
    while frame and not entry do
        frame = frame:GetParent()
        entry = frame and holderMarks[frame]
    end
    local settle = entry and entry.state.settle
    if not settle or settling then
        return
    end
    settling = true
    local ok, err = xpcall(settle, WithTraceback)
    settling = false
    if not ok then
        error(err, 0)
    end
end

-- A value can become own or inherited through a write in another control.
BR.CallbackRegistry:RegisterCallback("SettingChanged", function()
    SettleEditedUnit()
    for _, entry in pairs(holderMarks) do
        PaintMark(entry)
    end
    -- A hidden scope refreshes its counts when it shows, through RefreshAll.
    for count in pairs(followCounts) do
        if count:GetParent():IsVisible() then
            count:Refresh()
        end
    end
end)

local panelEditBoxes = nil ---@type EditBox[]?

---@class EditBoxContainer : Frame
---@field SetBoxEnabled fun(self: EditBoxContainer, enabled: boolean)
---@field IsBoxEnabled fun(self: EditBoxContainer): boolean
---@field SetBoxTextColor fun(self: EditBoxContainer, color: RGBA?)

---@param container EditBoxContainer
---@param editBox EditBox
local function DecorateEditBox(container, editBox)
    local styles = Theme.editBox
    local surface = CreateSurface(container)
    local ring = CreateRing(container, "BACKGROUND", -4, 1, true)
    local isHovered, isFocused, isEnabled = false, false, true
    local textColor

    local function Paint()
        local style = styles.normal
        if not isEnabled then
            style = styles.disabled
        elseif isFocused then
            style = styles.focus
        elseif isHovered then
            style = styles.hover
        end
        PaintSurface(surface, style)
        PaintRing(ring, style.ring)
        local text = isEnabled and textColor or style.text
        SetTextColor(editBox, text)
    end

    -- The container gets OnEnter only when it takes the mouse, as a text area holder does.
    local function OnEnter()
        isHovered = true
        Paint()
    end
    local function OnLeave()
        isHovered = false
        Paint()
    end
    editBox:HookScript("OnEnter", OnEnter)
    editBox:HookScript("OnLeave", OnLeave)
    container:HookScript("OnEnter", OnEnter)
    container:HookScript("OnLeave", OnLeave)
    editBox:HookScript("OnEditFocusGained", function()
        isFocused = true
        Paint()
    end)
    editBox:HookScript("OnEditFocusLost", function()
        isFocused = false
        Paint()
    end)
    local cursor = styles.cursor
    if cursor and editBox.SetCursorColor then
        editBox:SetCursorColor(cursor[1], cursor[2], cursor[3])
    end

    function container:SetBoxEnabled(enabled)
        isEnabled = enabled
        Paint()
    end
    function container:IsBoxEnabled()
        return isEnabled
    end
    function container:SetBoxTextColor(color)
        textColor = color
        Paint()
    end
    Paint()
end

---Wrap an EditBox in a themed container. Caller must set size and position on the returned container.
---@param editBox EditBox
---@return EditBoxContainer container
local function StyleEditBox(editBox)
    local container = CreateFrame("Frame", nil, editBox:GetParent()) --[[@as EditBoxContainer]]
    editBox:SetParent(container)
    -- The edit box exists before its container, so SetParent leaves the two on one frame level.
    -- At a tie, the client does not define which frame takes the click or draws on top.
    editBox:SetFrameLevel(container:GetFrameLevel() + 1)
    editBox:ClearAllPoints()
    editBox:SetPoint("TOPLEFT", 4, -2)
    editBox:SetPoint("BOTTOMRIGHT", -4, 2)
    DecorateEditBox(container, editBox)
    -- The hover hooks turn the mouse of the container on, so it takes the clicks on the margin.
    container:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and container:IsBoxEnabled() then
            editBox:SetFocus()
        end
    end)
    editBox:HookScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    return container
end

BR.StyleEditBox = StyleEditBox

---A styled one-line edit box of the options panel. The panel clears its focus.
---@param parent Frame
---@param font string
---@return EditBox editBox
---@return EditBoxContainer container The caller sizes and places it.
local function PanelEditBox(parent, font)
    local editBox = CreateFrame("EditBox", nil, parent)
    editBox:SetFontObject(font)
    editBox:SetAutoFocus(false)
    if panelEditBoxes then
        tinsert(panelEditBoxes, editBox)
    end
    return editBox, StyleEditBox(editBox)
end

---The track, fill and thumb textures keep their anchors, so the thumb position math holds.
---@return fun(state: "normal"|"hover"|"drag"|"disabled") paint
local function DecorateSlider(trackBg, trackFill, thumbTex)
    local trackEdge = trackBg:GetParent():CreateTexture(nil, "BACKGROUND", nil, -1)
    trackEdge:SetPoint("TOPLEFT", trackBg, "TOPLEFT", -1, 1)
    trackEdge:SetPoint("BOTTOMRIGHT", trackBg, "BOTTOMRIGHT", 1, -1)
    local trackShade = trackBg:GetParent():CreateTexture(nil, "BACKGROUND", nil, 1)
    trackShade:SetPoint("TOPLEFT", trackBg, "TOPLEFT", 0, 0)
    trackShade:SetPoint("TOPRIGHT", trackBg, "TOPRIGHT", 0, 0)
    trackShade:SetHeight(1)

    local fillLine = trackFill:GetParent():CreateTexture(nil, "ARTWORK", nil, 1)
    fillLine:SetPoint("TOPLEFT", trackFill, "TOPLEFT", 0, 0)
    fillLine:SetPoint("TOPRIGHT", trackFill, "TOPRIGHT", 0, 0)
    fillLine:SetHeight(1)

    local knob = thumbTex:GetParent():CreateTexture(nil, "OVERLAY", nil, 1)
    knob:SetPoint("TOPLEFT", 1, -1)
    knob:SetPoint("BOTTOMRIGHT", -1, 1)

    return function(state)
        local s = Theme.slider[state]
        SetColorTexture(trackEdge, s.trackEdge)
        PaintGradient(trackBg, "VERTICAL", s.trackBottom, s.trackTop)
        SetColorTexture(trackShade, s.trackShade)
        PaintGradient(trackFill, "HORIZONTAL", s.fillLeft, s.fillRight)
        SetColorTexture(fillLine, s.fillLine)
        SetColorTexture(thumbTex, s.thumb)
        PaintGradient(knob, "VERTICAL", s.knobBottom, s.knobTop)
    end
end

local SLIDER_MIN_TRACK = 60

---The width of a slider value box.
---@param textWidth number The widest value text
---@return number
local function SliderValueWidth(textWidth)
    return max(40, textWidth + 8)
end

---The width of a Components.Slider holder.
---@param labelWidth number
---@param sliderWidth number
---@param valueWidth number
---@return number
local function SliderHolderWidth(labelWidth, sliderWidth, valueWidth)
    return labelWidth + sliderWidth + valueWidth + 12
end

---@class SliderHolder : ControlHolder
---@field label FontString
---@field slider Frame
---@field valueText FontString
---@field SetValue fun(self: SliderHolder, val: number)
---@field GetValue fun(self: SliderHolder): number

---@param parent Frame
---@param config SliderConfig
---@return SliderHolder
function Components.Slider(parent, config)
    local step = config.step or 1
    local unit = config.unit
    local formatValue = config.formatValue
    local function displayText(val)
        if formatValue then
            return formatValue(val)
        end
        return UnitText(floor(val), unit)
    end
    local TRACK_HEIGHT = 4
    local THUMB_WIDTH = 8
    local THUMB_HEIGHT = 14

    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 70, 0)

    -- At a larger font, a 4-digit value or a "%" suffix overflows the minimum width.
    local minValW = MeasureTextWidth(displayText(config.min or 0), "GameFontHighlightSmall")
    local maxValW = MeasureTextWidth(displayText(config.max or 0), "GameFontHighlightSmall")
    local valueWidth = SliderValueWidth(max(minValW, maxValW))
    local sliderWidth = config.sliderWidth or 100
    if config.width then
        sliderWidth =
            min(sliderWidth, max(SLIDER_MIN_TRACK, config.width - SliderHolderWidth(labelWidth, 0, valueWidth)))
    end

    local holder = CreateFrame("Frame", nil, parent) --[[@as SliderHolder]]
    holder:SetSize(SliderHolderWidth(labelWidth, sliderWidth, valueWidth), 20)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    if config.label then
        label:SetText(config.label)
    end
    holder.label = label
    SetTextColor(label, Theme.text)

    local sliderFrame = CreateFrame("Frame", nil, holder)
    sliderFrame:SetPoint("LEFT", label, "RIGHT", 5, 0)
    sliderFrame:SetSize(sliderWidth, 16)
    holder.slider = sliderFrame

    local trackBg = sliderFrame:CreateTexture(nil, "BACKGROUND")
    trackBg:SetHeight(TRACK_HEIGHT)
    trackBg:SetPoint("LEFT", 0, 0)
    trackBg:SetPoint("RIGHT", 0, 0)
    sliderFrame.trackBg = trackBg

    local trackFill = sliderFrame:CreateTexture(nil, "ARTWORK")
    trackFill:SetHeight(TRACK_HEIGHT)
    trackFill:SetPoint("LEFT", trackBg, "LEFT", 0, 0)
    sliderFrame.trackFill = trackFill

    local thumb = CreateFrame("Button", nil, sliderFrame)
    thumb:SetSize(THUMB_WIDTH, THUMB_HEIGHT)
    thumb:SetPoint("CENTER", trackBg, "LEFT", 0, 0)

    local thumbTex = thumb:CreateTexture(nil, "OVERLAY")
    thumbTex:SetAllPoints()
    thumb.tex = thumbTex

    local currentValue = config.get and config.get() or config.value or config.min
    local isEnabled = true
    local isDragging = false
    local isThumbHovered = false

    local paintSlider = DecorateSlider(trackBg, trackFill, thumbTex)
    local valueColor = Theme.text

    local valueBtn = CreateFrame("Button", nil, holder)
    valueBtn:SetPoint("LEFT", sliderFrame, "RIGHT", 6, 0)
    valueBtn:SetSize(valueWidth, 16)

    local valueText = valueBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetAllPoints()
    valueText:SetWordWrap(false)
    valueText:SetJustifyH("LEFT")
    valueText:SetText(displayText(currentValue))
    holder.valueText = valueText

    local function ValueToPosition(val)
        local range = config.max - config.min
        if range == 0 then
            return 0
        end
        local pct = (val - config.min) / range
        return pct * (sliderWidth - THUMB_WIDTH)
    end

    local function PositionToValue(pos)
        local pct = pos / (sliderWidth - THUMB_WIDTH)
        pct = max(0, min(1, pct))
        local val = config.min + pct * (config.max - config.min)
        -- Steps align to 0, not to min.
        val = floor(val / step + 0.5) * step
        return max(config.min, min(config.max, val))
    end

    local function UpdateThumbPosition()
        local pos = ValueToPosition(currentValue)
        thumb:SetPoint("CENTER", trackBg, "LEFT", pos + THUMB_WIDTH / 2, 0)
        trackFill:SetWidth(max(1, pos + THUMB_WIDTH / 2))
    end

    local function UpdateVisual()
        local state = "normal"
        if not isEnabled then
            state = "disabled"
        elseif isDragging then
            state = "drag"
        elseif isThumbHovered then
            state = "hover"
        end
        paintSlider(state)
        SetTextColor(valueText, isEnabled and isDragging and Theme.slider.valueDrag or valueColor)
        UpdateThumbPosition()
    end

    thumb:SetScript("OnEnter", function()
        isThumbHovered = true
        UpdateVisual()
    end)

    thumb:SetScript("OnLeave", function()
        isThumbHovered = false
        UpdateVisual()
    end)

    -- The track position freezes at the press, so that a layout shift during a drag keeps the value.
    local dragLeft, dragScale = 0, 1
    local function BeginDrag()
        dragScale = sliderFrame:GetEffectiveScale()
        dragLeft = sliderFrame:GetLeft() * dragScale
        isDragging = true
        activeHolder = holder
    end

    local function EndDrag()
        isDragging = false
        if activeHolder == holder then
            activeHolder = nil
        end
        UpdateVisual()
    end

    local function CursorValue()
        local mouseX = GetCursorPosition()
        return PositionToValue((mouseX - dragLeft) / dragScale - THUMB_WIDTH / 2)
    end

    thumb:SetScript("OnMouseDown", function()
        if isEnabled then
            BeginDrag()
            UpdateVisual()
        end
    end)

    thumb:SetScript("OnMouseUp", EndDrag)

    sliderFrame:SetScript("OnUpdate", function()
        if isDragging and isEnabled then
            local newVal = CursorValue()
            if newVal ~= currentValue then
                currentValue = newVal
                valueText:SetText(displayText(currentValue))
                UpdateThumbPosition()
                config.onChange(floor(currentValue))
            end
        end
    end)

    sliderFrame:EnableMouse(true)
    sliderFrame:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and isEnabled then
            BeginDrag()
            currentValue = CursorValue()
            valueText:SetText(displayText(currentValue))
            UpdateVisual()
            config.onChange(floor(currentValue))
        end
    end)

    sliderFrame:SetScript("OnMouseUp", EndDrag)
    -- A hide during a drag sends no mouse up.
    sliderFrame:HookScript("OnHide", EndDrag)

    local editBox, editContainer = PanelEditBox(holder, "GameFontHighlightSmall")
    editContainer:SetSize(max(35, valueWidth), 16)
    editContainer:SetPoint("LEFT", sliderFrame, "RIGHT", 6, 0)
    editContainer:Hide()

    editBox:SetScript("OnEnterPressed", function(self)
        local num = tonumber(self:GetText())
        if num then
            num = max(config.min, min(config.max, num))
            currentValue = num
            valueText:SetText(displayText(currentValue))
            UpdateVisual()
            WriteFrom(holder, config.onChange, floor(currentValue))
        end
        editContainer:Hide()
        valueBtn:Show()
    end)

    editBox:HookScript("OnEscapePressed", function()
        editContainer:Hide()
        valueBtn:Show()
    end)

    editBox:HookScript("OnEditFocusLost", function()
        editContainer:Hide()
        valueBtn:Show()
    end)

    valueBtn:SetScript("OnClick", function()
        valueBtn:Hide()
        editBox:SetText(tostring(floor(currentValue)))
        editContainer:Show()
        editBox:SetFocus()
        editBox:HighlightText()
    end)
    SetupTooltip(valueBtn, L["Component.AdjustValue"], L["Component.AdjustValue.ClickHint"], "ANCHOR_TOP")

    local clickHint = L["Component.AdjustValue.ClickHint"]
    local tooltip = config.tooltip
    if tooltip then
        local title = tooltip.title
        local desc = tooltip.desc
        HookHoverTooltip(holder, { thumb, sliderFrame, valueBtn }, function()
            local text = ResolveText(desc)
            ShowTooltip(holder, title, text and (text .. "\n\n" .. clickHint) or clickHint, "ANCHOR_TOP")
        end)
    else
        local function showHint()
            ShowTooltip(holder, L["Component.AdjustValue"], clickHint, "ANCHOR_TOP")
        end
        thumb:HookScript("OnEnter", showHint)
        thumb:HookScript("OnLeave", HideTooltip)
        sliderFrame:SetScript("OnEnter", showHint)
        sliderFrame:SetScript("OnLeave", HideTooltip)
    end

    UpdateVisual()

    function holder:SetValue(val)
        currentValue = val
        valueText:SetText(displayText(currentValue))
        UpdateVisual()
    end

    function holder:GetValue()
        return currentValue
    end

    function holder:SetEnabled(enabled)
        isEnabled = enabled
        SetLabelEnabled(label, enabled)
        valueColor = enabled and Theme.text or Theme.textDisabled
        UpdateVisual()
    end

    function holder:Refresh()
        if config.get then
            currentValue = config.get()
            valueText:SetText(displayText(currentValue))
            UpdateVisual()
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, ControlName(config))
    end

    Components.AttachMark(holder, config)

    return holder
end

---@class CheckboxCore : Button
---@field checkmark Texture
---@field label? FontString
---@field SetChecked fun(self: CheckboxCore, checked: boolean)
---@field GetChecked fun(self: CheckboxCore): boolean
---@field SetHovered fun(self: CheckboxCore, hovered: boolean)
---@field SetEnabled fun(self: CheckboxCore, enabled: boolean)
---@field IsEnabled fun(self: CheckboxCore): boolean

---@param parent Frame
---@param initialChecked boolean
---@param onChange fun(checked: boolean)
---@return CheckboxCore
local function CreateCheckboxCore(parent, initialChecked, onChange)
    local styles = Theme.checkbox
    local CHECKBOX_SIZE = 16 -- Matches the icon size of Checkbox.

    local cb = CreateFrame("Button", nil, parent) --[[@as CheckboxCore]]
    cb:SetSize(CHECKBOX_SIZE, CHECKBOX_SIZE)
    local surface = CreateSurface(cb)

    local checkmark = cb:CreateTexture(nil, "ARTWORK")
    checkmark:SetPoint("CENTER", 0, 0)
    checkmark:SetSize(CHECKBOX_SIZE + 4, CHECKBOX_SIZE + 4)
    checkmark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    checkmark:Hide()
    cb.checkmark = checkmark

    local isChecked = initialChecked or false
    local isEnabled = true
    local isHovered = false

    local function UpdateVisual()
        local style
        if not isEnabled then
            style = isChecked and styles.disabledChecked or styles.disabled
        elseif isChecked then
            style = isHovered and styles.checkedHover or styles.checked
        else
            style = isHovered and styles.hover or styles.normal
        end
        PaintSurface(surface, style)
        SetVertexColor(checkmark, style.mark)
        checkmark:SetShown(isChecked)
    end

    cb:SetScript("OnEnter", function()
        isHovered = true
        UpdateVisual()
    end)

    cb:SetScript("OnLeave", function()
        isHovered = false
        UpdateVisual()
    end)

    cb:SetScript("OnClick", function()
        if isEnabled then
            isChecked = not isChecked
            UpdateVisual()
            if onChange then
                onChange(isChecked)
            end
        end
    end)

    function cb:SetChecked(checked)
        isChecked = checked
        UpdateVisual()
    end

    function cb:GetChecked()
        return isChecked
    end

    function cb:SetHovered(hovered)
        isHovered = hovered
        UpdateVisual()
    end

    function cb:SetEnabled(enabled)
        isEnabled = enabled
        UpdateVisual()
    end

    function cb:IsEnabled()
        return isEnabled
    end

    UpdateVisual()
    return cb
end

---A fixed width keeps holder.right one column across rows, for widgets that callers anchor there.
---@param holder Frame
---@param config RowConfig
---@return number width
local function SizeRow(holder, config)
    local width = config.holderWidth or 200
    holder:SetSize(width, 20)
    return width
end

---Truncate the label at config.labelWidth. The label also stops at `space`, the width before
---holder.right, where the caller anchors other widgets.
---@param config RowConfig
---@param space number
local function FitRowLabel(label, config, space)
    if config.labelWidth ~= nil then
        label:SetWidth(max(0, min(config.labelWidth, space)))
        label:SetJustifyH("LEFT")
    end
end

local TIP_ICON_SIZE = 14
local TIP_ICON_GAP = 4
---The width that the info icon adds after its label.
Components.TIP_ICON_TRAILING = TIP_ICON_GAP + TIP_ICON_SIZE

---An icon after a text that shows a tooltip on hover.
---@param parent Frame
---@param text FontString The icon sits after it
---@param tooltip TooltipText
---@return Texture icon
function Components.TipIcon(parent, text, tooltip)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(TIP_ICON_SIZE, TIP_ICON_SIZE)
    -- Unlike the QuestNormal glyph, a custom atlas sits above the text row without the -1 offset.
    local customAtlas = tooltip.atlas
    icon:SetAtlas(customAtlas or "QuestNormal")
    icon:SetPoint("LEFT", text, "RIGHT", TIP_ICON_GAP, customAtlas and -1 or 0)

    local button = CreateFrame("Button", nil, parent)
    button:SetSize(TIP_ICON_SIZE, TIP_ICON_SIZE)
    button:SetPoint("CENTER", icon, "CENTER", 0, 0)
    SetupTooltip(button, tooltip.title, tooltip.desc)
    return icon
end

local CHECKBOX_W = 16
local CHECKBOX_ICON_SPACING = 4
local CHECKBOX_LABEL_LEAD = CHECKBOX_ICON_SPACING + 1
---The x where the label of a checkbox with no icons starts.
Components.CHECKBOX_LABEL_X = CHECKBOX_W + CHECKBOX_LABEL_LEAD

local ORDER_NUMBER_GAP = 6
---The width of the gutter at the start of a reorder row, where Components.OrderNumber stands.
Components.ORDER_GUTTER = Components.CHECKBOX_LABEL_X

---The position number of a reorder row, right-aligned in the gutter at the start of the row.
---The caller sets the text.
---@param row Frame
---@return FontString
function Components.OrderNumber(row)
    local number = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(number)
    number:SetPoint("RIGHT", row, "LEFT", Components.ORDER_GUTTER - ORDER_NUMBER_GAP, 0)
    number:SetJustifyH("RIGHT")
    return number
end

---@class CheckboxConfig : ComponentConfig, RowConfig, MarkConfig
---@field label string
---@field checked? boolean Deprecated, use get
---@field get? fun(): boolean Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field shown? fun(): boolean Read at build and on Refresh()
---@field tooltip? TooltipText
---@field onChange fun(checked: boolean)
---@field icons? number[] Texture IDs between the checkbox and the label
---@field infoTooltip? TooltipText Adds an info icon after the label
---@field onRightClick? fun()
---@field labelFont? string Font object name

---@class CheckboxHolder : ControlHolder
---@field checkbox CheckboxCore
---@field label FontString
---@field labelOffset number The x of the label
---@field infoIcon? Texture
---@field SetChecked fun(self: CheckboxHolder, checked: boolean)
---@field GetChecked fun(self: CheckboxHolder): boolean

---@param parent Frame
---@param config CheckboxConfig
---@return CheckboxHolder
function Components.Checkbox(parent, config)
    local initialChecked = config.get and config.get() or config.checked or false

    local ICON_SIZE = 16
    local labelFont = config.labelFont or "GameFontHighlightSmall"

    local holder = CreateFrame("Frame", nil, parent) --[[@as CheckboxHolder]]
    local holderWidth = SizeRow(holder, config)

    local onChange = config.onChange
    local cb = CreateCheckboxCore(holder, initialChecked, onChange and function(checked)
        WriteFrom(holder, onChange, checked)
    end)
    cb:SetPoint("LEFT", 0, 0)
    holder.checkbox = cb

    local lastAnchor = cb ---@type Frame|Texture
    local iconCount = 0
    if config.icons then
        local CreateBuffIcon = BR.CreateBuffIcon
        for _, textureID in ipairs(config.icons) do
            local icon = CreateBuffIcon(holder, ICON_SIZE, textureID)
            icon:SetPoint("LEFT", lastAnchor, "RIGHT", CHECKBOX_ICON_SPACING, 0)
            lastAnchor = icon
            iconCount = iconCount + 1
        end
    end

    local label = holder:CreateFontString(nil, "OVERLAY", labelFont)
    label:SetPoint("LEFT", lastAnchor, "RIGHT", CHECKBOX_LABEL_LEAD, 0)
    label:SetWordWrap(false)
    local labelLeftX = Components.CHECKBOX_LABEL_X + iconCount * (CHECKBOX_ICON_SPACING + ICON_SIZE)
    holder.labelOffset = labelLeftX
    local trailing = config.infoTooltip and Components.TIP_ICON_TRAILING or 0
    FitRowLabel(label, config, holderWidth - labelLeftX - trailing)
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)
    cb.label = label

    local tooltip = config.tooltip
    if tooltip then
        local title = tooltip.title
        local desc = tooltip.desc
        HookHoverTooltip(holder, { cb }, function()
            ShowTooltip(holder, title, desc, "ANCHOR_TOP")
        end)
    end

    if config.infoTooltip then
        holder.infoIcon = Components.TipIcon(holder, label, config.infoTooltip)
    end

    if config.onRightClick then
        local function handleRightClick(_, button)
            if button == "RightButton" then
                config.onRightClick()
            end
        end
        holder:EnableMouse(true)
        holder:SetScript("OnMouseUp", handleRightClick)
        cb:HookScript("OnMouseUp", handleRightClick)
    end

    function holder:SetChecked(checked)
        cb:SetChecked(checked)
    end

    function holder:GetChecked()
        return cb:GetChecked()
    end

    function holder:SetEnabled(enabled)
        cb:SetEnabled(enabled)
        SetLabelEnabled(label, enabled)
    end

    function holder:Refresh()
        if config.get then
            cb:SetChecked(config.get())
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
        if config.shown then
            holder:SetShown(config.shown())
        end
    end

    if config.shown then
        holder:SetShown(config.shown())
    end
    if config.get or config.enabled or config.shown then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, ControlName(config))
    end

    Components.AttachMark(holder, config)

    return holder
end

-- ============================================================================
-- DIMENSION LINK (chain toggle between Width/Height sliders)
-- ============================================================================

local LINK_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\link.tga"
local UNLINK_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\unlink.tga"

---@class DimensionLinkConfig
---@field isLinked fun(): boolean
---@field onLink fun()
---@field onUnlink fun()
---@field enabled? fun(): boolean

---@class DimensionLinkButton : Button
---@field SetEnabled fun(self: DimensionLinkButton, enabled: boolean)
---@field Refresh fun(self: DimensionLinkButton)

---@param parent Frame
---@param config DimensionLinkConfig
---@return DimensionLinkButton
local function DimensionLink(parent, config)
    local colors = Theme.link
    local ICON_SIZE = 16

    local holder = CreateFrame("Button", nil, parent) --[[@as DimensionLinkButton]]
    holder:SetSize(ICON_SIZE, 20)

    local glyph = holder:CreateTexture(nil, "ARTWORK")
    glyph:SetSize(ICON_SIZE, ICON_SIZE)
    glyph:SetPoint("CENTER")

    local isEnabled = true

    local function PaintGlyph(color)
        SetVertexColor(glyph, color)
    end

    local function UpdateVisual()
        local linked = config.isLinked()
        glyph:SetTexture(linked and LINK_TEXTURE or UNLINK_TEXTURE)
        PaintGlyph(isEnabled and (linked and colors.linked or colors.unlinked) or colors.disabled)
    end

    holder:SetScript("OnClick", function()
        if not isEnabled then
            return
        end
        if config.isLinked() then
            config.onUnlink()
        else
            config.onLink()
        end
        UpdateVisual()
    end)

    holder:SetScript("OnEnter", function()
        if isEnabled then
            PaintGlyph(colors.hover)
            local tipText = config.isLinked() and L["DimensionLink.Unlink"] or L["DimensionLink.Link"]
            ShowTooltip(holder, tipText, L["DimensionLink.Desc"], "ANCHOR_TOP")
        end
    end)

    holder:SetScript("OnLeave", function()
        HideTooltip()
        UpdateVisual()
    end)

    function holder:SetEnabled(enabled)
        isEnabled = enabled
        UpdateVisual()
    end

    function holder:Refresh()
        if config.enabled then
            isEnabled = config.enabled()
        end
        UpdateVisual()
    end

    tinsert(RefreshableComponents, holder)

    UpdateVisual()
    return holder
end

---@class ToggleHolder : ControlHolder
---@field label FontString
---@field SetChecked fun(self: ToggleHolder, value: boolean)
---@field GetChecked fun(self: ToggleHolder): boolean

---@param parent Frame
---@param config ToggleConfig
---@return ToggleHolder
function Components.Toggle(parent, config)
    local checked
    if config.get then
        checked = config.get() and true or false
    else
        checked = config.checked or false
    end

    local TRACK_W = 32
    local TRACK_LABEL_GAP = 6

    local holder = CreateFrame("Frame", nil, parent) --[[@as ToggleHolder]]
    local holderWidth = SizeRow(holder, config)

    local track = CreateFrame("Button", nil, holder)
    track:SetSize(TRACK_W, 16)
    track:SetPoint("LEFT", 0, 0)
    local surface = CreateSurface(track)

    local thumb = track:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(12, 12)
    local knobSheen = track:CreateTexture(nil, "OVERLAY", nil, 1)
    knobSheen:SetPoint("TOPLEFT", thumb, "TOPLEFT", 0, 0)
    knobSheen:SetPoint("TOPRIGHT", thumb, "TOPRIGHT", 0, 0)
    knobSheen:SetHeight(1)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", track, "RIGHT", TRACK_LABEL_GAP, 0)
    label:SetWordWrap(false)
    FitRowLabel(label, config, holderWidth - TRACK_W - TRACK_LABEL_GAP)
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)

    local enabled = true
    local hovered = false

    local function UpdateVisual()
        local styles = Theme.toggle
        local style
        if not enabled then
            style = styles.disabled
        elseif checked then
            style = hovered and styles.onHover or styles.on
        else
            style = hovered and styles.offHover or styles.off
        end
        PaintSurface(surface, style)
        PaintGradient(thumb, "VERTICAL", style.knobBottom, style.knobTop)
        SetColorTexture(knobSheen, style.sheen)
        SetLabelEnabled(label, enabled)

        thumb:ClearAllPoints()
        if checked then
            thumb:SetPoint("LEFT", track, "LEFT", 18, 0)
        else
            thumb:SetPoint("LEFT", track, "LEFT", 2, 0)
        end
    end

    track:SetScript("OnClick", function()
        if not enabled then
            return
        end
        checked = not checked
        UpdateVisual()
        if config.onChange then
            WriteFrom(holder, config.onChange, checked)
        end
    end)

    track:SetScript("OnEnter", function()
        hovered = true
        UpdateVisual()
    end)

    track:SetScript("OnLeave", function()
        hovered = false
        UpdateVisual()
    end)

    if config.tooltip then
        local title = config.tooltip.title
        local desc = config.tooltip.desc
        HookHoverTooltip(holder, { track }, function()
            ShowTooltip(holder, title, desc, "ANCHOR_TOP")
        end)
    end

    function holder:SetChecked(value)
        checked = value and true or false
        UpdateVisual()
    end

    function holder:GetChecked()
        return checked
    end

    function holder:SetEnabled(value)
        enabled = value and true or false
        track:EnableMouse(enabled)
        -- A track without mouse input gets no OnLeave, so the hover flag can go stale.
        hovered = enabled and track:IsMouseOver()
        UpdateVisual()
    end

    function holder:Refresh()
        if config.get then
            checked = config.get() and true or false
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
        UpdateVisual()
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, ControlName(config))
    end

    UpdateVisual()

    return holder
end

-- Insets of the label in a dropdown field. The right one leaves room for the arrow.
local DROPDOWN_FIELD = { textLeft = 8, textRight = 20 }
local TITLE_FIELD = { height = 22, arrowGap = 6 }

---@alias DropdownFieldPaint fun(enabled: boolean, open: boolean, hovered: boolean)
---Builds the button of a dropdown. The fit function, if any, sizes the button after each text change.
---@alias DropdownFieldFactory fun(parent: Frame): Button, FontString, DropdownFieldPaint, (fun())?

---A button in the dropdown look: a label, and an arrow on a cap at the right that takes no mouse input.
---@param parent Frame
---@param width number
---@return Button button
---@return FontString text
---@return DropdownFieldPaint paint
local function CreateDropdownField(parent, width)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 22)
    local surface = CreateSurface(button)

    local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", DROPDOWN_FIELD.textLeft, 0)
    text:SetPoint("RIGHT", -DROPDOWN_FIELD.textRight, 0)
    text:SetWordWrap(false)
    text:SetJustifyH("LEFT")

    local cap = CreateFrame("Frame", nil, button)
    cap:SetPoint("TOPRIGHT", -1, -1)
    cap:SetPoint("BOTTOMRIGHT", -1, 1)
    cap:SetWidth(Theme.dropdown.capWidth)
    local capFill = cap:CreateTexture(nil, "BACKGROUND")
    capFill:SetAllPoints()
    local capLine = cap:CreateTexture(nil, "BACKGROUND", nil, 1)
    capLine:SetPoint("TOPLEFT", 0, 0)
    capLine:SetPoint("TOPRIGHT", 0, 0)
    capLine:SetHeight(1)
    local divider = cap:CreateTexture(nil, "BORDER")
    divider:SetPoint("TOPLEFT", 0, 0)
    divider:SetPoint("BOTTOMLEFT", 0, 0)
    divider:SetWidth(1)
    local arrow = Components.Chevron(cap, CHEVRON_FIELD, "down")
    arrow:SetPoint("CENTER", 0, 0)

    return button,
        text,
        function(enabled, open, hovered)
            local styles = Theme.dropdown
            local style = styles.normal
            if not enabled then
                style = styles.disabled
            elseif open then
                style = styles.open
            elseif hovered then
                style = styles.hover
            end
            PaintSurface(surface, style)
            SetColorTexture(divider, style.divider)
            PaintGradient(capFill, "VERTICAL", style.capBottom, style.capTop)
            SetColorTexture(capLine, style.capLine)
            SetVertexColor(arrow, style.arrow)
            SetTextColor(text, style.text)
        end
end

---A button in the title look: the value in the title font and a chevron after it, with no surface.
---The button follows the width of its text.
---@param parent Frame
---@return Button button
---@return FontString text
---@return DropdownFieldPaint paint
---@return fun() fit Sizes the button to its text, after each text change
local function CreateTitleField(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetHeight(TITLE_FIELD.height)

    local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    text:SetPoint("LEFT", 0, 0)
    text:SetWordWrap(false)

    local arrow = Components.Chevron(button, CHEVRON_FIELD, "down")
    arrow:SetPoint("LEFT", text, "RIGHT", TITLE_FIELD.arrowGap, 0)

    return button,
        text,
        function(enabled, open, hovered)
            local tokens = Theme.dropdownTitle
            local textColor, arrowColor = tokens.text, tokens.arrow
            if not enabled then
                textColor, arrowColor = Theme.textDisabled, Theme.textDisabled
            elseif open or hovered then
                textColor, arrowColor = tokens.hover, tokens.hover
            end
            SetTextColor(text, textColor)
            SetVertexColor(arrow, arrowColor)
        end,
        function()
            button:SetWidth(ceil(text:GetStringWidth()) + TITLE_FIELD.arrowGap + CHEVRON_FIELD)
        end
end

---The thumb texture stays the drag handle, so its proportional height and hit area hold.
---@param scrollBar Frame
---@param thumb? Texture
---@return fun()? endDrag Clears the drag paint, for a drag that ends without a mouse up on the bar
local function DecorateScrollbar(scrollBar, thumb)
    local colors = Theme.scrollbar
    local track = scrollBar:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("TOPLEFT", colors.trackInset, 0)
    track:SetPoint("BOTTOMRIGHT", -colors.trackInset, 0)
    PaintGradient(track, "HORIZONTAL", colors.trackLeft, colors.trackRight)
    local frame = CreateFrame("Frame", nil, scrollBar)
    frame:SetAllPoints(track)
    frame:EnableMouse(false)
    PaintRing(CreateRing(frame, "BACKGROUND", 0, 0, true), colors.trackEdge)
    if not thumb then
        return nil
    end

    thumb:SetSize(6, 40)
    local sheen = scrollBar:CreateTexture(nil, "OVERLAY", nil, 7)
    sheen:SetPoint("TOPLEFT", thumb, "TOPLEFT", 0, 0)
    sheen:SetPoint("TOPRIGHT", thumb, "TOPRIGHT", 0, 0)
    sheen:SetHeight(1)
    SetColorTexture(sheen, colors.sheen)

    local isHovered, isDragging = false, false
    local dragColors = colors.drag
    local function Paint()
        local state = colors.normal
        if isDragging and dragColors then
            state = dragColors
        elseif isHovered then
            state = colors.hover
        end
        PaintGradient(thumb, "HORIZONTAL", state.left, state.right)
    end
    scrollBar:HookScript("OnEnter", function()
        isHovered = true
        Paint()
    end)
    scrollBar:HookScript("OnLeave", function()
        isHovered = false
        Paint()
    end)
    scrollBar:HookScript("OnMouseDown", function()
        isDragging = true
        Paint()
    end)
    local function EndDrag()
        isDragging = false
        Paint()
    end
    scrollBar:HookScript("OnMouseUp", EndDrag)
    Paint()
    return EndDrag
end

local function ApplyModernScrollbarStyle(scrollBar)
    if not scrollBar then
        return
    end

    local trackBg = scrollBar.trackBg or scrollBar.Track
    if trackBg then
        trackBg:SetAlpha(0)
    end

    for _, region in pairs({ scrollBar:GetRegions() }) do
        if region:GetObjectType() == "Texture" then
            local name = region:GetName() or ""
            if name:find("Track") or name:find("Border") or name:find("BG") then
                region:SetAlpha(0)
            end
        end
    end

    -- SetupProportionalScrollbar owns the thumb height.
    DecorateScrollbar(scrollBar, scrollBar.ThumbTexture or scrollBar.thumbTexture)

    local scrollUp = scrollBar.ScrollUpButton or scrollBar.scrollUp or _G[scrollBar:GetName() .. "ScrollUpButton"]
    local scrollDown = scrollBar.ScrollDownButton
        or scrollBar.scrollDown
        or _G[scrollBar:GetName() .. "ScrollDownButton"]
    if scrollUp then
        scrollUp:SetAlpha(0)
        scrollUp:SetSize(1, 1)
        scrollUp:EnableMouse(false)
    end
    if scrollDown then
        scrollDown:SetAlpha(0)
        scrollDown:SetSize(1, 1)
        scrollDown:EnableMouse(false)
    end
end

local SCROLLBAR_MIN_THUMB = 24
local SCROLLBAR_MAX_THUMB_RATIO = 0.28

---The thumb height that shows the visible fraction of the content.
---@param trackH number
---@param viewH number
---@param contentH number
---@return number
local function ProportionalThumbHeight(trackH, viewH, contentH)
    local cap = floor(trackH * SCROLLBAR_MAX_THUMB_RATIO)
    local thumbH = min(floor(trackH * viewH / contentH), cap)
    return max(thumbH, min(SCROLLBAR_MIN_THUMB, trackH))
end

local function SetupProportionalScrollbar(scrollFrame, scrollBar)
    local thumb = scrollBar.ThumbTexture or scrollBar.thumbTexture
    local function Update()
        local viewH = scrollFrame:GetHeight() or 0
        local range = scrollFrame:GetVerticalScrollRange() or 0
        if range <= 1 or viewH <= 0 then
            scrollBar:Hide()
            return
        end
        scrollBar:Show()
        if thumb then
            thumb:SetHeight(ProportionalThumbHeight(scrollBar:GetHeight() or viewH, viewH, viewH + range))
        end
    end
    scrollFrame:HookScript("OnScrollRangeChanged", Update)
    scrollFrame:HookScript("OnSizeChanged", Update)
    scrollFrame:HookScript("OnShow", Update)
    Update()
end

-- The width at the right edge of a scroll frame that its scrollbar covers.
local SCROLLBAR_EXTENT = 18
-- The width of the template scrollbar, which the own bar of a menu copies.
local SCROLLBAR_WIDTH = 16

local MENU_ITEM = {
    height = 22,
    padding = 4,
    checkSize = 14,
    checkLeft = 6,
    labelRight = 8,
    dividerHeight = 9,
    dividerInset = 10,
    searchGap = 4,
}
MENU_ITEM.labelLeft = MENU_ITEM.checkLeft + MENU_ITEM.checkSize + 4

---Place the line of a divider row in a menu.
---@param pool Texture[] The lines of the menu, reused across renders
---@param index number
---@param parent Frame
---@param y number The top of the divider row
---@return number y The top of the next row
local function PlaceMenuDivider(pool, index, parent, y)
    local line = pool[index]
    if not line then
        line = parent:CreateTexture(nil, "ARTWORK")
        line:SetHeight(1)
        SetColorTexture(line, Theme.menuItem.divider)
        pool[index] = line
    end
    local lineY = y - floor(MENU_ITEM.dividerHeight / 2)
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", MENU_ITEM.dividerInset, lineY)
    line:SetPoint("TOPRIGHT", -MENU_ITEM.dividerInset, lineY)
    line:Show()
    return y - MENU_ITEM.dividerHeight
end

---@class MenuItem : Button
---@field bg Texture
---@field bar Texture
---@field label FontString
---@field check Texture
---@field idleColor RGBA The label color when the row is not hovered
---@field tooltip? TooltipText
---@field opt? DropdownOption The dropdown option of the row
---@field value? any
---@field onClick? fun() The action of a context menu row
---@field PaintIdle fun(self: MenuItem) Clear the hover paint and color the label with idleColor
---@field PaintHover fun(self: MenuItem)

---@param self MenuItem
local function PaintMenuItemIdle(self)
    self.bg:SetColorTexture(0, 0, 0, 0)
    self.bar:Hide()
    SetTextColor(self.label, self.idleColor)
end

---@param self MenuItem
local function PaintMenuItemHover(self)
    local colors = Theme.menuItem
    PaintGradient(self.bg, "HORIZONTAL", colors.hoverLeft, colors.hoverRight)
    self.bar:Show()
    SetTextColor(self.label, colors.textHover)
end

---Create a row of a popup list. The row paints its hover state, and shows item.tooltip.
---@param parent Frame
---@return MenuItem
local function CreateMenuItem(parent)
    local colors = Theme.menuItem
    local item = CreateFrame("Button", nil, parent) --[[@as MenuItem]]
    item:SetHeight(MENU_ITEM.height)

    local itemBg = item:CreateTexture(nil, "BACKGROUND")
    itemBg:SetAllPoints()
    item.bg = itemBg
    local bar = item:CreateTexture(nil, "BORDER")
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("BOTTOMLEFT", 0, 0)
    bar:SetWidth(2)
    SetColorTexture(bar, colors.bar)
    bar:Hide()
    item.bar = bar

    local check = item:CreateTexture(nil, "ARTWORK")
    check:SetSize(MENU_ITEM.checkSize, MENU_ITEM.checkSize)
    check:SetPoint("LEFT", MENU_ITEM.checkLeft, 0)
    check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    SetVertexColor(check, colors.check)
    item.check = check

    local label = item:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", MENU_ITEM.labelLeft, 0)
    label:SetPoint("RIGHT", -MENU_ITEM.labelRight, 0)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    item.label = label
    item.idleColor = colors.text
    item.PaintIdle = PaintMenuItemIdle
    item.PaintHover = PaintMenuItemHover

    item:SetScript("OnEnter", function()
        if not item:IsEnabled() then
            return
        end
        item:PaintHover()
        local tooltip = item.tooltip
        if tooltip then
            ShowTooltip(item, tooltip.title, tooltip.desc, "ANCHOR_RIGHT")
        end
    end)
    item:SetScript("OnLeave", function()
        item:PaintIdle()
        HideTooltip()
    end)
    return item
end

---Call onClose at a mouse press outside the frame. A press that is down when the frame shows does not count.
---@param frame Frame
---@param isInside fun(): boolean
---@param onClose fun()
local function CloseOnOutsideClick(frame, isInside, onClose)
    local wasMouseDown = false
    local function IsMouseDown()
        return IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
    end
    frame:HookScript("OnShow", function()
        wasMouseDown = IsMouseDown()
    end)
    frame:SetScript("OnUpdate", function()
        local isMouseDown = IsMouseDown()
        if isMouseDown and not wasMouseDown and not isInside() then
            onClose()
        end
        wasMouseDown = isMouseDown
    end)
end

---@type DropdownOption[]
Components.ANCHOR_POINT_OPTIONS = {
    { value = "TOPLEFT", label = L["Options.TextPositions.Zone.TopLeft"] },
    { value = "TOP", label = L["Direction.Top"] },
    { value = "TOPRIGHT", label = L["Options.TextPositions.Zone.TopRight"] },
    { value = "LEFT", label = L["Direction.Left"] },
    { value = "CENTER", label = L["Direction.Center"] },
    { value = "RIGHT", label = L["Direction.Right"] },
    { value = "BOTTOMLEFT", label = L["Options.TextPositions.Zone.BottomLeft"] },
    { value = "BOTTOM", label = L["Direction.Bottom"] },
    { value = "BOTTOMRIGHT", label = L["Options.TextPositions.Zone.BottomRight"] },
}

---The growth directions of a frame, as dropdown options.
---@param withCenter boolean False for a flow layout, which has no centered growth
---@return DropdownOption[]
function Components.DirectionOptions(withCenter)
    local options = { { label = L["Direction.Left"], value = "LEFT" } }
    if withCenter then
        options[#options + 1] = { label = L["Direction.Center"], value = "CENTER" }
    end
    options[#options + 1] = { label = L["Direction.Right"], value = "RIGHT" }
    options[#options + 1] = { label = L["Direction.Up"], value = "UP" }
    options[#options + 1] = { label = L["Direction.Down"], value = "DOWN" }
    return options
end

---The four sides of an icon, as dropdown options.
---@type DropdownOption[]
Components.ICON_SIDE_OPTIONS = {
    { label = L["Direction.Bottom"], value = "BOTTOM" },
    { label = L["Direction.Top"], value = "TOP" },
    { label = L["Direction.Left"], value = "LEFT" },
    { label = L["Direction.Right"], value = "RIGHT" },
}

---The label of the option with the value, or nil if no option has it.
---@param options DropdownEntry[]
---@param value any
---@return string?
function Components.OptionLabel(options, value)
    for _, opt in ipairs(options) do
        if type(opt) == "table" and opt.value == value then
            return opt.label
        end
    end
    return nil
end

---@class DropdownCore
---@field button Button
---@field menu Frame
---@field SetValue fun(self: DropdownCore, value: any)
---@field GetValue fun(self: DropdownCore): any
---@field SetEnabled fun(self: DropdownCore, enabled: boolean)
---@field IsEnabled fun(self: DropdownCore): boolean
---@field SetOptions fun(self: DropdownCore, newOptions: DropdownEntry[])

---@param parent Frame
---@param width number The least width of the menu
---@param createField DropdownFieldFactory
---@param options DropdownEntry[]
---@param initialValue any
---@param onChange fun(value: any, label: string)
---@param menuConfig DropdownMenuConfig
---@return DropdownCore
local function CreateDropdownCore(parent, width, createField, options, initialValue, onChange, menuConfig)
    local currentValue = initialValue
    local currentLabel = ""
    local maxItems, itemInit = menuConfig.maxItems, menuConfig.itemInit
    local tailWidth = menuConfig.itemTailWidth or 0

    local isEnabled = true
    local isOpen = false
    local isHovered = false

    -- ==================== BUTTON ====================
    local button, buttonText, paintField, fitField = createField(parent)

    local function ShowLabel(label)
        currentLabel = label
        buttonText:SetText(label)
        if fitField then
            fitField()
        end
    end

    local function LabelOf(value)
        local unlistedLabel = menuConfig.unlistedLabel
        return Components.OptionLabel(options, value) or (unlistedLabel and unlistedLabel(value))
    end

    ShowLabel(LabelOf(currentValue) or "")

    -- ==================== MENU ====================
    -- The menu shares the dropdown parent, so it scrolls with the container.
    -- With maxItems, the scroll frame exists even when the options fit, because :SetOptions can add more.
    local hasScroll = maxItems ~= nil
    local menuWidth = width
    local contentHeight, visibleHeight = 0, 0
    local optionCount = 0
    local menu = CreateFrame("Frame", nil, parent)
    menu:SetSize(menuWidth, 1)
    PaintSurface(CreateSurface(menu), Theme.menu)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:EnableMouse(true)
    menu:Hide()

    local scrollFrame, scrollChild, scrollBar, thumb
    local scrollOffset = 0
    local dragStartY, dragStartOffset = 0, 0

    -- The only writer of the scroll offset. It also places the thumb.
    local function SetScrollOffset(offset)
        local range = max(0, contentHeight - visibleHeight)
        -- A drag gives a fractional offset, and rows at a subpixel y blur their text.
        scrollOffset = floor(max(0, min(range, offset)) + 0.5)
        scrollFrame:SetVerticalScroll(scrollOffset)
        if range <= 0 then
            scrollBar:Hide()
            return
        end
        local thumbH = ProportionalThumbHeight(visibleHeight, visibleHeight, contentHeight)
        thumb:SetHeight(thumbH)
        thumb:SetPoint("TOP", scrollBar, "TOP", 0, -floor((visibleHeight - thumbH) * scrollOffset / range + 0.5))
        scrollBar:Show()
    end

    local function OnMenuWheel(_, delta)
        SetScrollOffset(scrollOffset - delta * MENU_ITEM.height * 3)
    end

    local function CursorY()
        local _, y = GetCursorPosition()
        return y / scrollBar:GetEffectiveScale()
    end

    local endDragPaint ---@type fun()?
    local function StopDrag()
        scrollBar:SetScript("OnUpdate", nil)
        if endDragPaint then
            endDragPaint()
        end
    end

    local function FollowDrag()
        -- A release outside the game window sends no mouse up.
        if not IsMouseButtonDown("LeftButton") then
            StopDrag()
            return
        end
        local travel = visibleHeight - thumb:GetHeight()
        if travel > 0 then
            local range = contentHeight - visibleHeight
            SetScrollOffset(dragStartOffset + (dragStartY - CursorY()) * range / travel)
        end
    end

    if hasScroll then
        scrollFrame = CreateFrame("ScrollFrame", nil, menu)
        scrollFrame:SetPoint("TOPLEFT", 1, -MENU_ITEM.padding)
        scrollFrame:SetPoint("BOTTOMRIGHT", -1, MENU_ITEM.padding)

        scrollChild = CreateFrame("Frame", nil, scrollFrame)
        scrollChild:SetSize(menuWidth - 2, 1)
        scrollFrame:SetScrollChild(scrollChild)

        scrollFrame:EnableMouseWheel(true)
        scrollFrame:SetScript("OnMouseWheel", OnMenuWheel)

        scrollBar = CreateFrame("Frame", nil, menu)
        scrollBar:SetWidth(SCROLLBAR_WIDTH)
        scrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", -SCROLLBAR_EXTENT, 0)
        scrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", -SCROLLBAR_EXTENT, 0)
        scrollBar:EnableMouse(true)
        scrollBar:EnableMouseWheel(true)
        scrollBar:SetScript("OnMouseWheel", OnMenuWheel)
        scrollBar:Hide()
        thumb = scrollBar:CreateTexture(nil, "ARTWORK")
        scrollBar:SetScript("OnMouseDown", function(_, mouseButton)
            if mouseButton ~= "LeftButton" then
                return
            end
            local y = CursorY()
            if y > thumb:GetTop() then
                SetScrollOffset(scrollOffset - visibleHeight)
            elseif y < thumb:GetBottom() then
                SetScrollOffset(scrollOffset + visibleHeight)
            else
                dragStartY, dragStartOffset = y, scrollOffset
                scrollBar:SetScript("OnUpdate", FollowDrag)
            end
        end)
        scrollBar:SetScript("OnMouseUp", StopDrag)
        -- A hide during a drag sends no mouse up.
        scrollBar:SetScript("OnHide", StopDrag)
        endDragPaint = DecorateScrollbar(scrollBar, thumb)
    end

    local function PositionMenu()
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, 0)
    end

    -- ==================== SEARCH STATE ====================
    local searchBox ---@type SearchBox?
    local noMatch ---@type FontString?
    -- The height that the search box and its gap take above the list, 0 while the box hides.
    local searchHeight = 0
    -- The lowercased query, matched as plain text.
    local query = ""
    -- The row that Enter picks while a query is set.
    local target ---@type MenuItem?
    -- The offset of the chosen row from the top of the list, nil while the list does not show it.
    local chosenTop ---@type number?

    -- ==================== VISUAL STATE ====================
    local function UpdateButtonVisual()
        paintField(isEnabled, isOpen, isHovered)
    end

    local function CloseMenu()
        isOpen = false
        menu:Hide()
        query, target = "", nil
        if searchBox then
            searchBox.editBox:ClearFocus()
            searchBox.editBox:SetText("")
        end
        UpdateButtonVisual()
    end

    local function ScrollToChosen()
        local top = 0
        if chosenTop then
            top = floor(chosenTop - (visibleHeight - MENU_ITEM.height) / 2)
        end
        SetScrollOffset(top)
    end

    CloseOnOutsideClick(menu, function()
        return menu:IsMouseOver() or button:IsMouseOver()
    end, CloseMenu)
    BR.CloseOnEscape(menu, CloseMenu)
    -- A hide of the parent hides the menu too, and the next show of the parent must not bring it back.
    menu:HookScript("OnHide", function()
        if isOpen then
            CloseMenu()
        end
    end)

    -- ==================== MENU ITEMS ====================
    local itemParent = scrollChild or menu
    local items = {}
    local dividers = {}

    ---@param item MenuItem
    local function TakeTarget(item)
        if query ~= "" and target ~= item then
            if target then
                target:PaintIdle()
            end
            target = item
        end
    end

    -- Items are pooled across renders, so each item reads its option through item.opt.
    -- The menu size follows the full list, so a query never moves the menu edges.
    local function renderItems()
        -- The menu widens to the longest label. The button keeps its width.
        local longest = 0
        local itemTotal, dividerTotal = 0, 0
        for _, opt in ipairs(options) do
            if type(opt) == "table" then
                itemTotal = itemTotal + 1
                longest = max(longest, MeasureTextWidth(opt.label or "", "GameFontHighlightSmall"))
            else
                dividerTotal = dividerTotal + 1
            end
        end
        optionCount = itemTotal
        local fullHeight = itemTotal * MENU_ITEM.height + dividerTotal * MENU_ITEM.dividerHeight
        visibleHeight = hasScroll and min(fullHeight, maxItems * MENU_ITEM.height) or fullHeight
        -- The rows of a full list that scrolls stop at the scrollbar, also while a query fits them.
        local barRoom = fullHeight > visibleHeight and SCROLLBAR_EXTENT or 0
        menuWidth = max(width, longest + MENU_ITEM.labelLeft + MENU_ITEM.labelRight + tailWidth + 2 + barRoom)
        local rowWidth = menuWidth - 2 - barRoom
        menu:SetSize(menuWidth, visibleHeight + searchHeight + MENU_ITEM.padding * 2)

        local filtering = query ~= ""
        target, chosenTop = nil, nil
        local y = hasScroll and 0 or -MENU_ITEM.padding
        local itemCount, dividerCount = 0, 0
        for _, opt in ipairs(options) do
            if type(opt) == "table" then
                if not filtering or (opt.label or ""):lower():find(query, 1, true) then
                    itemCount = itemCount + 1
                    local item = items[itemCount]
                    if not item then
                        item = CreateMenuItem(itemParent)
                        item.label:SetPoint("RIGHT", -(MENU_ITEM.labelRight + tailWidth), 0)
                        item:SetScript("OnClick", function()
                            currentValue = item.opt.value
                            ShowLabel(item.opt.label)
                            for _, it in ipairs(items) do
                                if it:IsShown() then
                                    it.check:SetShown(it.value == currentValue)
                                end
                            end
                            CloseMenu()
                            onChange(currentValue, currentLabel)
                        end)
                        -- The hovered row is the target, and the target keeps its paint when the mouse leaves.
                        item:HookScript("OnEnter", function()
                            TakeTarget(item)
                        end)
                        item:HookScript("OnLeave", function()
                            if query ~= "" and target == item then
                                item:PaintHover()
                            end
                        end)

                        if scrollFrame then
                            item:EnableMouseWheel(true)
                            item:SetScript("OnMouseWheel", OnMenuWheel)
                        end

                        items[itemCount] = item
                    end

                    item:ClearAllPoints()
                    item:SetWidth(rowWidth)
                    item:SetPoint("TOPLEFT", 0, y)
                    item.opt = opt
                    item.tooltip = opt.desc and { title = opt.label, desc = opt.desc } or nil
                    item.value = opt.value
                    item.label:SetText(opt.label)
                    item:PaintIdle()
                    item.check:SetShown(opt.value == currentValue)
                    if itemInit then
                        itemInit(item, item.label, opt)
                    end
                    if opt.value == currentValue then
                        chosenTop = -y
                    end
                    if filtering and not target then
                        target = item
                        item:PaintHover()
                    end
                    item:Show()
                    y = y - MENU_ITEM.height
                end
            elseif not filtering then
                dividerCount = dividerCount + 1
                y = PlaceMenuDivider(dividers, dividerCount, itemParent, y)
            end
        end
        for i = itemCount + 1, #items do
            items[i]:Hide()
        end
        for i = dividerCount + 1, #dividers do
            dividers[i]:Hide()
        end

        contentHeight = hasScroll and -y or fullHeight
        if scrollChild then
            scrollChild:SetSize(rowWidth, max(contentHeight, 1))
        end
        if noMatch then
            noMatch:SetShown(filtering and itemCount == 0)
        end
    end

    -- A render repaints every row idle, so the row under a resting cursor takes back its hover and the target.
    local function PlaceList()
        -- The scroll frame takes a new child height only on the next frame without this.
        scrollFrame:UpdateScrollChildRect()
        if query == "" then
            ScrollToChosen()
        else
            SetScrollOffset(0)
        end
        -- IsMouseOver ignores the scroll clip, so a row scrolled out of view can test true.
        if not menu:IsShown() or not scrollFrame:IsMouseOver() then
            return
        end
        for _, item in ipairs(items) do
            if item:IsShown() and item:IsMouseOver() then
                TakeTarget(item)
                item:PaintHover()
                return
            end
        end
    end

    local function BuildSearchBox()
        local box = Components.SearchBox(menu, {
            width = menuWidth - MENU_ITEM.padding * 2,
            placeholder = L["Common.Search"],
        })
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", MENU_ITEM.padding, -MENU_ITEM.padding)
        box:SetPoint("TOPRIGHT", -MENU_ITEM.padding, -MENU_ITEM.padding)
        local editBox = box.editBox
        editBox:HookScript("OnTextChanged", function(self)
            if not isOpen then
                return
            end
            -- XXX: the client fires OnTextChanged again with the same text after a render, so a render must not follow it.
            local text = self:GetText():lower()
            if text == query then
                return
            end
            query = text
            renderItems()
            PlaceList()
        end)
        editBox:SetScript("OnEnterPressed", function()
            if target then
                target:Click()
            elseif query == "" then
                CloseMenu()
            end
        end)
        editBox:HookScript("OnEscapePressed", CloseMenu)
        editBox:EnableMouseWheel(true)
        editBox:SetScript("OnMouseWheel", OnMenuWheel)

        local line = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        BR.ApplyNoteColor(line)
        local _, fontSize = line:GetFont()
        local lineTop = floor((MENU_ITEM.height - (fontSize or 10)) / 2)
        line:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", MENU_ITEM.labelLeft - 1, -lineTop)
        line:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", -MENU_ITEM.labelRight, -lineTop)
        line:SetJustifyH("LEFT")
        line:SetText(L["Component.Dropdown.NoMatch"])
        line:Hide()
        searchBox, noMatch = box, line
    end

    local function OpenMenu()
        isOpen = true
        query, target = "", nil
        local showSearch = hasScroll and optionCount > maxItems
        if showSearch and not searchBox then
            BuildSearchBox()
        end
        local box = searchBox
        searchHeight = 0
        if box then
            box:SetShown(showSearch)
            if showSearch then
                searchHeight = box:GetHeight() + MENU_ITEM.searchGap
            end
        end
        if scrollFrame then
            scrollFrame:SetPoint("TOPLEFT", 1, -(MENU_ITEM.padding + searchHeight))
        end
        renderItems()
        PositionMenu()
        -- Dialogs share the FULLSCREEN_DIALOG strata of the menu, so the frame level decides the draw order.
        -- Each open reads the button level, which can change when the dropdown moves.
        menu:SetFrameLevel((button:GetFrameLevel() or 0) + 50)
        if scrollBar then
            -- Above the rows, so that the bar takes the mouse.
            scrollBar:SetFrameLevel(scrollChild:GetFrameLevel() + 5)
        end
        menu:Show()
        if scrollFrame then
            PlaceList()
        end
        UpdateButtonVisual()
    end

    renderItems()

    -- ==================== BUTTON EVENTS ====================
    -- A label that the field cuts, for example a group name, shows whole in a tooltip.
    local labelTip = false
    button:SetScript("OnEnter", function()
        isHovered = true
        UpdateButtonVisual()
        if not isOpen and buttonText:IsTruncated() then
            labelTip = true
            ShowTooltip(button, currentLabel, nil, "ANCHOR_TOP")
        end
    end)
    button:SetScript("OnLeave", function()
        isHovered = false
        UpdateButtonVisual()
        if labelTip then
            labelTip = false
            HideTooltip()
        end
    end)
    button:SetScript("OnClick", function()
        if labelTip then
            labelTip = false
            HideTooltip()
        end
        if isEnabled then
            if isOpen then
                CloseMenu()
            else
                OpenMenu()
            end
        end
    end)

    UpdateButtonVisual()

    -- ==================== PUBLIC API ====================
    local dropdown = { button = button, menu = menu }

    function dropdown:SetValue(value)
        currentValue = value
        ShowLabel(LabelOf(value) or currentLabel)
        for _, item in ipairs(items) do
            item.check:SetShown(item.value == currentValue)
        end
    end

    function dropdown:GetValue()
        return currentValue
    end

    function dropdown:SetEnabled(enabled)
        isEnabled = enabled
        button:EnableMouse(enabled)
        if not enabled and isOpen then
            CloseMenu()
        end
        -- A button without mouse input gets no OnLeave, so the hover flag can go stale.
        isHovered = enabled and button:IsMouseOver()
        UpdateButtonVisual()
    end

    function dropdown:IsEnabled()
        return isEnabled
    end

    ---@param newOptions DropdownEntry[]
    function dropdown:SetOptions(newOptions)
        options = newOptions
        -- A selection that is no longer in the options falls back to the first option.
        local label = Components.OptionLabel(options, currentValue)
        if not label then
            local first ---@type DropdownOption?
            for _, opt in ipairs(options) do
                if type(opt) == "table" then
                    first = opt
                    break
                end
            end
            currentValue = first and first.value
            label = first and first.label or ""
        end
        ShowLabel(label)
        renderItems()
        if scrollFrame then
            PlaceList()
        end
    end

    return dropdown
end

---@class ContextMenuButton
---@field label string
---@field onClick fun()
---@field disabled? boolean

---@alias ContextMenuEntry ContextMenuButton|"divider"

local contextMenu ---@type Frame?
local contextItems = {}
local contextDividers = {}

---Open a menu of buttons at the cursor. A click outside, Escape, or a button click closes it.
---A menu that addon code opens through MenuUtil taints the shared menu state of the game,
---and later game menus then fail on secret values.
---@param opener Frame The frame that opens the menu. The menu draws above it
---@param entries ContextMenuEntry[]
function Components.OpenContextMenu(opener, entries)
    local LABEL_LEFT = 10
    local menu = contextMenu
    if not menu then
        menu = CreateFrame("Frame", nil, UIParent)
        PaintSurface(CreateSurface(menu), Theme.menu)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        menu:Hide()
        CloseOnOutsideClick(menu, function()
            return menu:IsMouseOver()
        end, function()
            menu:Hide()
        end)
        BR.CloseOnEscape(menu)
        contextMenu = menu
    end

    local labelWidth = 0
    for _, entry in ipairs(entries) do
        if entry ~= "divider" then
            labelWidth = max(labelWidth, MeasureTextWidth(entry.label, "GameFontHighlightSmall"))
        end
    end
    local width = labelWidth + LABEL_LEFT + MENU_ITEM.labelRight + 2

    local colors = Theme.menuItem
    local y = -MENU_ITEM.padding
    local itemCount, dividerCount = 0, 0
    for _, entry in ipairs(entries) do
        if entry == "divider" then
            dividerCount = dividerCount + 1
            y = PlaceMenuDivider(contextDividers, dividerCount, menu, y)
        else
            itemCount = itemCount + 1
            local item = contextItems[itemCount]
            if not item then
                item = CreateMenuItem(menu)
                item.check:Hide()
                item.label:SetPoint("LEFT", LABEL_LEFT, 0)
                item:SetScript("OnClick", function()
                    menu:Hide()
                    item.onClick()
                end)
                contextItems[itemCount] = item
            end
            item.onClick = entry.onClick
            item:SetEnabled(not entry.disabled)
            item:ClearAllPoints()
            item:SetPoint("TOPLEFT", 1, y)
            item:SetWidth(width - 2)
            item.label:SetText(entry.label)
            item.idleColor = entry.disabled and Theme.textDisabled or colors.text
            item:PaintIdle()
            item:Show()
            y = y - MENU_ITEM.height
        end
    end
    for i = itemCount + 1, #contextItems do
        contextItems[i]:Hide()
    end
    for i = dividerCount + 1, #contextDividers do
        contextDividers[i]:Hide()
    end

    local scale = menu:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()
    menu:SetSize(width, -y + MENU_ITEM.padding)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cursorX / scale, cursorY / scale)
    -- Dialogs share the FULLSCREEN_DIALOG strata of the menu, so the frame level decides the draw order.
    menu:SetFrameLevel(opener:GetFrameLevel() + 50)
    menu:Show()
end

---@class ToggleDef
---@field key string
---@field label string
---@field tooltip TooltipText
---@field color? RGBA
---@field diffDbKey? string
---@field diffDefs? ToggleDef[]

-- Every content segment and sub-toggle of both clients. BR.BuffData.instanceContent picks the
-- ones that this client renders.
---@type table<string, ToggleDef>
local CONTENT_DEFS = {
    openWorld = { key = "openWorld", label = "W", tooltip = { title = L["Content.OpenWorld"] } },
    housing = { key = "housing", label = "H", tooltip = { title = L["Content.Housing"] } },
    scenario = {
        key = "scenario",
        label = "S",
        tooltip = { title = L["Content.Scenarios"] },
        diffDbKey = "scenarioDifficulty",
    },
    dungeon = {
        key = "dungeon",
        label = "D",
        tooltip = { title = L["Content.Dungeons"] },
        diffDbKey = "dungeonDifficulty",
    },
    raid = { key = "raid", label = "R", tooltip = { title = L["Content.Raids"] }, diffDbKey = "raidDifficulty" },
    pvp = { key = "pvp", label = "P", tooltip = { title = L["Content.PvP"] }, diffDbKey = "pvpType" },
}

---@type table<string, table<string, ToggleDef>>
local DIFFICULTY_DEFS = {
    scenario = {
        delves = { key = "delves", label = "D", tooltip = { title = L["Content.Delves"] } },
        others = { key = "others", label = "O", tooltip = { title = L["Content.OtherScenarios"] } },
    },
    dungeon = {
        normal = { key = "normal", label = "N", tooltip = { title = L["Content.NormalDungeons"] } },
        heroic = { key = "heroic", label = "H", tooltip = { title = L["Content.HeroicDungeons"] } },
        mythic = { key = "mythic", label = "M", tooltip = { title = L["Content.MythicDungeons"] } },
        mythicPlus = { key = "mythicPlus", label = "M+", tooltip = { title = L["Content.MythicPlus"] } },
        timewalking = { key = "timewalking", label = "TW", tooltip = { title = L["Content.TimewalkingDungeons"] } },
        follower = { key = "follower", label = "F", tooltip = { title = L["Content.FollowerDungeons"] } },
    },
    raid = {
        lfr = { key = "lfr", label = "LFR", tooltip = { title = L["Content.LFR"] } },
        normal = { key = "normal", label = "N", tooltip = { title = L["Content.NormalRaids"] } },
        heroic = { key = "heroic", label = "H", tooltip = { title = L["Content.HeroicRaids"] } },
        mythic = { key = "mythic", label = "M", tooltip = { title = L["Content.MythicRaids"] } },
    },
    pvp = {
        arena = { key = "arena", label = "A", tooltip = { title = L["Content.Arena"] } },
        bg = { key = "bg", label = "B", tooltip = { title = L["Content.Battlegrounds"] } },
    },
}

Components.ContentToggleCatalog = { content = CONTENT_DEFS, difficulties = DIFFICULTY_DEFS }

---@type ToggleDef[]
local CONTENT_TOGGLE_DEFS = {}
do
    local instanceContent = BR.BuffData.instanceContent
    local titles = instanceContent.titles or {}
    for _, key in ipairs(instanceContent.contentTypes) do
        local def = CONTENT_DEFS[key]
        local title = titles[key]
        local toggle = { key = key, label = def.label, tooltip = title and { title = title } or def.tooltip }
        local diffKeys = instanceContent.difficulties[key]
        if diffKeys then
            local diffDefs = {}
            for i, diffKey in ipairs(diffKeys) do
                diffDefs[i] = DIFFICULTY_DEFS[key][diffKey]
            end
            toggle.diffDbKey = def.diffDbKey
            toggle.diffDefs = diffDefs
        end
        CONTENT_TOGGLE_DEFS[#CONTENT_TOGGLE_DEFS + 1] = toggle
    end
end

local contentToggleByKey = {}
local DIFF_MAPPINGS = {}
for i, toggle in ipairs(CONTENT_TOGGLE_DEFS) do
    contentToggleByKey[toggle.key] = toggle
    if toggle.diffDefs then
        DIFF_MAPPINGS[#DIFF_MAPPINGS + 1] =
            { contentKey = toggle.key, diffDbKey = toggle.diffDbKey, diffDefs = toggle.diffDefs, btnIndex = i }
    end
end

local SEGMENT_H = 16
local DIVIDER_W = 1
local DEFAULT_SEGMENT_W = 22

---@param numSegments number
---@param segW number
---@return number
local function ComputeBarWidth(numSegments, segW)
    return numSegments * segW + (numSegments - 1) * DIVIDER_W + 2
end

local BAR_H = SEGMENT_H + 2

---@class SegmentedBarConfig
---@field toggleDefs ToggleDef[]
---@field segmentWidth? number
---@field getState fun(key: string): boolean
---@field getVisualState? fun(key: string): "on"|"partial"|"off"
---@field setState fun(key: string)
---@field isOwn? fun(key: string): boolean True while the scope stores its own value of the segment
---@field onChange? fun()

---@class SegmentStyle
---@field top RGBA
---@field bottom RGBA
---@field text RGBA
---@field sheen RGBA
---@field tintTop? number Fill factors on a per-content color. Nil keeps top and bottom.
---@field tintBottom? number
---@field tintText? number Text factor on a per-content color. Nil keeps text.
---@field tintAlpha? number

-- A sub-toggle that the caller blocks. It takes no clicks.
---@type SegmentStyle
local BLOCKED_SEGMENT = {
    top = { 0.08, 0.02, 0.02, 1 },
    bottom = { 0.08, 0.02, 0.02, 1 },
    text = { 0.5, 0.2, 0.2, 1 },
    sheen = CLEAR,
}

---@param c RGBA
---@param f number
---@param a? number
---@return RGBA
local function Scale(c, f, a)
    return { c[1] * f, c[2] * f, c[3] * f, a or 1 }
end

-- Tinted colors per content color and style. Callers must not change a content color.
local tintCache = setmetatable({}, { __mode = "k" })

---@param style SegmentStyle
---@param c RGBA
---@return {top: RGBA, bottom: RGBA, text: RGBA}
local function Tinted(style, c)
    local byStyle = tintCache[c]
    if not byStyle then
        byStyle = {}
        tintCache[c] = byStyle
    end
    local tint = byStyle[style]
    if not tint then
        tint = { top = style.top, bottom = style.bottom, text = style.text }
        if style.tintTop then
            tint.top, tint.bottom = Scale(c, style.tintTop), Scale(c, style.tintBottom)
        end
        if style.tintText then
            tint.text = Scale(c, style.tintText, style.tintAlpha)
        end
        byStyle[style] = tint
    end
    return tint
end

---@class SegmentParts
---@field bg Texture
---@field sheen Texture
---@field label FontString

---@class SegmentButton : Button, SegmentParts
---@field UpdateVisual fun()

---@param btn SegmentParts
---@param style SegmentStyle
---@param c? RGBA Per-content color
local function PaintSegment(btn, style, c)
    local colors = c and Tinted(style, c) or style
    PaintGradient(btn.bg, "VERTICAL", colors.bottom, colors.top)
    SetColorTexture(btn.sheen, style.sheen)
    SetTextColor(btn.label, colors.text)
end

---Give a segment its parts. The caller places `.bg`, and the sheen and the label follow it.
---@param target table Receives .bg, .sheen, .label
---@param owner Frame The frame that holds the regions
---@param layer DrawLayer
---@param font string
---@param labelY number
---@return SegmentParts target
local function AddSegmentParts(target, owner, layer, font, labelY)
    local bg = owner:CreateTexture(nil, layer)
    local sheen = owner:CreateTexture(nil, layer, nil, 1)
    sheen:SetPoint("TOPLEFT", bg, "TOPLEFT")
    sheen:SetPoint("TOPRIGHT", bg, "TOPRIGHT")
    sheen:SetHeight(1)
    local label = owner:CreateFontString(nil, "OVERLAY", font)
    label:SetPoint("CENTER", bg, "CENTER", 0, labelY)
    target.bg, target.sheen, target.label = bg, sheen, label
    return target
end

-- A segment has no name to follow, so its own-value dot sits in its corner, smaller than the
-- dot after a name.
local SEGMENT_DOT_SIZE = 4

---@class SegmentedBar : ComponentHolder
---@field SetBarDisabled fun(self: SegmentedBar, disabled: boolean)

---@param parent Frame
---@param barConfig SegmentedBarConfig
---@return SegmentedBar container
---@return SegmentButton[] toggleButtons
local function CreateSegmentedBar(parent, barConfig)
    local toggleDefs = barConfig.toggleDefs
    local segW = barConfig.segmentWidth or DEFAULT_SEGMENT_W
    local barW = ComputeBarWidth(#toggleDefs, segW)

    local container = CreateFrame("Frame", nil, parent) --[[@as SegmentedBar]]
    container:SetSize(barW, BAR_H)
    PaintSurface(CreateSurface(container), Theme.segmentBar)

    local barDisabled = false
    local toggleButtons = {}
    for i, toggle in ipairs(toggleDefs) do
        local btn = CreateFrame("Button", nil, container) --[[@as SegmentButton]]
        btn:SetSize(segW, SEGMENT_H)
        local xOff = 1 + (i - 1) * (segW + DIVIDER_W)
        btn:SetPoint("TOPLEFT", container, "TOPLEFT", xOff, -1)

        AddSegmentParts(btn, btn, "BACKGROUND", "GameFontHighlightSmall", -1)
        btn.bg:SetAllPoints()
        btn.label:SetText(toggle.label)

        local ownMark
        if barConfig.isOwn then
            ownMark = Components.Dot(btn, SEGMENT_DOT_SIZE, Theme.overrideMark.dot, "OVERLAY")
            ownMark:SetPoint("TOPRIGHT", -2, -2)
        end

        local function UpdateToggleVisual()
            local state = "disabled"
            if not barDisabled then
                if barConfig.getVisualState then
                    state = barConfig.getVisualState(toggle.key)
                else
                    state = barConfig.getState(toggle.key) and "on" or "off"
                end
            end
            PaintSegment(btn, Theme.segment[state], toggle.color)
            if ownMark then
                ownMark:SetShown(barConfig.isOwn(toggle.key))
            end
        end
        btn.UpdateVisual = UpdateToggleVisual
        UpdateToggleVisual()

        btn:SetScript("OnClick", function()
            if barDisabled then
                return
            end
            WriteFrom(container, function()
                barConfig.setState(toggle.key)
                UpdateToggleVisual()
                if barConfig.onChange then
                    barConfig.onChange()
                end
            end)
        end)

        local tipTitle = toggle.tooltip.title
        local tipDesc = toggle.tooltip.desc or string.format(L["Content.ClickToToggleVisibility"], tipTitle:lower())
        SetupTooltip(btn, tipTitle, tipDesc, "ANCHOR_TOP")

        if i < #toggleDefs then
            local divider = container:CreateTexture(nil, "ARTWORK")
            divider:SetSize(DIVIDER_W, SEGMENT_H)
            divider:SetPoint("LEFT", btn, "RIGHT", 0, 0)
            SetColorTexture(divider, Theme.segmentDivider)
        end

        toggleButtons[i] = btn
    end

    ---@param disabled boolean
    function container:SetBarDisabled(disabled)
        barDisabled = disabled
        for _, btn in ipairs(toggleButtons) do
            btn.UpdateVisual()
        end
    end

    return container, toggleButtons
end

---@class ContentChip : Frame
---@field Paint fun(self: ContentChip, keys: string[], state: "on"|"disabled", hovered: boolean)

---Content segments in the look of the content bar, sized for a state glyph. It takes no clicks.
---@param parent Frame
---@param size number The height, and the width of one segment with the edge
---@return ContentChip
function Components.ContentChip(parent, size)
    local chip = CreateFrame("Frame", nil, parent) --[[@as ContentChip]]
    chip:SetHeight(size)
    local surface = CreateSurface(chip)
    local segW = size - 2
    local segments, dividers = {}, {}

    ---@param keys string[] Content type keys, in the order of the bar
    ---@param state "on"|"disabled"
    ---@param hovered boolean
    function chip:Paint(keys, state, hovered)
        PaintSurface(surface, Theme.segmentBar)
        if hovered then
            PaintRing(surface.edge, Theme.dropdown.hover.edge)
        end
        for i, key in ipairs(keys) do
            local seg = segments[i]
            if not seg then
                seg = AddSegmentParts({}, chip, "BORDER", "GameFontNormalTiny", 0)
                seg.bg:SetSize(segW, segW)
                seg.bg:SetPoint("TOPLEFT", 1 + (i - 1) * (segW + DIVIDER_W), -1)
                segments[i] = seg
            end
            seg.label:SetText(CONTENT_DEFS[key].label)
            PaintSegment(seg, Theme.segment[state])
            if hovered then
                SetTextColor(seg.label, Theme.title)
            end
            if i > 1 then
                local divider = dividers[i - 1]
                if not divider then
                    divider = chip:CreateTexture(nil, "ARTWORK")
                    divider:SetSize(DIVIDER_W, segW)
                    divider:SetPoint("LEFT", seg.bg, "LEFT", -DIVIDER_W, 0)
                    dividers[i - 1] = divider
                end
                SetColorTexture(divider, Theme.segmentDivider)
                divider:Show()
            end
            seg.bg:Show()
            seg.sheen:Show()
            seg.label:Show()
        end
        for i = #keys + 1, #segments do
            segments[i].bg:Hide()
            segments[i].sheen:Hide()
            segments[i].label:Hide()
        end
        for i = #keys, #dividers do
            dividers[i]:Hide()
        end
        chip:SetWidth(ComputeBarWidth(#keys, segW))
    end

    return chip
end

---@class SegmentedChoiceConfig : ComponentConfig
---@field options DropdownOption[]
---@field tooltip TooltipText The tooltip of every segment
---@field get fun(): any
---@field enabled? fun(): boolean
---@field onChange fun(value: any)

---A row of text segments that picks one value. All the values show at once.
---@param parent Frame
---@param config SegmentedChoiceConfig
---@return SegmentedBar
function Components.SegmentedChoice(parent, config)
    local labels, defs, valueByKey = {}, {}, {}
    for i, opt in ipairs(config.options) do
        local key = tostring(i)
        labels[i] = opt.label
        valueByKey[key] = opt.value
        defs[i] = { key = key, label = opt.label, tooltip = config.tooltip }
    end
    local holder
    holder = CreateSegmentedBar(parent, {
        toggleDefs = defs,
        segmentWidth = ceil(Components.MeasureSharedLabelWidth(labels, "GameFontHighlightSmall", 0)) + 8,
        getState = function(key)
            return config.get() == valueByKey[key]
        end,
        setState = function(key)
            config.onChange(valueByKey[key])
        end,
        onChange = function()
            holder:Refresh()
        end,
    })

    function holder:Refresh()
        self:SetBarDisabled(config.enabled ~= nil and not config.enabled())
    end
    holder:Refresh()
    tinsert(RefreshableComponents, holder)

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, config.tooltip.title)
    end
    return holder
end

---@class VisibilityTogglesConfig : ComponentConfig, MarkConfig
---@field store VisibilityStore
---@field onChange fun()
---@field label? string The name before the bar
---@field shown? fun(): boolean Read at build and on Refresh()
---@field noAutoRefresh? boolean Skips the registration in RefreshableComponents
---@field disabledSubToggles? table<string, table<string, {tooltip: TooltipText}>> By diffDbKey, then sub-key: blocked,
---no clicks

---@class VisibilityStore
---@field getContent fun(key: string): boolean
---@field setContent fun(key: string) Flips the content type
---@field getDifficulty fun(dbKey: string, key: string): boolean
---@field setDifficulty fun(dbKey: string, key: string, on: boolean)
---@field isOwn? fun(key: string, diffKey?: string): boolean True while the scope stores its own value of the leaf

---@class ContentVisibilityLeafDef
---@field key ContentVisibilityLeaf|DifficultyTableKey
---@field diffKey? string
---@field title string
---@field label string The text of its segment

---Each leaf of the content bar on this client: a content type, or one of its difficulties.
---@type ContentVisibilityLeafDef[]
Components.CONTENT_BAR_LEAVES = {}
for _, toggle in ipairs(CONTENT_TOGGLE_DEFS) do
    local leaves = Components.CONTENT_BAR_LEAVES
    leaves[#leaves + 1] = { key = toggle.key, title = toggle.tooltip.title, label = toggle.label }
    for _, def in ipairs(toggle.diffDefs or {}) do
        leaves[#leaves + 1] =
            { key = toggle.diffDbKey, diffKey = def.key, title = def.tooltip.title, label = def.label }
    end
end

---@class VisibilityTogglesHolder : ComponentHolder
---@field toggleButtons SegmentButton[] The content segments
---@field allToggleButtons SegmentButton[] The content and difficulty segments
---@field label? FontString
---@field Refresh fun(self: VisibilityTogglesHolder)

---A content segment with difficulties opens its difficulty bar to the right.
---@param parent Frame
---@param config VisibilityTogglesConfig
---@return VisibilityTogglesHolder
function Components.VisibilityToggles(parent, config)
    local store = config.store
    local DIFF_SEGMENT_W = 26

    local holder = CreateFrame("Frame", nil, parent) --[[@as VisibilityTogglesHolder]]
    holder:SetSize(200, BAR_H)

    local allToggleButtons = {}

    local function getDiffVisualState(contentKey, diffDbKey, diffDefs)
        if not store.getContent(contentKey) then
            return "off"
        end
        local anyOn, anyOff = false, false
        for _, def in ipairs(diffDefs) do
            if store.getDifficulty(diffDbKey, def.key) then
                anyOn = true
            else
                anyOff = true
            end
        end
        if anyOn and anyOff then
            return "partial"
        elseif anyOn then
            return "on"
        else
            return "off"
        end
    end

    local refreshAll

    local contentLabel
    if config.label then
        contentLabel = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        contentLabel:SetPoint("LEFT", 0, 0)
        contentLabel:SetText(config.label)
    end

    local contentBar, contentButtons = CreateSegmentedBar(holder, {
        toggleDefs = CONTENT_TOGGLE_DEFS,
        segmentWidth = DEFAULT_SEGMENT_W,
        getState = function(key)
            return store.getContent(key)
        end,
        getVisualState = function(key)
            local toggle = contentToggleByKey[key]
            if toggle and toggle.diffDbKey then
                return getDiffVisualState(key, toggle.diffDbKey, toggle.diffDefs)
            end
            return store.getContent(key) and "on" or "off"
        end,
        setState = function(key)
            store.setContent(key)
        end,
        -- A content segment is own while the scope stores the content type or one of its difficulties.
        isOwn = store.isOwn and function(key)
            if store.isOwn(key) then
                return true
            end
            local toggle = contentToggleByKey[key]
            for _, def in ipairs(toggle.diffDefs or {}) do
                if store.isOwn(toggle.diffDbKey, def.key) then
                    return true
                end
            end
            return false
        end,
        onChange = config.onChange,
    })
    if contentLabel then
        contentBar:SetPoint("LEFT", contentLabel, "RIGHT", LABEL_GAP, 0)
    else
        contentBar:SetPoint("LEFT", 0, 0)
    end

    for _, btn in ipairs(contentButtons) do
        allToggleButtons[#allToggleButtons + 1] = btn
    end

    local diffBars = {}
    local activeDiffKey = nil

    local expandArrow = CreateFrame("Frame", nil, holder)
    expandArrow:SetSize(10, BAR_H)
    expandArrow:SetPoint("LEFT", contentBar, "RIGHT", 2, 0)
    local arrowTex = Components.Chevron(expandArrow, CHEVRON_INLINE, "right")
    arrowTex:SetPoint("CENTER", 0, 0)
    local note = Theme.note
    SetVertexColor(arrowTex, note)
    expandArrow:Hide()

    for _, mapping in ipairs(DIFF_MAPPINGS) do
        local disabledSubs = config.disabledSubToggles and config.disabledSubToggles[mapping.diffDbKey]

        local bar, buttons = CreateSegmentedBar(holder, {
            toggleDefs = mapping.diffDefs,
            segmentWidth = DIFF_SEGMENT_W,
            getState = function(key)
                return store.getDifficulty(mapping.diffDbKey, key)
            end,
            isOwn = store.isOwn and function(key)
                return store.isOwn(mapping.diffDbKey, key)
            end,
            setState = function(key)
                local dbKey = mapping.diffDbKey
                local wasEnabled = store.getDifficulty(dbKey, key)
                store.setDifficulty(dbKey, key, not wasEnabled)

                if wasEnabled then
                    -- The content type turns off with its last clickable difficulty. A blocked
                    -- sub-toggle does not count, because it would keep the content type on.
                    local anyStillOn = false
                    for _, def in ipairs(mapping.diffDefs) do
                        if not (disabledSubs and disabledSubs[def.key]) and store.getDifficulty(dbKey, def.key) then
                            anyStillOn = true
                            break
                        end
                    end
                    if not anyStillOn and store.getContent(mapping.contentKey) then
                        store.setContent(mapping.contentKey)
                    end
                else
                    -- A click on an off content type turns it on with only the clicked difficulty.
                    if not store.getContent(mapping.contentKey) then
                        store.setContent(mapping.contentKey)
                        for _, def in ipairs(mapping.diffDefs) do
                            store.setDifficulty(dbKey, def.key, def.key == key)
                        end
                    end
                end
            end,
            onChange = function()
                -- setState can change the content toggle too.
                refreshAll()
                config.onChange()
            end,
        })
        bar:SetPoint("LEFT", expandArrow, "RIGHT", 2, 0)
        bar:Hide()
        if disabledSubs then
            for j, subDef in ipairs(mapping.diffDefs) do
                local disabledInfo = disabledSubs[subDef.key]
                if disabledInfo then
                    local subBtn = buttons[j]
                    subBtn:SetScript("OnClick", function() end)
                    subBtn.UpdateVisual = function()
                        PaintSegment(subBtn, BLOCKED_SEGMENT)
                    end
                    subBtn.UpdateVisual()
                    if disabledInfo.tooltip then
                        SetupTooltip(subBtn, disabledInfo.tooltip.title, disabledInfo.tooltip.desc, "ANCHOR_TOP")
                    end
                end
            end
        end

        for _, btn in ipairs(buttons) do
            allToggleButtons[#allToggleButtons + 1] = btn
        end

        diffBars[mapping.contentKey] = bar
    end

    local function closeDiffBar()
        if activeDiffKey then
            diffBars[activeDiffKey]:Hide()
            activeDiffKey = nil
            expandArrow:Hide()
        end
    end

    local function showDiffBar(contentKey)
        if activeDiffKey == contentKey then
            closeDiffBar()
            return
        end
        if activeDiffKey then
            diffBars[activeDiffKey]:Hide()
        end
        diffBars[contentKey]:Show()
        expandArrow:Show()
        activeDiffKey = contentKey
    end

    -- A segment with difficulties opens its bar in place of a toggle.
    for _, mapping in ipairs(DIFF_MAPPINGS) do
        local btn = contentButtons[mapping.btnIndex]
        btn:SetScript("OnClick", function()
            showDiffBar(mapping.contentKey)
        end)
        local toggle = CONTENT_TOGGLE_DEFS[mapping.btnIndex]
        SetupTooltip(
            btn,
            toggle.tooltip.title,
            string.format(L["Content.ClickToFilter"], toggle.tooltip.title),
            "ANCHOR_TOP"
        )
    end

    refreshAll = function()
        for _, btn in ipairs(allToggleButtons) do
            btn.UpdateVisual()
        end
    end

    holder.toggleButtons = contentButtons
    holder.allToggleButtons = allToggleButtons
    holder.label = contentLabel

    holder:SetScript("OnHide", closeDiffBar)

    function holder:Refresh()
        refreshAll()
        if config.shown then
            holder:SetShown(config.shown())
        end
    end

    if config.shown then
        holder:SetShown(config.shown())
    end
    if not config.noAutoRefresh then
        tinsert(RefreshableComponents, holder)
    end

    Components.AttachMark(holder, config)

    return holder
end

---@class DropdownOption
---@field label string
---@field value any
---@field desc? string Shown as a tooltip on hover

---A divider draws a line between two groups of options.
---@alias DropdownEntry DropdownOption|"divider"

---@class DropdownMenuConfig
---@field maxItems? number Visible items before the menu scrolls, nil for no limit
---@field itemInit? fun(item: MenuItem, label: FontString, opt: DropdownOption) Runs at each render of a menu item
---@field itemTailWidth? number Room that each menu item keeps at its right end for what itemInit adds
---@field unlistedLabel? fun(value: any): string? The label of a value that no option has

---@class DropdownBaseConfig : ComponentConfig, DropdownMenuConfig
---@field options DropdownEntry[]
---@field selected? any Deprecated, use get
---@field get? fun(): any Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field shown? fun(): boolean Read at build and on Refresh()
---@field width? number The least width of the menu
---@field onChange fun(value: any)

---@class DropdownConfig : DropdownBaseConfig, MarkConfig
---@field label string
---@field tooltip? TooltipText Shown on hover over the label
---@field width? number The field width, and the least width of the menu
---@field labelWidth? number

---@class TitleDropdownConfig : DropdownBaseConfig

---The width of a dropdown field that fits the longest label.
---@param labels string[]
---@param minWidth number
---@return number
function Components.DropdownWidth(labels, minWidth)
    local textWidth = Components.MeasureSharedLabelWidth(labels, "GameFontHighlightSmall", 0)
    return max(minWidth, ceil(textWidth) + DROPDOWN_FIELD.textLeft + DROPDOWN_FIELD.textRight)
end

---The label width of a Components.Dropdown with no labelWidth.
---@param label string?
---@return number
function Components.DropdownLabelWidth(label)
    return ResolveLabelWidth(nil, label, 70, 70)
end

---The width of a Components.Dropdown holder.
---@param labelWidth number
---@param fieldWidth number
---@return number
function Components.DropdownHolderWidth(labelWidth, fieldWidth)
    return labelWidth + LabelGap(labelWidth) + fieldWidth + 5
end

---@class DropdownHolder : ControlHolder
---@field dropdown DropdownCore
---@field SetValue fun(self: DropdownHolder, value: any)
---@field GetValue fun(self: DropdownHolder): any

---@class LabeledDropdownHolder : DropdownHolder
---@field label FontString

---Build the dropdown core in the holder, and give the holder the value, enable and refresh methods.
---The disabled reason hooks the parts that take the mouse, so the caller sets their scripts first.
---@param holder DropdownHolder
---@param config DropdownBaseConfig
---@param width number
---@param createField DropdownFieldFactory
---@return DropdownCore
local function AttachDropdownCore(holder, config, width, createField)
    local initialValue = config.get and config.get() or config.selected
    local dropdown = CreateDropdownCore(holder, width, createField, config.options, initialValue, function(value)
        WriteFrom(holder, config.onChange, value)
    end, config)
    holder.dropdown = dropdown

    function holder:SetValue(value)
        dropdown:SetValue(value)
    end

    function holder:GetValue()
        return dropdown:GetValue()
    end

    function holder:SetEnabled(enabled)
        dropdown:SetEnabled(enabled)
    end

    function holder:Refresh()
        if config.get then
            dropdown:SetValue(config.get())
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
        if config.shown then
            holder:SetShown(config.shown())
        end
    end

    if config.shown then
        holder:SetShown(config.shown())
    end
    if config.get or config.enabled or config.shown then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, ControlName(config))
    end

    return dropdown
end

---@param parent Frame
---@param config DropdownConfig
---@param _ string? Unused, kept for API compatibility
---@return LabeledDropdownHolder
function Components.Dropdown(parent, config, _)
    local width = config.width or 100
    local labelWidth = config.labelWidth or Components.DropdownLabelWidth(config.label)

    local holder = CreateFrame("Frame", nil, parent) --[[@as LabeledDropdownHolder]]
    holder:SetSize(Components.DropdownHolderWidth(labelWidth, width), 26)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)

    local tooltip = config.tooltip
    if tooltip then
        local tipTitle = tooltip.title
        local tipDesc = tooltip.desc
        label:EnableMouse(true)
        local function showTip()
            ShowTooltip(label, tipTitle, tipDesc, "ANCHOR_TOP")
        end
        label:SetScript("OnEnter", showTip)
        label:SetScript("OnLeave", HideTooltip)
    end

    local dropdown = AttachDropdownCore(holder, config, width, function(fieldParent)
        return CreateDropdownField(fieldParent, width)
    end)
    dropdown.button:SetPoint("LEFT", label, "RIGHT", LabelGap(labelWidth), 0)

    function holder:SetEnabled(enabled)
        dropdown:SetEnabled(enabled)
        SetLabelEnabled(label, enabled)
    end

    Components.AttachMark(holder, config)

    return holder
end

---A dropdown that names the page or the section it heads: the value in the title font with a chevron
---after it, with no label and no surface.
---@param parent Frame
---@param config TitleDropdownConfig
---@return DropdownHolder
function Components.TitleDropdown(parent, config)
    local width = config.width or 100
    local holder = CreateFrame("Frame", nil, parent) --[[@as DropdownHolder]]
    holder:SetSize(width, TITLE_FIELD.height)
    local dropdown = AttachDropdownCore(holder, config, width, CreateTitleField)
    dropdown.button:SetPoint("LEFT", 0, 0)
    return holder
end

---@class TabConfig : ComponentConfig
---@field name string Stored as tab.tabName
---@field label string
---@field width? number Minimum width. The tab grows to fit the label.
---@field height? number

---@class PanelTab : Button
---@field tabName string
---@field text FontString
---@field underline Texture
---@field isActive boolean
---@field SetActive fun(self: PanelTab, active: boolean)

---@param parent Frame
---@param config TabConfig
---@return PanelTab
function Components.Tab(parent, config)
    -- A caller that places tabs at a fixed x, not anchored to the previous tab, must measure the widths.
    local minWidth = config.width or 90
    local height = config.height or 22

    -- The active and inactive fonts render at the same width, so one measurement fits both.
    local textW = MeasureTextWidth(config.label or "", "GameFontNormalSmall")
    local width = max(minWidth, textW + 16)

    local tab = CreateFrame("Button", nil, parent) --[[@as PanelTab]]
    tab:SetSize(width, height)
    tab.tabName = config.name

    local colors = Theme.tab
    local lineR, lineG, lineB = colors.line[1], colors.line[2], colors.line[3]

    local underline = tab:CreateTexture(nil, "ARTWORK")
    underline:SetHeight(2)
    underline:SetPoint("BOTTOMLEFT", 1, 0)
    underline:SetPoint("BOTTOMRIGHT", -1, 0)
    underline:SetColorTexture(lineR, lineG, lineB, 0)
    tab.underline = underline

    local wash = tab:CreateTexture(nil, "BORDER")
    wash:SetHeight(14)
    wash:SetPoint("BOTTOMLEFT", 1, 0)
    wash:SetPoint("BOTTOMRIGHT", -1, 0)
    PaintGradient(wash, "VERTICAL", colors.washBottom, colors.washTop)
    wash:Hide()

    local text = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER", 0, 1)
    text:SetWordWrap(false)
    text:SetText(config.label)
    tab.text = text

    tab:SetScript("OnEnter", function(self)
        if not self.isActive then
            SetTextColor(self.text, colors.hover)
            self.underline:SetColorTexture(lineR, lineG, lineB, colors.hoverAlpha)
        end
    end)
    tab:SetScript("OnLeave", function(self)
        if not self.isActive then
            SetTextColor(self.text, colors.idle)
            self.underline:SetColorTexture(lineR, lineG, lineB, 0)
        end
    end)

    function tab:SetActive(active)
        self.isActive = active
        wash:SetShown(active)
        if active then
            self.text:SetFontObject("GameFontHighlightSmall")
            SetTextColor(self.text, colors.active)
            self.underline:SetColorTexture(lineR, lineG, lineB, 1)
        else
            self.text:SetFontObject("GameFontNormalSmall")
            SetTextColor(self.text, colors.idle)
            self.underline:SetColorTexture(lineR, lineG, lineB, 0)
        end
    end

    tab:SetActive(false)

    return tab
end

---Hairline under a tab strip, on the BORDER layer, so the ARTWORK underline of each tab covers it.
---@param parent Frame
---@param anchorTab Frame The left-most tab of the strip
---@param width number Width of the whole strip
---@return Texture line The left half of the line. The right half anchors to it.
function Components.TabBaseline(parent, anchorTab, width)
    local left, right = BR.CreateRule(parent, "BORDER", Theme.tabRule)
    left:SetPoint("BOTTOMLEFT", anchorTab, "BOTTOMLEFT", 0, 0)
    left:SetWidth(width / 2)
    right:SetPoint("LEFT", left, "RIGHT", 0, 0)
    right:SetWidth(width / 2)
    return left
end

local NEW_TAG_FONT_SIZE = 10
local NEW_TAG_GLOW_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\glow.tga"
local NEW_TAG_GLOW_PAD_X = 10
local NEW_TAG_GLOW_HEIGHT = 22
local NEW_TAG_PULSE_SECONDS = 1.2

---A glowing "NEW" for a feature that the user did not see yet. It starts hidden, and the caller anchors it.
---@param parent Frame
---@return Frame tag
function Components.NewTag(parent)
    local colors = Theme.newTag
    local tag = CreateFrame("Frame", nil, parent)
    tag:SetFrameLevel(parent:GetFrameLevel() + 5)
    local text = tag:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    local fontPath, _, fontFlags = text:GetFont()
    if fontPath then
        text:SetFont(fontPath, NEW_TAG_FONT_SIZE, fontFlags)
    end
    text:SetPoint("CENTER")
    text:SetText(L["WhatsNew.Tag"])
    SetTextColor(text, colors.text)
    -- The tag spans the glow width, so a neighbor anchored at its edge stays out of the glow.
    tag:SetSize(ceil(text:GetStringWidth()) + 2 * NEW_TAG_GLOW_PAD_X, ceil(text:GetStringHeight()))

    local glow = tag:CreateTexture(nil, "ARTWORK")
    glow:SetTexture(NEW_TAG_GLOW_TEXTURE)
    glow:SetBlendMode("ADD")
    glow:SetPoint("LEFT")
    glow:SetPoint("RIGHT")
    glow:SetHeight(NEW_TAG_GLOW_HEIGHT)
    SetVertexColor(glow, colors.glow)

    local pulse = glow:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.35)
    fade:SetDuration(NEW_TAG_PULSE_SECONDS)
    fade:SetSmoothing("IN_OUT")
    tag:SetScript("OnShow", function()
        pulse:Play()
    end)
    tag:SetScript("OnHide", function()
        pulse:Stop()
    end)

    tag:Hide()
    return tag
end

---@class TextInputConfig : ComponentConfig
---@field label string
---@field value? string Deprecated, use get
---@field get? fun(): string Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field width? number Input width
---@field labelWidth? number
---@field numeric? boolean
---@field tooltip? TooltipText
---@field onChange? fun(text: string) Runs on Enter and on focus loss

---@class TextInputHolder : ControlHolder
---@field label FontString
---@field editBox EditBox
---@field SetValue fun(self: TextInputHolder, text?: string)
---@field GetValue fun(self: TextInputHolder): string
---@field SetTextColor fun(self: TextInputHolder, color?: RGBA) Nil for the text color of the theme state

---@param parent Frame
---@param config TextInputConfig
---@return TextInputHolder
function Components.TextInput(parent, config)
    local width = config.width or 150
    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 80, 80)

    local holder = CreateFrame("Frame", nil, parent) --[[@as TextInputHolder]]
    holder:SetSize(labelWidth + LabelGap(labelWidth) + width, 20)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)

    local editBox, inputContainer = PanelEditBox(holder, "GameFontHighlightSmall")
    inputContainer:SetSize(width, 18)
    inputContainer:SetPoint("LEFT", label, "RIGHT", LabelGap(labelWidth), 0)
    if config.numeric then
        editBox:SetNumeric(true)
    end
    local initialText = config.get and config.get() or config.value
    if initialText then
        editBox:SetText(initialText)
    end
    holder.editBox = editBox

    -- A SetScript on OnEditFocusLost replaces the focus paint of StyleEditBox.
    if config.onChange then
        editBox:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            WriteFrom(holder, config.onChange, self:GetText())
        end)
        editBox:HookScript("OnEditFocusLost", function(self)
            WriteFrom(holder, config.onChange, self:GetText())
        end)
    else
        editBox:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
        end)
    end

    function holder:SetValue(text)
        editBox:SetText(text or "")
    end

    function holder:GetValue()
        return editBox:GetText()
    end

    function holder:SetEnabled(enabled)
        editBox:SetEnabled(enabled)
        SetLabelEnabled(label, enabled)
        inputContainer:SetBoxEnabled(enabled)
    end

    function holder:SetTextColor(color)
        inputContainer:SetBoxTextColor(color)
    end

    function holder:Refresh()
        -- A focused field keeps the typed text, and it saves on Enter or on focus loss.
        if config.get and not editBox:HasFocus() then
            editBox:SetText(config.get() or "")
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    local tooltip = config.tooltip
    if tooltip then
        HookHoverTooltip(holder, { editBox }, function()
            ShowTooltip(holder, tooltip.title, tooltip.desc, "ANCHOR_TOP")
        end)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, ControlName(config))
    end

    return holder
end

-- ============================================================================
-- SEARCH BOX
-- ============================================================================

local SEARCH_BOX = {
    height = 20,
    glyphSize = 12,
    clearSize = 16,
    -- The left text inset: the glyph, plus the gap to the text.
    textLeft = 22,
    glyphTexture = "Interface\\AddOns\\BuffReminders\\Media\\search.tga",
}

---The small x at the right end of a field.
---@param parent Frame
---@param onClick fun()
---@return Button
local function CreateClearButton(parent, onClick)
    local tokens = Theme.search
    local clear = CreateFrame("Button", nil, parent)
    clear:SetSize(SEARCH_BOX.clearSize, SEARCH_BOX.clearSize)
    clear:SetPoint("RIGHT", -3, 0)
    local glyph = clear:CreateTexture(nil, "ARTWORK")
    glyph:SetTexture(CLEAR_GLYPH_TEXTURE)
    glyph:SetSize(8, 8)
    glyph:SetPoint("CENTER")
    SetVertexColor(glyph, tokens.clear)
    clear:SetScript("OnEnter", function()
        SetVertexColor(glyph, tokens.clearHover)
    end)
    clear:SetScript("OnLeave", function()
        SetVertexColor(glyph, tokens.clear)
    end)
    clear:SetScript("OnClick", onClick)
    return clear
end

---@class SearchBoxConfig
---@field width number
---@field placeholder string
---@field tooltip? TooltipText

---@class SearchBox : Frame
---@field box Frame The parent of a caller part inside the box
---@field editBox EditBox
---@field clear Button A caller part that sits left of the clear button anchors to it
---@field SetRightInset fun(self: SearchBox, width: number) Reserves the width of a caller part while the box has text

---A text box with a search glyph, a placeholder, and a clear button. Escape is the choice of the caller.
---@param parent Frame
---@param config SearchBoxConfig
---@return SearchBox
function Components.SearchBox(parent, config)
    local tokens = Theme.search
    local holder = CreateFrame("Frame", nil, parent) --[[@as SearchBox]]
    holder:SetSize(config.width, SEARCH_BOX.height)
    local editBox, box = PanelEditBox(holder, "GameFontHighlightSmall")
    editBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    holder.editBox = editBox
    box:SetAllPoints(holder)

    local glyph = box:CreateTexture(nil, "OVERLAY")
    glyph:SetTexture(SEARCH_BOX.glyphTexture)
    glyph:SetSize(SEARCH_BOX.glyphSize, SEARCH_BOX.glyphSize)
    glyph:SetPoint("LEFT", editBox, "LEFT", (SEARCH_BOX.textLeft - SEARCH_BOX.glyphSize) / 2 - 1, 0)

    -- The text inset and the placeholder share one left edge, so the text does not move on the first key.
    local placeholder = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    placeholder:SetPoint("LEFT", editBox, "LEFT", SEARCH_BOX.textLeft, 0)
    SetTextColor(placeholder, Theme.editBox.defaultText)
    placeholder:SetText(config.placeholder)

    local clear = CreateClearButton(box, function()
        editBox:SetText("")
        editBox:SetFocus()
    end)
    clear:SetFrameLevel(editBox:GetFrameLevel() + 2)
    clear:Hide()
    holder.clear = clear
    holder.box = box

    local function PaintSearchGlyph()
        local active = editBox:HasFocus() or editBox:GetText() ~= ""
        SetVertexColor(glyph, active and tokens.glyphActive or tokens.glyph)
    end
    editBox:HookScript("OnEditFocusGained", PaintSearchGlyph)
    editBox:HookScript("OnEditFocusLost", PaintSearchGlyph)

    local tooltip = config.tooltip
    if tooltip then
        editBox:HookScript("OnEnter", function(self)
            ShowTooltip(self, tooltip.title, tooltip.desc, "ANCHOR_BOTTOM")
        end)
        editBox:HookScript("OnLeave", HideTooltip)
    end

    local rightInset = 0

    local function Sync()
        local hasText = editBox:GetText() ~= ""
        placeholder:SetShown(not hasText)
        clear:SetShown(hasText)
        local right = 4
        if hasText then
            right = right + SEARCH_BOX.clearSize + rightInset
        end
        editBox:SetTextInsets(SEARCH_BOX.textLeft, right, 0, 0)
        PaintSearchGlyph()
    end

    function holder:SetRightInset(width)
        rightInset = width
        Sync()
    end

    editBox:HookScript("OnTextChanged", Sync)
    Sync()
    return holder
end

-- ============================================================================
-- KEY FIELD
-- ============================================================================

---@class KeyCatcherConfig
---@field onStart fun()
---@field onStop fun() Runs at a cancel, and before onCapture
---@field onCapture fun(key: string) Gets the key chord

---A hidden frame that takes the next key, controller button or mouse button while it shows. Show starts it,
---and Hide, Escape or a left or right click cancels it.
---@param config KeyCatcherConfig
---@return Button
function Components.KeyCatcher(config)
    -- Covers the screen, so that a wheel step or a side button reaches neither the page nor the game.
    -- A page clips its children, so the parent is UIParent.
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetFrameStrata("TOOLTIP")
    catcher:SetAllPoints(UIParent)
    catcher:RegisterForClicks("AnyDown")
    catcher:EnableMouseWheel(true)
    catcher:Hide()

    local function Capture(input)
        local key = GetConvertedKeyOrButton(input)
        if key == "ESCAPE" or key == "BUTTON1" or key == "BUTTON2" then
            catcher:Hide()
            return
        end
        if IsKeyPressIgnoredForBinding(key) then
            return
        end
        local chord = CreateKeyChordStringUsingMetaKeyState(key)
        catcher:Hide()
        config.onCapture(chord)
    end

    catcher:SetScript("OnShow", function(self)
        self:EnableKeyboard(true)
        self:EnableGamePadButton(true)
        HideTooltip()
        config.onStart()
    end)
    catcher:SetScript("OnHide", config.onStop)
    catcher:SetScript("OnKeyDown", function(_, key)
        Capture(key)
    end)
    catcher:SetScript("OnGamePadButtonDown", function(_, key)
        Capture(key)
    end)
    catcher:SetScript("OnClick", function(_, button)
        Capture(button)
    end)
    catcher:SetScript("OnMouseWheel", function(_, delta)
        Capture(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
    end)
    return catcher
end

---@class KeySlotConfig
---@field x number Left edge of the slot, from the left edge of the holder
---@field width number
---@field emptyText string Shown while the slot holds no key
---@field get fun(): string?
---@field onClear fun()

---@class KeyFieldConfig
---@field label string
---@field labelWidth number
---@field slots KeySlotConfig[]
---@field tooltip TooltipText
---@field onCapture fun(key: string) Binds the key chord. The key decides its slot, not the clicked slot
---@field onReset fun() The result of the last capture is out of date

---@class KeyFieldHolder : ControlHolder
---@field label FontString

---A row of slots that show the keybindings of one action, and bind the next key after a click.
---@param parent Frame
---@param config KeyFieldConfig
---@return KeyFieldHolder
function Components.KeyField(parent, config)
    -- The same room on both sides keeps the key in the middle beside the clear button.
    local TEXT_INSET = 22
    local KEY_ICON_SIZE = 24

    local holder = CreateFrame("Frame", nil, parent) --[[@as KeyFieldHolder]]
    local last = config.slots[#config.slots]
    holder:SetSize(last.x + last.width, 26)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(config.labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(config.label)
    holder.label = label

    local listening, hovered ---@type KeySlotConfig?, KeySlotConfig?
    -- PLAYER_REGEN_DISABLED fires before the lockdown, so the events set the state.
    local inCombat = InCombatLockdown()
    local paints = {} ---@type fun()[]

    local function Paint()
        SetLabelEnabled(label, not inCombat)
        for _, paint in ipairs(paints) do
            paint()
        end
    end

    local catcher = Components.KeyCatcher({
        onStart = function()
            config.onReset()
            Paint()
        end,
        onStop = function()
            listening = nil
            Paint()
        end,
        onCapture = function(key)
            config.onCapture(key)
            Paint()
        end,
    })

    local tooltip = config.tooltip
    label:EnableMouse(true)
    label:SetScript("OnEnter", function()
        ShowTooltip(label, tooltip.title, tooltip.desc, "ANCHOR_TOP")
    end)
    label:SetScript("OnLeave", HideTooltip)

    for _, slot in ipairs(config.slots) do
        local field = CreateFrame("Button", nil, holder)
        field:SetSize(slot.width, 22)
        field:SetPoint("LEFT", slot.x, 0)
        local surface = CreateSurface(field)
        local keyText = field:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        keyText:SetWordWrap(false)
        keyText:SetJustifyH("CENTER")
        local clear = CreateClearButton(field, function()
            slot.onClear()
            config.onReset()
            Paint()
        end)

        paints[#paints + 1] = function()
            local styles = Theme.editBox
            local style = styles.normal
            if inCombat then
                style = styles.disabled
            elseif listening == slot then
                style = styles.focus
            elseif hovered == slot then
                style = styles.hover
            end
            PaintSurface(surface, style)
            -- The clear button hides while the slot listens, so the longer text takes its room.
            local inset = listening == slot and 4 or TEXT_INSET
            keyText:SetPoint("LEFT", inset, 0)
            keyText:SetPoint("RIGHT", -inset, 0)
            local key = slot.get()
            if listening == slot then
                keyText:SetText(L["Component.KeyField.Listening"])
            elseif key then
                -- The parentheses drop the second result.
                keyText:SetText((Components.KeyLabel(key, KEY_ICON_SIZE, inCombat and style.text or nil)))
            else
                keyText:SetText(slot.emptyText)
            end
            SetTextColor(keyText, key and listening ~= slot and style.text or styles.defaultText)
            clear:SetShown(key ~= nil and listening ~= slot and not inCombat)
        end

        field:SetScript("OnEnter", function()
            hovered = slot
            Paint()
            if not inCombat then
                ShowTooltip(field, tooltip.title, tooltip.desc, "ANCHOR_TOP")
            end
        end)
        field:SetScript("OnLeave", function()
            hovered = nil
            Paint()
            HideTooltip()
        end)
        field:SetScript("OnClick", function()
            if not inCombat then
                listening = slot
                catcher:Show()
            end
        end)
    end

    function holder:SetEnabled(enabled)
        inCombat = not enabled
        if inCombat then
            catcher:Hide()
        end
        Paint()
    end

    function holder:Refresh()
        self:SetEnabled(not InCombatLockdown())
    end

    holder:SetScript("OnEvent", function(self, event)
        if event == "UPDATE_BINDINGS" then
            Paint()
        else
            self:SetEnabled(event == "PLAYER_REGEN_ENABLED")
        end
    end)
    BR.Client.RegisterEvent(holder, "UPDATE_BINDINGS")
    BR.Client.RegisterEvent(holder, "PLAYER_REGEN_DISABLED")
    BR.Client.RegisterEvent(holder, "PLAYER_REGEN_ENABLED")
    holder:SetScript("OnHide", function()
        catcher:Hide()
        config.onReset()
    end)

    AttachDisabledReason(holder, function()
        return not inCombat
    end, L["DisabledReason.KeybindingCombat"], config.label)
    tinsert(RefreshableComponents, holder)
    Paint()
    return holder
end

-- ============================================================================
-- NUMBER FIELD
-- ============================================================================

---@class NumberFieldConfig : ComponentConfig, MarkConfig
---@field label string
---@field min number
---@field max number
---@field step? number In stored units. Default 1
---@field labelWidth? number
---@field get? fun(): number Read at build and on Refresh()
---@field enabled? fun(): boolean
---@field onChange? fun(value: number)
---@field unit? string Shown after the number inside the field, for example "px"
---@field formatValue? fun(value: number): string The whole text of the field, for a value with its own word
---@field tooltip? TooltipText
---@field wellTexts? string[] The widest texts of a column of fields, so that their wells share one width

local NUMBER_BUTTON_SIZE = 18
local NUMBER_BUTTON_GAP = 2

---@param texts string[] The widest texts that the well shows
---@return number
local function NumberWellWidth(texts)
    local textWidth = 0
    for _, text in ipairs(texts) do
        textWidth = max(textWidth, MeasureTextWidth(text, "GameFontHighlightSmall"))
    end
    return max(28, textWidth + 12)
end

---@param labelWidth number
---@param wellWidth number
---@return number
local function NumberHolderWidth(labelWidth, wellWidth)
    return labelWidth + LabelGap(labelWidth) + wellWidth + (NUMBER_BUTTON_SIZE + NUMBER_BUTTON_GAP) * 2
end

---The width of a Components.NumberField holder.
---@param labelWidth number
---@param texts string[] The widest texts that the well shows, for example the min and the max with the unit
---@return number
function Components.NumberFieldWidth(labelWidth, texts)
    return NumberHolderWidth(labelWidth, NumberWellWidth(texts))
end

---@class NumberFieldHolder : ControlHolder
---@field label FontString
---@field SetValue fun(self: NumberFieldHolder, val: number) Clamps to the range
---@field GetValue fun(self: NumberFieldHolder): number

---A number in an edit box well, with its unit inside, between a - and a + button. A click on the
---number types a value, and the buttons step it.
---@param parent Frame
---@param config NumberFieldConfig
---@return NumberFieldHolder
function Components.NumberField(parent, config)
    local GLYPH_LENGTH = 8
    local GLYPH_THICKNESS = 2
    local REPEAT_DELAY = 0.4
    local REPEAT_INTERVAL = 0.06
    local SHIFT_STEPS = 5
    local FONT = "GameFontHighlightSmall"

    local step = config.step or 1
    local lo, hi = config.min, config.max
    local unit = config.unit
    local formatValue = config.formatValue
    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 70, 70)

    ---@param value number
    ---@return string
    local function NumberText(value)
        return tostring(floor(value * 100 + 0.5) / 100)
    end

    ---@param value number
    ---@return string
    local function DisplayText(value)
        if formatValue then
            return formatValue(value)
        end
        return UnitText(NumberText(value), unit)
    end

    ---@param value number
    ---@return number
    local function Clamp(value)
        return max(lo, min(hi, floor(value / step + 0.5) * step))
    end

    local fieldWidth = NumberWellWidth(config.wellTexts or { DisplayText(lo), DisplayText(hi) })

    local holder = CreateFrame("Frame", nil, parent) --[[@as NumberFieldHolder]]
    holder:SetSize(NumberHolderWidth(labelWidth, fieldWidth), 20)

    local label = holder:CreateFontString(nil, "OVERLAY", FONT)
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)

    local tooltip = config.tooltip
    if tooltip then
        Components.LabelTooltip(holder, label, tooltip)
    end

    local currentValue = lo
    if config.get then
        currentValue = config.get()
    end
    local isEnabled, isFocused = true, false

    local editBox, field = PanelEditBox(holder, FONT)
    editBox:SetJustifyH("CENTER")
    field:SetSize(fieldWidth, NUMBER_BUTTON_SIZE)
    field:EnableMouse(true)
    -- The hover hooks of the styling turn the mouse of the edit box on. It takes the mouse only
    -- while it types, so that a click on the number reaches the field.
    editBox:EnableMouse(false)

    -- Every part shows the hint over the well, so the tooltip stays still while the cursor crosses them.
    local function ShowHint()
        if isEnabled then
            ShowTooltip(field, L["Component.AdjustValue"], L["Component.AdjustValue.Desc"], "ANCHOR_TOP")
        end
    end

    local buttons = {} ---@type { Paint: fun(), Release: fun() }[]
    local function PaintButtons()
        for _, button in ipairs(buttons) do
            button.Paint()
        end
    end

    local function ShowValue()
        if isFocused then
            editBox:SetText(NumberText(currentValue))
            editBox:HighlightText()
        else
            editBox:SetText(DisplayText(currentValue))
        end
        PaintButtons()
    end

    ---@param value number
    local function Commit(value)
        value = Clamp(value)
        if value == currentValue then
            return
        end
        currentValue = value
        ShowValue()
        if config.onChange then
            WriteFrom(holder, config.onChange, value)
        end
    end

    ---@param direction -1|1
    local function Step(direction)
        if isEnabled then
            Commit(currentValue + direction * (IsShiftKeyDown() and SHIFT_STEPS or 1) * step)
        end
    end

    ---@param direction -1|1
    ---@return Button
    local function StepButton(direction)
        local btn = CreateFrame("Button", nil, holder)
        btn:SetSize(NUMBER_BUTTON_SIZE, NUMBER_BUTTON_SIZE)
        local surface = CreateSurface(btn)
        local bar = btn:CreateTexture(nil, "OVERLAY")
        bar:SetSize(GLYPH_LENGTH, GLYPH_THICKNESS)
        bar:SetPoint("CENTER")
        local glyph = { bar }
        if direction > 0 then
            local stem = btn:CreateTexture(nil, "OVERLAY")
            stem:SetSize(GLYPH_THICKNESS, GLYPH_LENGTH)
            stem:SetPoint("CENTER")
            glyph[2] = stem
        end
        local isPressed = false

        local function Paint()
            local styles = Theme.numberField
            local atLimit = currentValue >= hi
            if direction < 0 then
                atLimit = currentValue <= lo
            end
            local style = styles.normal
            if not isEnabled or atLimit then
                style = styles.disabled
            elseif isPressed then
                style = styles.pressed
            elseif btn:IsMouseOver() then
                style = styles.hover
            end
            PaintSurface(surface, style)
            for _, texture in ipairs(glyph) do
                SetColorTexture(texture, style.text)
            end
        end

        local function Release()
            isPressed = false
            btn:SetScript("OnUpdate", nil)
            Paint()
        end

        btn:SetScript("OnEnter", function()
            Paint()
            ShowHint()
        end)
        btn:SetScript("OnLeave", function()
            Paint()
            HideTooltip()
        end)
        btn:SetScript("OnMouseDown", function(_, button)
            if button ~= "LeftButton" or not isEnabled then
                return
            end
            isPressed = true
            Step(direction)
            local wait = REPEAT_DELAY
            btn:SetScript("OnUpdate", function(_, elapsed)
                -- A release outside the game window sends no mouse up.
                if not IsMouseButtonDown("LeftButton") then
                    Release()
                    return
                end
                wait = wait - elapsed
                if wait <= 0 then
                    wait = REPEAT_INTERVAL
                    if btn:IsMouseOver() then
                        Step(direction)
                    end
                end
            end)
            Paint()
        end)
        btn:SetScript("OnMouseUp", Release)
        -- A hide during a hold sends no mouse up.
        btn:HookScript("OnHide", Release)

        buttons[#buttons + 1] = { Paint = Paint, Release = Release }
        return btn
    end

    local minus = StepButton(-1)
    minus:SetPoint("LEFT", label, "RIGHT", LabelGap(labelWidth), 0)
    field:SetPoint("LEFT", minus, "RIGHT", NUMBER_BUTTON_GAP, 0)
    StepButton(1):SetPoint("LEFT", field, "RIGHT", NUMBER_BUTTON_GAP, 0)

    field:HookScript("OnEnter", ShowHint)
    field:HookScript("OnLeave", HideTooltip)
    -- The base click of StyleEditBox gives the focus. The edit box takes the mouse only while it has the focus.
    field:HookScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and isEnabled then
            editBox:EnableMouse(true)
        end
    end)

    editBox:HookScript("OnEditFocusGained", function()
        isFocused = true
        ShowValue()
    end)
    -- Escape clears the focus, so a lost focus without Enter cancels the typed value.
    editBox:HookScript("OnEditFocusLost", function()
        isFocused = false
        editBox:EnableMouse(false)
        ShowValue()
    end)
    editBox:SetScript("OnEnterPressed", function(self)
        local typed = tonumber(self:GetText():match("^%s*([-+]?[%d%.]+)"))
        self:ClearFocus()
        if typed then
            Commit(typed)
        end
    end)
    editBox:SetScript("OnArrowPressed", function(_, key)
        if key == "UP" then
            Step(1)
        elseif key == "DOWN" then
            Step(-1)
        end
    end)

    ShowValue()

    function holder:SetValue(val)
        currentValue = max(lo, min(hi, val))
        ShowValue()
    end

    function holder:GetValue()
        return currentValue
    end

    function holder:SetEnabled(enabled)
        isEnabled = enabled
        SetLabelEnabled(label, enabled)
        field:SetBoxEnabled(enabled)
        if not enabled then
            editBox:ClearFocus()
            for _, button in ipairs(buttons) do
                button.Release()
            end
        end
        PaintButtons()
    end

    function holder:Refresh()
        if config.get then
            currentValue = config.get()
            ShowValue()
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, ControlName(config))
    end

    Components.AttachMark(holder, config)

    return holder
end

-- ============================================================================
-- COLOR SWATCH
-- ============================================================================

---@class ColorSwatchConfig : ComponentConfig, MarkConfig
---@field label? string
---@field get? fun(): number, number, number, number?
---@field enabled? fun(): boolean
---@field onChange fun(r: number, g: number, b: number, a?: number)
---@field hasOpacity? boolean Shows the opacity slider of the color picker
---@field labelWidth? number

-- One swatch at a time owns the color picker. Its close callback runs when the
-- picker hides, or when another swatch takes the picker over.
local colorPickerOnClose
local colorPickerHooked = false

---@param onClose fun()
local function WatchColorPicker(onClose)
    if not colorPickerHooked then
        colorPickerHooked = true
        ColorPickerFrame:HookScript("OnHide", function()
            local callback = colorPickerOnClose
            colorPickerOnClose = nil
            if callback then
                callback()
            end
        end)
    end
    local previous = colorPickerOnClose
    colorPickerOnClose = onClose
    if previous and previous ~= onClose then
        previous()
    end
end

local SWATCH_SIZE = 16

---@param labelWidth number
---@return number
local function SwatchBoxRight(labelWidth)
    return labelWidth + LABEL_GAP + SWATCH_SIZE
end

---@return number
local function SwatchAlphaWidth()
    return 4 + MeasureTextWidth("100%", "GameFontHighlightSmall") + 4
end

---The width from the left of a Components.ColorSwatch to the right of its box, or of its opacity text.
---@param labelWidth number
---@param hasOpacity? boolean
---@return number
function Components.ColorSwatchWidth(labelWidth, hasOpacity)
    return SwatchBoxRight(labelWidth) + (hasOpacity and SwatchAlphaWidth() or 0)
end

---@class ColorSwatchHolder : ControlHolder
---@field label FontString
---@field SetColor fun(self: ColorSwatchHolder, r: number, g: number, b: number, a?: number) Nil a keeps the alpha
---@field GetColor fun(self: ColorSwatchHolder): number, number, number, number

---A click opens ColorPickerFrame.
---@param parent Frame
---@param config ColorSwatchConfig
---@return ColorSwatchHolder
function Components.ColorSwatch(parent, config)
    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 70, 0)

    -- At a larger font, the "100%" alpha text is wider than the 50-pixel floor.
    local alphaW = config.hasOpacity and SwatchAlphaWidth() or 0
    local trailingW = max(50, alphaW)

    local holder = CreateFrame("Frame", nil, parent) --[[@as ColorSwatchHolder]]
    holder:SetSize(SwatchBoxRight(labelWidth) + trailingW, 20)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    if config.label then
        label:SetText(config.label)
    end
    holder.label = label
    SetTextColor(label, Theme.text)

    local swatchBtn = CreateFrame("Button", nil, holder)
    swatchBtn:SetSize(SWATCH_SIZE, SWATCH_SIZE)
    swatchBtn:SetPoint("LEFT", label, "RIGHT", LABEL_GAP, 0)
    local swatchColors = Theme.swatch
    local swatchFill = swatchBtn:CreateTexture(nil, "BACKGROUND", nil, -7)
    swatchFill:SetAllPoints()
    local swatchEdge = CreateRing(swatchBtn, "BACKGROUND", -6, 0)
    PaintRing(CreateRing(swatchBtn, "BACKGROUND", -5, 1, true), swatchColors.inner)

    local currentR, currentG, currentB, currentA = 1, 1, 1, 1
    if config.get then
        local r, g, b, a = config.get()
        currentR, currentG, currentB = r, g, b
        currentA = a or 1
    end
    local isEnabled = true
    local isHovered, isPickerOpen = false, false
    local openEdge = swatchColors.open
    local function PaintSwatchEdge()
        local edge = swatchColors.normal
        if not isEnabled then
            edge = swatchColors.disabled
        elseif isPickerOpen and openEdge then
            edge = openEdge
        elseif isHovered then
            edge = swatchColors.hover
        end
        PaintRing(swatchEdge, edge)
    end

    local alphaText
    if config.hasOpacity then
        alphaText = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        alphaText:SetPoint("LEFT", swatchBtn, "RIGHT", 4, 0)
        alphaText:SetWordWrap(false)
        alphaText:SetText(floor(currentA * 100) .. "%")
        SetTextColor(alphaText, Theme.text)
    end

    local function UpdateSwatchColor()
        swatchFill:SetColorTexture(currentR, currentG, currentB, 1)
        if alphaText then
            alphaText:SetText(floor(currentA * 100) .. "%")
        end
    end
    UpdateSwatchColor()
    PaintSwatchEdge()

    swatchBtn:SetScript("OnEnter", function()
        isHovered = true
        PaintSwatchEdge()
    end)
    swatchBtn:SetScript("OnLeave", function()
        isHovered = false
        PaintSwatchEdge()
    end)

    swatchBtn:SetScript("OnClick", function()
        if not isEnabled then
            return
        end
        -- The watch runs the close callback of the previous owner, which can be this swatch.
        WatchColorPicker(function()
            isPickerOpen = false
            PaintSwatchEdge()
        end)
        isPickerOpen = true
        PaintSwatchEdge()
        local prevR, prevG, prevB, prevA = currentR, currentG, currentB, currentA
        local info = {
            r = currentR,
            g = currentG,
            b = currentB,
            hasOpacity = config.hasOpacity or false,
            opacity = config.hasOpacity and currentA or nil,
            swatchFunc = function()
                local r, g, b = ColorPickerFrame:GetColorRGB()
                currentR, currentG, currentB = r, g, b
                if config.hasOpacity then
                    currentA = ColorPickerFrame:GetColorAlpha()
                end
                UpdateSwatchColor()
                WriteFrom(holder, config.onChange, currentR, currentG, currentB, config.hasOpacity and currentA or nil)
            end,
            cancelFunc = function()
                currentR, currentG, currentB, currentA = prevR, prevG, prevB, prevA
                UpdateSwatchColor()
                WriteFrom(holder, config.onChange, prevR, prevG, prevB, config.hasOpacity and prevA or nil)
            end,
        }
        ColorPickerFrame:SetupColorPickerAndShow(info)
    end)

    function holder:SetColor(r, g, b, a)
        currentR, currentG, currentB = r, g, b
        if a then
            currentA = a
        end
        UpdateSwatchColor()
    end

    function holder:GetColor()
        return currentR, currentG, currentB, currentA
    end

    function holder:SetEnabled(enabled)
        isEnabled = enabled
        SetLabelEnabled(label, enabled)
        if alphaText then
            SetLabelEnabled(alphaText, enabled)
        end
        swatchBtn:SetAlpha(enabled and 1 or 0.35)
        PaintSwatchEdge()
    end

    function holder:Refresh()
        if config.get then
            local r, g, b, a = config.get()
            currentR, currentG, currentB = r, g, b
            currentA = a or 1
            UpdateSwatchColor()
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason, ControlName(config))
    end

    Components.AttachMark(holder, config)

    return holder
end

---@class TextAreaConfig : ComponentConfig
---@field width number
---@field height number
---@field readOnly? boolean
---@field copyOnly? boolean The text exists for Ctrl+C: typed text reverts, and focus or a click selects all
---@field onCopy? fun() Called on Ctrl+C in a copyOnly area. An addon cannot read the clipboard, so the key press is
---the only sign
---@field onTextChanged? fun(text: string)
---@field onFocusGained? fun()
---@field onFocusLost? fun()

---@class TextAreaHolder : EditBoxContainer
---@field editBox EditBox
---@field scrollFrame ScrollFrame
---@field SetText fun(self: TextAreaHolder, text?: string)
---@field GetText fun(self: TextAreaHolder): string
---@field HighlightText fun(self: TextAreaHolder)
---@field SetFocus fun(self: TextAreaHolder)
---@field ClearFocus fun(self: TextAreaHolder)

---Multiline, with no scrollbar. The mouse wheel scrolls.
---@param parent Frame
---@param config TextAreaConfig
---@return TextAreaHolder
function Components.TextArea(parent, config)
    local holder = CreateFrame("Frame", nil, parent) --[[@as TextAreaHolder]]
    holder:SetSize(config.width, config.height)

    local scrollFrame = CreateFrame("ScrollFrame", nil, holder)
    scrollFrame:SetPoint("TOPLEFT", 1, -1)
    scrollFrame:SetPoint("BOTTOMRIGHT", -1, 1)
    scrollFrame:SetClipsChildren(true)
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll()
        local maxScroll = max(0, self:GetScrollChild():GetHeight() - self:GetHeight())
        local newScroll = max(0, min(maxScroll, current - delta * 20))
        self:SetVerticalScroll(newScroll)
    end)

    local editBox = CreateFrame("EditBox", nil, scrollFrame)
    editBox:SetMultiLine(true)
    editBox:SetFontObject("GameFontHighlightSmall")
    -- The client sizes a multiline box to its text. A box held taller draws no cursor,
    -- so the holder takes the clicks below the text.
    editBox:SetWidth(config.width - 4)
    editBox:SetAutoFocus(false)
    editBox:SetTextInsets(6, 6, 6, 6)
    editBox:EnableMouse(true)

    holder:EnableMouse(true)
    holder:SetScript("OnMouseDown", function()
        editBox:SetFocus()
        if not config.copyOnly then
            editBox:SetCursorPosition(#editBox:GetText())
        end
    end)

    if config.readOnly then
        editBox:SetScript("OnChar", function() end)
        editBox:SetScript("OnKeyDown", function() end)
    end

    scrollFrame:SetScrollChild(editBox)
    holder.editBox = editBox
    holder.scrollFrame = scrollFrame

    editBox:SetScript("OnEditFocusGained", function(self)
        if config.onFocusGained then
            config.onFocusGained()
        end
    end)

    editBox:SetScript("OnEditFocusLost", function(self)
        if config.onFocusLost then
            config.onFocusLost()
        end
    end)

    editBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    editBox:SetScript("OnTextChanged", function(self)
        if config.onTextChanged then
            config.onTextChanged(self:GetText())
        end
    end)

    -- Scroll the cursor line into view. y is the negative offset from the top of the box.
    editBox:SetScript("OnCursorChanged", function(self, _, y, _, lineHeight)
        -- SetText also moves the cursor, to the end, and a filled box opens at the top.
        if not self:HasFocus() then
            return
        end
        scrollFrame:UpdateScrollChildRect()
        local top = -y
        local scroll = scrollFrame:GetVerticalScroll()
        local view = scrollFrame:GetHeight()
        if top < scroll then
            scrollFrame:SetVerticalScroll(top)
        elseif top + lineHeight > scroll + view then
            scrollFrame:SetVerticalScroll(top + lineHeight - view)
        end
    end)

    -- After the SetScript calls above, so they do not replace the paint hooks.
    DecorateEditBox(holder, editBox)
    if config.readOnly then
        holder:SetBoxTextColor(Theme.editBox.readOnly)
    end

    local copyText = ""
    if config.copyOnly then
        editBox:HookScript("OnTextChanged", function(self, userInput)
            if userInput then
                self:SetText(copyText)
                self:HighlightText()
            end
        end)
        -- A script passes its own arguments, and HighlightText reads them as a range.
        local function SelectAll(self)
            self:HighlightText()
        end
        editBox:HookScript("OnEditFocusGained", SelectAll)
        -- A click places the cursor, so the area selects its text again.
        editBox:HookScript("OnMouseUp", SelectAll)
        editBox:HookScript("OnKeyDown", function(_, key)
            if config.onCopy and key == "C" and (IsControlKeyDown() or IsMetaKeyDown()) then
                config.onCopy()
            end
        end)
    end

    if panelEditBoxes then
        tinsert(panelEditBoxes, editBox)
    end

    function holder:SetText(text)
        copyText = text or ""
        editBox:SetText(copyText)
    end

    function holder:GetText()
        return editBox:GetText()
    end

    function holder:HighlightText()
        editBox:HighlightText()
    end

    function holder:SetFocus()
        editBox:SetFocus()
    end

    function holder:ClearFocus()
        editBox:ClearFocus()
    end

    return holder
end

-- ============================================================================
-- APPEARANCE GRID
-- ============================================================================

---@class AppearanceGridConfig
---@field get fun(key: string): any
---@field set fun(key: string, value: any)
---@field setMulti fun(changes: table)              Writes several settings in one call
---@field isLinked fun(): boolean                   True while width and height are linked
---@field onLink fun()
---@field onUnlink fun()
---@field enabled? fun(): boolean                   Applies to every control, nil for always enabled
---@field masqueCheck? fun(): boolean               True while Masque is active, which disables zoom and border
---@field mark? fun(keys: string[], name: string, text: MarkText): OverrideState? The mark of each control, nil for no dot
---@field disabledReason? string|fun(): string     Hover text while `enabled` returns false
---@field labelWidth number                        The name width of the left column
---@field column2X number                          The x of the second column, with room for its mark gutter left of it
---@field column2LabelWidth number                 The name width of the second column
---@field zoomMax? number
---@field spacing? boolean                         true adds the Spacing slider, an own key with no mark
---@field borderBlocked? fun(): boolean             True when the border does not draw, which disables its slider
---@field borderBlockedReason? string|fun(): string Hover text while `borderBlocked` returns true

---A format that shows a number key as its slider does.
---@param key string
---@param unit? string
---@param scale? number The factor from the stored value to the shown value
---@return CascadeFormat
local function NumberFormat(key, unit, scale)
    return function(read)
        return UnitText(floor(read(key) * (scale or 1) + 0.5), unit)
    end
end

local GRID_SLIDER_W = 70
Components.GRID_SLIDER_W = GRID_SLIDER_W
local GRID_LINK_BTN_W = 16
local GRID_LINK_GAP = 6

---The width of a slider of the appearance grid from the end of its name gap.
---@return number
local function AppearanceGridSliderWidth()
    -- "100%" is the widest value text.
    local valueWidth = SliderValueWidth(MeasureTextWidth("100%", "GameFontHighlightSmall"))
    return SliderHolderWidth(0, GRID_SLIDER_W, valueWidth) - LABEL_GAP
end

---The track demands of the appearance grid: the names of the left column, its slider and link, and the
---names of the right column.
---@return ColumnTracks
function Components.AppearanceGridColumns()
    return {
        name = Components.MeasureSharedLabelWidth(
            { L["Appearance.Height"], L["Appearance.Zoom"], L["Appearance.Spacing"] },
            nil,
            0
        ),
        mid1 = AppearanceGridSliderWidth() + GRID_LINK_GAP + GRID_LINK_BTN_W,
        name2 = Components.MeasureSharedLabelWidth(
            { L["Appearance.Width"], L["Appearance.Border"], L["Appearance.Alpha"] },
            nil,
            0
        ),
    }
end

---@param parent Frame
---@param config AppearanceGridConfig
---@return {frame: Frame, height: number}
function Components.AppearanceGrid(parent, config)
    local LW, LW2 = config.labelWidth, config.column2LabelWidth
    local COL2 = config.column2X
    local LINK_X = COL2 - COLUMN_MIN_GAP - GRID_LINK_BTN_W
    local ROW_H = max(24, MeasureTextHeight("Wg", "GameFontHighlightSmall") + 8)
    local FRAME_W = COL2 + LW2 + LABEL_GAP + AppearanceGridSliderWidth()
    local GRID_HEIGHT = ROW_H * 3

    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT")
    frame:SetSize(FRAME_W, GRID_HEIGHT)

    local enabled = config.enabled
    local masqueCheck = config.masqueCheck
    local mark = config.mark
    ---@param keys string[]
    ---@param label string
    ---@param format CascadeFormat
    ---@param equal? CascadeEqual
    ---@return OverrideState?
    local function Unit(keys, label, format, equal)
        if mark then
            return mark(keys, label, { format = format, equal = equal })
        end
    end

    local function baseEnabled()
        return not enabled or enabled()
    end
    local function masqueEnabled()
        return baseEnabled() and (not masqueCheck or not masqueCheck())
    end

    local function masqueActive()
        return masqueCheck ~= nil and masqueCheck()
    end
    -- Masque owns zoom and border, so they show no own value while it is active.
    local function MasqueUnit(keys, label, format)
        local state = Unit(keys, label, format)
        if not state then
            return state
        end
        local isOwn = state.isOwn
        state.isOwn = function()
            return not masqueActive() and isOwn()
        end
        return state
    end
    local function masqueDisabledReason()
        if masqueActive() then
            return L["Options.MasqueNote"]
        end
        local reason = config.disabledReason
        if type(reason) == "function" then
            return reason()
        end
        return reason
    end

    local widthHolder, heightHolder

    widthHolder = Components.Slider(frame, {
        label = L["Appearance.Width"],
        min = 16,
        max = 128,
        labelWidth = LW2,
        sliderWidth = GRID_SLIDER_W,
        override = Unit({ "squareIcon", "iconWidth" }, L["Appearance.Width"], function(read)
            local w = not read("squareIcon") and read("iconWidth")
            return tostring(floor(w or read("iconSize")))
        end, function(read, wider)
            -- A square icon takes its width from the height, so a stored width shows nowhere.
            if read("squareIcon") and wider("squareIcon") then
                return true
            end
            return read("squareIcon") == wider("squareIcon") and read("iconWidth") == wider("iconWidth")
        end),
        disabledReason = function()
            if baseEnabled() then
                return L["DisabledReason.SquareIcon"]
            end
            return ResolveDisabledReason(config.disabledReason)
        end,
        get = function()
            local w = not config.isLinked() and config.get("iconWidth")
            return w or config.get("iconSize")
        end,
        -- A square icon takes its width from the height.
        enabled = function()
            return baseEnabled() and not config.isLinked()
        end,
        onChange = function(val)
            config.set("iconWidth", val)
        end,
    })
    widthHolder:SetPoint("TOPLEFT", COL2, 0)

    local linkBtn = DimensionLink(frame, {
        isLinked = config.isLinked,
        enabled = enabled and baseEnabled or nil,
        -- The link edits the unit of the width.
        onLink = function()
            WriteFrom(widthHolder, config.onLink)
        end,
        onUnlink = function()
            WriteFrom(widthHolder, config.onUnlink)
        end,
    })
    linkBtn:SetPoint("TOPLEFT", LINK_X, 0)

    heightHolder = Components.Slider(frame, {
        label = L["Appearance.Height"],
        min = 16,
        max = 128,
        labelWidth = LW,
        sliderWidth = GRID_SLIDER_W,
        override = Unit({ "iconSize" }, L["Appearance.Height"], NumberFormat("iconSize")),
        disabledReason = config.disabledReason,
        get = function()
            return config.get("iconSize")
        end,
        enabled = enabled and baseEnabled or nil,
        onChange = function(val)
            config.set("iconSize", val)
            if widthHolder then
                widthHolder:Refresh()
            end
        end,
    })
    heightHolder:SetPoint("TOPLEFT", 0, 0)

    local zoomHolder = Components.Slider(frame, {
        label = L["Appearance.Zoom"],
        min = 0,
        max = config.zoomMax or 15,
        labelWidth = LW,
        sliderWidth = GRID_SLIDER_W,
        override = MasqueUnit({ "iconZoom" }, L["Appearance.Zoom"], NumberFormat("iconZoom", "%")),
        disabledReason = masqueDisabledReason,
        unit = "%",
        get = function()
            return config.get("iconZoom")
        end,
        enabled = masqueCheck and masqueEnabled or (enabled and baseEnabled or nil),
        onChange = function(val)
            config.set("iconZoom", val)
        end,
    })
    zoomHolder:SetPoint("TOPLEFT", 0, -ROW_H)

    local borderEnabled = masqueCheck and masqueEnabled or (enabled and baseEnabled or nil)
    local borderDisabledReason = masqueDisabledReason
    local borderBlocked = config.borderBlocked
    if borderBlocked then
        local gate = borderEnabled
        borderEnabled = function()
            return (not gate or gate()) and not borderBlocked()
        end
        borderDisabledReason = function()
            if not masqueActive() and borderBlocked() then
                return ResolveDisabledReason(config.borderBlockedReason)
            end
            return masqueDisabledReason()
        end
    end

    local borderHolder = Components.Slider(frame, {
        label = L["Appearance.Border"],
        min = 0,
        max = 8,
        labelWidth = LW2,
        sliderWidth = GRID_SLIDER_W,
        override = MasqueUnit({ "borderSize" }, L["Appearance.Border"], NumberFormat("borderSize", "px")),
        disabledReason = borderDisabledReason,
        unit = "px",
        get = function()
            return config.get("borderSize")
        end,
        enabled = borderEnabled,
        onChange = function(val)
            config.set("borderSize", val)
        end,
    })
    borderHolder:SetPoint("TOPLEFT", COL2, -ROW_H)

    if config.spacing then
        local spacingHolder = Components.Slider(frame, {
            label = L["Appearance.Spacing"],
            min = 0,
            max = 64,
            labelWidth = LW,
            sliderWidth = GRID_SLIDER_W,
            disabledReason = config.disabledReason,
            unit = "px",
            get = function()
                return config.get("spacing")
            end,
            enabled = enabled and baseEnabled or nil,
            onChange = function(val)
                config.set("spacing", val)
            end,
        })
        spacingHolder:SetPoint("TOPLEFT", 0, -ROW_H * 2)
    end

    local alphaHolder = Components.Slider(frame, {
        label = L["Appearance.Alpha"],
        min = 10,
        max = 100,
        labelWidth = LW2,
        sliderWidth = GRID_SLIDER_W,
        override = Unit({ "iconAlpha" }, L["Appearance.Alpha"], NumberFormat("iconAlpha", "%", 100)),
        disabledReason = config.disabledReason,
        unit = "%",
        get = function()
            return floor(config.get("iconAlpha") * 100)
        end,
        enabled = enabled and baseEnabled or nil,
        onChange = function(val)
            config.set("iconAlpha", val / 100)
        end,
    })
    alphaHolder:SetPoint("TOPLEFT", COL2, -ROW_H * 2)

    frame:SetSize(FRAME_W, GRID_HEIGHT)

    return {
        frame = frame,
        height = GRID_HEIGHT,
    }
end

---@param editBoxes EditBox[] The edit box list of the options panel
function Components.SetEditBoxesRef(editBoxes)
    panelEditBoxes = editBoxes
end

---A dialog tears its body down with SetParent(nil), so a torn-down frame never reaches UIParent.
local function IsDetached(frame)
    local node = frame
    while node do
        if node == UIParent then
            return false
        end
        node = node.GetParent and node:GetParent() or nil
    end
    return true
end

---A dialog that rebuilds its body at each open must call this after it unparents the old body.
---Otherwise the edit box list grows for the whole session.
function Components.PruneEditBoxes()
    if not panelEditBoxes then
        return
    end
    for i = #panelEditBoxes, 1, -1 do
        if IsDetached(panelEditBoxes[i]) then
            table.remove(panelEditBoxes, i)
        end
    end
end

function Components.ClearEditBoxFocus()
    Components.PruneEditBoxes()
    if not panelEditBoxes then
        return
    end
    for _, editBox in ipairs(panelEditBoxes) do
        editBox:ClearFocus()
    end
end

---Drops a detached holder. A teardown unparents the body frame, not each holder, so the walk
---follows the whole ancestry. A plain table with a Refresh hook has no GetParent and stays.
function Components.RefreshAll()
    for i = #RefreshableComponents, 1, -1 do
        local component = RefreshableComponents[i]
        if component.GetParent and IsDetached(component) then
            table.remove(RefreshableComponents, i)
        elseif component.Refresh then
            component:Refresh()
        end
    end
end

---Stops RefreshAll from calling :Refresh() on a torn-down component.
---@param holder Frame
function Components.Unregister(holder)
    if not holder then
        return
    end
    holderMarks[holder] = nil
    for i = #RefreshableComponents, 1, -1 do
        if RefreshableComponents[i] == holder then
            table.remove(RefreshableComponents, i)
            return
        end
    end
end

-- The levels above a scroll frame of its edge fades and of a frame pinned over its viewport. A
-- strata does not fit a pinned frame: the panel dialogs use the strata above the panel.
-- The body of a page nests far fewer levels than PINNED_LEVEL.
local FADE_LEVEL = 20
local PINNED_LEVEL = 200

---@class ScrollableContainerFrame : ScrollFrame
---@field ScrollBar Slider
---@field GetContentFrame fun(self): Frame
---@field GetContentWidth fun(self): number
---@field GetPinnedLevel fun(self): number
---@field CompensatePinnedResize fun(self, delta: number)
---@field ScrollTo fun(self, offset: number)
---@field GetContentHeight fun(self): number
---@field SetContentHeight fun(self, height: number)

---@param parent Frame
---@param config ScrollableContainerConfig
---@return ScrollableContainerFrame scrollFrame
---@return Frame content
function Components.ScrollableContainer(parent, config)
    local contentHeight = config.contentHeight or 600
    local scrollbarWidth = config.scrollbarWidth or 24
    -- Without a width, the content takes the parent width, which can be wider than the scroll area.
    local explicitWidth = config.width

    local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate") --[[@as ScrollableContainerFrame]]
    scrollFrame:SetClipsChildren(true)
    if explicitWidth then
        scrollFrame:SetWidth(explicitWidth)
    end

    local scrollBar = scrollFrame.ScrollBar
    if scrollBar then
        scrollBar:ClearAllPoints()
        scrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", -SCROLLBAR_EXTENT, -4)
        scrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", -SCROLLBAR_EXTENT, 4)
        ApplyModernScrollbarStyle(scrollBar)
        SetupProportionalScrollbar(scrollFrame, scrollBar)
    end

    -- The template steps by half the scrollbar height, which jumps half a page on a tall bar.
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local maxScroll = self:GetVerticalScrollRange() or 0
        local newScroll = max(0, min(maxScroll, self:GetVerticalScroll() - delta * 45))
        self:SetVerticalScroll(newScroll)
    end)

    -- The content stops at the scrollbar, so a child anchored to RIGHT does not draw under it.
    local content = CreateFrame("Frame", nil, scrollFrame)
    local effectiveWidth = explicitWidth or (parent.GetWidth and parent:GetWidth() or 540)
    local contentWidth = effectiveWidth - scrollbarWidth
    content:SetSize(contentWidth, contentHeight)
    scrollFrame:SetScrollChild(content)

    -- Edge fades show that the content continues past an edge.
    local fadeOverlay = CreateFrame("Frame", nil, scrollFrame)
    fadeOverlay:SetAllPoints(scrollFrame)
    fadeOverlay:SetFrameLevel(scrollFrame:GetFrameLevel() + FADE_LEVEL)
    fadeOverlay:EnableMouse(false)

    local FADE_HEIGHT = Theme.scrollFade.height
    local fadeColor = Theme.scrollFade.color
    local opaque = CreateColor(fadeColor[1], fadeColor[2], fadeColor[3], fadeColor[4])
    local clear = CreateColor(fadeColor[1], fadeColor[2], fadeColor[3], 0)
    local function MakeFade(edge, bottomColor, topColor)
        local tex = fadeOverlay:CreateTexture(nil, "OVERLAY")
        tex:SetColorTexture(1, 1, 1)
        tex:SetHeight(FADE_HEIGHT)
        tex:SetPoint(edge .. "LEFT", 0, 0)
        tex:SetPoint(edge .. "RIGHT", -scrollbarWidth, 0)
        -- SetGradient VERTICAL: first color is the bottom vertex, second the top.
        tex:SetGradient("VERTICAL", bottomColor, topColor)
        tex:Hide()
        return tex
    end
    local topFade = MakeFade("TOP", clear, opaque)
    local bottomFade = MakeFade("BOTTOM", opaque, clear)

    local function UpdateFades()
        local scroll = scrollFrame:GetVerticalScroll() or 0
        local range = scrollFrame:GetVerticalScrollRange() or 0
        topFade:SetShown(scroll > 1)
        bottomFade:SetShown(range - scroll > 1)
    end
    scrollFrame:HookScript("OnVerticalScroll", UpdateFades)
    scrollFrame:HookScript("OnScrollRangeChanged", UpdateFades)
    scrollFrame:HookScript("OnSizeChanged", UpdateFades)
    scrollFrame:HookScript("OnShow", UpdateFades)
    UpdateFades()

    function scrollFrame:GetContentFrame()
        return content
    end

    function scrollFrame:GetContentWidth()
        return contentWidth
    end

    ---The level of a frame pinned over the viewport, above the fades and every frame of the body.
    ---@return number
    function scrollFrame:GetPinnedLevel()
        return self:GetFrameLevel() + PINNED_LEVEL
    end

    ---Scroll the body by the height change of a pinned area over it, so that the body stays still
    ---on screen. Call it after the content takes its new height.
    ---@param delta number
    function scrollFrame:CompensatePinnedResize(delta)
        if delta == 0 then
            return
        end
        -- The scroll range follows a new content height only on the next frame without this.
        self:UpdateScrollChildRect()
        self:SetVerticalScroll(max(0, min(self:GetVerticalScrollRange(), self:GetVerticalScroll() + delta)))
    end

    ---Move the body to an offset, limited to the scroll range.
    ---@param offset number
    function scrollFrame:ScrollTo(offset)
        self:UpdateScrollChildRect()
        local target = max(0, min(self:GetVerticalScrollRange(), offset))
        local from = self:GetVerticalScroll()
        Components.Tween(content, function(e)
            self:SetVerticalScroll(from + (target - from) * e)
        end)
    end

    function scrollFrame:GetContentHeight()
        return contentHeight
    end

    function scrollFrame:SetContentHeight(height)
        contentHeight = height
        content:SetHeight(height)
    end

    return scrollFrame, content
end

-- ============================================================================
-- COLUMN GRID
-- ============================================================================

---The widest occupant of each track, in px. nil puts no demand on the track.
---@class ColumnTracks
---@field name? number The widest name, a checkbox or an indent included. Ends before line 1
---@field mid1? number Ends before line 2
---@field mid2? number Ends before the tail line
---@field tail? number Starts on the tail line
---@field field? number The widest field of a named control alone on its row. Sets no line
---@field name2? number The widest name of a control on line 2. Sets no line

---@class ColumnGridConfig
---@field width number From the x of the rows to their right edge
---@field tracks ColumnTracks

---@class ColumnGrid
---@field X fun(self: ColumnGrid, i: 0|1|2|3): number The x of a line, from the x of the rows. Line 3 is the tail
---@field Room fun(self: ColumnGrid, i: 0|1|2|3): number The width from a line to the right edge
---@field LabelWidth fun(self: ColumnGrid, indent?: number): number The name width that puts the field of a row indented by indent on line 1
---@field FieldWidth fun(self: ColumnGrid): number
---@field Line2LabelWidth fun(self: ColumnGrid): number The name width of a control on line 2, so its field lines up with the fields of the other rows
---@field RowWidth fun(self: ColumnGrid, indent?: number): number The width of a named control whose field ends on the field edge

---The lines of a page: the name column, then line 1, two middle lines, and the tail line, each
---COLUMN_MIN_GAP after the track before it. A middle track with no demand takes no room, so its line
---falls on the line before it. The spare width stays right of the tail. If the spare is negative,
---the tail runs past the right edge.
---@param config ColumnGridConfig
---@return ColumnGrid
function Components.ColumnGrid(config)
    local tracks = config.tracks
    local field, name2 = tracks.field or 0, tracks.name2 or 0
    local mid1, mid2, tail = tracks.mid1, tracks.mid2, tracks.tail or 0
    local lines = { [0] = 0 }
    lines[1] = (tracks.name or 0) + COLUMN_MIN_GAP
    lines[2] = mid1 and lines[1] + mid1 + COLUMN_MIN_GAP or lines[1]
    lines[3] = mid2 and lines[2] + mid2 + COLUMN_MIN_GAP or lines[2]
    local edge = max(config.width, lines[3] + tail)

    local grid = {}
    function grid:X(i)
        return lines[i]
    end
    function grid:Room(i)
        return edge - lines[i]
    end
    function grid:LabelWidth(indent)
        return lines[1] - LABEL_GAP - (indent or 0)
    end
    function grid:FieldWidth()
        return field
    end
    function grid:Line2LabelWidth()
        return name2
    end
    function grid:RowWidth(indent)
        return lines[1] - (indent or 0) + field
    end
    return grid
end

---@class VerticalLayout
---@field Add fun(self: VerticalLayout, component: Frame, height?: number, spacing?: number)
---@field AddDynamic fun(self: VerticalLayout, component: Frame, heightFn: (fun(): number), spacing?: number)
---@field AddRegion fun(self: VerticalLayout, region: FontString|Texture, height: number, spacing?: number)
---@field AddRow fun(self: VerticalLayout, rowItems: LayoutRowItem[], spacing?: number)
---@field Space fun(self: VerticalLayout, amount: number)
---@field Reflow fun(self: VerticalLayout)
---@field GetY fun(self: VerticalLayout): number
---@field SetX fun(self: VerticalLayout, newX: number)
---@field GetX fun(self: VerticalLayout): number
---@field StartRows fun(self: VerticalLayout, newX: number)
---@field SectionMarks fun(self: VerticalLayout): (fun(): SectionMark[])?

---A component and its x.
---@alias LayoutRowItem [Frame, number]

---@param parent Frame
---@param config VerticalLayoutConfig
---@return VerticalLayout
function Components.VerticalLayout(parent, config)
    local x = config.x or 0
    local y = config.y or 0
    local currentY = y
    local marked = config.marked
    local markX ---@type number? The x of the gutter center, once a marked layout starts rows
    local section ---@type Frame[]? The frames that the layout adds after the last :StartRows

    ---Put the dot of a row in the gutter, whatever the indent of the row.
    ---@param component Frame
    ---@param atX number
    local function PinMark(component, atX)
        local entry = markX and holderMarks[component]
        if entry then
            local mark = entry.mark
            mark:ClearAllPoints()
            mark:SetPoint("CENTER", component, "LEFT", markX - atX, 0)
        end
    end

    local layout = {}
    local items = {}
    -- Every advance in order, so :Reflow can replay the stack.
    local steps = {}

    ---@param component Frame
    ---@param height? number Nil advances by the component height
    ---@param spacing? number
    function layout:Add(component, height, spacing)
        component:SetPoint("TOPLEFT", parent, "TOPLEFT", x, currentY)
        PinMark(component, x)
        if section then
            tinsert(section, component)
        end
        tinsert(items, { frame = component, x = x, y = currentY })
        local advanceHeight = height or component:GetHeight()
        tinsert(steps, { frames = { component }, xs = { x }, height = advanceHeight, spacing = spacing or 0 })
        currentY = currentY - advanceHeight - (spacing or 0)
    end

    ---For a component whose height can change after the build. Call :Reflow after the change.
    ---@param component Frame
    ---@param heightFn fun(): number
    ---@param spacing? number
    function layout:AddDynamic(component, heightFn, spacing)
        component:SetPoint("TOPLEFT", parent, "TOPLEFT", x, currentY)
        PinMark(component, x)
        if section then
            tinsert(section, component)
        end
        tinsert(items, { frame = component, x = x, y = currentY })
        tinsert(steps, { frames = { component }, xs = { x }, heightFn = heightFn, spacing = spacing or 0 })
        currentY = currentY - heightFn() - (spacing or 0)
    end

    ---For a text or a rule. A region holds no control, so the section marks skip it.
    ---@param region FontString|Texture
    ---@param height number
    ---@param spacing? number
    function layout:AddRegion(region, height, spacing)
        region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, currentY)
        tinsert(items, { frame = region, x = x, y = currentY })
        tinsert(steps, { frames = { region }, xs = { x }, height = height, spacing = spacing or 0 })
        currentY = currentY - height - (spacing or 0)
    end

    ---@param amount number
    function layout:Space(amount)
        tinsert(steps, { height = amount, spacing = 0 })
        currentY = currentY - amount
    end

    ---Replay every advance with the current height of each :AddDynamic block.
    ---A frame that the caller re-anchored to a sibling keeps its own anchor.
    function layout:Reflow()
        local cy = y
        for _, step in ipairs(steps) do
            if step.frames then
                for i, frame in ipairs(step.frames) do
                    local _, relativeTo = frame:GetPoint(1)
                    if relativeTo == parent then
                        frame:ClearAllPoints()
                        frame:SetPoint("TOPLEFT", parent, "TOPLEFT", step.xs[i], cy)
                    end
                end
            end
            cy = cy - (step.heightFn and step.heightFn() or step.height) - step.spacing
        end
        currentY = cy
    end

    ---@return number
    function layout:GetY()
        return currentY
    end

    ---@param newX number
    function layout:SetX(newX)
        x = newX
    end

    ---@return number
    function layout:GetX()
        return x
    end

    ---Start the rows of a section at newX. A marked layout hangs the mark gutter left of newX, in the
    ---content indent, so the rows keep the x of an unmarked page.
    ---@param newX number
    function layout:StartRows(newX)
        if marked then
            markX = newX - MARK_GUTTER / 2
            section = {}
        end
        x = newX
    end

    ---The marks of the section that the last :StartRows opened, collected at each call from the frames
    ---that the layout adds to the section and their descendants. Nil for an unmarked layout.
    ---@return (fun(): SectionMark[])?
    function layout:SectionMarks()
        local frames = section
        if not frames then
            return nil
        end
        return function()
            local marks = {}
            local function Collect(frame)
                local entry = holderMarks[frame]
                if entry then
                    marks[#marks + 1] = { state = entry.state, holder = frame }
                end
                for _, child in ipairs({ frame:GetChildren() }) do
                    Collect(child)
                end
            end
            for _, frame in ipairs(frames) do
                Collect(frame)
            end
            return marks
        end
    end

    ---Advances by the tallest component of the row.
    ---@param rowItems LayoutRowItem[]
    ---@param spacing? number
    function layout:AddRow(rowItems, spacing)
        local maxH = 0
        local step = { frames = {}, xs = {}, spacing = spacing or 0 }
        for i, item in ipairs(rowItems) do
            local comp, xOff = item[1], item[2]
            comp:SetPoint("TOPLEFT", parent, "TOPLEFT", xOff, currentY)
            -- A later item keeps its dot in its own gutter.
            if i == 1 then
                PinMark(comp, xOff)
            end
            if section then
                tinsert(section, comp)
            end
            tinsert(items, { frame = comp, x = xOff, y = currentY })
            tinsert(step.frames, comp)
            tinsert(step.xs, xOff)
            local h = comp:GetHeight()
            if h > maxH then
                maxH = h
            end
        end
        step.height = maxH
        tinsert(steps, step)
        currentY = currentY - maxH - (spacing or 0)
    end

    return layout
end

-- ============================================================================
-- CALLOUT
-- ============================================================================

local WEDGE_H = 7

---@class CalloutAction
---@field label string
---@field onClick fun()

---Light stands out from the controls of the panel. Dark matches the windows on the game screen.
---@alias CalloutLook "light"|"dark"

---@class CalloutConfig
---@field look CalloutLook
---@field title? string
---@field text string
---@field width? number nil: the longest line of the text
---@field pointsDown? boolean The wedge sits at the bottom
---@field wedgeX? number x of the wedge from the left edge. nil: the center
---@field actions? CalloutAction[] A row of buttons under the text, in place of the close button
---@field onClose? fun() Runs on a click of the close button

---@class Callout : Frame
---@field SetText fun(self: Callout, text: string)

---A bubble with a wedge that points at a control above or below it. It starts hidden, and
---the caller places it. Only its buttons take the mouse.
---@param parent Frame
---@param config CalloutConfig
---@return Callout
function Components.Callout(parent, config)
    local PAD, GAP, SLIDE = 8, 8, 14
    local tokens = Theme.callout[config.look]

    local callout = CreateFrame("Frame", nil, parent) --[[@as Callout]]
    callout:SetFrameLevel(parent:GetFrameLevel() + 50)
    local box = CreateFrame("Frame", nil, callout)
    local border = box:CreateTexture(nil, "BACKGROUND", nil, 0)
    border:SetAllPoints()
    SetColorTexture(border, tokens.edge)
    local fill = box:CreateTexture(nil, "BACKGROUND", nil, 1)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    SetColorTexture(fill, tokens.fill)

    local edge, wedgeEdge, away = "TOP", "BOTTOM", 1
    if config.pointsDown then
        edge, wedgeEdge, away = "BOTTOM", "TOP", -1
    end
    ---@param row number 0 is the border row of the box, and each next row is closer to the tip
    ---@param width number
    ---@param color RGBA
    ---@param sublevel number
    local function AddWedgeLine(row, width, color, sublevel)
        local line = box:CreateTexture(nil, "BACKGROUND", nil, sublevel)
        line:SetSize(width, 1)
        SetColorTexture(line, color)
        line:SetPoint(wedgeEdge, box, config.wedgeX and edge .. "LEFT" or edge, config.wedgeX or 0, away * (row - 1))
    end
    for row = 1, WEDGE_H do
        AddWedgeLine(row, 2 * (WEDGE_H - row + 1), tokens.edge, 0)
    end
    -- Row 0 opens the border under the wedge.
    for row = 0, WEDGE_H - 1 do
        AddWedgeLine(row, 2 * (WEDGE_H - row), tokens.fill, 2)
    end

    local textInset = 2 * PAD
    local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local boxHeight = 2 * PAD
    local onClose = config.onClose
    if config.actions then
        local right ---@type Button?
        for i = #config.actions, 1, -1 do
            local action = config.actions[i]
            local button = BR.CreateButton(box, action.label, action.onClick)
            if right then
                button:SetPoint("RIGHT", right, "LEFT", -GAP, 0)
            else
                button:SetPoint("BOTTOMRIGHT", -PAD, PAD)
                boxHeight = boxHeight + GAP + button:GetHeight()
            end
            right = button
        end
    elseif onClose then
        BR.CreateCloseButton(box, onClose, tokens.close):SetPoint("TOPRIGHT", -2, -2)
        textInset = textInset + CLOSE_SIZE
    end
    local textTop = PAD
    if config.title then
        local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", PAD, -PAD)
        title:SetShadowColor(0, 0, 0, 0)
        title:SetText(config.title)
        SetTextColor(title, tokens.text)
        local titleHeight = MeasureTextHeight(config.title, "GameFontNormal") + GAP
        textTop = textTop + titleHeight
        boxHeight = boxHeight + titleHeight
    end
    text:SetPoint("TOPLEFT", PAD, -textTop)
    text:SetJustifyH("LEFT")
    text:SetShadowColor(0, 0, 0, 0)
    SetTextColor(text, tokens.text)

    function callout:SetText(newText)
        local width = config.width
        if not width then
            width = 0
            for line in newText:gmatch("[^\n]+") do
                width = max(width, ceil(MeasureTextWidth(line, "GameFontHighlight")))
            end
            width = width + textInset
        end
        text:SetWidth(width - textInset)
        text:SetText(newText)
        local height = boxHeight + MeasureWrappedHeight(newText, "GameFontHighlight", width - textInset)
        box:SetSize(width, height)
        self:SetSize(width, height + WEDGE_H)
    end
    callout:SetText(config.text)

    callout:Hide()
    callout:SetScript("OnShow", function()
        Components.Tween(callout, function(e)
            box:SetPoint(wedgeEdge, 0, -away * SLIDE * (1 - e))
            box:SetAlpha(e)
        end)
    end)
    return callout
end

BR.CreateMenuItem = CreateMenuItem
BR.CloseOnOutsideClick = CloseOnOutsideClick
