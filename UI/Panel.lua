local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- PANEL SCALE
-- ============================================================================
-- Dialogs parent to UIParent, so they do not inherit the options panel scale.
-- They mirror it instead.

local min, max = math.min, math.max
-- Weak keys: a dialog that rebuilds its panel per open drops out of the set
-- with the panel it replaced.
local scaledDialogs = setmetatable({}, { __mode = "k" })
local SCREEN_MARGIN = 40
local MIN_DIALOG_SCALE = 0.5

---Zoom the user picked, in percent.
---@return number
function BR.GetPanelZoom()
    return BR.profile.optionsPanelZoom
end

---Frame scale for one member of the options panel family.
---@param density? number Screen pixels per authored unit at 100% zoom
---@return number
function BR.PanelScale(density)
    return (density or BR.PANEL_DENSITY) * BR.GetPanelZoom() / 100
end

---Match one dialog to the options panel scale. Safe to call on every open.
---@param frame table
function BR.ApplyDialogScale(frame)
    local scale = BR.PanelScale(scaledDialogs[frame])
    local w, h = frame:GetWidth(), frame:GetHeight()
    if h and h > 0 then
        scale = min(scale, (UIParent:GetHeight() - SCREEN_MARGIN) / h)
    end
    if w and w > 0 then
        scale = min(scale, (UIParent:GetWidth() - SCREEN_MARGIN) / w)
    end
    frame:SetScale(max(scale, MIN_DIALOG_SCALE))
end

---Register a frame that must follow the options panel scale.
---@param frame table
---@param density? number Screen pixels per authored unit at 100% zoom
function BR.RegisterScaledDialog(frame, density)
    scaledDialogs[frame] = density or BR.PANEL_DENSITY
    frame:HookScript("OnShow", BR.ApplyDialogScale)
    -- CreateFrame returns a shown frame, so the first Show() is a no-op and
    -- fires no OnShow. Scale it here instead.
    BR.ApplyDialogScale(frame)
end

---Re-apply the scale to every open dialog. The scale stepper stays clickable
---while a dialog is open.
function BR.RefreshDialogScales()
    for frame in pairs(scaledDialogs) do
        if frame:IsShown() then
            BR.ApplyDialogScale(frame)
        end
    end
end

-- ============================================================================
-- SHARED UI FACTORIES
-- ============================================================================

-- Dialogs place their content relative to this title line. Restyle the line, but do not move it.
local DIALOG_TITLE_LINE = 32

---Create a draggable panel with the shell of the theme
---@param name string? Frame name (nil for anonymous)
---@param width number
---@param height number
---@param options? {strata?: string, level?: number, escClose?: boolean, dialog?: boolean, header?: number, brackets?: boolean}
---header: bottom of the header band. brackets: corner brackets.
---@return table
function BR.CreatePanel(name, width, height, options)
    options = options or {}
    local isDialog = options.dialog
    local shell = BR.Theme.shell

    local panel = CreateFrame("Frame", name, UIParent)
    panel._br_optionsSurface = true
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

        BR.RegisterScaledDialog(panel)
    else
        if options.escClose and name then
            tinsert(UISpecialFrames, name)
        end
        BR.AddShell(panel, shell.panel, options.header)
    end
    if options.brackets then
        BR.AddCornerBrackets(panel)
    end
    return panel
end

---A square icon texture with the TEXCOORD_INSET crop.
---@param parent table
---@param size number
---@param textureID? number|string
---@return table
function BR.CreateBuffIcon(parent, size, textureID)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetTexCoord(BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET, BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET)
    if textureID then
        icon:SetTexture(textureID)
    end
    return icon
end
