---@class BR
local BR = select(2, ...)

-- ============================================================================
-- THEME
-- ============================================================================
-- One token schema with one table per client. BR.Theme is the table of the
-- running client, and every options widget and shell element paints from it.
-- A color is RGB or RGBA, 0 to 1. A fill has a top and a bottom color: equal
-- colors give a flat fill. A part that a theme does not draw has the color CLEAR.

local CLEAR = { 0, 0, 0, 0 }
local WHITE = { 1, 1, 1, 1 }

---@param c RGBA
---@param a number
---@return RGBA
local function Alpha(c, a)
    return { c[1], c[2], c[3], a }
end

---@param c number
---@return RGBA
local function Grey(c)
    return { c, c, c, 1 }
end

---@alias RaisedState "normal"|"hover"|"pressed"|"disabled"

---@class SurfaceStyle A painted surface state: fill, 1 px edge, 1 px line under the top edge
---@field top RGBA
---@field bottom RGBA
---@field edge RGBA
---@field line RGBA

---@class LabeledStyle : SurfaceStyle A surface with a label or a glyph
---@field text RGBA
---@field offset number Downward shift of the text in pixels

---@class EditBoxStyle : LabeledStyle
---@field ring RGBA Focus ring color

---@class CheckboxStyle : SurfaceStyle
---@field mark RGBA Checkmark color

---@class ToggleStyle : SurfaceStyle
---@field knobTop RGBA
---@field knobBottom RGBA
---@field sheen RGBA Line under the top edge of the knob

---@class DropdownStyle : LabeledStyle
---@field divider RGBA Line between the field and the arrow cap
---@field capTop RGBA Arrow cap
---@field capBottom RGBA
---@field capLine RGBA
---@field arrow RGBA

---@class TooltipStyle : SurfaceStyle
---@field title RGBA
---@field desc RGBA

---@class DropdownTokens
---@field normal DropdownStyle
---@field hover DropdownStyle
---@field open DropdownStyle
---@field disabled DropdownStyle
---@field capWidth number

---@class EditBoxTokens
---@field normal EditBoxStyle
---@field hover EditBoxStyle
---@field focus EditBoxStyle
---@field disabled EditBoxStyle
---@field readOnly RGBA
---@field defaultText RGBA Text of a field that shows the default value
---@field cursor? RGBA nil = the cursor keeps the client color

---The - and + buttons beside a number field. Its well paints from EditBoxTokens. The text color paints the glyph.
---@class NumberFieldTokens
---@field normal LabeledStyle
---@field hover LabeledStyle
---@field pressed LabeledStyle
---@field disabled LabeledStyle Also the button toward a limit that the value reached

---@class SwatchTokens
---@field normal RGBA
---@field hover RGBA
---@field open? RGBA Edge while the color picker is open; nil = the state is not drawn
---@field disabled RGBA
---@field inner RGBA

---@class BuffRowTokens
---@field link RGBA The Settings link of a row
---@field linkHover RGBA
---@field extras RGBA The Extras link of a row
---@field extrasHover RGBA
---@field warn RGBA The Extras link while its setup is incomplete
---@field warnHover RGBA
---@field glyph RGBA
---@field glyphHover RGBA
---@field glyphUnset RGBA Glyph of a tracked row with no sound. Full alpha keeps it at the contrast of a control.
---@field groupTag {edge: RGBA, fill: RGBA}

---@class NewTagTokens
---@field text RGBA
---@field glow RGBA Peak color of the pulsing glow behind the text

---The bar that fills while a key is down.
---@class HoldBarTokens
---@field track RGBA
---@field edge RGBA
---@field fill RGBA

---@class CalloutTokens
---@field fill RGBA
---@field edge RGBA
---@field text RGBA
---@field close? GlyphButtonStyles nil: the look of every close button

---@class MoverTokens The box that the player drags on the screen
---@field body RGBA
---@field edge RGBA
---@field text RGBA The name
---@field button {normal: LabeledStyle, hover: LabeledStyle} The coordinates

---@class ScrollbarTokens
---@field trackInset number
---@field trackLeft RGBA
---@field trackRight RGBA
---@field trackEdge RGBA
---@field sheen RGBA
---@field normal {left: RGBA, right: RGBA}
---@field hover {left: RGBA, right: RGBA}
---@field drag? {left: RGBA, right: RGBA} nil = the state is not drawn

---@param top RGBA
---@param bottom RGBA
---@param edge RGBA
---@param line RGBA
---@return SurfaceStyle
local function Surface(top, bottom, edge, line)
    return { top = top, bottom = bottom, edge = edge, line = line }
end

---@param s SurfaceStyle
---@param text RGBA
---@param offset? number
---@return LabeledStyle
local function Labeled(s, text, offset)
    return { top = s.top, bottom = s.bottom, edge = s.edge, line = s.line, text = text, offset = offset or 0 }
end

---@param fill RGBA
---@param edge RGBA
---@return SurfaceStyle
local function FlatSurface(fill, edge)
    return Surface(fill, fill, edge, CLEAR)
end

---@param fill RGBA
---@param edge RGBA
---@param text RGBA
---@return LabeledStyle
local function Flat(fill, edge, text)
    return Labeled(FlatSurface(fill, edge), text)
end

---@param s LabeledStyle
---@param ring RGBA
---@return EditBoxStyle
local function EditBox(s, ring)
    return {
        top = s.top,
        bottom = s.bottom,
        edge = s.edge,
        line = s.line,
        text = s.text,
        offset = s.offset,
        ring = ring,
    }
end

---@param s SurfaceStyle
---@param mark RGBA
---@return CheckboxStyle
local function Checkbox(s, mark)
    return { top = s.top, bottom = s.bottom, edge = s.edge, line = s.line, mark = mark }
end

---@param s SurfaceStyle
---@param knobTop RGBA
---@param knobBottom RGBA
---@param sheen RGBA
---@return ToggleStyle
local function Toggle(s, knobTop, knobBottom, sheen)
    return {
        top = s.top,
        bottom = s.bottom,
        edge = s.edge,
        line = s.line,
        knobTop = knobTop,
        knobBottom = knobBottom,
        sheen = sheen,
    }
end

---@param s LabeledStyle
---@param divider RGBA
---@param capTop RGBA
---@param capBottom RGBA
---@param capLine RGBA
---@param arrow RGBA
---@return DropdownStyle
local function Dropdown(s, divider, capTop, capBottom, capLine, arrow)
    return {
        top = s.top,
        bottom = s.bottom,
        edge = s.edge,
        line = s.line,
        text = s.text,
        offset = s.offset,
        divider = divider,
        capTop = capTop,
        capBottom = capBottom,
        capLine = capLine,
        arrow = arrow,
    }
end

---@param s SurfaceStyle
---@param title RGBA
---@param desc RGBA
---@return TooltipStyle
local function Tooltip(s, title, desc)
    return { top = s.top, bottom = s.bottom, edge = s.edge, line = s.line, title = title, desc = desc }
end

---A light callout, whose fill no control uses.
---@param fill RGBA
---@return CalloutTokens
local function LightCallout(fill)
    local ink = { 0.03, 0.02, 0.01, 1 }
    return {
        fill = fill,
        edge = fill,
        text = ink,
        close = {
            normal = Flat(CLEAR, CLEAR, ink),
            hover = Flat(Alpha(ink, 0.15), CLEAR, ink),
            pressed = Flat(Alpha(ink, 0.25), CLEAR, ink),
            disabled = Flat(CLEAR, CLEAR, ink),
        },
    }
end

-- ============================================================================
-- RETAIL
-- ============================================================================

local function BuildRetail()
    local ACCENT = BR.Colors.Accent
    local MUTED = BR.Colors.AccentMuted
    local GOLD_DIM = { 0.6, 0.5, 0.1, 1 }
    local TEXT = WHITE
    local TEXT_DISABLED = Grey(0.5)
    local BODY = { 0.086, 0.084, 0.082, 1 }
    local BAND = { 0.108, 0.106, 0.102, 1 }
    local SIDE = { 0.060, 0.059, 0.057, 1 }
    -- Translucent edges blend with the fill under them, so one edge reads on every fill.
    local WARM = { 1, 0.92, 0.75 }
    local HAIR = Alpha(WARM, 0.10)
    local HAIR_BOX = Alpha(WARM, 0.16)
    local HAIR_HI = Alpha(WARM, 0.22)
    local HAIR_OFF = Alpha(WARM, 0.05)
    local FOCUS = Alpha(ACCENT, 0.6)
    local RAISE = { 0.165, 0.160, 0.152, 1 }
    local RAISE_HI = { 0.205, 0.198, 0.186, 1 }
    local RAISE_LO = { 0.125, 0.121, 0.115, 1 }
    local WELL = { 0.048, 0.047, 0.045, 1 }
    local WELL_HI = { 0.062, 0.060, 0.057, 1 }
    local ON = { 0.20, 0.16, 0.05, 1 }
    local ON_HI = { 0.24, 0.19, 0.06, 1 }
    local POP = { 0.110, 0.108, 0.104, 0.98 }
    local MOVER_TEXT = { 0.4, 1, 0.4, 1 }

    local button = {
        normal = Flat(RAISE, HAIR, TEXT),
        hover = Flat(RAISE_HI, HAIR_HI, TEXT),
        pressed = Flat(RAISE_LO, FOCUS, TEXT),
        disabled = Flat(RAISE_LO, HAIR_OFF, TEXT_DISABLED),
    }
    local function DropdownStyle(fill, edge, text, arrow)
        return Dropdown(Flat(fill, edge, text), CLEAR, CLEAR, CLEAR, CLEAR, arrow)
    end
    local function EditStyle(fill, edge, text)
        return EditBox(Flat(fill, edge, text), CLEAR)
    end
    local function CheckStyle(fill, edge, mark)
        return Checkbox(FlatSurface(fill, edge), mark)
    end
    local function ToggleStyle(fill, edge, knob)
        return Toggle(FlatSurface(fill, edge), knob, knob, CLEAR)
    end
    local OUTER = { 0, 0, 0, 0.6 }
    -- Opaque, because no fill lies under a shell line: a translucent one shows the dark drop shadow.
    local DRAWER_EDGE = { 0.40, 0.37, 0.31, 1 }
    local panelLines = { { top = OUTER, bottom = OUTER }, { top = HAIR_BOX, bottom = HAIR_BOX } }
    local band = { top = BAND, bottom = BAND }
    local function FlatSlider(track, fill, thumb)
        return {
            trackEdge = CLEAR,
            trackTop = track,
            trackBottom = track,
            trackShade = CLEAR,
            fillLeft = fill,
            fillRight = fill,
            fillLine = CLEAR,
            thumb = thumb,
            knobTop = thumb,
            knobBottom = thumb,
        }
    end
    local sliderHover = FlatSlider(RAISE_HI, GOLD_DIM, ACCENT)
    local checkMarkOff = Alpha(GOLD_DIM, 0.7)

    ---@class BRTheme
    local theme = {
        text = TEXT,
        textDisabled = TEXT_DISABLED,
        title = ACCENT,
        titleText = ACCENT,
        note = { 0.502, 0.502, 0.502 },
        ownTooltip = false,
        tooltip = Tooltip(FlatSurface(POP, HAIR_HI), TEXT, Grey(0.7)),
        targetTooltip = {
            native = false,
            bg = POP,
            edge = HAIR_HI,
            spell = ACCENT,
            note = Grey(0.533),
        },

        shell = {
            panel = {
                lines = panelLines,
                band = band,
                body = { top = BODY, bottom = BODY },
            },
            dialog = {
                lines = panelLines,
                band = band,
                body = { top = { 0.100, 0.098, 0.095, 1 }, bottom = { 0.078, 0.076, 0.074, 1 } },
            },
            drawer = {
                lines = { { top = OUTER, bottom = OUTER }, { top = DRAWER_EDGE, bottom = DRAWER_EDGE } },
                body = { top = { 0.096, 0.094, 0.091, 0.98 }, bottom = { 0.096, 0.094, 0.091, 0.98 } },
            },
            bracket = CLEAR,
        },
        groove = {
            dialog = { color = HAIR, shade = CLEAR, fadeLeft = 0, fadeRight = 0 },
            header = { color = HAIR, shade = CLEAR, fadeLeft = 0, fadeRight = 0 },
            drawer = { color = Alpha(ACCENT, 0.22), shade = CLEAR, fadeLeft = 0, fadeRight = 0 },
        },
        drawerStripe = { color = MUTED, width = 3 },
        -- The dot after the name of a control whose value the scope stores itself, and the reset glyph
        -- that replaces it on hover.
        overrideMark = { dot = MUTED, dotSize = 8, glyph = ACCENT },
        -- The bar under the Categories page that offers to keep a replaced value.
        keepBar = { fill = POP, line = Alpha(MUTED, 0.6) },
        -- The rule under the pinned header of the Categories page.
        categoriesHeader = { rule = { ends = HAIR, center = HAIR } },
        -- The stage of sample icons in the header of the Categories page. Past maxHeight, the icons
        -- scale down to fit.
        previewStrip = { padding = 10, maxHeight = 200 },
        -- The value and the chevron of a title dropdown, which paints no surface.
        dropdownTitle = { text = ACCENT, hover = ACCENT, arrow = Grey(0.7) },
        -- The chevron and the label of a disclosure or a text link, which paint no surface. A link
        -- shows set while the settings behind it hold a value.
        disclosure = { idle = Grey(0.7), hover = ACCENT, set = MUTED },
        -- The strip under a list row while the pointer is over it.
        rowHover = { 1, 1, 1, 0.04 },
        headerBrand = { TEXT, ACCENT },
        headerDot = Grey(1 / 3),
        version = { 0.502, 0.502, 0.502 },
        headerLogoWidth = 0,
        sidebar = { top = SIDE, bottom = SIDE, edge = HAIR, inset = 0 },
        sidebarGroup = { text = ACCENT, left = Alpha(ACCENT, 0.3), right = Alpha(ACCENT, 0) },
        nav = {
            idle = { left = CLEAR, right = CLEAR, text = Grey(0.85) },
            hover = { left = { 1, 1, 1, 0.05 }, right = { 1, 1, 1, 0.05 }, text = Grey(0.85) },
            active = { left = Alpha(ACCENT, 0.13), right = Alpha(ACCENT, 0.02), text = TEXT },
            bar = ACCENT,
            barHeight = 18,
        },
        footer = {
            normal = Flat(RAISE, HAIR, Grey(0.85)),
            hover = Flat(RAISE_HI, { accent = 0.5 }, TEXT),
            active = Flat({ accent = 0.22 }, { accent = 1 }, TEXT),
        },
        footerRule = { ends = HAIR, center = HAIR },
        stripMask = Alpha(BODY, 1),
        sectionRule = { ends = Alpha(ACCENT, 0.05), center = Alpha(ACCENT, 0.32) },
        partRule = { ends = HAIR, center = HAIR },
        sectionSeparator = Alpha(ACCENT, 0.28),
        tabRule = { ends = HAIR, center = HAIR },

        button = button,
        closeButton = {
            normal = Flat(CLEAR, CLEAR, Grey(0.7)),
            hover = Flat(RAISE_HI, HAIR_HI, TEXT),
            pressed = Flat(RAISE_LO, FOCUS, TEXT),
            disabled = Flat(CLEAR, CLEAR, TEXT_DISABLED),
        },
        arrowButton = {
            normal = Flat(CLEAR, CLEAR, Grey(0.7)),
            hover = Flat(RAISE_HI, HAIR, ACCENT),
            disabled = Flat(CLEAR, CLEAR, TEXT_DISABLED),
        },
        ---@type NumberFieldTokens
        numberField = {
            normal = Flat(RAISE, HAIR, Grey(0.7)),
            hover = Flat(RAISE_HI, HAIR_HI, ACCENT),
            pressed = Flat(RAISE_LO, FOCUS, ACCENT),
            disabled = Flat(RAISE_LO, HAIR_OFF, Grey(0.35)),
        },
        checkbox = {
            normal = CheckStyle(WELL, HAIR_BOX, ACCENT),
            hover = CheckStyle(WELL_HI, HAIR_HI, ACCENT),
            checked = CheckStyle(ON, Alpha(ACCENT, 0.45), ACCENT),
            checkedHover = CheckStyle(ON_HI, Alpha(ACCENT, 0.7), ACCENT),
            disabled = CheckStyle(WELL, HAIR_OFF, checkMarkOff),
            disabledChecked = CheckStyle(WELL, HAIR_OFF, checkMarkOff),
        },
        toggle = {
            off = ToggleStyle(WELL, HAIR_BOX, Grey(0.4)),
            offHover = ToggleStyle(WELL_HI, HAIR_HI, Grey(0.4)),
            on = ToggleStyle(ON, Alpha(ACCENT, 0.45), MUTED),
            onHover = ToggleStyle(ON_HI, Alpha(ACCENT, 0.7), ACCENT),
            disabled = ToggleStyle(WELL, HAIR_OFF, Grey(0.25)),
        },
        link = { linked = MUTED, unlinked = Grey(0.35), hover = ACCENT, disabled = Grey(0.2) },
        slider = {
            normal = FlatSlider(RAISE_HI, GOLD_DIM, Grey(0.55)),
            hover = sliderHover,
            drag = sliderHover,
            disabled = FlatSlider(RAISE_LO, Alpha(GOLD_DIM, 0.5), Grey(0.25)),
            valueDrag = TEXT,
        },
        ---@type DropdownTokens
        dropdown = {
            normal = DropdownStyle(WELL, HAIR, TEXT, Grey(0.7)),
            hover = DropdownStyle(WELL_HI, HAIR_HI, TEXT, ACCENT),
            open = DropdownStyle(WELL_HI, FOCUS, TEXT, ACCENT),
            disabled = DropdownStyle(WELL, HAIR_OFF, TEXT_DISABLED, Grey(0.4)),
            capWidth = 22,
        },
        menu = FlatSurface(POP, HAIR_HI),
        menuItem = {
            hoverLeft = Alpha(ACCENT, 0.14),
            hoverRight = Alpha(ACCENT, 0.04),
            bar = CLEAR,
            selected = ACCENT,
            text = TEXT,
            textHover = ACCENT,
            check = MUTED,
            divider = HAIR,
        },
        segmentBar = FlatSurface(WELL, HAIR),
        segmentDivider = HAIR,
        ---@type {on: SegmentStyle, partial: SegmentStyle, off: SegmentStyle, disabled: SegmentStyle}
        segment = {
            on = {
                top = ON,
                bottom = ON,
                text = MUTED,
                sheen = CLEAR,
                tintTop = 0.25,
                tintBottom = 0.25,
                tintText = 1,
                tintAlpha = 1,
            },
            partial = {
                top = Alpha(ON, 0.6),
                bottom = Alpha(ON, 0.6),
                text = GOLD_DIM,
                sheen = CLEAR,
                tintTop = 0.15,
                tintBottom = 0.15,
                tintText = 0.7,
                tintAlpha = 1,
            },
            off = { top = CLEAR, bottom = CLEAR, text = Grey(0.4), sheen = CLEAR },
            disabled = { top = CLEAR, bottom = CLEAR, text = Grey(0.25), sheen = CLEAR },
        },
        tab = {
            line = ACCENT,
            hoverAlpha = 0.25,
            washTop = CLEAR,
            washBottom = CLEAR,
            active = ACCENT,
            idle = { 0.6, 0.6, 0.62 },
            hover = Grey(0.85),
        },
        ---@type EditBoxTokens
        editBox = {
            normal = EditStyle(WELL, HAIR, TEXT),
            hover = EditStyle(WELL_HI, HAIR_HI, TEXT),
            focus = EditStyle(WELL_HI, FOCUS, TEXT),
            disabled = EditStyle(WELL, HAIR_OFF, TEXT_DISABLED),
            readOnly = TEXT,
            defaultText = Grey(0.6),
        },
        ---@type SwatchTokens
        swatch = { normal = HAIR_BOX, hover = HAIR_HI, disabled = HAIR_OFF, inner = CLEAR },
        ---@type ScrollbarTokens
        scrollbar = {
            trackInset = 5,
            trackLeft = Alpha(WELL, 0.5),
            trackRight = Alpha(WELL, 0.5),
            trackEdge = CLEAR,
            sheen = CLEAR,
            normal = { left = Alpha(WARM, 0.18), right = Alpha(WARM, 0.18) },
            hover = { left = Alpha(WARM, 0.32), right = Alpha(WARM, 0.32) },
        },
        scrollFade = { height = 16, color = Alpha(BODY, 1) },
        ---@type MoverTokens
        mover = {
            body = { 0, 0.7, 0, 0.6 },
            edge = CLEAR,
            text = MOVER_TEXT,
            button = {
                normal = Flat({ 0, 0.3, 0, 0.95 }, Alpha(MOVER_TEXT, 0.35), MOVER_TEXT),
                hover = Flat({ 0, 0.42, 0, 1 }, MOVER_TEXT, TEXT),
            },
        },
        cell = {
            edge = HAIR_BOX,
            selected = ACCENT,
            check = ACCENT,
            hover = HAIR_HI,
            add = MUTED,
            addHover = ACCENT,
            well = WELL,
            wellEdge = HAIR,
            arrow = MUTED,
            changed = ACCENT,
            reset = TEXT_DISABLED,
            resetHover = ACCENT,
            unlearned = { 0.8, 0.2, 0.2, 1 },
            separator = HAIR,
        },
        search = { glyph = TEXT_DISABLED, glyphActive = ACCENT, clear = TEXT_DISABLED, clearHover = ACCENT },
        ---@type NewTagTokens
        newTag = { text = ACCENT, glow = Alpha(ACCENT, 0.6) },
        ---@type table<CalloutLook, CalloutTokens>
        callout = {
            light = LightCallout({ 0.980, 0.970, 0.945, 1 }),
            dark = { fill = POP, edge = Alpha(ACCENT, 0.6), text = TEXT },
        },
        -- A key, or a strip of keys, on the game screen.
        keyTab = FlatSurface(POP, Alpha(ACCENT, 0.6)),
        ---@type HoldBarTokens
        holdBar = { track = POP, edge = TEXT, fill = ACCENT },
        ---@type BuffRowTokens
        buffRow = {
            link = { 0.55, 0.55, 0.58 },
            linkHover = ACCENT,
            extras = MUTED,
            extrasHover = ACCENT,
            warn = { 0.95, 0.48, 0.32 },
            warnHover = { 1, 0.6, 0.42 },
            glyph = { 0.62, 0.70, 0.75 },
            glyphHover = { 0.85, 0.92, 0.97 },
            glyphUnset = { 0.42, 0.42, 0.46 },
            groupTag = {
                edge = HAIR,
                fill = { 1, 1, 1, 0.04 },
            },
        },
    }
    return theme
end

-- ============================================================================
-- WOW FOREVER
-- ============================================================================
-- Bronze on near-black. A well is a recessed field: dark at the top, with a shade
-- line under the top edge. A raised part is lit at the top, with a sheen line.

local function BuildForever()
    -- Colors from the Camelot TITLE_COLOR and SUBTEXT_COLOR of Blizzard.
    local TITLE = { 1.0, 0.929, 0.824 }
    local NOTE = { 0.922, 0.804, 0.635 }
    local P = {
        fieldTop = { 0.024, 0.022, 0.020 },
        fieldBottom = { 0.055, 0.052, 0.047 },
        fieldOnBottom = { 0.157, 0.137, 0.106 },
        fieldShade = { 0, 0, 0, 0.55 },
        edge = { 0.478, 0.349, 0.180 },
        edgeHover = { 0.667, 0.502, 0.278 },
        edgeActive = { 0.851, 0.675, 0.384 },
        edgeDisabled = { 0.149, 0.137, 0.122 },
        raiseTop = { 0.212, 0.200, 0.184 },
        raiseBottom = { 0.125, 0.118, 0.106 },
        raiseHoverTop = { 0.290, 0.267, 0.231 },
        raiseHoverBottom = { 0.153, 0.141, 0.125 },
        raisePressedTop = { 0.071, 0.067, 0.063 },
        raisePressedBottom = { 0.169, 0.149, 0.125 },
        raiseDisabledTop = { 0.110, 0.106, 0.098 },
        raiseDisabledBottom = { 0.071, 0.067, 0.063 },
        sheen = { 1, 0.886, 0.667, 0.22 },
        focusRing = { 0.886, 0.722, 0.431, 0.28 },
        accent = { 0.886, 0.722, 0.431 },
        accentLow = { 0.541, 0.388, 0.188 },
        accentDisabled = { 0.431, 0.337, 0.204 },
        fillDisabled = { 0.208, 0.196, 0.176 },
        knobTop = { 0.953, 0.851, 0.643 },
        knobBottom = { 0.655, 0.475, 0.231 },
        knobHoverTop = { 1, 0.941, 0.8 },
        knobHoverBottom = { 0.753, 0.553, 0.282 },
        text = { 0.961, 0.925, 0.851 },
        textIdle = { 0.757, 0.718, 0.643 },
        textDisabled = { 0.451, 0.427, 0.388 },
        menuBg = { 0.051, 0.047, 0.043, 0.97 },
        menuHover = { 0.886, 0.722, 0.431, 0.30 },
        frameOuter = { 0, 0, 0, 0.85 },
        frameTop = { 0.725, 0.541, 0.290 },
        frameBottom = { 0.290, 0.204, 0.098 },
        panelTop = { 0.102, 0.096, 0.086 },
        panelBottom = { 0.071, 0.067, 0.059 },
        headerTop = { 0.133, 0.125, 0.112 },
        sidebarTop = { 0.051, 0.048, 0.044 },
        sidebarBottom = { 0.039, 0.036, 0.033 },
        navHover = { 0.886, 0.722, 0.431, 0.14 },
        scrollShade = { 0, 0, 0, 0.45 },
    }

    local SHADE_BLACK = { 0, 0, 0, 1 }
    local FILL_LINE = { 1, 1, 1, 0.35 }
    local MOVER_BODY = { 0.08, 0.055, 0.03, 0.88 }
    local MOVER_EDGE = { 0.72, 0.54, 0.29, 1 }
    local MOVER_TEXT = { 1.0, 0.929, 0.824, 1 }

    ---@param state RaisedState
    local function Raised(state)
        if state == "hover" then
            return Surface(P.raiseHoverTop, P.raiseHoverBottom, P.edgeHover, P.sheen)
        elseif state == "pressed" then
            return Surface(P.raisePressedTop, P.raisePressedBottom, P.edgeActive, P.fieldShade)
        elseif state == "disabled" then
            return Surface(P.raiseDisabledTop, P.raiseDisabledBottom, P.edgeDisabled, CLEAR)
        end
        return Surface(P.raiseTop, P.raiseBottom, P.edge, P.sheen)
    end

    ---@param edge RGBA
    ---@param bottom? RGBA
    local function Well(edge, bottom)
        return Surface(P.fieldTop, bottom or P.fieldBottom, edge, P.fieldShade)
    end

    ---@param edge RGBA Edge of the field and the divider
    ---@param text RGBA
    ---@param capState RaisedState
    ---@param arrow RGBA
    local function WellDropdown(edge, text, capState, arrow)
        local cap = Raised(capState)
        return Dropdown(Labeled(Well(edge), text), edge, cap.top, cap.bottom, cap.line, arrow)
    end

    local function WellSlider(trackEdge, thumb, knobTop, knobBottom, disabled)
        return {
            trackEdge = trackEdge,
            trackTop = P.fieldTop,
            trackBottom = P.fieldBottom,
            trackShade = SHADE_BLACK,
            fillLeft = disabled and P.fillDisabled or P.accentLow,
            fillRight = disabled and P.fillDisabled or P.accent,
            fillLine = disabled and CLEAR or FILL_LINE,
            thumb = thumb,
            knobTop = knobTop,
            knobBottom = knobBottom,
        }
    end

    local fieldTop = Alpha(P.fieldTop, 1)
    local lines = {
        { top = P.frameOuter, bottom = P.frameOuter },
        { top = P.frameTop, bottom = P.frameBottom },
        { top = fieldTop, bottom = fieldTop },
    }
    local band = { top = P.headerTop, bottom = P.panelTop }
    local body = { top = P.panelTop, bottom = P.panelBottom }

    ---@type BRTheme
    local theme = {
        text = P.text,
        textDisabled = P.textDisabled,
        title = TITLE,
        titleText = TITLE,
        note = NOTE,
        ownTooltip = true,
        tooltip = Tooltip(FlatSurface(P.menuBg, P.edgeHover), TITLE, NOTE),
        targetTooltip = { native = true, bg = P.menuBg, edge = P.edge, spell = P.accent, note = NOTE },

        shell = {
            panel = { lines = lines, band = band, body = body },
            dialog = { lines = lines, band = band, body = body },
            drawer = { lines = { lines[1], lines[2] }, body = body },
            bracket = P.frameTop,
        },
        groove = {
            dialog = { color = P.frameTop, shade = P.fieldShade, fadeLeft = 40, fadeRight = 40 },
            header = { color = P.frameTop, shade = P.fieldShade, fadeLeft = 80, fadeRight = 80 },
            drawer = { color = P.frameTop, shade = P.fieldShade, fadeLeft = 0, fadeRight = 40 },
        },
        drawerStripe = { color = P.accent, width = 2 },
        overrideMark = { dot = P.accent, dotSize = 8, glyph = TITLE },
        keepBar = { fill = Alpha(P.panelTop, 1), line = P.edgeHover },
        categoriesHeader = { rule = { ends = Alpha(P.edge, 0), center = P.edgeHover } },
        previewStrip = { padding = 10, maxHeight = 200 },
        dropdownTitle = { text = TITLE, hover = P.accent, arrow = P.textIdle },
        disclosure = { idle = P.textIdle, hover = P.accent, set = P.edgeHover },
        rowHover = Alpha(P.accent, 0.08),
        headerBrand = { P.text, P.accent },
        headerDot = P.textDisabled,
        version = P.textDisabled,
        headerLogoWidth = 60,
        sidebar = { top = P.sidebarTop, bottom = P.sidebarBottom, edge = P.edge, inset = 1 },
        sidebarGroup = { text = NOTE, left = P.edge, right = Alpha(P.edge, 0) },
        nav = {
            idle = { left = CLEAR, right = CLEAR, text = P.textIdle },
            hover = { left = P.navHover, right = Alpha(P.navHover, 0), text = P.text },
            active = { left = P.menuHover, right = Alpha(P.menuHover, 0), text = TITLE },
            bar = P.accent,
            barHeight = 24,
        },
        footer = {
            normal = Labeled(Raised("normal"), P.text),
            hover = Labeled(Raised("hover"), TITLE),
            active = Labeled(Raised("pressed"), P.accent, 1),
        },
        footerRule = { ends = Alpha(P.edgeHover, 0), center = P.edgeHover },
        stripMask = Alpha(P.panelTop, 1),
        sectionRule = { ends = Alpha(P.accent, 0), center = Alpha(P.accent, 1) },
        partRule = { ends = Alpha(P.edge, 0.35), center = Alpha(P.edge, 1) },
        sectionSeparator = P.frameTop,
        tabRule = { ends = Alpha(P.edgeHover, 0), center = P.edgeHover },

        button = {
            normal = Labeled(Raised("normal"), P.text),
            hover = Labeled(Raised("hover"), TITLE),
            pressed = Labeled(Raised("pressed"), P.text, 1),
            disabled = Labeled(Raised("disabled"), P.textDisabled),
        },
        closeButton = {
            normal = Flat(CLEAR, CLEAR, P.textIdle),
            hover = Labeled(Raised("hover"), TITLE),
            pressed = Labeled(Raised("pressed"), P.accent, 1),
            disabled = Flat(CLEAR, CLEAR, P.textDisabled),
        },
        arrowButton = {
            normal = Flat(CLEAR, CLEAR, P.textIdle),
            hover = Labeled(Raised("hover"), P.accent),
            disabled = Flat(CLEAR, CLEAR, P.textDisabled),
        },
        numberField = {
            normal = Labeled(Raised("normal"), P.textIdle),
            hover = Labeled(Raised("hover"), P.accent),
            pressed = Labeled(Raised("pressed"), P.accent),
            disabled = Labeled(Raised("disabled"), P.textDisabled),
        },
        checkbox = {
            normal = Checkbox(Well(P.edge), P.accent),
            hover = Checkbox(Well(P.edgeHover), P.accent),
            checked = Checkbox(Well(P.edgeActive, P.fieldOnBottom), P.accent),
            checkedHover = Checkbox(Well(P.edgeHover, P.fieldOnBottom), P.accent),
            disabled = Checkbox(Well(P.edgeDisabled), P.accentDisabled),
            disabledChecked = Checkbox(Well(P.edgeDisabled, P.fieldOnBottom), P.accentDisabled),
        },
        toggle = {
            off = Toggle(Well(P.edge), P.raiseHoverTop, P.raiseBottom, P.sheen),
            offHover = Toggle(Well(P.edgeHover), P.edgeHover, P.raiseHoverBottom, P.sheen),
            on = Toggle(Well(P.edgeActive, P.fieldOnBottom), P.knobTop, P.knobBottom, CLEAR),
            onHover = Toggle(Well(P.edgeHover, P.fieldOnBottom), P.knobHoverTop, P.knobHoverBottom, CLEAR),
            disabled = Toggle(Well(P.edgeDisabled), P.raiseDisabledTop, P.raiseDisabledBottom, CLEAR),
        },
        link = { linked = P.accent, unlinked = P.edge, hover = TITLE, disabled = P.edgeDisabled },
        slider = {
            normal = WellSlider(P.edge, P.raiseDisabledBottom, P.knobTop, P.knobBottom),
            hover = WellSlider(P.edge, P.raiseDisabledBottom, P.knobHoverTop, P.knobHoverBottom),
            drag = WellSlider(P.edgeHover, P.accent, P.knobHoverTop, P.knobHoverBottom),
            disabled = WellSlider(P.edgeDisabled, P.raiseDisabledBottom, P.textDisabled, P.edgeDisabled, true),
            valueDrag = P.accent,
        },
        dropdown = {
            normal = WellDropdown(P.edge, P.text, "normal", P.textIdle),
            hover = WellDropdown(P.edgeHover, P.text, "hover", P.accent),
            open = WellDropdown(P.edgeActive, P.text, "pressed", P.accent),
            disabled = WellDropdown(P.edgeDisabled, P.textDisabled, "disabled", P.textDisabled),
            capWidth = 18,
        },
        menu = Surface(P.menuBg, P.menuBg, P.edgeHover, { 1, 1, 1, 0.08 }),
        menuItem = {
            hoverLeft = P.menuHover,
            hoverRight = Alpha(P.menuHover, 0),
            bar = Alpha(P.accent, 1),
            selected = Alpha(P.accent, 1),
            text = P.text,
            textHover = TITLE,
            check = P.accent,
            divider = P.edge,
        },
        segmentBar = Well(P.edge),
        segmentDivider = P.edge,
        segment = {
            on = {
                top = P.raiseTop,
                bottom = P.raiseBottom,
                text = P.accent,
                sheen = P.sheen,
                tintTop = 0.35,
                tintBottom = 0.18,
                tintText = 1,
                tintAlpha = 1,
            },
            partial = {
                top = P.raiseBottom,
                bottom = P.fieldBottom,
                text = Alpha(P.accent, 0.65),
                sheen = CLEAR,
                tintText = 1,
                tintAlpha = 0.65,
            },
            off = { top = CLEAR, bottom = CLEAR, text = Alpha(P.textIdle, 0.65), sheen = CLEAR },
            disabled = { top = CLEAR, bottom = CLEAR, text = P.textDisabled, sheen = CLEAR },
        },
        tab = {
            line = P.accent,
            hoverAlpha = 0.35,
            washTop = Alpha(P.accent, 0),
            washBottom = Alpha(P.accent, 0.16),
            active = TITLE,
            idle = P.textIdle,
            hover = P.text,
        },
        editBox = {
            normal = EditBox(Labeled(Well(P.edge), P.text), CLEAR),
            hover = EditBox(Labeled(Well(P.edgeHover), P.text), CLEAR),
            focus = EditBox(Labeled(Well(P.edgeActive), P.text), P.focusRing),
            disabled = EditBox(Labeled(Well(P.edgeDisabled), P.textDisabled), CLEAR),
            readOnly = P.textIdle,
            defaultText = P.textIdle,
            cursor = P.accent,
        },
        swatch = {
            normal = P.edge,
            hover = P.edgeHover,
            open = P.edgeActive,
            disabled = P.edgeDisabled,
            inner = SHADE_BLACK,
        },
        scrollbar = {
            trackInset = 4,
            trackLeft = P.fieldTop,
            trackRight = P.fieldBottom,
            trackEdge = P.edge,
            sheen = P.sheen,
            normal = { left = P.raiseHoverTop, right = P.raiseBottom },
            hover = { left = P.edgeHover, right = P.raiseHoverBottom },
            drag = { left = P.knobTop, right = P.knobBottom },
        },
        scrollFade = { height = 8, color = P.scrollShade },
        mover = {
            body = MOVER_BODY,
            edge = MOVER_EDGE,
            text = MOVER_TEXT,
            button = {
                normal = Flat(MOVER_BODY, MOVER_EDGE, MOVER_TEXT),
                hover = Labeled(Raised("hover"), TITLE),
            },
        },
        cell = {
            edge = P.edge,
            selected = P.edgeActive,
            check = P.accent,
            hover = P.edgeHover,
            add = P.accentLow,
            addHover = P.accent,
            well = Alpha(P.fieldTop, 1),
            wellEdge = P.edgeDisabled,
            arrow = P.accentLow,
            changed = P.accent,
            reset = P.textDisabled,
            resetHover = P.accent,
            unlearned = { 0.769, 0.318, 0.243, 0.9 },
            separator = P.edgeDisabled,
        },
        search = { glyph = P.textDisabled, glyphActive = P.accent, clear = P.textDisabled, clearHover = P.accent },
        newTag = { text = P.knobHoverTop, glow = Alpha(P.accent, 0.55) },
        callout = {
            light = LightCallout({ 1, 0.970, 0.910, 1 }),
            dark = { fill = P.menuBg, edge = P.edgeActive, text = P.text },
        },
        keyTab = FlatSurface(P.menuBg, P.edgeActive),
        holdBar = { track = P.menuBg, edge = P.text, fill = P.accent },
        buffRow = {
            link = P.textIdle,
            linkHover = P.accent,
            extras = P.accent,
            extrasHover = TITLE,
            warn = { 0.95, 0.48, 0.32 },
            warnHover = { 1, 0.6, 0.42 },
            glyph = P.textIdle,
            glyphHover = P.text,
            glyphUnset = P.textDisabled,
            groupTag = { edge = P.edge, fill = Alpha(P.fieldBottom, 1) },
        },
    }
    return theme
end

---@type BRTheme
BR.Theme = BR.ByClient({ retail = BuildRetail, forever = BuildForever })()
BR.THEME_CLEAR = CLEAR

-- ============================================================================
-- COLORS
-- ============================================================================

---Color escape of an RGB color, for text that mixes colors.
---@param c RGBA
---@return string
function BR.ColorCode(c)
    return string.format(
        "|cff%02x%02x%02x",
        math.floor(c[1] * 255 + 0.5),
        math.floor(c[2] * 255 + 0.5),
        math.floor(c[3] * 255 + 0.5)
    )
end

-- Color escape for titles and headers.
BR.TITLE_COLOR_CODE = BR.ColorCode(BR.Theme.titleText)

---@param fontString FontString|EditBox
---@param c RGBA
---@param alpha? number Overrides the alpha of c
local function SetTextColor(fontString, c, alpha)
    fontString:SetTextColor(c[1], c[2], c[3], alpha or c[4] or 1)
end
BR.SetThemeTextColor = SetTextColor

---@param fontString FontString
function BR.ApplyTitleColor(fontString)
    SetTextColor(fontString, BR.Theme.title)
end

---@param fontString FontString
function BR.ApplyNoteColor(fontString)
    SetTextColor(fontString, BR.Theme.note)
end

---@param atlas string?
---@return boolean
function BR.HasThemeAtlas(atlas)
    return atlas ~= nil and C_Texture.GetAtlasInfo(atlas) ~= nil
end

-- One color object per color table and alpha. Callers must not change a returned color.
local colorCache = setmetatable({}, { __mode = "k" })

---@param c RGBA
---@param alpha? number Overrides the alpha of c
---@return colorRGBA color
local function ThemeColor(c, alpha)
    local a = alpha or c[4] or 1
    local byAlpha = colorCache[c]
    if not byAlpha then
        byAlpha = {}
        colorCache[c] = byAlpha
    end
    local color = byAlpha[a]
    if not color then
        color = CreateColor(c[1], c[2], c[3], a)
        byAlpha[a] = color
    end
    return color
end

-- At a zoom between whole pixels per unit, the pixel grid can round a 1-unit line to zero pixels. Without the grid, a quad at least one pixel wide
-- always covers a pixel center.
---@param texture TextureBase
local function Unsnap(texture)
    texture:SetSnapToPixelGrid(false)
    texture:SetTexelSnappingBias(0)
end

---@param texture TextureBase
---@param c RGBA
local function SetColorTexture(texture, c)
    Unsnap(texture)
    texture:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
end
BR.SetThemeColorTexture = SetColorTexture

---@param texture Texture
---@param c RGBA
function BR.SetThemeVertexColor(texture, c)
    texture:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
end

---@param frame Frame|BackdropTemplate
---@param fill RGBA
---@param edge RGBA
function BR.SetThemeBackdropColors(frame, fill, edge)
    frame:SetBackdropColor(fill[1], fill[2], fill[3], fill[4] or 1)
    frame:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
end

local BACKDROP_PIECES = {
    "TopLeftCorner",
    "TopRightCorner",
    "BottomLeftCorner",
    "BottomRightCorner",
    "TopEdge",
    "BottomEdge",
    "LeftEdge",
    "RightEdge",
    "Center",
}

---Set a backdrop whose pieces skip the pixel grid, as a themed texture does.
---@param frame Frame|BackdropTemplate
---@param backdrop backdropInfo
function BR.SetThemeBackdrop(frame, backdrop)
    frame:SetBackdrop(backdrop)
    for _, key in ipairs(BACKDROP_PIECES) do
        local piece = frame[key]
        if piece then
            Unsnap(piece)
        end
    end
end

---Paint a white texture with a gradient. SetGradient takes the bottom or left color first.
---@param texture Texture
---@param orientation "VERTICAL"|"HORIZONTAL"
---@param first RGBA Bottom or left color
---@param second RGBA Top or right color
local function PaintGradient(texture, orientation, first, second)
    Unsnap(texture)
    texture:SetColorTexture(1, 1, 1, 1)
    texture:SetGradient(orientation, ThemeColor(first), ThemeColor(second))
end
BR.PaintGradient = PaintGradient

-- ============================================================================
-- SURFACES
-- ============================================================================

---A 1 px frame of four textures inside a region. With overlap, the top and bottom
---lines also cover the corners that the sides cover.
---@param frame Frame
---@param layer string
---@param sublevel number
---@param inset number
---@param overlap? boolean
---@return Texture[] sides Top, bottom, left, right
local function CreateRing(frame, layer, sublevel, inset, overlap)
    local sides = {}
    for i = 1, 4 do
        sides[i] = frame:CreateTexture(nil, layer, nil, sublevel)
    end
    -- Without overlap, the sides own the corners, so a gradient side keeps the
    -- gradient of a full-size rectangle.
    local cut = overlap and 0 or 1
    sides[1]:SetPoint("TOPLEFT", inset + cut, -inset)
    sides[1]:SetPoint("TOPRIGHT", -inset - cut, -inset)
    sides[1]:SetHeight(1)
    sides[2]:SetPoint("BOTTOMLEFT", inset + cut, inset)
    sides[2]:SetPoint("BOTTOMRIGHT", -inset - cut, inset)
    sides[2]:SetHeight(1)
    sides[3]:SetPoint("TOPLEFT", inset, -inset)
    sides[3]:SetPoint("BOTTOMLEFT", inset, inset)
    sides[3]:SetWidth(1)
    sides[4]:SetPoint("TOPRIGHT", -inset, -inset)
    sides[4]:SetPoint("BOTTOMRIGHT", -inset, inset)
    sides[4]:SetWidth(1)
    return sides
end
BR.CreateRing = CreateRing

---@param sides Texture[]
---@param c RGBA
local function PaintRing(sides, c)
    for i = 1, 4 do
        SetColorTexture(sides[i], c)
    end
end
BR.PaintRing = PaintRing

---@param sides Texture[]
---@param c {top: RGBA, bottom: RGBA}
local function PaintGradientRing(sides, c)
    SetColorTexture(sides[1], c.top)
    SetColorTexture(sides[2], c.bottom)
    PaintGradient(sides[3], "VERTICAL", c.bottom, c.top)
    PaintGradient(sides[4], "VERTICAL", c.bottom, c.top)
end

---@class ThemeSurface
---@field fill Texture
---@field edge Texture[]
---@field line Texture

---A fill under a 1 px edge, and a 1 px line under the top edge. The fill spans
---the whole frame, so a translucent edge blends over it, as on a backdrop.
---@param frame Frame
---@return ThemeSurface
local function CreateSurface(frame)
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    fill:SetAllPoints()
    local line = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
    line:SetPoint("TOPLEFT", 1, -1)
    line:SetPoint("TOPRIGHT", -1, -1)
    line:SetHeight(1)
    return { fill = fill, edge = CreateRing(frame, "BACKGROUND", -6, 0), line = line }
end
BR.CreateSurface = CreateSurface

---A color { accent = a } resolves to the accent at alpha a.
---@param c table
---@param accent RGBA
---@return RGBA
local function Resolve(c, accent)
    if c.accent then
        return Alpha(accent, c.accent)
    end
    return c
end

---Copy a style with its accent colors resolved.
---@param style LabeledStyle
---@param accent RGBA
---@return LabeledStyle
function BR.ResolveStyle(style, accent)
    local resolved = Surface(
        Resolve(style.top, accent),
        Resolve(style.bottom, accent),
        Resolve(style.edge, accent),
        Resolve(style.line, accent)
    )
    return Labeled(resolved, style.text, style.offset)
end

---@param surface ThemeSurface
---@param style SurfaceStyle
local function PaintSurface(surface, style)
    PaintGradient(surface.fill, "VERTICAL", style.bottom, style.top)
    PaintRing(surface.edge, style.edge)
    SetColorTexture(surface.line, style.line)
end
BR.PaintSurface = PaintSurface

---Paint a style on a surface and its label: text color and pressed offset.
---@param surface ThemeSurface
---@param label FontString
---@param style LabeledStyle
function BR.PaintStyled(surface, label, style)
    PaintSurface(surface, style)
    SetTextColor(label, style.text)
    label:SetPoint("CENTER", 0, -style.offset)
end

---A 1 px line in two halves that the caller anchors to meet in the middle. Each
---half runs from the ends color to the center color.
---@param parent Frame
---@param layer string
---@param colors {ends: RGBA, center: RGBA}
---@return Texture left
---@return Texture right
function BR.CreateRule(parent, layer, colors)
    local left = parent:CreateTexture(nil, layer)
    left:SetHeight(1)
    PaintGradient(left, "HORIZONTAL", colors.ends, colors.center)
    local right = parent:CreateTexture(nil, layer)
    right:SetHeight(1)
    PaintGradient(right, "HORIZONTAL", colors.center, colors.ends)
    return left, right
end

---A rule over the whole width of a frame.
---@param frame Frame
---@param colors {ends: RGBA, center: RGBA}
---@param y number The y of the rule, from the top of the frame
function BR.AddSpanRule(frame, colors, y)
    local left, right = BR.CreateRule(frame, "ARTWORK", colors)
    left:SetPoint("TOPLEFT", 0, y)
    left:SetPoint("TOPRIGHT", frame, "TOP", 0, y)
    right:SetPoint("TOPLEFT", frame, "TOP", 0, y)
    right:SetPoint("TOPRIGHT", 0, y)
end

-- ============================================================================
-- SHELL
-- ============================================================================

local BRACKET_LENGTH = 10
local BRACKET_INSET = 4
local KNOT_SIZE = 2
local KNOT_INSET = 7

---@class ShellTokens
---@field lines {top: RGBA, bottom: RGBA}[] Frame lines from the outside in, 1 px each
---@field band? {top: RGBA, bottom: RGBA} Header band; nil draws no band
---@field body {top: RGBA, bottom: RGBA}

---Draw a panel shell: the frame lines, a header band when the theme has one, and
---the body. Every texture sits on the frame itself, so child frames stay above it.
---@param frame Frame
---@param shell ShellTokens
---@param bandHeight? number Bottom of the header band, from the top of the frame
---@return number inset Width of the frame lines
function BR.AddShell(frame, shell, bandHeight)
    local inset = #shell.lines
    for i, c in ipairs(shell.lines) do
        PaintGradientRing(CreateRing(frame, "BACKGROUND", i - 1, i - 1), c)
    end

    local bodyTop = inset
    if shell.band and bandHeight then
        local band = frame:CreateTexture(nil, "BORDER", nil, -7)
        band:SetPoint("TOPLEFT", inset, -inset)
        band:SetPoint("TOPRIGHT", -inset, -inset)
        band:SetHeight(bandHeight - inset)
        PaintGradient(band, "VERTICAL", shell.band.bottom, shell.band.top)
        bodyTop = bandHeight
    end
    local body = frame:CreateTexture(nil, "BORDER", nil, -7)
    body:SetPoint("TOPLEFT", inset, -bodyTop)
    body:SetPoint("BOTTOMRIGHT", -inset, inset)
    PaintGradient(body, "VERTICAL", shell.body.bottom, shell.body.top)
    return inset
end

---Paint a 1 px line as a groove: the middle in the groove color, fades at the
---ends, and a shade line under it. The line keeps its anchors, so frames that
---hang from it do not move.
---@param line Texture
---@param groove {color: RGBA, shade: RGBA, fadeLeft: number, fadeRight: number}
function BR.AddGroove(line, groove)
    local parent = line:GetParent()
    local layer, sublevel = line:GetDrawLayer()
    local c = groove.color
    local leftFade, rightFade = groove.fadeLeft, groove.fadeRight
    line:SetColorTexture(0, 0, 0, 0)

    local middle = parent:CreateTexture(nil, layer, nil, sublevel)
    middle:SetPoint("TOPLEFT", line, "TOPLEFT", leftFade, 0)
    middle:SetPoint("BOTTOMRIGHT", line, "BOTTOMRIGHT", -rightFade, 0)
    SetColorTexture(middle, c)
    if leftFade > 0 then
        local fade = parent:CreateTexture(nil, layer, nil, sublevel)
        fade:SetPoint("TOPLEFT", line, "TOPLEFT")
        fade:SetPoint("BOTTOMRIGHT", middle, "BOTTOMLEFT")
        PaintGradient(fade, "HORIZONTAL", Alpha(c, 0), c)
    end
    if rightFade > 0 then
        local fade = parent:CreateTexture(nil, layer, nil, sublevel)
        fade:SetPoint("TOPLEFT", middle, "TOPRIGHT")
        fade:SetPoint("BOTTOMRIGHT", line, "BOTTOMRIGHT")
        PaintGradient(fade, "HORIZONTAL", c, Alpha(c, 0))
    end

    local shade = parent:CreateTexture(nil, layer, nil, sublevel)
    shade:SetPoint("TOPLEFT", line, "BOTTOMLEFT")
    shade:SetPoint("TOPRIGHT", line, "BOTTOMRIGHT")
    shade:SetHeight(1)
    SetColorTexture(shade, groove.shade)
end

---@param frame Frame
function BR.AddCornerBrackets(frame)
    local c = BR.Theme.shell.bracket
    -- Each corner: anchor point, then the x and y signs that point inward.
    local corners = { { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }
    for _, corner in ipairs(corners) do
        local point, sx, sy = corner[1], corner[2], corner[3]
        local parts = {
            { BRACKET_LENGTH, 1, BRACKET_INSET },
            { 1, BRACKET_LENGTH, BRACKET_INSET },
            { KNOT_SIZE, KNOT_SIZE, KNOT_INSET },
        }
        for _, part in ipairs(parts) do
            local tex = frame:CreateTexture(nil, "BORDER", nil, 1)
            tex:SetSize(part[1], part[2])
            tex:SetPoint(point, sx * part[3], sy * part[3])
            SetColorTexture(tex, c)
        end
    end
end
