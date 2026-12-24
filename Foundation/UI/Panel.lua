local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- PANEL SCALE
-- ============================================================================
-- Each frame of the panel family parents to UIParent and sets the panel scale on its own.

local min, max = math.min, math.max
-- Weak keys: a dialog that rebuilds its panel per open drops out of the set
-- with the panel it replaced.
local scaledFrames = setmetatable({}, { __mode = "k" }) ---@type table<Frame, PanelDensity>
local SCREEN_MARGIN = 40

---@alias PanelDensity "regular"|"compact"

local DENSITY_SIZE = { regular = 1, compact = 5 / 6 } ---@type table<PanelDensity, number>
local MIN_FIT_SCALE = 0.5

-- The default zoom matches 1.2 times the default UI scale of the game: 768 / screen
-- height, with a floor of 0.64.
local LEGACY_PANEL_SCALE = 1.2
local DEFAULT_UI_SCALE_FLOOR = 0.64

---@param zoom number Percent
---@return number
local function ClampZoom(zoom)
    return min(BR.PANEL_ZOOM.MAX, max(BR.PANEL_ZOOM.MIN, zoom))
end

---Zoom the user picked, in percent, or the default for the screen height.
---@return number
function BR.GetPanelZoom()
    local zoom = BR.profile.optionsPanelZoom
    if type(zoom) ~= "number" then
        local height = BR.Pixels.ScreenHeight()
        local pixelsPerUnit = LEGACY_PANEL_SCALE * max(768 / height, DEFAULT_UI_SCALE_FLOOR) * height / 768
        local step = BR.PANEL_ZOOM.STEP
        zoom = math.floor(pixelsPerUnit * 100 / step + 0.5) * step
    end
    -- An imported string can carry a zoom outside the range.
    return ClampZoom(zoom)
end

---@param zoom number Percent
function BR.SetPanelZoom(zoom)
    BR.profile.optionsPanelZoom = ClampZoom(zoom)
end

---Frame scale for a child of UIParent in the options panel family, before the fit. The scale
---ignores the UIParent scale, so a panel unit stays a fixed number of screen pixels.
---@param frame Frame
---@param zoom number Percent
---@return number
local function BaseScale(frame, zoom)
    local onePixel = BR.Pixels.OnePixel(UIParent)
    -- A smaller member keeps at least one screen pixel per unit.
    return max(onePixel * zoom / 100 * DENSITY_SIZE[scaledFrames[frame] or "regular"], onePixel)
end

---The largest scale at which the frame fits the screen.
---@param frame Frame
---@return number
local function FitScale(frame)
    local scale = math.huge
    local w, h = frame:GetWidth(), frame:GetHeight()
    if h and h > 0 then
        scale = min(scale, (UIParent:GetHeight() - SCREEN_MARGIN) / h)
    end
    if w and w > 0 then
        scale = min(scale, (UIParent:GetWidth() - SCREEN_MARGIN) / w)
    end
    return scale
end

---True while the frame at this zoom fits the screen with no shrink.
---@param frame Frame
---@param zoom number Percent
---@return boolean
function BR.PanelZoomFits(frame, zoom)
    return BaseScale(frame, zoom) <= FitScale(frame)
end

---Match one frame to the options panel scale, shrunk to fit the screen. Safe to call on every open.
---@param frame Frame
function BR.ApplyPanelScale(frame)
    local base = BaseScale(frame, BR.GetPanelZoom())
    -- The floor applies to the fit only, so a dialog never draws larger than the panel.
    frame:SetScale(max(min(base, FitScale(frame)), min(base, MIN_FIT_SCALE)))
end

---Add a frame to the panel family.
---@param frame Frame
---@param density? PanelDensity
function BR.RegisterScaledFrame(frame, density)
    scaledFrames[frame] = density or "regular"
    frame:HookScript("OnShow", BR.ApplyPanelScale)
    -- CreateFrame returns a shown frame, so the first Show() is a no-op and
    -- fires no OnShow. Scale it here instead.
    BR.ApplyPanelScale(frame)
end

---Re-apply the scale to every shown frame of the panel family.
function BR.RefreshScaledFrames()
    for frame in pairs(scaledFrames) do
        if frame:IsShown() then
            BR.ApplyPanelScale(frame)
        end
    end
end
BR.CallbackRegistry:RegisterCallback("PixelGridChanged", BR.RefreshScaledFrames)

-- ============================================================================
-- SHARED UI FACTORIES
-- ============================================================================

-- Dialogs place their content relative to this title line. Restyle the line, but do not move it.
local DIALOG_TITLE_LINE = 32

---A frame whose close button centers in its title band.
---@class BandedFrame : Frame
---@field bandHeight? number Bottom of the title band, from the top of the frame

---@class BRPanel : BandedFrame
---@field shellInset? number Width of the frame lines. Nil on a dialog
---@field headerLine? Texture The line under the header band. Nil on a panel with no band, and on a dialog

---Create a draggable panel with the shell of the theme
---@param name string? Frame name (nil for anonymous)
---@param width number
---@param height number
---@param options? {strata?: string, level?: number, escClose?: boolean, dialog?: boolean, density?: PanelDensity, header?: number, brackets?: boolean}
---density: of a dialog. header: bottom of the header band. brackets: corner brackets.
---@return BRPanel
function BR.CreatePanel(name, width, height, options)
    options = options or {}
    local isDialog = options.dialog
    local shell = BR.Theme.shell

    local panel = CreateFrame("Frame", name, UIParent) --[[@as BRPanel]]
    BR.MarkOptionsSurface(panel)
    panel:SetSize(width, height)
    panel:SetPoint("CENTER")
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    -- A dialog sits on FULLSCREEN_DIALOG, above the options panel on DIALOG.
    panel:SetFrameStrata(options.strata or (isDialog and "FULLSCREEN_DIALOG" or "DIALOG"))
    if options.level then
        panel:SetFrameLevel(options.level)
    end
    if isDialog then
        -- Drop shadow: concentric rings, each darker than the last. The sublevels
        -- stay below the shell, so the shell paints over the inner overlap.
        local SHADOW_STEPS = 6
        for i = 1, SHADOW_STEPS do
            local outset = SHADOW_STEPS - i + 1
            local alpha = 0.04 + (i - 1) * 0.045
            local layer = panel:CreateTexture(nil, "BACKGROUND", nil, -9 + i)
            layer:SetPoint("TOPLEFT", -outset, outset)
            layer:SetPoint("BOTTOMRIGHT", outset, -outset)
            layer:SetColorTexture(0, 0, 0, alpha)
        end

        panel.bandHeight = DIALOG_TITLE_LINE
        local inset = BR.AddShell(panel, shell.dialog, DIALOG_TITLE_LINE)
        local titleSep = panel:CreateTexture(nil, "BORDER", nil, 1)
        titleSep:SetPoint("TOPLEFT", inset, -DIALOG_TITLE_LINE)
        titleSep:SetPoint("TOPRIGHT", -inset, -DIALOG_TITLE_LINE)
        titleSep:SetHeight(1)
        BR.AddGroove(titleSep, BR.Theme.groove.dialog)

        -- ESC is handled through keyboard input, not UISpecialFrames: a registered
        -- frame closes together with the parent options panel.
        BR.CloseOnEscape(panel)

        panel:HookScript("OnShow", function(self)
            UIFrameFadeIn(self, 0.12, 0, 1)
        end)

        BR.RegisterScaledFrame(panel, options.density)
    else
        if options.escClose and name then
            tinsert(UISpecialFrames, name)
        end
        panel.bandHeight = options.header
        local inset = BR.AddShell(panel, shell.panel, options.header)
        panel.shellInset = inset
        if options.header then
            local headerLine = panel:CreateTexture(nil, "ARTWORK")
            headerLine:SetHeight(1)
            headerLine:SetPoint("TOPLEFT", inset, -options.header)
            headerLine:SetPoint("TOPRIGHT", -inset, -options.header)
            BR.AddGroove(headerLine, BR.Theme.groove.header)
            panel.headerLine = headerLine
        end
    end
    if options.brackets then
        BR.AddCornerBrackets(panel)
    end
    return panel
end

---A square icon texture with the TEXCOORD_INSET crop.
---@param parent Frame
---@param size number
---@param textureID? number|string
---@return Texture
function BR.CreateBuffIcon(parent, size, textureID)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetTexCoord(BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET, BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET)
    if textureID then
        icon:SetTexture(textureID)
    end
    return icon
end
