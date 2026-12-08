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

---@param label table FontString
---@param enabled boolean
local function SetLabelEnabled(label, enabled)
    SetTextColor(label, enabled and Theme.text or Theme.textDisabled)
end

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@class ScrollableContainerConfig
---@field contentHeight? number Initial content height
---@field scrollbarWidth? number
---@field width? number Required inside a parent wider than the scroll area, or the content overflows

---@class VerticalLayoutConfig
---@field x? number Start position
---@field y? number Start position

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

local L = BR.L
local Components = BR.Components
local RefreshableComponents = BR.RefreshableComponents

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
        return max(minWidth, MeasureTextWidth(label, "GameFontHighlightSmall") + 4)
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

---True when the frame sits inside a panel or drawer of the options UI.
---@param frame table
---@return boolean
local function IsOnOptionsSurface(frame)
    while frame do
        if frame._br_optionsSurface then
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

---@param owner table
---@param title string
---@param desc? string|fun(): string A function runs at each show
---@param anchor? string
---@param titled? boolean GameTooltip shows the title in the title color and the description in the text color
local function ShowTooltip(owner, title, desc, anchor, titled)
    if type(desc) == "function" then
        desc = desc()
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

---@param reason string|fun(): string
---@return string
local function ResolveDisabledReason(reason)
    if type(reason) == "function" then
        return reason()
    end
    return reason
end

---Shows the reason on hover while the control is disabled.
---@param holder table
---@param isEnabledFn fun(): boolean The same predicate that drives the enabled state of the control
---@param reason string|fun(): string Why the control is disabled and where to change that
local function AttachDisabledReason(holder, isEnabledFn, reason)
    -- The tooltip anchors to the holder, so it stays still while the cursor crosses the parts.
    local reasonShown = false
    local function showReason()
        if isEnabledFn() then
            return
        end
        ShowTooltip(holder, L["Component.DisabledReason.Title"], ResolveDisabledReason(reason), "ANCHOR_TOP")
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

-- ============================================================================
-- BUTTON
-- ============================================================================

---@param parent Frame
---@param text string
---@param onClick? function
---@param tooltip? TooltipText
---@param styles? table<string, ThemeStyle> Theme.button by default
---@return table
function BR.CreateButton(parent, text, onClick, tooltip, styles)
    styles = styles or Theme.button

    local btn = CreateFrame("Button", nil, parent)
    local surface = CreateSurface(btn)
    local btnText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btnText:SetPoint("CENTER", 0, 0)
    btnText:SetText(text)
    btn.text = btnText

    local textWidth = btnText:GetStringWidth()
    btn:SetSize(max(textWidth + 16, 60), 22)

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
            ShowTooltip(
                btn,
                L["Component.DisabledReason.Title"],
                ResolveDisabledReason(btn._disabledReason),
                "ANCHOR_TOP"
            )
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

local CLOSE_SIZE = 22
local CLOSE_INSET = -5

---The close button of every panel and dialog. UIPanelCloseButton does not match the addon chrome.
---@param parent table
---@param onClick? function defaults to parent:Hide()
---@return table button
function BR.AddCloseButton(parent, onClick)
    onClick = onClick or function()
        parent:Hide()
    end
    local btn = BR.CreateButton(parent, "x", onClick, nil, Theme.closeButton)
    btn:SetSize(CLOSE_SIZE, CLOSE_SIZE)
    btn:SetPoint("TOPRIGHT", CLOSE_INSET, CLOSE_INSET)
    return btn
end

---The width that the close button takes from the right edge of its parent.
BR.CLOSE_BUTTON_EXTENT = CLOSE_SIZE - CLOSE_INSET

---Close the frame on Escape, and pass every other key to the game.
---A keyboard frame swallows every key until it sets propagation, which combat forbids.
---So a frame that shows in combat takes no keys until it shows again.
---@param frame Frame
---@param onEscape? fun(frame: Frame) defaults to frame:Hide()
function BR.CloseOnEscape(frame, onEscape)
    frame:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then
            return
        end
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            if onEscape then
                onEscape(self)
            else
                self:Hide()
            end
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
    local function TakeKeys(self)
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
---@field inherited? fun(): boolean True while the value follows the Defaults page: a disabled control keeps the value
---readable
---@class SliderConfig : ComponentConfig
---@field label string
---@field min number
---@field max number
---@field step? number
---@field value? number Deprecated, use get
---@field get? fun(): number Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field suffix? string For example "px" or "%"
---@field formatValue? fun(val: number): string Overrides suffix
---@field onChange fun(val: number)
---@field tooltip? TooltipText
---@field labelWidth? number
---@field sliderWidth? number

---@class DirectionButtonsConfig : ComponentConfig
---@field label? string
---@field selected? string Deprecated, use get
---@field get? fun(): string Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field onChange fun(dir: string)
---@field width? number Dropdown width
---@field labelWidth? number

local panelEditBoxes = nil ---@type table[]?

---Adds container:SetBoxEnabled(enabled) and container:SetBoxTextColor(color).
---@param container table
---@param editBox table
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
        local text = isEnabled and textColor or style.text --[[@as RGBA ]]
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
    function container:SetBoxTextColor(color)
        textColor = color
        Paint()
    end
    Paint()
end

---Wrap an EditBox in a themed container. Caller must set size and position on the returned container.
---@param editBox table The EditBox to style
---@return table container
local function StyleEditBox(editBox)
    local container = CreateFrame("Frame", nil, editBox:GetParent())
    editBox:SetParent(container)
    editBox:ClearAllPoints()
    editBox:SetPoint("TOPLEFT", 4, -2)
    editBox:SetPoint("BOTTOMRIGHT", -4, 2)
    DecorateEditBox(container, editBox)
    editBox:HookScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    return container
end

BR.StyleEditBox = StyleEditBox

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

---@param parent table
---@param config SliderConfig
---@return table holder With .slider, .valueText, .SetValue(v), .GetValue()
function Components.Slider(parent, config)
    local sliderWidth = config.sliderWidth or 100
    local step = config.step or 1
    local suffix = config.suffix or ""
    local formatValue = config.formatValue
    local function displayText(val)
        if formatValue then
            return formatValue(val)
        end
        return floor(val) .. suffix
    end
    local TRACK_HEIGHT = 4
    local THUMB_WIDTH = 8
    local THUMB_HEIGHT = 14

    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 70, 0)

    -- At a larger font, a 4-digit value or a "%" suffix overflows the minimum width.
    local minValW = MeasureTextWidth(displayText(config.min or 0), "GameFontHighlightSmall")
    local maxValW = MeasureTextWidth(displayText(config.max or 0), "GameFontHighlightSmall")
    local valueWidth = max(40, max(minValW, maxValW) + 8)

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(labelWidth + sliderWidth + valueWidth + 12, 20)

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

    thumb:SetScript("OnMouseDown", function()
        if isEnabled then
            isDragging = true
            UpdateVisual()
        end
    end)

    thumb:SetScript("OnMouseUp", function()
        isDragging = false
        UpdateVisual()
    end)

    sliderFrame:SetScript("OnUpdate", function()
        if isDragging and isEnabled then
            local mouseX = GetCursorPosition()
            local scale = sliderFrame:GetEffectiveScale()
            local frameLeft = sliderFrame:GetLeft() * scale
            local localX = (mouseX - frameLeft) / scale - THUMB_WIDTH / 2
            local newVal = PositionToValue(localX)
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
            local mouseX = GetCursorPosition()
            local scale = sliderFrame:GetEffectiveScale()
            local frameLeft = sliderFrame:GetLeft() * scale
            local localX = (mouseX - frameLeft) / scale - THUMB_WIDTH / 2
            local newVal = PositionToValue(localX)
            currentValue = newVal
            valueText:SetText(displayText(currentValue))
            isDragging = true
            UpdateVisual()
            config.onChange(floor(currentValue))
        end
    end)

    sliderFrame:SetScript("OnMouseUp", function()
        isDragging = false
        UpdateVisual()
    end)

    local editBox = CreateFrame("EditBox", nil, holder)
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetAutoFocus(false)
    local editContainer = StyleEditBox(editBox)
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
            config.onChange(floor(currentValue))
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

    if panelEditBoxes then
        tinsert(panelEditBoxes, editBox)
    end

    valueBtn:SetScript("OnClick", function()
        valueBtn:Hide()
        editBox:SetText(tostring(floor(currentValue)))
        editContainer:Show()
        editBox:SetFocus()
        editBox:HighlightText()
    end)
    SetupTooltip(valueBtn, L["Component.AdjustValue"], L["Component.AdjustValue.ClickHint"], "ANCHOR_TOP")

    local clickHint = L["Component.AdjustValue.ClickHint"]
    if config.tooltip then
        local title = config.tooltip.title
        local desc = config.tooltip.desc
        holder:EnableMouse(true)
        local function showTip()
            local text = type(desc) == "function" and desc() or desc
            ShowTooltip(holder, title, text and (text .. "\n\n" .. clickHint) or clickHint, "ANCHOR_TOP")
        end
        local function hideTip()
            HideTooltip()
        end
        holder:HookScript("OnEnter", showTip)
        holder:HookScript("OnLeave", hideTip)
        thumb:HookScript("OnEnter", showTip)
        thumb:HookScript("OnLeave", hideTip)
        sliderFrame:HookScript("OnEnter", showTip)
        sliderFrame:HookScript("OnLeave", hideTip)
        valueBtn:HookScript("OnEnter", showTip)
        valueBtn:HookScript("OnLeave", hideTip)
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
        -- An inherited value is real and applies, so it stays readable.
        local readable = enabled or (config.inherited and config.inherited())
        valueColor = readable and Theme.text or Theme.textDisabled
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
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    return holder
end

---@param parent table
---@param initialChecked boolean
---@param onChange fun(checked: boolean)
---@return table cb With .SetChecked(v), .GetChecked(), .SetHovered(v), .SetEnabled(v)
local function CreateCheckboxCore(parent, initialChecked, onChange)
    local styles = Theme.checkbox
    local CHECKBOX_SIZE = 16 -- Matches the icon size of Checkbox.

    local cb = CreateFrame("Button", nil, parent)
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
        local mark = style.mark --[[@as RGBA ]]
        checkmark:SetVertexColor(mark[1], mark[2], mark[3], mark[4] or 1)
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
---@param config RowConfig
---@return table holder
---@return number width
local function CreateRow(parent, config)
    local width = config.holderWidth or 200
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, 20)
    return holder, width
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

---@class CheckboxConfig : ComponentConfig, RowConfig
---@field label string
---@field checked? boolean Deprecated, use get
---@field get? fun(): boolean Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field tooltip? TooltipText
---@field onChange fun(checked: boolean)
---@field icons? number[] Texture IDs between the checkbox and the label
---@field infoTooltip? TooltipText Adds an info icon after the label
---@field warningTooltip? TooltipText Adds a warning icon after the label
---@field onRightClick? fun()
---@field labelFont? string Font object name

---@param parent table
---@param config CheckboxConfig
---@return table holder With .checkbox, .SetChecked(v), .GetChecked()
function Components.Checkbox(parent, config)
    local initialChecked = config.get and config.get() or config.checked or false

    local CHECKBOX_W = 16
    local ICON_SIZE = 16
    local ICON_SPACING = 4
    local LABEL_LEAD = ICON_SPACING + 1
    local INFO_ICON_W = 14
    local INFO_ICON_GAP = 4
    local labelFont = config.labelFont or "GameFontHighlightSmall"

    local holder, holderWidth = CreateRow(parent, config)

    local cb = CreateCheckboxCore(holder, initialChecked, config.onChange)
    cb:SetPoint("LEFT", 0, 0)
    holder.checkbox = cb

    local lastAnchor = cb
    local iconCount = 0
    if config.icons then
        local CreateBuffIcon = BR.CreateBuffIcon
        for _, textureID in ipairs(config.icons) do
            local icon = CreateBuffIcon(holder, ICON_SIZE, textureID)
            icon:SetPoint("LEFT", lastAnchor, "RIGHT", ICON_SPACING, 0)
            lastAnchor = icon
            iconCount = iconCount + 1
        end
    end

    local label = holder:CreateFontString(nil, "OVERLAY", labelFont)
    label:SetPoint("LEFT", lastAnchor, "RIGHT", LABEL_LEAD, 0)
    label:SetWordWrap(false)
    local labelLeftX = CHECKBOX_W + iconCount * (ICON_SPACING + ICON_SIZE) + LABEL_LEAD
    holder.labelOffset = labelLeftX
    -- The label start moves with the icon count. A sub-row aligns under the first icon.
    holder.iconOffset = CHECKBOX_W + ICON_SPACING
    local hasInfoIcon = config.infoTooltip or config.warningTooltip
    local trailing = hasInfoIcon and (INFO_ICON_GAP + INFO_ICON_W) or 0
    FitRowLabel(label, config, holderWidth - labelLeftX - trailing)
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)
    cb.label = label

    if config.tooltip then
        local title = config.tooltip.title
        local desc = config.tooltip.desc
        holder:EnableMouse(true)
        local function showTip()
            ShowTooltip(holder, title, desc, "ANCHOR_TOP")
        end
        local function hideTip()
            HideTooltip()
        end
        holder:HookScript("OnEnter", showTip)
        holder:HookScript("OnLeave", hideTip)
        cb:HookScript("OnEnter", showTip)
        cb:HookScript("OnLeave", hideTip)
    end

    local tooltipData = config.infoTooltip or config.warningTooltip
    if tooltipData then
        local infoIcon = holder:CreateTexture(nil, "ARTWORK")
        infoIcon:SetSize(14, 14)
        if config.warningTooltip then
            infoIcon:SetAtlas("services-icon-warning")
            infoIcon:SetPoint("LEFT", label, "RIGHT", 4, 0)
        else
            -- Unlike the QuestNormal glyph, a custom atlas sits above the text row without the -1 offset.
            local customAtlas = tooltipData.atlas
            infoIcon:SetAtlas(customAtlas or "QuestNormal")
            infoIcon:SetPoint("LEFT", label, "RIGHT", 4, customAtlas and -1 or 0)
        end

        local infoBtn = CreateFrame("Button", nil, holder)
        infoBtn:SetSize(14, 14)
        infoBtn:SetPoint("CENTER", infoIcon, "CENTER", 0, 0)

        SetupTooltip(infoBtn, tooltipData.title, tooltipData.desc)
        holder.infoIcon = infoIcon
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
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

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

---@param parent Frame
---@param config DimensionLinkConfig
---@return Frame
local function DimensionLink(parent, config)
    local colors = Theme.link
    local ICON_SIZE = 16

    local holder = CreateFrame("Button", nil, parent)
    holder:SetSize(ICON_SIZE, 20)

    local glyph = holder:CreateTexture(nil, "ARTWORK")
    glyph:SetSize(ICON_SIZE, ICON_SIZE)
    glyph:SetPoint("CENTER")

    local isEnabled = true

    local function PaintGlyph(color)
        glyph:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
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

---@param parent Frame
---@param config ToggleConfig
---@return Frame
function Components.Toggle(parent, config)
    local checked
    if config.get then
        checked = config.get() and true or false
    else
        checked = config.checked or false
    end

    local TRACK_W = 32
    local LABEL_GAP = 6

    local holder, holderWidth = CreateRow(parent, config)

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
    label:SetPoint("LEFT", track, "RIGHT", LABEL_GAP, 0)
    label:SetWordWrap(false)
    FitRowLabel(label, config, holderWidth - TRACK_W - LABEL_GAP)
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
            config.onChange(checked)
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
        holder:EnableMouse(true)
        local function showTip()
            ShowTooltip(holder, title, desc, "ANCHOR_TOP")
        end
        local function hideTip()
            HideTooltip()
        end
        holder:HookScript("OnEnter", showTip)
        holder:HookScript("OnLeave", hideTip)
        track:HookScript("OnEnter", showTip)
        track:HookScript("OnLeave", hideTip)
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
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    UpdateVisual()

    return holder
end

---Moves the arrow onto a cap frame at the right, which takes no mouse input.
---@return fun(state: "normal"|"hover"|"open"|"disabled") paint
local function DecorateDropdownField(button, arrow, buttonText)
    local surface = CreateSurface(button)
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
    arrow:SetParent(cap)
    arrow:ClearAllPoints()
    arrow:SetPoint("CENTER", 0, 0)

    return function(state)
        local style = Theme.dropdown[state] --[[@as ThemeStyle]]
        PaintSurface(surface, style)
        SetColorTexture(divider, style.divider)
        PaintGradient(capFill, "VERTICAL", style.capBottom, style.capTop)
        SetColorTexture(capLine, style.capLine)
        local c = style.arrow --[[@as RGBA ]]
        arrow:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        SetTextColor(buttonText, style.text)
    end
end

local MENU_ITEM = { height = 22, padding = 4, checkSize = 14, checkLeft = 6, labelRight = 8 }
MENU_ITEM.labelLeft = MENU_ITEM.checkLeft + MENU_ITEM.checkSize + 4

---@class MenuItem : Button
---@field bg Texture
---@field bar Texture
---@field label FontString
---@field check Texture
---@field idleColor RGBA The label color when the row is not hovered
---@field opt? table The dropdown option of the row
---@field value? any
---@field onClick? fun() The action of a context menu row
---@field PaintIdle fun(self: MenuItem) Clear the hover paint and color the label with idleColor

---@param self MenuItem
local function PaintMenuItemIdle(self)
    self.bg:SetColorTexture(0, 0, 0, 0)
    self.bar:Hide()
    SetTextColor(self.label, self.idleColor)
end

---Create a row of a popup list. The row paints its hover state, and shows a tooltip if item.opt has a desc.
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
    check:SetVertexColor(unpack(colors.check))
    item.check = check

    local label = item:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", MENU_ITEM.labelLeft, 0)
    label:SetPoint("RIGHT", -MENU_ITEM.labelRight, 0)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    item.label = label
    item.idleColor = colors.text
    item.PaintIdle = PaintMenuItemIdle

    item:SetScript("OnEnter", function()
        if not item:IsEnabled() then
            return
        end
        PaintGradient(item.bg, "HORIZONTAL", colors.hoverLeft, colors.hoverRight)
        item.bar:Show()
        SetTextColor(item.label, colors.textHover)
        if item.opt and item.opt.desc then
            ShowTooltip(item, item.opt.label, item.opt.desc, "ANCHOR_RIGHT")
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

-- Insets of the selected label in the dropdown field. The right one leaves room for the arrow.
local DROPDOWN_FIELD = { textLeft = 8, textRight = 20 }

---@param parent table
---@param width number
---@param options table[] {label, value} entries
---@param initialValue any
---@param onChange fun(value: any, label: string)
---@param maxItems? number Visible items before the menu scrolls, nil for no limit
---@param itemInit? fun(item: table, label: FontString, opt: table) Runs at each render of a menu item
---@return table dropdown With .button, .menu, .SetValue(), .GetValue(), .SetEnabled()
local function CreateDropdownCore(parent, width, options, initialValue, onChange, maxItems, itemInit)
    local BUTTON_HEIGHT = 22

    local currentValue = initialValue
    local currentLabel = ""
    for _, opt in ipairs(options) do
        if opt.value == currentValue then
            currentLabel = opt.label
            break
        end
    end

    local longestItemW = 0
    for _, opt in ipairs(options) do
        local w = MeasureTextWidth(opt.label or "", "GameFontHighlightSmall")
        if w > longestItemW then
            longestItemW = w
        end
    end
    local menuWidth = max(width, longestItemW + MENU_ITEM.labelLeft + MENU_ITEM.labelRight + 2)

    local isEnabled = true
    local isOpen = false
    local isHovered = false

    -- ==================== BUTTON ====================
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, BUTTON_HEIGHT)

    local buttonText = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    buttonText:SetPoint("LEFT", DROPDOWN_FIELD.textLeft, 0)
    buttonText:SetPoint("RIGHT", -DROPDOWN_FIELD.textRight, 0)
    buttonText:SetWordWrap(false)
    buttonText:SetJustifyH("LEFT")
    buttonText:SetText(currentLabel)

    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(12, 12)
    arrow:SetPoint("RIGHT", -6, 0)
    arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    arrow:SetRotation(math.rad(-90))

    local paintField = DecorateDropdownField(button, arrow, buttonText)

    -- ==================== MENU ====================
    -- The menu shares the dropdown parent, so it scrolls with the container.
    -- With maxItems, the scroll frame exists even when the options fit, because :SetOptions can add more.
    local hasScroll = maxItems ~= nil
    local visibleCount = hasScroll and min(#options, maxItems) or #options
    local menuHeight = visibleCount * MENU_ITEM.height + MENU_ITEM.padding * 2
    local menu = CreateFrame("Frame", nil, parent)
    menu:SetSize(menuWidth, menuHeight)
    PaintSurface(CreateSurface(menu), Theme.menu)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:EnableMouse(true)
    menu:Hide()

    local scrollFrame, scrollChild
    if hasScroll then
        scrollFrame = CreateFrame("ScrollFrame", nil, menu)
        scrollFrame:SetPoint("TOPLEFT", 1, -MENU_ITEM.padding)
        scrollFrame:SetPoint("BOTTOMRIGHT", -1, MENU_ITEM.padding)

        scrollChild = CreateFrame("Frame", nil, scrollFrame)
        scrollChild:SetSize(menuWidth - 2, #options * MENU_ITEM.height)
        scrollFrame:SetScrollChild(scrollChild)

        scrollFrame:EnableMouseWheel(true)
        scrollFrame:SetScript("OnMouseWheel", function(_, delta)
            local current = scrollFrame:GetVerticalScroll()
            local maxScroll = max(0, #options * MENU_ITEM.height - visibleCount * MENU_ITEM.height)
            local newScroll = max(0, min(maxScroll, current - delta * MENU_ITEM.height * 3))
            scrollFrame:SetVerticalScroll(newScroll)
        end)
    end

    local function PositionMenu()
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, 0)
    end

    -- ==================== VISUAL STATE ====================
    local function UpdateButtonVisual()
        local state = "normal"
        if not isEnabled then
            state = "disabled"
        elseif isOpen then
            state = "open"
        elseif isHovered then
            state = "hover"
        end
        paintField(state)
    end

    local function CloseMenu()
        isOpen = false
        menu:Hide()
        UpdateButtonVisual()
    end

    local function OpenMenu()
        isOpen = true
        PositionMenu()
        -- Dialogs share the FULLSCREEN_DIALOG strata of the menu, so the frame level decides the draw order.
        -- Each open reads the button level, which can change when the dropdown moves.
        menu:SetFrameLevel((button:GetFrameLevel() or 0) + 50)
        menu:Show()
        if scrollFrame then
            scrollFrame:SetVerticalScroll(0)
        end
        UpdateButtonVisual()
    end

    CloseOnOutsideClick(menu, function()
        return menu:IsMouseOver() or button:IsMouseOver()
    end, CloseMenu)

    -- ==================== MENU ITEMS ====================
    local itemParent = scrollChild or menu
    local items = {}

    -- Items are pooled across :SetOptions calls, so each item reads its option through item.opt.
    local function renderItems()
        -- The menu widens to the longest label. The button keeps its width.
        local longest = 0
        for _, opt in ipairs(options) do
            local w = MeasureTextWidth(opt.label or "", "GameFontHighlightSmall")
            if w > longest then
                longest = w
            end
        end
        menuWidth = max(width, longest + MENU_ITEM.labelLeft + MENU_ITEM.labelRight + 2)

        visibleCount = hasScroll and min(#options, maxItems) or #options
        menu:SetSize(menuWidth, visibleCount * MENU_ITEM.height + MENU_ITEM.padding * 2)
        if scrollChild then
            scrollChild:SetSize(menuWidth - 2, #options * MENU_ITEM.height)
        end

        for i = #options + 1, #items do
            items[i]:Hide()
        end

        for i, opt in ipairs(options) do
            local item = items[i]
            if not item then
                item = CreateMenuItem(itemParent)
                item:SetScript("OnClick", function()
                    currentValue = item.opt.value
                    currentLabel = item.opt.label
                    buttonText:SetText(currentLabel)
                    for _, it in ipairs(items) do
                        if it:IsShown() then
                            it.check:SetShown(it.value == currentValue)
                        end
                    end
                    CloseMenu()
                    onChange(currentValue, currentLabel)
                end)

                if scrollFrame then
                    item:EnableMouseWheel(true)
                    item:SetScript("OnMouseWheel", function(_, delta)
                        local current = scrollFrame:GetVerticalScroll()
                        local maxScroll = max(0, #options * MENU_ITEM.height - visibleCount * MENU_ITEM.height)
                        local newScroll = max(0, min(maxScroll, current - delta * MENU_ITEM.height * 3))
                        scrollFrame:SetVerticalScroll(newScroll)
                    end)
                end

                items[i] = item
            end

            item:ClearAllPoints()
            item:SetWidth(menuWidth - 2)
            item:SetPoint("TOPLEFT", 0, -(hasScroll and 0 or MENU_ITEM.padding) - (i - 1) * MENU_ITEM.height)
            item.opt = opt
            item.value = opt.value
            item.label:SetText(opt.label)
            item:PaintIdle()
            item.check:SetShown(opt.value == currentValue)
            if itemInit then
                itemInit(item, item.label, opt)
            end
            item:Show()
        end
    end

    renderItems()

    -- ==================== BUTTON EVENTS ====================
    button:SetScript("OnEnter", function()
        isHovered = true
        UpdateButtonVisual()
    end)
    button:SetScript("OnLeave", function()
        isHovered = false
        UpdateButtonVisual()
    end)
    button:SetScript("OnClick", function()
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
        for _, opt in ipairs(options) do
            if opt.value == value then
                currentLabel = opt.label
                break
            end
        end
        buttonText:SetText(currentLabel)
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

    ---@param newOptions table[] {value, label} entries
    function dropdown:SetOptions(newOptions)
        options = newOptions
        -- A selection that is no longer in the options falls back to the first option.
        local found = false
        for _, opt in ipairs(options) do
            if opt.value == currentValue then
                currentLabel = opt.label
                found = true
                break
            end
        end
        if not found then
            currentValue = options[1] and options[1].value or nil
            currentLabel = (options[1] and options[1].label) or ""
        end
        buttonText:SetText(currentLabel)
        renderItems()
        if scrollFrame then
            scrollFrame:SetVerticalScroll(0)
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
---@param entries ContextMenuEntry[]
function Components.OpenContextMenu(entries)
    local DIVIDER_HEIGHT = 9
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
            local line = contextDividers[dividerCount]
            if not line then
                line = menu:CreateTexture(nil, "ARTWORK")
                line:SetHeight(1)
                SetColorTexture(line, colors.divider)
                contextDividers[dividerCount] = line
            end
            line:ClearAllPoints()
            line:SetPoint("TOPLEFT", LABEL_LEFT, y - floor(DIVIDER_HEIGHT / 2))
            line:SetPoint("TOPRIGHT", -LABEL_LEFT, y - floor(DIVIDER_HEIGHT / 2))
            line:Show()
            y = y - DIVIDER_HEIGHT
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
    menu:Show()
end

---@param parent table
---@param config DirectionButtonsConfig
---@return table holder With .SetDirection(dir)
function Components.DirectionButtons(parent, config)
    local directions = { "LEFT", "CENTER", "RIGHT", "UP", "DOWN" }
    local dirLabels = {
        LEFT = L["Direction.Left"],
        CENTER = L["Direction.Center"],
        RIGHT = L["Direction.Right"],
        UP = L["Direction.Up"],
        DOWN = L["Direction.Down"],
    }
    local width = config.width or 90
    local labelText = config.label or L["Direction.Label"]
    local labelWidth = ResolveLabelWidth(config.labelWidth, labelText, 70, 70)

    local options = {}
    for _, dir in ipairs(directions) do
        tinsert(options, { label = dirLabels[dir], value = dir })
    end

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(labelWidth + width + 10, 26)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(labelText)
    holder.label = label
    SetTextColor(label, Theme.text)

    local initialValue = config.get and config.get() or config.selected

    local dropdown = CreateDropdownCore(holder, width, options, initialValue, function(value)
        config.onChange(value)
    end)
    dropdown.button:SetPoint("LEFT", label, "RIGHT", 5, 0)
    holder.dropdown = dropdown

    function holder:SetDirection(dir)
        dropdown:SetValue(dir)
    end

    function holder:SetEnabled(enabled)
        dropdown:SetEnabled(enabled)
        SetLabelEnabled(label, enabled)
    end

    function holder:Refresh()
        if config.get then
            dropdown:SetValue(config.get())
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    return holder
end

-- ============================================================================
-- ZONE PICKER (vertical + alignment dropdowns)
-- ============================================================================

---@class ZonePickerConfig
---@field label string
---@field labelWidth? number
---@field verticalWidth? number
---@field alignWidth? number
---@field get fun(): TextZone
---@field enabled? fun(): boolean
---@field disabledReason? string|fun(): string Hover text while `enabled` returns false
---@field onChange fun(zone: TextZone)
---@field off? TextOffToggle Adds "Off" as the first position

---@class TextOffToggle
---@field get fun(): boolean True while the text is hidden
---@field set fun(off: boolean) Writes the show/hide flag the text owns

-- A Dropdown holder is 10 pixels wider than its width. Without this padding, a widget
-- anchored to the picker RIGHT lands inside the align dropdown.
local ZONE_PICKER_DD_PADDING = 10

local ZONE_PICKER_VERTICAL_OPTIONS = {}
for _, opt in ipairs(BR.ZoneAxes.VERTICAL_OPTIONS) do
    ZONE_PICKER_VERTICAL_OPTIONS[#ZONE_PICKER_VERTICAL_OPTIONS + 1] = {
        value = opt.value,
        label = BR.L[opt.labelKey],
    }
end
local ZONE_PICKER_ALIGN_OPTIONS = {}
for _, opt in ipairs(BR.ZoneAxes.ALIGN_OPTIONS) do
    ZONE_PICKER_ALIGN_OPTIONS[#ZONE_PICKER_ALIGN_OPTIONS + 1] = {
        value = opt.value,
        label = BR.L[opt.labelKey],
    }
end

---@param parent Frame
---@param config ZonePickerConfig
function Components.ZonePicker(parent, config)
    local LW = config.labelWidth or 70
    local V_W = config.verticalWidth or 110
    local A_W = config.alignWidth or 85
    -- The nested Dropdown already insets its box by 5, the label gap of the other controls.
    -- A second gap here breaks the column line.
    local LABEL_GAP = 0
    local GAP = 8

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(LW + LABEL_GAP + (V_W + ZONE_PICKER_DD_PADDING) + GAP + (A_W + ZONE_PICKER_DD_PADDING), 26)

    local itemLabel = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    itemLabel:SetPoint("LEFT", 0, 0)
    itemLabel:SetWidth(LW)
    itemLabel:SetJustifyH("LEFT")
    itemLabel:SetWordWrap(false)
    itemLabel:SetText(config.label or "")
    holder.label = itemLabel

    local function currentZone()
        return (config.get and config.get()) or "INSIDE_C"
    end

    local off = config.off --[[@as TextOffToggle?]]
    local function isOff()
        return off ~= nil and off.get() == true
    end

    local verticalOptions = ZONE_PICKER_VERTICAL_OPTIONS
    if off then
        verticalOptions = { { value = "OFF", label = L["Options.Off"] } }
        for _, opt in ipairs(ZONE_PICKER_VERTICAL_OPTIONS) do
            verticalOptions[#verticalOptions + 1] = opt
        end
    end

    local verticalDD = Components.Dropdown(holder, {
        label = "",
        labelWidth = 0,
        width = V_W,
        options = verticalOptions,
        get = function()
            if isOff() then
                return "OFF"
            end
            local v = BR.ZoneAxes.ToVA(currentZone())
            return v
        end,
        enabled = config.enabled,
        onChange = function(v)
            if off and v == "OFF" then
                off.set(true)
                Components.RefreshAll()
                return
            end
            local wasOff = isOff()
            if off and wasOff then
                off.set(false)
            end
            local _, a = BR.ZoneAxes.ToVA(currentZone())
            if config.onChange then
                config.onChange(BR.ZoneAxes.FromVA(v, a))
            end
            if wasOff then
                Components.RefreshAll()
            end
        end,
    })
    verticalDD:SetPoint("LEFT", itemLabel, "RIGHT", LABEL_GAP, 0)

    local alignDD = Components.Dropdown(holder, {
        label = "",
        labelWidth = 0,
        width = A_W,
        options = ZONE_PICKER_ALIGN_OPTIONS,
        get = function()
            local _, a = BR.ZoneAxes.ToVA(currentZone())
            return a
        end,
        enabled = config.enabled,
        onChange = function(a)
            local v = BR.ZoneAxes.ToVA(currentZone())
            if config.onChange then
                config.onChange(BR.ZoneAxes.FromVA(v, a))
            end
        end,
    })
    alignDD:SetPoint("LEFT", verticalDD, "RIGHT", GAP, 0)

    holder.verticalDropdown = verticalDD
    holder.alignDropdown = alignDD

    function holder:Refresh()
        SetLabelEnabled(itemLabel, not config.enabled or config.enabled())
        alignDD:SetShown(not isOff())
    end

    if config.get or config.enabled or off then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    holder:Refresh()
    return holder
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
        raid40 = { key = "raid40", label = "40", tooltip = { title = L["Content.Raids40"] } },
        raid20 = { key = "raid20", label = "20", tooltip = { title = L["Content.Raids20"] } },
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

---@param btn table Segment button with .bg, .sheen, .label
---@param style SegmentStyle
---@param c? RGBA Per-content color
local function PaintSegment(btn, style, c)
    local colors = c and Tinted(style, c) or style
    PaintGradient(btn.bg, "VERTICAL", colors.bottom, colors.top)
    SetColorTexture(btn.sheen, style.sheen)
    SetTextColor(btn.label, colors.text)
end

---@param parent table
---@param barConfig SegmentedBarConfig
---@return table container
---@return table toggleButtons
local function CreateSegmentedBar(parent, barConfig)
    local toggleDefs = barConfig.toggleDefs
    local segW = barConfig.segmentWidth or DEFAULT_SEGMENT_W
    local barW = ComputeBarWidth(#toggleDefs, segW)

    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(barW, BAR_H)
    PaintSurface(CreateSurface(container), Theme.segmentBar)

    local barDisabled = false
    local toggleButtons = {}
    for i, toggle in ipairs(toggleDefs) do
        local btn = CreateFrame("Button", nil, container)
        btn:SetSize(segW, SEGMENT_H)
        local xOff = 1 + (i - 1) * (segW + DIVIDER_W)
        btn:SetPoint("TOPLEFT", container, "TOPLEFT", xOff, -1)

        local bg = btn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()

        local btnLabel = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        btnLabel:SetPoint("CENTER", 0, -1)
        btnLabel:SetText(toggle.label)

        local sheen = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
        sheen:SetPoint("TOPLEFT", 0, 0)
        sheen:SetPoint("TOPRIGHT", 0, 0)
        sheen:SetHeight(1)

        btn.bg = bg
        btn.label = btnLabel
        btn.sheen = sheen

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
        end
        btn.UpdateVisual = UpdateToggleVisual
        UpdateToggleVisual()

        btn:SetScript("OnClick", function()
            if barDisabled then
                return
            end
            barConfig.setState(toggle.key)
            UpdateToggleVisual()
            if barConfig.onChange then
                barConfig.onChange()
            end
        end)

        local tipTitle = toggle.tooltip.title
        SetupTooltip(btn, tipTitle, string.format(L["Content.ClickToToggleVisibility"], tipTitle:lower()), "ANCHOR_TOP")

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

---@class VisibilityTogglesConfig : ComponentConfig
---@field category? CategoryName Reads and writes the visibility of this category in the profile
---@field store? VisibilityStore Overrides category
---@field onChange fun()
---@field noAutoRefresh? boolean Skips the registration in RefreshableComponents
---@field disabledSubToggles? table<string, table<string, {tooltip: TooltipText}>> By diffDbKey, then sub-key: blocked,
---no clicks

---@class VisibilityStore
---@field getContent fun(key: string): boolean
---@field setContent fun(key: string) Flips the content type
---@field getDiffTable fun(dbKey: string): table? Nil means that every difficulty is on
---@field ensureDiffTable fun(dbKey: string): table Creates the table when it is absent

---@param category CategoryName
---@return VisibilityStore
local function MakeCategoryStore(category)
    return {
        getContent = function(key)
            local db = BR.profile
            local vis = db.categoryVisibility and db.categoryVisibility[category]
            return not vis or vis[key] ~= false
        end,
        setContent = function(key)
            local db = BR.profile
            if not db.categoryVisibility then
                db.categoryVisibility = {}
            end
            if not db.categoryVisibility[category] then
                db.categoryVisibility[category] = {
                    openWorld = true,
                    scenario = true,
                    dungeon = true,
                    raid = true,
                    housing = false,
                    pvp = true,
                    hideInPvPMatch = true,
                }
            end
            db.categoryVisibility[category][key] = not db.categoryVisibility[category][key]
        end,
        getDiffTable = function(dbKey)
            local db = BR.profile
            local vis = db.categoryVisibility and db.categoryVisibility[category]
            return vis and vis[dbKey]
        end,
        ensureDiffTable = function(dbKey)
            local db = BR.profile
            if not db.categoryVisibility then
                db.categoryVisibility = {}
            end
            if not db.categoryVisibility[category] then
                db.categoryVisibility[category] = {
                    openWorld = true,
                    scenario = true,
                    dungeon = true,
                    raid = true,
                    housing = false,
                    pvp = true,
                    hideInPvPMatch = true,
                }
            end
            if not db.categoryVisibility[category][dbKey] then
                db.categoryVisibility[category][dbKey] = {}
            end
            return db.categoryVisibility[category][dbKey]
        end,
    }
end

---A content segment with difficulties opens its difficulty bar to the right.
---@param parent table
---@param config VisibilityTogglesConfig
---@return table holder
function Components.VisibilityToggles(parent, config)
    local store = config.store or MakeCategoryStore(config.category)
    local DIFF_SEGMENT_W = 26

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(200, BAR_H)

    local allToggleButtons = {}

    local function getDiffVisualState(contentKey, diffDbKey, diffDefs)
        if not store.getContent(contentKey) then
            return "off"
        end
        local diffTable = store.getDiffTable(diffDbKey)
        if not diffTable then
            return "on"
        end
        local anyOn, anyOff = false, false
        for _, def in ipairs(diffDefs) do
            if diffTable[def.key] == false then
                anyOff = true
            else
                anyOn = true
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

    local contentLabel = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    contentLabel:SetPoint("LEFT", 0, 0)
    contentLabel:SetText(L["Content.ShowIn"])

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
        onChange = config.onChange,
    })
    contentBar:SetPoint("LEFT", contentLabel, "RIGHT", 6, 0)

    for _, btn in ipairs(contentButtons) do
        allToggleButtons[#allToggleButtons + 1] = btn
    end

    local diffBars = {}
    local activeDiffKey = nil

    local expandArrow = CreateFrame("Frame", nil, holder)
    expandArrow:SetSize(10, BAR_H)
    expandArrow:SetPoint("LEFT", contentBar, "RIGHT", 2, 0)
    local arrowTex = expandArrow:CreateTexture(nil, "OVERLAY")
    arrowTex:SetSize(8, 8)
    arrowTex:SetPoint("CENTER", 0, 0)
    arrowTex:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    arrowTex:SetVertexColor(0.5, 0.5, 0.5, 1)
    expandArrow:Hide()

    for _, mapping in ipairs(DIFF_MAPPINGS) do
        local disabledSubs = config.disabledSubToggles and config.disabledSubToggles[mapping.diffDbKey]

        local bar, buttons = CreateSegmentedBar(holder, {
            toggleDefs = mapping.diffDefs,
            segmentWidth = DIFF_SEGMENT_W,
            getState = function(key)
                local diffTable = store.getDiffTable(mapping.diffDbKey)
                return not diffTable or diffTable[key] ~= false
            end,
            setState = function(key)
                local t = store.ensureDiffTable(mapping.diffDbKey)
                local wasEnabled = t[key] ~= false
                t[key] = not wasEnabled

                if wasEnabled then
                    -- The content type turns off with its last clickable difficulty. A blocked
                    -- sub-toggle does not count, because it would keep the content type on.
                    local anyStillOn = false
                    for _, def in ipairs(mapping.diffDefs) do
                        if not (disabledSubs and disabledSubs[def.key]) and t[def.key] ~= false then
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
                            t[def.key] = def.key == key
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

    holder:SetScript("OnHide", closeDiffBar)

    function holder:Refresh()
        refreshAll()
    end

    if not config.noAutoRefresh then
        tinsert(RefreshableComponents, holder)
    end

    return holder
end

---@class DropdownOption
---@field label string
---@field value any
---@field desc? string Shown as a tooltip on hover

---@class DropdownConfig : ComponentConfig
---@field label string
---@field options DropdownOption[]
---@field selected? any Deprecated, use get
---@field get? fun(): any Read at build and on Refresh()
---@field enabled? fun(): boolean Read on Refresh()
---@field tooltip? TooltipText Shown on hover over the label
---@field width? number
---@field fitOptions? boolean Widens the field until the longest option label fits
---@field labelWidth? number
---@field maxItems? number Visible items before the menu scrolls, nil for no limit
---@field itemInit? fun(item: table, label: FontString, opt: table) Runs at each render of a menu item
---@field onChange fun(value: any)

---@param parent table
---@param config DropdownConfig
---@param _ string? Unused, kept for API compatibility
---@return table holder With .SetValue(v), .GetValue(), .SetEnabled(bool)
function Components.Dropdown(parent, config, _)
    local width = config.width or 100
    if config.fitOptions then
        local labels = {}
        for i, opt in ipairs(config.options) do
            labels[i] = opt.label or ""
        end
        local textWidth = Components.MeasureSharedLabelWidth(labels, "GameFontHighlightSmall", 0)
        width = max(width, ceil(textWidth) + DROPDOWN_FIELD.textLeft + DROPDOWN_FIELD.textRight)
    end
    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 70, 70)

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(labelWidth + width + 10, 26)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)

    local initialValue = config.get and config.get() or config.selected

    local dropdown = CreateDropdownCore(holder, width, config.options, initialValue, function(value)
        config.onChange(value)
    end, config.maxItems, config.itemInit)
    dropdown.button:SetPoint("LEFT", label, "RIGHT", 5, 0)
    holder.dropdown = dropdown

    function holder:SetValue(value)
        dropdown:SetValue(value)
    end

    function holder:GetValue()
        return dropdown:GetValue()
    end

    function holder:SetEnabled(enabled)
        dropdown:SetEnabled(enabled)
        SetLabelEnabled(label, enabled)
    end

    if config.tooltip then
        local tipTitle = config.tooltip.title
        local tipDesc = config.tooltip.desc
        label:EnableMouse(true)
        local function showTip()
            ShowTooltip(label, tipTitle, tipDesc, "ANCHOR_TOP")
        end
        label:SetScript("OnEnter", showTip)
        label:SetScript("OnLeave", HideTooltip)
    end

    function holder:Refresh()
        if config.get then
            dropdown:SetValue(config.get())
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    return holder
end

---@class TabConfig : ComponentConfig
---@field name string Stored as tab.tabName
---@field label string
---@field width? number Minimum width. The tab grows to fit the label.
---@field height? number

---@param parent table
---@param config TabConfig
---@return table tab With .SetActive(bool), .isActive
function Components.Tab(parent, config)
    -- A caller that places tabs at a fixed x, not anchored to the previous tab, must measure the widths.
    local minWidth = config.width or 90
    local height = config.height or 22

    -- The active and inactive fonts render at the same width, so one measurement fits both.
    local textW = MeasureTextWidth(config.label or "", "GameFontNormalSmall")
    local width = max(minWidth, textW + 16)

    local tab = CreateFrame("Button", nil, parent)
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
---@param parent table
---@param anchorTab table The left-most tab of the strip
---@param width number Width of the whole strip
---@return table line The left half of the line. The right half anchors to it.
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
---@param parent table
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
    glow:SetVertexColor(colors.glow[1], colors.glow[2], colors.glow[3], colors.glow[4])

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
---@field onChange? fun(text: string) Runs on Enter and on focus loss

---@param parent table
---@param config TextInputConfig
---@return table holder With .editBox, .SetValue(v), .GetValue(), .SetTextColor(c)
function Components.TextInput(parent, config)
    local width = config.width or 150
    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 80, 80)

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(labelWidth + width + 5, 20)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)

    local editBox = CreateFrame("EditBox", nil, holder)
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetAutoFocus(false)
    local inputContainer = StyleEditBox(editBox)
    inputContainer:SetSize(width, 18)
    inputContainer:SetPoint("LEFT", label, "RIGHT", 5, 0)
    if config.numeric then
        editBox:SetNumeric(true)
    end
    local initialText = config.get and config.get() or config.value
    if initialText then
        editBox:SetText(initialText)
    end
    holder.editBox = editBox

    if panelEditBoxes then
        tinsert(panelEditBoxes, editBox)
    end

    -- A SetScript on OnEditFocusLost replaces the focus paint of StyleEditBox.
    if config.onChange then
        editBox:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            config.onChange(self:GetText())
        end)
        editBox:HookScript("OnEditFocusLost", function(self)
            config.onChange(self:GetText())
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

    ---@param color? RGBA Nil for the text color of the theme state
    function holder:SetTextColor(color)
        inputContainer:SetBoxTextColor(color)
    end

    function holder:Refresh()
        if config.get then
            editBox:SetText(config.get() or "")
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    return holder
end

-- ============================================================================
-- NUMERIC STEPPER
-- ============================================================================

---@param parent table
---@param config table label, min, max, step?, labelWidth?, get?, enabled?, inherited?, onChange?, formatValue?, suffix?, tooltip?
---@return table holder With .SetValue(n), .GetValue(), .SetEnabled(bool), .Refresh()
function Components.NumericStepper(parent, config)
    local step = config.step or 1
    local BTN_SIZE = 16
    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 70, 70)

    local suffix = config.suffix
    local displayText = config.formatValue
        or (suffix and function(val)
            return val .. suffix
        end)
        or tostring

    -- At a larger font, a 4-digit value overflows the minimum width.
    local minTxt = displayText(config.min or 0)
    local maxTxt = displayText(config.max or 100)
    local VALUE_WIDTH = max(
        26,
        max(MeasureTextWidth(minTxt, "GameFontHighlightSmall"), MeasureTextWidth(maxTxt, "GameFontHighlightSmall")) + 8
    )

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(labelWidth + BTN_SIZE * 2 + VALUE_WIDTH + 16, 20)

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetWidth(labelWidth)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(config.label)
    holder.label = label
    SetTextColor(label, Theme.text)

    if config.tooltip then
        local labelHover = CreateFrame("Frame", nil, holder)
        labelHover:SetAllPoints(label)
        labelHover:EnableMouse(true)
        SetupTooltip(labelHover, config.tooltip.title, config.tooltip.desc, "ANCHOR_TOP")
    end

    local currentValue = config.min or 0
    if config.get then
        currentValue = config.get()
    end
    local isEnabled = true

    local valueBtn = CreateFrame("Button", nil, holder)
    valueBtn:SetSize(VALUE_WIDTH, BTN_SIZE)

    local valueText = valueBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetAllPoints()
    valueText:SetWordWrap(false)
    valueText:SetJustifyH("CENTER")
    SetTextColor(valueText, Theme.text)

    local UpdateButtonStates

    local function UpdateValueText()
        valueText:SetText(displayText(currentValue))
        if UpdateButtonStates then
            UpdateButtonStates()
        end
    end

    local function ClampAndSet(val)
        val = max(config.min or 0, min(config.max or 100, val))
        val = floor(val / step + 0.5) * step
        if val ~= currentValue then
            currentValue = val
            UpdateValueText()
            if config.onChange then
                config.onChange(currentValue)
            end
        else
            UpdateButtonStates()
        end
    end

    local minusBtn = CreateFrame("Button", nil, holder)
    minusBtn:SetSize(BTN_SIZE, BTN_SIZE)
    minusBtn:SetPoint("LEFT", label, "RIGHT", 5, 0)
    local minusSurface = CreateSurface(minusBtn)

    local minusLabel = minusBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    minusLabel:SetPoint("CENTER", 0, 0)
    minusLabel:SetText("-")

    valueBtn:SetPoint("LEFT", minusBtn, "RIGHT", 2, 0)

    local plusBtn = CreateFrame("Button", nil, holder)
    plusBtn:SetSize(BTN_SIZE, BTN_SIZE)
    plusBtn:SetPoint("LEFT", valueBtn, "RIGHT", 2, 0)
    local plusSurface = CreateSurface(plusBtn)

    local plusLabel = plusBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    plusLabel:SetPoint("CENTER", 0, 0)
    plusLabel:SetText("+")

    local hoveredBtn, pressedBtn
    local parts = {
        { minusBtn, minusSurface, minusLabel, true },
        { plusBtn, plusSurface, plusLabel, false },
    }
    UpdateButtonStates = function()
        local atMin = currentValue <= (config.min or 0)
        local atMax = currentValue >= (config.max or 100)
        for _, part in ipairs(parts) do
            local btn = part[1]
            local atLimit = atMax
            if part[4] then
                atLimit = atMin
            end
            local state = "normal"
            if not isEnabled then
                state = "disabled"
            elseif atLimit then
                state = "limit"
            elseif pressedBtn == btn then
                state = "pressed"
            elseif hoveredBtn == btn then
                state = "hover"
            end
            PaintStyled(part[2], part[3], Theme.stepper[state])
        end
    end

    local editBox = CreateFrame("EditBox", nil, holder)
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetAutoFocus(false)
    local editContainer = StyleEditBox(editBox)
    editContainer:SetSize(VALUE_WIDTH + 4, BTN_SIZE)
    editContainer:SetPoint("LEFT", minusBtn, "RIGHT", 0, 0)
    editContainer:Hide()

    editBox:SetScript("OnEnterPressed", function(self)
        local num = tonumber(self:GetText())
        if num then
            ClampAndSet(num)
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

    if panelEditBoxes then
        tinsert(panelEditBoxes, editBox)
    end

    valueBtn:SetScript("OnClick", function()
        if not isEnabled then
            return
        end
        valueBtn:Hide()
        editBox:SetText(tostring(floor(currentValue)))
        editContainer:Show()
        editBox:SetFocus()
        editBox:HighlightText()
    end)
    SetupTooltip(valueBtn, L["Component.AdjustValue"], L["Component.AdjustValue.Desc"], "ANCHOR_TOP")

    for _, btn in ipairs({ minusBtn, plusBtn }) do
        btn:SetScript("OnEnter", function(self)
            hoveredBtn = self
            UpdateButtonStates()
        end)
        btn:SetScript("OnLeave", function()
            hoveredBtn = nil
            pressedBtn = nil
            UpdateButtonStates()
        end)
        btn:SetScript("OnMouseDown", function(self)
            pressedBtn = self
            UpdateButtonStates()
        end)
        btn:SetScript("OnMouseUp", function()
            pressedBtn = nil
            UpdateButtonStates()
        end)
    end

    minusBtn:SetScript("OnClick", function()
        if isEnabled then
            ClampAndSet(currentValue - step)
        end
    end)
    plusBtn:SetScript("OnClick", function()
        if isEnabled then
            ClampAndSet(currentValue + step)
        end
    end)

    holder:EnableMouseWheel(true)
    holder:SetScript("OnMouseWheel", function(_, delta)
        if isEnabled then
            ClampAndSet(currentValue + delta * step)
        end
    end)

    UpdateValueText()

    function holder:SetValue(val)
        currentValue = max(config.min or 0, min(config.max or 100, val))
        UpdateValueText()
    end

    function holder:GetValue()
        return currentValue
    end

    function holder:SetEnabled(enabled)
        isEnabled = enabled
        -- An inherited value is real and applies, so it stays readable.
        local readable = enabled or (config.inherited and config.inherited())
        SetLabelEnabled(label, enabled)
        SetLabelEnabled(valueText, readable)
        if not enabled then
            editContainer:Hide()
            valueBtn:Show()
        end
        UpdateButtonStates()
    end

    function holder:Refresh()
        if config.get then
            currentValue = config.get()
            UpdateValueText()
        end
        if config.enabled then
            holder:SetEnabled(config.enabled())
        end
    end

    if config.get or config.enabled then
        tinsert(RefreshableComponents, holder)
    end

    if config.disabledReason and config.enabled then
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    return holder
end

-- ============================================================================
-- COLOR SWATCH
-- ============================================================================

---@class ColorSwatchConfig : ComponentConfig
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

---A click opens ColorPickerFrame.
---@param parent table
---@param config ColorSwatchConfig
---@return table holder With .SetColor(r,g,b,a?), .GetColor(), .SetEnabled(bool)
function Components.ColorSwatch(parent, config)
    local labelWidth = ResolveLabelWidth(config.labelWidth, config.label, 70, 0)
    local SWATCH_SIZE = 16

    -- At a larger font, the "100%" alpha text is wider than the 50-pixel floor.
    local alphaW = config.hasOpacity and (4 + MeasureTextWidth("100%", "GameFontHighlightSmall") + 4) or 0
    local trailingW = max(50, alphaW)

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(labelWidth + 5 + SWATCH_SIZE + trailingW, 20)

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
    swatchBtn:SetPoint("LEFT", label, "RIGHT", 5, 0)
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
                config.onChange(currentR, currentG, currentB, config.hasOpacity and currentA or nil)
            end,
            cancelFunc = function()
                currentR, currentG, currentB, currentA = prevR, prevG, prevB, prevA
                UpdateSwatchColor()
                config.onChange(prevR, prevG, prevB, config.hasOpacity and prevA or nil)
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
        AttachDisabledReason(holder, config.enabled, config.disabledReason)
    end

    return holder
end

---The thumb texture stays the drag handle, so its proportional height and hit area hold.
---@param scrollBar table
---@param thumb? table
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
        return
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
    scrollBar:HookScript("OnMouseUp", function()
        isDragging = false
        Paint()
    end)
    Paint()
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
            local trackH = scrollBar:GetHeight() or viewH
            local contentH = viewH + range
            local cap = floor(trackH * SCROLLBAR_MAX_THUMB_RATIO)
            local thumbH = min(floor(trackH * viewH / contentH), cap)
            thumb:SetHeight(max(thumbH, min(SCROLLBAR_MIN_THUMB, trackH)))
        end
    end
    scrollFrame:HookScript("OnScrollRangeChanged", Update)
    scrollFrame:HookScript("OnSizeChanged", Update)
    scrollFrame:HookScript("OnShow", Update)
    Update()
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

---Multiline, with no scrollbar. The mouse wheel scrolls.
---@param parent table
---@param config TextAreaConfig
---@return table holder With .editBox, .SetText(v), .GetText(), .HighlightText(), .SetFocus()
function Components.TextArea(parent, config)
    local holder = CreateFrame("Frame", nil, parent)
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
--   Row 1: Width [link] Height
--   Row 2: Zoom         Border
--   Row 3: Spacing      Alpha

---@class AppearanceGridConfig
---@field get fun(key: string, default: any): any
---@field set fun(key: string, value: any)
---@field setMulti fun(changes: table)              Writes several settings in one call
---@field isLinked fun(): boolean                   True while width and height are linked
---@field onLink fun()
---@field onUnlink fun()
---@field enabled? fun(): boolean                   Applies to every control, nil for always enabled
---@field masqueCheck? fun(): boolean               True while Masque is active, which disables zoom and border
---@field inherited? fun(): boolean                 True while the values follow the Defaults page
---@field disabledReason? string|fun(): string     Hover text while `enabled` returns false
---@field labelWidth? number                        Floor for the label column, which grows to fit the grid labels
---@field zoomMax? number
---@field spacingMin? number                        A negative value lets icons overlap
---@field borderBlocked? fun(): boolean               True when the border does not draw, which disables the border
---slider
---@field borderBlockedReason? string|fun(): string Hover text while `borderBlocked` returns true

---Count size stepper and color swatch on one row, and the missing label size stepper for the
---next row. The swatch writes textColor and textAlpha as a pair.
---@param parent Frame
---@param config AppearanceGridConfig
---@param labelWidth number?
---@return Frame holder The count size stepper. The caller lays out holder.missingSize as the second row.
function Components.TextStyleRow(parent, config, labelWidth)
    local enabled = config.enabled

    local sizeHolder = Components.NumericStepper(parent, {
        label = L["Appearance.CountSize"],
        labelWidth = labelWidth,
        min = 6,
        max = 32,
        suffix = "px",
        get = function()
            return config.get("countTextSize", BR.defaults.defaults.countTextSize)
        end,
        enabled = enabled,
        inherited = config.inherited,
        disabledReason = config.disabledReason,
        onChange = function(val)
            config.set("countTextSize", val)
        end,
    })

    local colorHolder = Components.ColorSwatch(parent, {
        hasOpacity = true,
        get = function()
            local tc = config.get("textColor", { 1, 1, 1 })
            local ta = config.get("textAlpha", 1)
            return tc[1], tc[2], tc[3], ta
        end,
        enabled = enabled,
        onChange = function(r, g, b, a)
            config.setMulti({
                textColor = { r, g, b },
                textAlpha = a or 1,
            })
        end,
    })
    colorHolder:SetPoint("LEFT", sizeHolder, "RIGHT", 12, 0)

    local missingSizeHolder = Components.NumericStepper(parent, {
        label = L["Appearance.MissingSize"],
        labelWidth = labelWidth,
        min = 6,
        max = 32,
        suffix = "px",
        get = function()
            return config.get("missingTextSize", BR.defaults.defaults.missingTextSize)
        end,
        enabled = enabled,
        inherited = config.inherited,
        disabledReason = config.disabledReason,
        onChange = function(val)
            config.set("missingTextSize", val)
        end,
    })

    sizeHolder.colorSwatch = colorHolder
    sizeHolder.missingSize = missingSizeHolder
    return sizeHolder
end

---Icon geometry only. Text size and color are in Components.TextStyleRow.
---@param parent Frame
---@param config AppearanceGridConfig
---@return {frame: Frame, height: number, holders: table, labelWidth: number}
function Components.AppearanceGrid(parent, config)
    local labels = {
        L["Appearance.Width"],
        L["Appearance.Height"],
        L["Appearance.Zoom"],
        L["Appearance.Border"],
        L["Appearance.Spacing"],
        L["Appearance.Alpha"],
    }
    local LW = 50
    for _, t in ipairs(labels) do
        local w = MeasureTextWidth(t, "GameFontHighlightSmall") + 4
        if w > LW then
            LW = w
        end
    end
    LW = max(LW, config.labelWidth or 0)

    -- COL2 must clear the widest value box of column 1. "100%" is the widest value text.
    local SLIDER_W = 100
    local VALUE_W = max(40, MeasureTextWidth("100%", "GameFontHighlightSmall") + 8)
    local LINK_BTN_W = 16
    local LINK_X = LW + 5 + SLIDER_W + 6 + VALUE_W + 6
    local COL2 = LINK_X + LINK_BTN_W + 8
    local ROW_H = max(24, MeasureTextHeight("Wg", "GameFontHighlightSmall") + 8)
    local FRAME_W = COL2 + LW + 5 + SLIDER_W + 6 + VALUE_W + 12
    local GRID_HEIGHT = ROW_H * 3

    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT")
    frame:SetSize(FRAME_W, GRID_HEIGHT)

    local enabled = config.enabled
    local masqueCheck = config.masqueCheck

    local function baseEnabled()
        return not enabled or enabled()
    end
    local function masqueEnabled()
        return baseEnabled() and (not masqueCheck or not masqueCheck())
    end

    -- Masque owns zoom and border, so they are neither inherited nor overridable.
    local function masqueActive()
        return masqueCheck ~= nil and masqueCheck()
    end
    local function masqueInherited()
        return config.inherited ~= nil and config.inherited() and not masqueActive()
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
        labelWidth = LW,
        inherited = config.inherited,
        disabledReason = config.disabledReason,
        get = function()
            local w = config.get("iconWidth", nil)
            return w or config.get("iconSize", 64)
        end,
        enabled = enabled and baseEnabled or nil,
        onChange = function(val)
            if config.isLinked() then
                config.set("iconSize", val)
            else
                config.set("iconWidth", val)
            end
            if heightHolder then
                heightHolder:Refresh()
            end
        end,
    })
    widthHolder:SetPoint("TOPLEFT", 0, 0)

    local linkBtn = DimensionLink(frame, {
        isLinked = config.isLinked,
        enabled = enabled and baseEnabled or nil,
        onLink = config.onLink,
        onUnlink = config.onUnlink,
    })
    linkBtn:SetPoint("TOPLEFT", LINK_X, 0)

    heightHolder = Components.Slider(frame, {
        label = L["Appearance.Height"],
        min = 16,
        max = 128,
        labelWidth = LW,
        inherited = config.inherited,
        disabledReason = config.disabledReason,
        get = function()
            return config.get("iconSize", 64)
        end,
        enabled = enabled and baseEnabled or nil,
        onChange = function(val)
            config.set("iconSize", val)
            if widthHolder then
                widthHolder:Refresh()
            end
        end,
    })
    heightHolder:SetPoint("TOPLEFT", COL2, 0)

    local zoomHolder = Components.Slider(frame, {
        label = L["Appearance.Zoom"],
        min = 0,
        max = config.zoomMax or 15,
        labelWidth = LW,
        inherited = masqueInherited,
        disabledReason = masqueDisabledReason,
        suffix = "%",
        get = function()
            return config.get("iconZoom", BR.DEFAULT_ICON_ZOOM)
        end,
        enabled = masqueCheck and masqueEnabled or (enabled and baseEnabled or nil),
        onChange = function(val)
            config.set("iconZoom", val)
        end,
    })
    zoomHolder:SetPoint("TOPLEFT", 0, -ROW_H)

    local borderEnabled = masqueCheck and masqueEnabled or (enabled and baseEnabled or nil)
    local borderInherited, borderDisabledReason = masqueInherited, masqueDisabledReason
    local borderBlocked = config.borderBlocked
    if borderBlocked then
        local gate = borderEnabled
        borderEnabled = function()
            return (not gate or gate()) and not borderBlocked()
        end
        borderInherited = function()
            return masqueInherited() and not borderBlocked()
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
        labelWidth = LW,
        inherited = borderInherited,
        disabledReason = borderDisabledReason,
        suffix = "px",
        get = function()
            return config.get("borderSize", BR.DEFAULT_BORDER_SIZE)
        end,
        enabled = borderEnabled,
        onChange = function(val)
            config.set("borderSize", val)
        end,
    })
    borderHolder:SetPoint("TOPLEFT", COL2, -ROW_H)

    local spacingHolder = Components.Slider(frame, {
        label = L["Appearance.Spacing"],
        min = config.spacingMin or -8,
        max = 64,
        labelWidth = LW,
        inherited = config.inherited,
        disabledReason = config.disabledReason,
        suffix = "px",
        get = function()
            return config.get("spacing", BR.defaults.defaults.spacing)
        end,
        enabled = enabled and baseEnabled or nil,
        onChange = function(val)
            config.set("spacing", val)
        end,
    })
    spacingHolder:SetPoint("TOPLEFT", 0, -ROW_H * 2)

    local alphaHolder = Components.Slider(frame, {
        label = L["Appearance.Alpha"],
        min = 10,
        max = 100,
        labelWidth = LW,
        inherited = config.inherited,
        disabledReason = config.disabledReason,
        suffix = "%",
        get = function()
            return floor((config.get("iconAlpha", 1)) * 100)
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
        labelWidth = LW,
        holders = {
            width = widthHolder,
            height = heightHolder,
            link = linkBtn,
            zoom = zoomHolder,
            border = borderHolder,
            spacing = spacingHolder,
            alpha = alphaHolder,
        },
    }
end

---@param editBoxes table[] The edit box list of the options panel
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
---@param holder table
function Components.Unregister(holder)
    if not holder then
        return
    end
    for i = #RefreshableComponents, 1, -1 do
        if RefreshableComponents[i] == holder then
            table.remove(RefreshableComponents, i)
            return
        end
    end
end

---@param parent Frame
---@param config ScrollableContainerConfig
---@return table scrollFrame With :GetContentFrame(), :SetContentHeight(h), :GetContentWidth()
---@return table content
function Components.ScrollableContainer(parent, config)
    local contentHeight = config.contentHeight or 600
    local scrollbarWidth = config.scrollbarWidth or 24
    -- Without a width, the content takes the parent width, which can be wider than the scroll area.
    local explicitWidth = config.width

    local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate") --[[@as table]]
    scrollFrame:SetClipsChildren(true)
    if explicitWidth then
        scrollFrame:SetWidth(explicitWidth)
    end

    local scrollBar = scrollFrame.ScrollBar
    if scrollBar then
        scrollBar:ClearAllPoints()
        scrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", -18, -4)
        scrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", -18, 4)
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
    fadeOverlay:SetFrameLevel(scrollFrame:GetFrameLevel() + 20)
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

    function scrollFrame:GetContentHeight()
        return contentHeight
    end

    function scrollFrame:SetContentHeight(height)
        contentHeight = height
        content:SetHeight(height)
    end

    return scrollFrame, content
end

---@param parent table
---@param config VerticalLayoutConfig
---@return table layout
function Components.VerticalLayout(parent, config)
    local x = config.x or 0
    local y = config.y or 0
    local currentY = y

    local layout = {}
    local items = {}
    -- Every advance in order, so :Reflow can replay the stack.
    local steps = {}

    ---@param component table
    ---@param height? number Nil advances by the component height
    ---@param spacing? number
    function layout:Add(component, height, spacing)
        component:SetPoint("TOPLEFT", parent, "TOPLEFT", x, currentY)
        tinsert(items, { frame = component, x = x, y = currentY })
        -- A component that fits its height to its width, for example Banner, can do so only once anchored.
        if not height and component.FitHeight then
            component:FitHeight()
        end
        local advanceHeight = height or (component.GetHeight and component:GetHeight()) or 20
        tinsert(steps, { frames = { component }, xs = { x }, height = advanceHeight, spacing = spacing or 0 })
        currentY = currentY - advanceHeight - (spacing or 0)
    end

    ---For a component whose height can change after the build. Call :Reflow after the change.
    ---@param component table
    ---@param heightFn fun(): number
    ---@param spacing? number
    function layout:AddDynamic(component, heightFn, spacing)
        component:SetPoint("TOPLEFT", parent, "TOPLEFT", x, currentY)
        tinsert(items, { frame = component, x = x, y = currentY })
        tinsert(steps, { frames = { component }, xs = { x }, heightFn = heightFn, spacing = spacing or 0 })
        currentY = currentY - heightFn() - (spacing or 0)
    end

    ---@param fontString table
    ---@param height number
    ---@param spacing? number
    function layout:AddText(fontString, height, spacing)
        fontString:SetPoint("TOPLEFT", parent, "TOPLEFT", x, currentY)
        tinsert(items, { frame = fontString, x = x, y = currentY })
        tinsert(steps, { frames = { fontString }, xs = { x }, height = height, spacing = spacing or 0 })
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

    ---Advances by the tallest component of the row.
    ---@param rowItems table[] {component, xOffset} pairs
    ---@param spacing? number
    function layout:AddRow(rowItems, spacing)
        local maxH = 0
        local step = { frames = {}, xs = {}, spacing = spacing or 0 }
        for _, item in ipairs(rowItems) do
            local comp, xOff = item[1], item[2]
            comp:SetPoint("TOPLEFT", parent, "TOPLEFT", xOff, currentY)
            tinsert(items, { frame = comp, x = xOff, y = currentY })
            tinsert(step.frames, comp)
            tinsert(step.xs, xOff)
            local h = (comp.GetHeight and comp:GetHeight()) or 20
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
-- BANNER
-- ============================================================================

---Without config.height, the caller must anchor both sides of the banner, then call :FitHeight(),
---so that later siblings see the final height. VerticalLayout:Add does this.
---@param parent table
---@param config {text: string, icon?: string, color?: string, visible?: function, height?: number, bgAlpha?: number}
---@return table holder With :Refresh(), :SetText(), :FitHeight()
function Components.Banner(parent, config)
    local ICON_SIZE = 14
    local ICON_LEFT = 10
    local ICON_GAP = 6
    local TEXT_RIGHT_PAD = 8
    local TEXT_VERT_PAD = 12
    local TEXT_NONFLOW_W = ICON_LEFT + ICON_SIZE + ICON_GAP + TEXT_RIGHT_PAD

    local hasExplicitHeight = config.height ~= nil
    local BANNER_MIN = 26
    local BANNER_HEIGHT = config.height
        or max(BANNER_MIN, MeasureTextHeight("Wg", "GameFontHighlightSmall") + TEXT_VERT_PAD)

    local c = Theme.banner[config.color] or Theme.banner.red

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetHeight(BANNER_HEIGHT)

    local bg = holder:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    local bgColor = { unpack(c.bg) }
    if config.bgAlpha then
        bgColor[4] = config.bgAlpha
    end
    bg:SetColorTexture(unpack(bgColor))

    local accentBottom = holder:CreateTexture(nil, "ARTWORK")
    accentBottom:SetPoint("BOTTOMLEFT")
    accentBottom:SetPoint("BOTTOMRIGHT")
    accentBottom:SetHeight(1.5)
    SetColorTexture(accentBottom, c.accentBottom)
    local accentLeft = holder:CreateTexture(nil, "ARTWORK")
    accentLeft:SetPoint("TOPLEFT")
    accentLeft:SetPoint("BOTTOMLEFT")
    accentLeft:SetWidth(2)
    SetColorTexture(accentLeft, c.accentLeft)
    local bottomLine = holder:CreateTexture(nil, "ARTWORK")
    bottomLine:SetPoint("BOTTOMLEFT")
    bottomLine:SetPoint("BOTTOMRIGHT")
    bottomLine:SetHeight(1)
    SetColorTexture(bottomLine, c.line)

    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", ICON_LEFT, 0)
    local iconPath = config.icon or "services-icon-warning"
    if iconPath:find("\\") or iconPath:find("/") then
        icon:SetTexture(iconPath)
    else
        icon:SetAtlas(iconPath)
    end

    local text = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", icon, "RIGHT", ICON_GAP, 0)
    text:SetPoint("RIGHT", -TEXT_RIGHT_PAD, 0)
    text:SetJustifyH("LEFT")
    text:SetText(config.text or "")
    text:SetTextColor(unpack(c.text))

    local lastWidth
    function holder:FitHeight()
        if hasExplicitHeight then
            return
        end
        local w = holder:GetWidth()
        if w <= 0 then
            return
        end
        local textW = w - TEXT_NONFLOW_W
        if textW <= 0 then
            return
        end
        local h = MeasureWrappedHeight(text:GetText(), "GameFontHighlightSmall", textW)
        if h <= 0 then
            return
        end
        local newH = max(BANNER_MIN, h + TEXT_VERT_PAD)
        if newH ~= holder:GetHeight() then
            holder:SetHeight(newH)
        end
    end

    holder:SetScript("OnSizeChanged", function(_, w)
        -- FitHeight changes the height, which fires OnSizeChanged again.
        if w == lastWidth then
            return
        end
        lastWidth = w
        holder:FitHeight()
    end)

    function holder:SetText(newText)
        text:SetText(newText)
        holder:FitHeight()
    end

    function holder:Refresh()
        if config.visible then
            holder:SetShown(config.visible())
        end
    end

    if config.visible then
        tinsert(RefreshableComponents, holder)
    end

    return holder
end

BR.CreateMenuItem = CreateMenuItem
BR.CloseOnOutsideClick = CloseOnOutsideClick
