local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- DRAWER
-- ============================================================================
-- A popover beside the row link that opened it, with a title, an optional icon, and a
-- body that the caller fills on each open. The module builds the chrome one time.

local Components = BR.Components
local Theme = BR.Theme

local DRAWER_W = 300
local DRAWER_BODY_X = 14
local DRAWER_LABEL_W = 52
local DRAWER_FIELD_W = 178
local DRAWER_BODY_TOP = 40

local drawer, drawerBody, drawerIcon, drawerTitle, catcher
local drawerTween ---@type PanelTween?
local drawerHolders = {} ---@type Frame[]

local function Hide()
    if drawer then
        drawer:Hide()
    end
end

local function TearDownBody()
    for _, holder in ipairs(drawerHolders) do
        Components.Unregister(holder)
    end
    wipe(drawerHolders)
    if drawerBody then
        drawerBody:Hide()
        drawerBody:SetParent(nil)
        drawerBody = nil
        Components.PruneEditBoxes()
    end
end

local function EnsureDrawer()
    if drawer then
        return
    end
    -- A click outside the drawer lands on this full-screen frame and dismisses
    -- the drawer. The frame keeps the default frame level, so the menu of the
    -- sound dropdown, at a higher level, stays clickable.
    catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:EnableMouse(true)
    catcher:Hide()
    catcher:SetScript("OnMouseDown", Hide)

    drawer = CreateFrame("Frame", "BuffRemindersDrawer", UIParent)
    BR.MarkOptionsSurface(drawer)
    drawer:SetSize(DRAWER_W, 100)
    drawer:SetFrameStrata("FULLSCREEN_DIALOG")
    drawer:SetFrameLevel(230)
    drawer:SetClampedToScreen(true)
    drawer:EnableMouse(true)
    BR.RegisterScaledFrame(drawer, "compact")

    for i = 1, 4 do
        local outset = 5 - i
        local shadow = drawer:CreateTexture(nil, "BACKGROUND", nil, -8 + i)
        shadow:SetPoint("TOPLEFT", -outset, outset)
        shadow:SetPoint("BOTTOMRIGHT", outset, -outset)
        shadow:SetColorTexture(0, 0, 0, 0.05 + (i - 1) * 0.05)
    end

    local inset = BR.AddShell(drawer, Theme.shell.drawer)
    local stripe = drawer:CreateTexture(nil, "ARTWORK")
    stripe:SetPoint("TOPLEFT", inset, -inset)
    stripe:SetPoint("BOTTOMLEFT", inset, inset)
    stripe:SetWidth(Theme.drawerStripe.width)
    BR.SetThemeColorTexture(stripe, Theme.drawerStripe.color)

    drawerIcon = BR.CreateBuffIcon(drawer, 16)
    drawerIcon:SetPoint("TOPLEFT", DRAWER_BODY_X, -9)
    drawerTitle = drawer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    drawerTitle:SetPoint("RIGHT", drawer, "RIGHT", -10, 0)
    drawerTitle:SetJustifyH("LEFT")
    drawerTitle:SetWordWrap(false)

    local headSep = drawer:CreateTexture(nil, "ARTWORK")
    headSep:SetHeight(1)
    headSep:SetPoint("TOPLEFT", DRAWER_BODY_X, -30)
    headSep:SetPoint("TOPRIGHT", -10, -30)
    BR.AddGroove(headSep, Theme.groove.drawer)

    BR.CloseOnEscape(drawer)

    drawer:HookScript("OnHide", function()
        if drawerTween then
            drawerTween:Stop()
            drawerTween = nil
        end
        if catcher then
            catcher:Hide()
        end
        -- Release on close, not on the next open: the drawer opens from every
        -- buff row, so a deferred teardown holds one dead body per click.
        TearDownBody()
    end)
end

---@class DrawerSurface
---@field layout VerticalLayout
---@field body Frame
---@field width number
---@field relayout fun() Fits the drawer after an :AddDynamic block changes height

---Open the drawer with a body built by `fill`, under the shared header.
---@param title string
---@param icon number|string|nil
---@param anchor? Frame The drawer opens beside it
---@param fill fun(surface: DrawerSurface)
---@param width? number Card width, nil = WIDTH
local function Open(title, icon, anchor, fill, width)
    EnsureDrawer()
    TearDownBody()

    -- The drawer covers the widget that opened it. That widget gets no OnLeave,
    -- so its tooltip stays over the drawer until the pointer crosses the row.
    BR.HideTooltip()

    drawer:SetWidth(width or DRAWER_W)

    drawerTitle:SetText(BR.TITLE_COLOR_CODE .. title .. "|r")

    -- With no icon, the title moves into the icon position. -17 is the header
    -- strip midpoint, where the icon centers.
    drawerIcon:SetShown(icon ~= nil)
    drawerTitle:SetPoint("LEFT", drawer, "TOPLEFT", icon and DRAWER_BODY_X + 23 or DRAWER_BODY_X, -17)
    if icon then
        drawerIcon:SetTexture(icon)
    end

    local bodyW = (width or DRAWER_W) - DRAWER_BODY_X * 2
    drawerBody = CreateFrame("Frame", nil, drawer)
    drawerBody:SetPoint("TOPLEFT", DRAWER_BODY_X, -DRAWER_BODY_TOP)
    drawerBody:SetSize(bodyW, 100)

    local layout = Components.VerticalLayout(drawerBody, { x = 0, y = 0 })
    local function FitHeight()
        local h = math.abs(layout:GetY())
        drawerBody:SetHeight(h)
        drawer:SetHeight(DRAWER_BODY_TOP + h + 12)
        -- The height decides the scale clamp, and a reopen on an already-shown
        -- drawer skips OnShow.
        BR.ApplyPanelScale(drawer)
    end
    fill({
        layout = layout,
        body = drawerBody,
        width = bodyW,
        relayout = function()
            layout:Reflow()
            FitHeight()
        end,
    })
    FitHeight()

    drawer:ClearAllPoints()
    catcher:Show()
    drawer:Show()

    if anchor then
        -- The anchor can resize while the drawer is open, for example a link that prints its value.
        -- The left edge plus the width at open keeps the drawer still.
        local restX, dy = anchor:GetWidth() + 16, 8
        drawer:SetAlpha(0)
        drawer:SetPoint("TOPLEFT", anchor, "TOPLEFT", restX, dy)
        drawerTween = Components.Tween(drawer, function(e)
            drawer:SetAlpha(e)
            drawer:ClearAllPoints()
            drawer:SetPoint("TOPLEFT", anchor, "TOPLEFT", restX - 12 * (1 - e), dy)
        end)
    else
        if drawerTween then
            drawerTween:Stop()
            drawerTween = nil
        end
        drawer:SetAlpha(1)
        drawer:SetPoint("CENTER")
    end

    Components.RefreshAll()
end

---Add a line over the whole body width, between two parts of the body.
---@param surface DrawerSurface
local function AddSeparator(surface)
    local layout = surface.layout
    layout:Space(4)
    local line = surface.body:CreateTexture(nil, "ARTWORK")
    line:SetSize(surface.width, 1)
    BR.SetThemeColorTexture(line, Theme.sectionSeparator)
    layout:AddRegion(line, 0, 8)
end

BR.Options.Dialogs.Drawer = {
    Open = Open,
    Hide = Hide,
    AddSeparator = AddSeparator,
    ---Unregister a component holder of the body when the drawer closes. Valid only inside an
    ---Open fill callback.
    ---@param holder Frame
    Track = function(holder)
        tinsert(drawerHolders, holder)
    end,
    ---The default card width, and the inset of the body on each side.
    WIDTH = DRAWER_W,
    BODY_INSET = DRAWER_BODY_X,
    ---Label and field widths of the body, so the rows of each drawer line up.
    LABEL_WIDTH = DRAWER_LABEL_W,
    FIELD_WIDTH = DRAWER_FIELD_W,
}
