local _, ns = ...
---@class BR
local BR = ns

-- Must load before every Options/Dialogs and Options/Pages file, which fill these tables.
BR.Options = BR.Options or {}
BR.Options.Dialogs = BR.Options.Dialogs or {}
BR.Options.Pages = BR.Options.Pages or {}
BR.Options.Helpers = BR.Options.Helpers or {}
BR.Options.BuffSections = {}
BR.Options.BuffRow = {}

-- ============================================================================
-- SHARED CONSTANTS
-- ============================================================================

BR.Options.Constants = {
    PANEL_WIDTH = 920,
    PANEL_HEIGHT = 670,
    SIDEBAR_WIDTH = 160,
    SIDEBAR_X = 14,
    CONTENT_TOP_OFFSET = 48, -- y offset of the content top, below the header bar
    PANEL_BOTTOM_MARGIN = 14,
    -- The x inset of page content and the right margin of the panel chrome.
    -- 28 aligns the panel title with the sidebar button labels.
    COL_PADDING = 28,
    SECTION_SPACING = 12,
    ITEM_HEIGHT = 22,
    ROW_HOVER_ALPHA = 0.04, -- white tint of a list row under the pointer
    SCROLLBAR_WIDTH = 24,
    COMPONENT_GAP = 6,
    SECTION_GAP = 8,
    BEFORE_HEADER_GAP = 16, -- between the last item of a section and the next section header
    DROPDOWN_EXTRA = 8, -- extra clearance after a dropdown, except the last row of a group
    DEPENDENT_INDENT = 16, -- x indent of a control under the checkbox that gates it
    PAGE_TOP_PADDING = -16, -- start y of the top VerticalLayout of a page

    -- A dialog declares its own width. These metrics cover the chrome that Helpers.CreateDialog draws.
    DIALOG_MARGIN = 16,
    DIALOG_TITLE_TOP = -12, -- y offset of the dialog title from TOP
    DIALOG_ICON_SIZE = 18,
    DIALOG_MIN_HEIGHT = 80, -- height of a dialog before its body sizes it
    DIALOG_LEVEL = 200,
}

-- ============================================================================
-- LOADOUT SCOPES
-- ============================================================================

-- Content tiers where a loadout rule applies, in dropdown order. A key insert or a match
-- start locks gear and talents, so no scope splits by difficulty. Dungeon covers every
-- difficulty, including M+. Arena and Battleground are separate, because their setups differ.
---@type { value: string, labelKey: string }[]
BR.Options.LoadoutScopes = {
    { value = "openWorld", labelKey = "Loadout.Scope.OpenWorld" },
    { value = "dungeon", labelKey = "Loadout.Scope.Dungeon" },
    { value = "delve", labelKey = "Loadout.Scope.Delve" },
    { value = "raid", labelKey = "Loadout.Scope.Raid" },
    { value = "arena", labelKey = "Loadout.Scope.Arena" },
    { value = "battleground", labelKey = "Loadout.Scope.Battleground" },
}

-- Scope to locale key, for a summary line that names one scope.
---@type table<string, string>
BR.Options.LoadoutScopeLabel = {}
for _, scope in ipairs(BR.Options.LoadoutScopes) do
    BR.Options.LoadoutScopeLabel[scope.value] = scope.labelKey
end

-- ============================================================================
-- SIDEBAR GROUPS / PAGE ORDER
-- ============================================================================
-- A page ID must match the key that the page registers on BR.Options.Pages.
-- Each group answers one user question:
--   Buffs & Reminders: WHAT do I track?
--   Appearance:        HOW does it look?
--   Display:           WHEN and WHERE does it show?
--   Alerts:            HOW am I told?
--   Addon Settings:    the addon itself
BR.Options.Groups = {
    {
        id = "buffs",
        titleKey = "Sidebar.Buffs",
        -- The aura trackers go last, because they show buffs that are present, not missing buffs.
        pages = { "allBuffs", "custom", "loadout", "externals", "combatBuffs" },
    },
    {
        id = "appearance",
        titleKey = "Sidebar.Appearance",
        pages = { "defaults", "categories" },
    },
    {
        id = "display",
        titleKey = "Sidebar.Display",
        pages = { "visibility", "layout" },
    },
    {
        id = "alerts",
        titleKey = "Sidebar.Alerts",
        pages = { "chatRequests" },
    },
    {
        id = "addonSettings",
        titleKey = "Sidebar.AddonSettings",
        pages = { "general", "profiles" },
    },
}

-- ============================================================================
-- SHARED HELPERS
-- ============================================================================

local ceil = math.ceil
local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local COL_PADDING = BR.Options.Constants.COL_PADDING
local SECTION_GAP = BR.Options.Constants.SECTION_GAP
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING
local Theme = BR.Theme
local TITLE_COLOR_CODE = BR.TITLE_COLOR_CODE

-- The section header owns the vertical rhythm:
--   * It adds BEFORE_HEADER_GAP before every header but the first. The start y of the
--     VerticalLayout supplies the space above the first one.
--   * It resets layout x to COL_PADDING, so the accent line spans the full content width.
--   * It sets layout x to COL_PADDING + CONTENT_INDENT after the header, so later content
--     nests under the accent line. A caller can override this with layout:SetX.
local BORDER_R, BORDER_G, BORDER_B = unpack(BR.Colors.Border)
local SEP_OFFSET = 4
local SEP_HEIGHT = 1
local AFTER_HEADER_GAP = 8 -- between the accent line and the first content row
local BEFORE_HEADER_GAP = BR.Options.Constants.BEFORE_HEADER_GAP
local CONTENT_INDENT = 10 -- how far content nests under each section header

function Helpers.LayoutSectionHeader(layout, parent, text)
    layout:SetX(COL_PADDING)

    layout._sectionCount = layout._sectionCount or 0
    if layout._sectionCount > 0 then
        layout:Space(BEFORE_HEADER_GAP)
    end
    layout._sectionCount = layout._sectionCount + 1

    local container = CreateFrame("Frame", nil, parent)

    local header = container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetWordWrap(false)
    header:SetText(TITLE_COLOR_CODE .. text .. "|r")

    local headerH = ceil(header:GetStringHeight())
    if headerH < 14 then
        headerH = 14
    end

    local sepY = -(headerH + SEP_OFFSET)
    local sepLeft, sepRight = BR.CreateRule(container, "ARTWORK", Theme.sectionRule)
    sepLeft:SetPoint("TOPLEFT", 0, sepY)
    sepLeft:SetPoint("TOPRIGHT", container, "TOP", 0, sepY)
    sepRight:SetPoint("TOPLEFT", container, "TOP", 0, sepY)
    sepRight:SetPoint("TOPRIGHT", 0, sepY)

    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local containerW = parentWidth - COL_PADDING * 2
    if containerW < 1 then
        containerW = 1
    end
    container:SetSize(containerW, headerH + SEP_OFFSET + SEP_HEIGHT)

    layout:Add(container, headerH + SEP_OFFSET + SEP_HEIGHT, AFTER_HEADER_GAP)

    layout:SetX(COL_PADDING + CONTENT_INDENT)

    return header
end

-- Compact header with no accent line, at the current layout x. It adds the space above
-- itself, so every subsection boundary has the same height. A caller adds no space before it.
function Helpers.LayoutSubsectionHeader(layout, parent, text)
    layout:Space(SECTION_GAP)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    header:SetText(TITLE_COLOR_CODE .. text .. "|r")
    local h = ceil(header:GetStringHeight())
    if h < 12 then
        h = 12
    end
    layout:AddText(header, h, COMPONENT_GAP)
    return header
end

-- Like LayoutSectionNote, but anchored at the current layout x. Use it under a
-- LayoutSubsectionHeader.
function Helpers.LayoutSubsectionNote(layout, parent, text)
    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetJustifyH("LEFT")
    BR.ApplyNoteColor(note)
    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local noteWidth = parentWidth - layout:GetX() - COL_PADDING
    if noteWidth < 1 then
        noteWidth = 1
    end
    note:SetWidth(noteWidth)
    note:SetText(text)
    local h = ceil(note:GetStringHeight())
    if h < 12 then
        h = 12
    end
    layout:AddText(note, h, COMPONENT_GAP)
    return note
end

-- Anchored at COL_PADDING, so the note aligns with the section header and does not nest
-- under it. The layout x stays unchanged, so later controls stay nested.
function Helpers.LayoutSectionNote(layout, parent, text)
    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetJustifyH("LEFT")
    BR.ApplyNoteColor(note)

    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local noteWidth = parentWidth - COL_PADDING * 2
    if noteWidth < 1 then
        noteWidth = 1
    end
    note:SetWidth(noteWidth)
    note:SetText(text)

    local h = ceil(note:GetStringHeight())
    if h < 12 then
        h = 12
    end

    local prevX = layout:GetX()
    layout:SetX(COL_PADDING)
    layout:AddText(note, h, COMPONENT_GAP)
    layout:SetX(prevX)
    return note
end

local RESET_TEXTURE = "Interface\\AddOns\\BuffReminders\\Media\\reset.tga"

---The reset glyph: a white circular arrow, tinted by PaintParts.
---@param frame table
---@return table[] parts
function Helpers.AddResetGlyph(frame)
    local tex = frame:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(RESET_TEXTURE)
    tex:SetAllPoints()
    tex._br_tint = true
    return { tex }
end

---@param parts table[] Lines or textures
---@param color RGBA
function Helpers.PaintParts(parts, color)
    for _, part in ipairs(parts) do
        -- A file texture takes a tint. A color texture or a line takes the color itself.
        if part._br_tint then
            part:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
        else
            BR.SetThemeColorTexture(part, color)
        end
    end
end

-- ============================================================================
-- SHARED ROWS
-- ============================================================================

---@return string
function Helpers.IconStyleBorderReason()
    return L["DisabledReason.IconStyleFrame"]:format(L["Options.IconStyle.Modern"])
end

---Override checkbox plus a live inheritance state label, added to the layout.
---The wording is generic, so every override in the panel reads the same way.
---@param parent table
---@param layout table
---@param opts table Fields: get (fun(): boolean), desc (string tooltip text), onChange (fun(checked: boolean)), enabled? (fun(): boolean), disabledReason? (string), defaultsLink? (boolean: the values come from the Defaults page)
---@return table holder
function Helpers.AddOverrideRow(parent, layout, opts)
    local holder = Components.Checkbox(parent, {
        label = L["Options.Override"],
        get = opts.get,
        tooltip = { title = L["Options.Override"], desc = opts.desc },
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
        onChange = opts.onChange,
    })

    local stateText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    stateText:SetPoint("LEFT", holder.infoIcon or holder.label, "RIGHT", 10, 0)

    -- Shown while inheriting: the values come from the Defaults page, so it is
    -- one click away.
    local linkSeparator, defaultsLink
    if opts.defaultsLink then
        linkSeparator = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        linkSeparator:SetPoint("LEFT", stateText, "RIGHT", 6, 0)
        linkSeparator:SetText("-")
        linkSeparator:SetTextColor(0.55, 0.55, 0.55)
        defaultsLink = CreateFrame("Button", nil, parent)
        defaultsLink:SetPoint("LEFT", linkSeparator, "RIGHT", 6, 0)
        local linkText = defaultsLink:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        linkText:SetPoint("LEFT")
        linkText:SetText(L["Options.Override.OpenDefaults"])
        linkText:SetTextColor(0.55, 0.7, 0.95)
        defaultsLink:SetSize(linkText:GetStringWidth() + 2, 16)
        defaultsLink:SetScript("OnEnter", function()
            linkText:SetTextColor(0.75, 0.85, 1)
        end)
        defaultsLink:SetScript("OnLeave", function()
            linkText:SetTextColor(0.55, 0.7, 0.95)
        end)
        defaultsLink:SetScript("OnClick", function()
            BR.Options.ActivatePage("defaults")
        end)
    end

    local function refreshState()
        if opts.get() then
            stateText:SetText(L["Options.Override.Overriding"])
            stateText:SetTextColor(1, 0.82, 0)
        else
            stateText:SetText(L["Options.Override.Inherited"])
            stateText:SetTextColor(0.55, 0.55, 0.55)
        end
        if defaultsLink then
            defaultsLink:SetShown(not opts.get())
            linkSeparator:SetShown(not opts.get())
        end
    end
    refreshState()
    stateText.Refresh = refreshState
    table.insert(BR.RefreshableComponents, stateText)

    layout:Add(holder, nil, COMPONENT_GAP)
    return holder
end

-- ============================================================================
-- GLOW ROWS
-- ============================================================================
-- One row per glow kind: the enable checkbox, a muted summary of the style it
-- uses, and a Customize button. The summary and the button sit at fixed
-- columns, so they line up across rows whatever the label widths.

local GLOW_COL_GAP = 8
-- The summary color dot and its gap.
local GLOW_SWATCH_ROOM = 13

---@class GlowRowOpts
---@field label string
---@field tooltip? TooltipText
---@field warningTooltip? TooltipText
---@field labelWidth number Shared by every row, from Helpers.GlowColumns
---@field summaryWidth number Shared by every row, from Helpers.GlowColumns
---@field get fun(): boolean
---@field set fun(checked: boolean)
---@field read fun(key: string, default: any): any Effective value of a glow key
---@field kind GlowKind
---@field enabled? fun(): boolean
---@field disabledReason? string|fun(): string
---@field onCustomize fun()

---Column widths for a set of glow rows.
---@param labels string[]
---@param hasWarningIcon boolean True when the rows show the trailing warning icon
---@return number labelWidth, number summaryWidth
function Helpers.GlowColumns(labels, hasWarningIcon)
    local labelWidth = Components.MeasureSharedLabelWidth(labels, "GameFontHighlightSmall", 0)
    if hasWarningIcon then
        -- The checkbox draws its warning icon 4 px after the label, 14 px wide.
        labelWidth = labelWidth + 4 + 14
    end
    local names = {}
    for _, glowType in ipairs(BR.Glow.Types) do
        names[#names + 1] = glowType.name
    end
    return labelWidth, Components.MeasureSharedLabelWidth(names, "GameFontDisableSmall", 0) + GLOW_SWATCH_ROOM
end

---One glow row, added to the layout.
---@param layout table
---@param parent table
---@param opts GlowRowOpts
---@return table holder
function Helpers.LayoutGlowRow(layout, parent, opts)
    local holder = Components.Checkbox(parent, {
        label = opts.label,
        tooltip = opts.tooltip,
        warningTooltip = opts.warningTooltip,
        get = opts.get,
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
        onChange = function(checked)
            opts.set(checked)
            Components.RefreshAll()
        end,
    })

    local summaryX = holder.labelOffset + opts.labelWidth + GLOW_COL_GAP
    local summary = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    summary:SetPoint("LEFT", holder, "LEFT", summaryX, 0)
    local swatch = parent:CreateTexture(nil, "OVERLAY")
    swatch:SetSize(8, 8)
    swatch:SetPoint("LEFT", summary, "RIGHT", 5, 0)

    -- Customize stays available while the row is off, so the style can be set first.
    local customizeBtn = BR.CreateButton(parent, L["Options.Customize"], opts.onCustomize)
    customizeBtn:SetPoint("LEFT", holder, "LEFT", summaryX + opts.summaryWidth + GLOW_COL_GAP, 0)
    customizeBtn:SetFrameLevel(holder:GetFrameLevel() + 5)
    if opts.enabled then
        customizeBtn:BindEnabled(opts.enabled)
        customizeBtn:SetDisabledReason(opts.disabledReason)
    end

    local prefix = opts.kind == "missing" and "missingGlow" or "glow"
    -- The Glow dialog shows these types for an unset key.
    local typeFallback = opts.kind == "missing" and BR.Glow.Type.Pixel or BR.Glow.Type.AutoCast
    local function refresh()
        local typeIndex = opts.read(prefix .. "Type", typeFallback)
        local glowType = BR.Glow.Types[typeIndex] or BR.Glow.Types[typeFallback]
        summary:SetText(glowType and glowType.name or "")
        -- Proc draws its own art unless the custom color option is on.
        local color = opts.read(prefix .. "Color", nil)
        local procOwnArt = typeIndex == BR.Glow.Type.Proc and not opts.read(prefix .. "ProcUseCustomColor", false)
        if color and not procOwnArt then
            swatch:SetColorTexture(color[1], color[2], color[3], 1)
            swatch:Show()
        else
            swatch:Hide()
        end
    end
    refresh()
    table.insert(BR.RefreshableComponents, { Refresh = refresh })

    layout:Add(holder, nil, COMPONENT_GAP)
    return holder
end

-- ============================================================================
-- TEXT ROWS
-- ============================================================================
-- Rows of one element type share their label width, so their controls line up.

local TEXT_ROW_HEIGHT = 26
local TEXT_ROW_ZONE_V_W = 92
local TEXT_ROW_ZONE_A_W = 66
local TEXT_ROW_LIST_W = 92
local TEXT_ROW_GAP = 14
local TEXT_ROW_INNER_GAP = 4

---@class TextRowStepper
---@field min number
---@field max number
---@field step? number
---@field get fun(): number
---@field set fun(value: number)
---@field format? fun(value: number): string

---@class TextRowOffsets
---@field min number
---@field max number
---@field getX fun(): number
---@field setX fun(value: number)
---@field getY fun(): number
---@field setY fun(value: number)

---@class TextRowZone
---@field get fun(): string
---@field set fun(zone: string)
---@field off? TextOffToggle

---@class TextRowList
---@field options table[]
---@field get fun(): string
---@field set fun(value: string)

---@class TextRowOpts
---@field label string
---@field labelWidth number Shared by the rows of one element type
---@field zone? TextRowZone
---@field list? TextRowList
---@field isOff? fun(): boolean True hides Size, X and Y
---@field size? TextRowStepper
---@field offsets? TextRowOffsets
---@field enabled? fun(): boolean
---@field disabledReason? string|fun(): string
---@field tooltip? TooltipText

---One text row, added to the layout.
---@param layout table
---@param parent table
---@param opts TextRowOpts
---@return table row
---@return table position The position control, or the label when the row has none
---@return table last The rightmost control, for a caller that appends one
function Helpers.LayoutTextRow(layout, parent, opts)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(parent:GetWidth(), TEXT_ROW_HEIGHT)

    local position
    if opts.zone then
        position = Components.ZonePicker(row, {
            label = opts.label,
            labelWidth = opts.labelWidth,
            verticalWidth = TEXT_ROW_ZONE_V_W,
            alignWidth = TEXT_ROW_ZONE_A_W,
            get = opts.zone.get,
            onChange = opts.zone.set,
            off = opts.zone.off,
            enabled = opts.enabled,
            disabledReason = opts.disabledReason,
        })
    elseif opts.list then
        position = Components.Dropdown(row, {
            label = opts.label,
            labelWidth = opts.labelWidth,
            width = TEXT_ROW_LIST_W,
            options = opts.list.options,
            get = opts.list.get,
            onChange = opts.list.set,
            tooltip = opts.tooltip,
            enabled = opts.enabled,
            disabledReason = opts.disabledReason,
        })
    else
        position = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        position:SetWidth(opts.labelWidth)
        position:SetJustifyH("LEFT")
        position:SetText(opts.label)
    end
    position:SetPoint("LEFT", row, "LEFT", 0, 0)
    -- The dropdown carries its own label tooltip. Other rows get one over the label.
    if opts.tooltip and not opts.list then
        local labelHover = CreateFrame("Frame", nil, row)
        labelHover:SetPoint("LEFT", row, "LEFT", 0, 0)
        labelHover:SetSize(opts.labelWidth, TEXT_ROW_HEIGHT)
        labelHover:EnableMouse(true)
        BR.SetupTooltip(labelHover, opts.tooltip.title, opts.tooltip.desc, "ANCHOR_TOP")
    end

    local controls = {}
    local last = position
    local offsetLabel
    local function stepper(label, spec, gap)
        local holder = Components.NumericStepper(row, {
            label = label,
            labelWidth = Components.MeasureSharedLabelWidth({ label }, "GameFontHighlightSmall", 0)
                + TEXT_ROW_INNER_GAP,
            min = spec.min,
            max = spec.max,
            step = spec.step or 1,
            formatValue = spec.format,
            suffix = spec.suffix,
            get = spec.get,
            onChange = spec.set,
            enabled = opts.enabled,
            disabledReason = opts.disabledReason,
        })
        holder:SetPoint("LEFT", last, "RIGHT", gap, 0)
        controls[#controls + 1] = holder
        last = holder
    end
    -- A row without a position control starts its steppers in the position
    -- column, so its label keeps the same width as the others.
    local firstGap = (opts.zone or opts.list) and TEXT_ROW_GAP or 5
    if opts.size then
        stepper(L["Options.TextPositions.Size"], opts.size, firstGap)
        firstGap = TEXT_ROW_GAP
    end
    if opts.offsets then
        local o = opts.offsets --[[@as TextRowOffsets]]
        -- One "Offset" label for the pair, so each stepper only names its axis.
        offsetLabel = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        offsetLabel:SetPoint("LEFT", last, "RIGHT", firstGap, 0)
        offsetLabel:SetText(L["Options.TextPositions.Offset"])
        controls[#controls + 1] = offsetLabel
        last = offsetLabel
        stepper(L["Options.TextPositions.OffsetX.Short"], { min = o.min, max = o.max, get = o.getX, set = o.setX }, 6)
        stepper(L["Options.TextPositions.OffsetY.Short"], { min = o.min, max = o.max, get = o.getY, set = o.setY }, 8)
    end

    if opts.isOff or opts.enabled then
        function row:Refresh()
            local shown = not (opts.isOff and opts.isOff())
            for _, control in ipairs(controls) do
                control:SetShown(shown)
            end
            if offsetLabel then
                local color = (not opts.enabled or opts.enabled()) and 1 or 0.5
                offsetLabel:SetTextColor(color, color, color)
            end
        end
        row:Refresh()
        table.insert(BR.RefreshableComponents, row)
    end

    layout:Add(row, TEXT_ROW_HEIGHT, COMPONENT_GAP)
    return row, position, last
end

---@class IconDisplayModeDropdownOpts
---@field label string Also the tooltip title
---@field tooltipDesc string
---@field setting string Path of the IconDisplayMode setting under BR.Config
---@field descs table<IconDisplayMode, string>
---@field onChange fun(mode: IconDisplayMode)

local DISPLAY_MODE_LABELS = {
    { value = "icon_only", key = "Options.DisplayMode.IconOnly" },
    { value = "sub_icons", key = "Options.DisplayMode.SubIcons" },
    { value = "expanded", key = "Options.DisplayMode.Expanded" },
}

---A dropdown of the icon display modes.
---@param parent table
---@param opts IconDisplayModeDropdownOpts
---@return table holder
function Helpers.IconDisplayModeDropdown(parent, opts)
    local options = {}
    for i, mode in ipairs(DISPLAY_MODE_LABELS) do
        options[i] = { value = mode.value, label = L[mode.key], desc = opts.descs[mode.value] }
    end
    return Components.Dropdown(parent, {
        label = opts.label,
        fitOptions = true,
        get = function()
            return BR.Config.Get(opts.setting)
        end,
        options = options,
        tooltip = { title = opts.label, desc = opts.tooltipDesc },
        onChange = function(val)
            BR.Config.Set(opts.setting, val)
            opts.onChange(val)
        end,
    })
end

---A small speaker button that plays the current sound.
---@param parent table
---@param getValue fun(): string? Stored sound value
---@return table button
function Helpers.SoundPreviewButton(parent, getValue)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(16, 16)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetAtlas("chatframe-button-icon-voicechat")
    icon:SetVertexColor(0.72, 0.72, 0.76)

    button:SetScript("OnEnter", function(self)
        icon:SetVertexColor(1, 1, 1)
        BR.ShowTooltip(self, L["Options.Sound.Preview"], nil, "ANCHOR_RIGHT")
    end)
    button:SetScript("OnLeave", function()
        icon:SetVertexColor(0.72, 0.72, 0.76)
        BR.HideTooltip()
    end)
    button:SetScript("OnClick", function()
        local file = BR.Sounds.Resolve(getValue())
        if file then
            PlaySoundFile(file, "Master")
        end
    end)

    return button
end

-- ============================================================================
-- LIST EDITOR
-- ============================================================================
-- The Add button sits above the list, so it stays reachable when the list grows.

local LIST_ADD_BUTTON_HEIGHT = 22
local LIST_ROW_HOVER_ALPHA = BR.Options.Constants.ROW_HOVER_ALPHA

-- Default row frame: a plain, full-width hover strip. A page that needs
-- persistent child widgets passes its own config.createRow.
local function DefaultListRow(parent)
    local row = CreateFrame("Frame", nil, parent)

    local hover = row:CreateTexture(nil, "BACKGROUND")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0)
    row.hover = hover

    row:SetScript("OnEnter", function(self)
        self.hover:SetColorTexture(1, 1, 1, LIST_ROW_HOVER_ALPHA)
    end)
    row:SetScript("OnLeave", function(self)
        self.hover:SetColorTexture(1, 1, 1, 0)
    end)
    row:EnableMouse(true)

    return row
end

---@class ListEditorSecondaryButton
---@field label string
---@field width? number
---@field onClick fun(render: fun())

---@class ListEditorConfig
---@field header? string
---@field note? string
---@field warning? string Amber note under the note
---@field addLabel string
---@field addWidth? number
---@field onAdd fun(render: fun()) Opens the editor dialog, with render as its refresh callback
---@field secondaryButton? ListEditorSecondaryButton Sits right of the Add button
---@field rowHeight number
---@field emptyText string
---@field createRow? fun(parent: table): table For rows with persistent child widgets
---@field getItems fun(): table[] Sorted, opaque to the editor
---@field fillRow fun(row: table, item: table, render: fun()) Fills a pooled row

---Builds a list-editor page body. The returned render has run one time and reruns when the page shows.
---@param content table Page content frame (scroll child)
---@param scrollFrame table Page ScrollableContainer (for GetContentWidth)
---@param config ListEditorConfig
---@return function render
function Helpers.ListEditor(content, scrollFrame, config)
    local contentWidth = scrollFrame:GetContentWidth()
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING })

    if config.header then
        Helpers.LayoutSectionHeader(layout, content, config.header)
    end
    if config.note then
        Helpers.LayoutSectionNote(layout, content, config.note)
    end
    if config.warning then
        Helpers.LayoutSectionNote(layout, content, "|cffe0b34d" .. config.warning .. "|r")
    end

    local rowHeight = config.rowHeight
    local createRow = config.createRow or DefaultListRow

    local Render
    local addBtn = BR.CreateButton(content, config.addLabel, function()
        config.onAdd(Render)
    end)
    addBtn:SetSize(config.addWidth or 160, LIST_ADD_BUTTON_HEIGHT)
    layout:Add(addBtn, LIST_ADD_BUTTON_HEIGHT, SECTION_GAP)

    if config.secondaryButton then
        local secondary = BR.CreateButton(content, config.secondaryButton.label, function()
            config.secondaryButton.onClick(Render)
        end)
        secondary:SetSize(config.secondaryButton.width or 100, LIST_ADD_BUTTON_HEIGHT)
        secondary:SetPoint("LEFT", addBtn, "RIGHT", COMPONENT_GAP, 0)
    end

    local listX = layout:GetX()
    local listWidth = contentWidth - listX - COL_PADDING
    local listTopY = layout:GetY()
    local listContainer = CreateFrame("Frame", nil, content)
    listContainer:SetPoint("TOPLEFT", content, "TOPLEFT", listX, listTopY)
    listContainer:SetWidth(listWidth)
    listContainer:SetHeight(1)

    local rowPool = {}
    local rowCount = 0

    local emptyText = listContainer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    emptyText:SetPoint("TOPLEFT", 8, -8)
    emptyText:SetJustifyH("LEFT")
    emptyText:SetText(config.emptyText)
    emptyText:Hide()

    local function UpdateContentHeight()
        content:SetHeight(math.abs(listTopY) + listContainer:GetHeight() + 30)
    end

    local function AcquireRow(index)
        local row = rowPool[index]
        if not row then
            row = createRow(listContainer)
            rowPool[index] = row
        end
        row:SetHeight(rowHeight)
        row:SetWidth(listWidth)
        row:ClearAllPoints()
        row:Show()
        return row
    end

    Render = function()
        for i = 1, rowCount do
            rowPool[i]:Hide()
        end
        rowCount = 0

        local items = config.getItems()

        if #items == 0 then
            emptyText:Show()
            listContainer:SetHeight(rowHeight)
            UpdateContentHeight()
            return
        end
        emptyText:Hide()

        local y = 0
        for _, item in ipairs(items) do
            rowCount = rowCount + 1
            local row = AcquireRow(rowCount)
            row:SetPoint("TOPLEFT", listContainer, "TOPLEFT", 0, y)
            config.fillRow(row, item, Render)
            y = y - rowHeight
        end

        listContainer:SetHeight(-y)
        UpdateContentHeight()
    end

    Render()

    -- Re-render when the page becomes active. A slash command or a dialog on
    -- another page can change the list while the page is hidden.
    local refreshHook = CreateFrame("Frame", nil, listContainer)
    refreshHook:SetSize(1, 1)
    function refreshHook:Refresh()
        Render()
    end
    table.insert(BR.RefreshableComponents, refreshHook)

    return Render
end

-- ============================================================================
-- CATEGORY SETTINGS HELPERS
-- ============================================================================
-- These helpers read the literal category value, with no inheritance. For a read that
-- falls back to db.defaults, use BR.Config.GetCategorySetting.
-- BR.Config.Set creates the intermediate tables on its path.

---Read categorySettings[category][key] with a nil-safe fallback.
function Helpers.GetCategorySetting(category, key, default)
    local cs = BR.profile.categorySettings and BR.profile.categorySettings[category]
    if not cs then
        return default
    end
    local v = cs[key]
    if v == nil then
        return default
    end
    return v
end

---Write categorySettings[category][key] via the validated config path.
function Helpers.SetCategorySetting(category, key, value)
    BR.Config.Set("categorySettings." .. category .. "." .. key, value)
end

---Build a closure suitable for a component `get =` callback.
function Helpers.MakeCategoryGetter(category, key, default)
    return function()
        return Helpers.GetCategorySetting(category, key, default)
    end
end

---Build a closure suitable for a component `onChange =` callback.
function Helpers.MakeCategorySetter(category, key)
    return function(value)
        BR.Config.Set("categorySettings." .. category .. "." .. key, value)
    end
end

-- ============================================================================
-- ROOT-PROFILE & DEFAULTS GETTERS / SETTERS
-- ============================================================================
-- Use these only for a plain truthy or equality read. If an onChange has side effects,
-- write an explicit closure, so the call site shows them.

---Read a root profile key (BR.profile[key]) with a fallback default.
local function GetProfileSetting(key, default)
    local v = BR.profile and BR.profile[key]
    if v == nil then
        return default
    end
    return v
end

function Helpers.MakeProfileGetter(key, default)
    return function()
        return GetProfileSetting(key, default)
    end
end

function Helpers.MakeProfileSetter(key)
    return function(value)
        BR.Config.Set(key, value)
    end
end

---Read a defaults-namespaced key (BR.profile.defaults[key]) with a fallback.
function Helpers.GetDefaultSetting(key, default)
    local d = BR.profile and BR.profile.defaults
    if not d then
        return default
    end
    local v = d[key]
    if v == nil then
        return default
    end
    return v
end

function Helpers.MakeDefaultsGetter(key, default)
    return function()
        return Helpers.GetDefaultSetting(key, default)
    end
end

function Helpers.MakeDefaultsSetter(key)
    return function(value)
        BR.Config.Set("defaults." .. key, value)
    end
end

-- ============================================================================
-- DIALOG SHELL HELPERS
-- ============================================================================

-- For a dialog whose body differs per open. A frame is never destroyed, so the shell
-- builds on the first open and stays. The body is replaced on each open and released on close.
-- Every component registers itself, and RefreshAll drops a holder only when its parent is nil.
-- So the caller must Track every holder of the body, or the holder refreshes after the close.
---@class DialogController
---@field dialog table? panel frame, nil until the first Open
---@field Open fun(self: table, titleText?: string): table, table body, dialog
---@field Track fun(self: table, holder: table): table
---@field SetIcon fun(self: table, texture: string|number)
---@field Close fun(self: table)

---@class DialogConfig
---@field name string Global frame name
---@field width number
---@field height? number A caller that sizes per open can omit it
---@field level? number
---@field strata? string
---@field titleY? number Title offset from TOP
---@field icon? boolean Reserves a header icon, set per open with :SetIcon
---@field bodyInset? {x: number, y: number} TOPLEFT inset of the body, which otherwise fills the panel
---@field onTearDown? fun() Runs before the body is released, for per-open state that :Track does not cover

---@param config DialogConfig
---@return DialogController
function Helpers.CreateDialog(config)
    local C = BR.Options.Constants
    local controller = { holders = {} }
    local dialog, titleFS, iconTex, body

    local function TearDown()
        BR.HideOptionsTooltip()
        if config.onTearDown then
            config.onTearDown()
        end
        for _, holder in ipairs(controller.holders) do
            Components.Unregister(holder)
        end
        wipe(controller.holders)
        if body then
            body:Hide()
            body:SetParent(nil)
            body = nil
            Components.PruneEditBoxes()
        end
    end

    local function Ensure()
        if dialog then
            return dialog
        end

        dialog = BR.CreatePanel(config.name, config.width, config.height or C.DIALOG_MIN_HEIGHT, {
            level = config.level or C.DIALOG_LEVEL,
            strata = config.strata,
            dialog = true,
        })
        -- CreateFrame returns a shown frame, and the body is built after this.
        dialog:Hide()

        if config.icon then
            iconTex = BR.CreateBuffIcon(dialog, C.DIALOG_ICON_SIZE)
            iconTex:SetPoint("TOPLEFT", (config.bodyInset and config.bodyInset.x) or C.DIALOG_MARGIN, -7)
        end

        titleFS = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        BR.ApplyTitleColor(titleFS)
        if iconTex then
            titleFS:SetPoint("LEFT", iconTex, "RIGHT", 8, 0)
        else
            titleFS:SetPoint("TOP", 0, config.titleY or C.DIALOG_TITLE_TOP)
        end

        BR.AddCloseButton(dialog)
        dialog:SetScript("OnHide", TearDown)

        controller.dialog = dialog
        return dialog
    end

    ---Discard the previous body and start a fresh one. Parent every widget of
    ---this open to the returned body, never to the dialog.
    function controller:Open(titleText)
        Ensure()
        -- Hide first: OnHide releases the previous body.
        dialog:Hide()
        TearDown()

        if titleText then
            titleFS:SetText(titleText)
        end

        body = CreateFrame("Frame", nil, dialog)
        local inset = config.bodyInset
        if inset then
            body:SetPoint("TOPLEFT", inset.x, -inset.y)
            body:SetSize(config.width - inset.x * 2, 1)
        else
            body:SetAllPoints()
        end
        return body, dialog
    end

    ---Register a component holder for release on close.
    function controller:Track(holder)
        controller.holders[#controller.holders + 1] = holder
        return holder
    end

    function controller:SetIcon(texture)
        if not iconTex then
            return
        end
        iconTex:SetTexture(texture)
    end

    function controller:Close()
        if dialog then
            dialog:Hide()
        end
    end

    return controller
end

function Helpers.LayoutSeparator(layout, parent)
    local sep = parent:CreateTexture(nil, "ARTWORK")
    sep:SetHeight(1)
    BR.SetThemeColorTexture(sep, { BORDER_R, BORDER_G, BORDER_B, 0.6 })
    layout:Add(sep, 1, COMPONENT_GAP)
    sep:SetWidth((parent.GetWidth and parent:GetWidth() or 600) - 40)
end

-- ============================================================================
-- PAGE CONTEXT
-- ============================================================================

-- Built on first use, after BR.L holds the locale strings.
local categoryLabelsCache = nil
local function GetCategoryLabels()
    if categoryLabelsCache then
        return categoryLabelsCache
    end
    categoryLabelsCache = {
        raid = L["Category.RaidBuffs"],
        presence = L["Category.PresenceBuffs"],
        targeted = L["Category.TargetedBuffs"],
        self = L["Category.SelfBuffs"],
        pet = L["Category.PetReminders"],
        consumable = L["Category.Consumables"],
        utility = L["Category.UtilityReminders"],
        custom = L["Category.CustomBuffs"],
        loadout = L["Category.LoadoutReminders"],
    }
    return categoryLabelsCache
end

BR.Options.GetCategoryLabels = GetCategoryLabels
