local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- OPTIONS PANEL SHELL
-- ============================================================================
-- The panel chrome and a sidebar nav that builds a page on its first visit.
-- The header search box filters the SEARCH_PAGE_ID page through its Search(text) function.

local L = BR.L
local Components = BR.Components
local CreatePanel = BR.CreatePanel
local ControllerMenu = BR.Options.ControllerMenu

local PANEL_ZOOM = BR.PANEL_ZOOM

local ToggleTestMode = BR.Display.ToggleTestMode

local C = BR.Options.Constants
local PANEL_WIDTH = C.PANEL_WIDTH
local PANEL_HEIGHT = C.PANEL_HEIGHT
local SIDEBAR_WIDTH = C.SIDEBAR_WIDTH
local SIDEBAR_X = C.SIDEBAR_X
local CONTENT_TOP_OFFSET = C.CONTENT_TOP_OFFSET
local PANEL_BOTTOM_MARGIN = C.PANEL_BOTTOM_MARGIN
local SCROLLBAR_WIDTH = C.SCROLLBAR_WIDTH
local COL_PADDING = C.COL_PADDING
-- Top of the content: the header divider, and the bottom of the header band.
local HEADER_HEIGHT = CONTENT_TOP_OFFSET - 4
-- The header gaps: a text to its annotation, and a control to the next control.
local HEADER_GAP_TEXT = 8
local HEADER_GAP_CONTROL = 16
-- Fits the widest zoom value, so the arrows stay still while the value steps.
local ZOOM_VALUE_WIDTH = 34

local Theme = BR.Theme
local SetTextColor = BR.SetThemeTextColor
local SetColorTexture = BR.SetThemeColorTexture
local PaintGradient = BR.PaintGradient

local optionsPanel = nil

-- ============================================================================
-- POPUP DIALOGS
-- ============================================================================

StaticPopupDialogs["BUFFREMINDERS_DELETE_PROFILE"] = {
    text = L["Dialog.DeleteProfile"],
    button1 = L["Options.Delete"],
    button2 = L["Dialog.Cancel"],
    OnAccept = function(_, data)
        BR.Profiles.DeleteProfile(data.name)
        data.onDeleted()
    end,
    showAlert = true,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["BUFFREMINDERS_RESET_DEFAULTS"] = {
    text = L["Dialog.ResetProfile"],
    button1 = L["Dialog.Reset"],
    button2 = L["Dialog.Cancel"],
    OnAccept = function()
        BR.Profiles.ResetProfile()
        ReloadUI()
    end,
    showAlert = true,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function CreateNewProfile(name)
    if name == "" then
        return
    end
    -- SetProfile on a new name creates an empty profile, which the defaults fill.
    -- The new profile does not copy the current one.
    BR.aceDB:SetProfile(name)
    if BR.Options.RefreshProfileDropdown then
        BR.Options.RefreshProfileDropdown()
    end
end

StaticPopupDialogs["BUFFREMINDERS_NEW_PROFILE"] = {
    text = L["Dialog.NewProfilePrompt"],
    button1 = L["Dialog.Create"],
    button2 = L["Dialog.Cancel"],
    hasEditBox = true,
    editBoxWidth = 200,
    maxLetters = BR.Profiles.MAX_NAME_LENGTH,
    OnAccept = function(self)
        CreateNewProfile(self.EditBox:GetText():trim())
    end,
    EditBoxOnEnterPressed = function(self)
        CreateNewProfile(self:GetText():trim())
        self:GetParent():Hide()
    end,
    EditBoxOnEscapePressed = function(self)
        self:GetParent():Hide()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["BUFFREMINDERS_DISCORD_URL"] = {
    text = L["Dialog.DiscordPrompt"],
    button1 = L["Dialog.Close"],
    hasEditBox = true,
    editBoxWidth = 250,
    OnShow = function(self)
        self.EditBox:SetText(BR.DISCORD_URL)
        self.EditBox:HighlightText()
        self.EditBox:SetFocus()
    end,
    EditBoxOnEscapePressed = function(self)
        self:GetParent():Hide()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["BUFFREMINDERS_KOFI_URL"] = {
    text = L["Dialog.KofiPrompt"],
    button1 = L["Dialog.Close"],
    hasEditBox = true,
    editBoxWidth = 250,
    OnShow = function(self)
        self.EditBox:SetText("https://ko-fi.com/zerbyy")
        self.EditBox:HighlightText()
        self.EditBox:SetFocus()
    end,
    EditBoxOnEscapePressed = function(self)
        self:GetParent():Hide()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- ============================================================================
-- SIDEBAR BUTTON FACTORY
-- ============================================================================

---@param labelX number x of the label column origin inside the sidebar
local function CreateSidebarGroupHeader(parent, text, labelX)
    local colors = Theme.sidebarGroup
    local header = CreateFrame("Frame", nil, parent)
    header:SetHeight(22)

    local fs = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("LEFT", labelX + 8, 0)
    fs:SetJustifyH("LEFT")
    fs:SetText(text:upper())
    SetTextColor(fs, colors.text)
    header.label = fs

    local sep = header:CreateTexture(nil, "ARTWORK")
    sep:SetHeight(1)
    sep:SetPoint("BOTTOMLEFT", 0, 1)
    sep:SetPoint("BOTTOMRIGHT", 0, 1)
    PaintGradient(sep, "HORIZONTAL", colors.left, colors.right)

    return header
end

-- A toggle for the sidebar footer (Lock / Test).
-- opts: { tooltip = {title, desc}, onClick = fn(self) }.
local function CreateFooterToggle(parent, opts)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetHeight(24)
    local surface = BR.CreateSurface(btn)
    local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("CENTER", 0, 0)
    btn.label = label

    local styles = Theme.footer
    local accent = BR.Colors.Accent
    local normalStyle = BR.ResolveStyle(styles.normal, accent)
    local hoverStyle = BR.ResolveStyle(styles.hover, accent)
    local activeStyle = BR.ResolveStyle(styles.active, accent)
    local isHovered, isActive = false, false
    local function Update()
        local style = normalStyle
        if isActive then
            style = activeStyle
        elseif isHovered then
            style = hoverStyle
        end
        BR.PaintStyled(surface, label, style)
    end

    btn:SetScript("OnEnter", function()
        isHovered = true
        Update()
        if opts.tooltip then
            BR.ShowTooltip(btn, opts.tooltip.title, opts.tooltip.desc, "ANCHOR_RIGHT")
        end
    end)
    btn:SetScript("OnLeave", function()
        isHovered = false
        Update()
        if opts.tooltip then
            BR.HideTooltip()
        end
    end)
    btn:SetScript("OnClick", function()
        opts.onClick(btn)
    end)

    function btn:SetActive(active)
        isActive = active
        Update()
    end
    function btn:SetLabel(text)
        label:SetText(text)
    end
    Update()
    return btn
end

---@class SidebarButton : Button
---@field bg Texture
---@field accent Texture
---@field label FontString
---@field isActive boolean
---@field SetActive fun(self: SidebarButton, active: boolean)

---@param btn SidebarButton
---@param hovered boolean
local function PaintSidebarButton(btn, hovered)
    local nav = Theme.nav
    local style = nav.idle
    if btn.isActive then
        style = nav.active
    elseif hovered then
        style = nav.hover
    end
    PaintGradient(btn.bg, "HORIZONTAL", style.left, style.right)
    SetTextColor(btn.label, style.text)
    btn.accent:SetShown(btn.isActive)
end

---@param labelX number x of the label column origin inside the sidebar
local function CreateSidebarButton(parent, text, labelX)
    local btn = CreateFrame("Button", nil, parent) --[[@as SidebarButton]]
    btn:SetHeight(24)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    btn.bg = bg

    local accent = btn:CreateTexture(nil, "ARTWORK")
    accent:SetSize(2, Theme.nav.barHeight)
    accent:SetPoint("LEFT", 0, 0)
    SetColorTexture(accent, Theme.nav.bar)
    accent:Hide()
    btn.accent = accent

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("LEFT", labelX + 14, 0)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    btn.label = fs

    btn:SetScript("OnEnter", function(self)
        PaintSidebarButton(self, true)
    end)
    btn:SetScript("OnLeave", function(self)
        PaintSidebarButton(self, false)
    end)
    function btn:SetActive(active)
        self.isActive = active
        PaintSidebarButton(self, self:IsVisible() and self:IsMouseOver())
    end
    btn:SetActive(false)
    return btn
end

-- ============================================================================
-- PANEL BUILDER
-- ============================================================================

local SEARCH_PAGE_ID = "allBuffs"
local SEARCH_WIDTH = 200

---@return SearchBox holder
---@return fun(matches: integer, searching: boolean) update Syncs the box and the match count
local function CreateSearchBar(parent)
    local holder = Components.SearchBox(parent, {
        width = SEARCH_WIDTH,
        placeholder = L["Options.SearchReminders"],
        tooltip = { title = L["Options.SearchReminders"], desc = L["Options.SearchReminders.Desc"] },
    })
    holder.editBox:HookScript("OnEscapePressed", function(self)
        self:SetText("")
    end)

    local count = holder.box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(count)
    count:SetPoint("RIGHT", holder.clear, "LEFT", -2, 0)

    local function Update(matches, searching)
        count:SetShown(searching)
        count:SetFormattedText(L["Options.SearchCount"], matches)
        holder:SetRightInset(searching and count:GetStringWidth() + 4 or 0)
    end
    Update(0, false)
    return holder, Update
end

---@class OptionsPanel : BRPanel
---@field testToggle Button
---@field ActivatePage fun(pageId: string)

local function CreateOptionsPanel()
    local panel = CreatePanel("BuffRemindersOptions", PANEL_WIDTH, PANEL_HEIGHT, {
        escClose = true,
        header = HEADER_HEIGHT,
        brackets = true,
    }) --[[@as OptionsPanel]]
    panel:Hide()

    -- Every edit box that a factory builds lands here, in dialogs too, so a panel hide clears focus.
    local panelEditBoxes = {}
    Components.SetEditBoxesRef(panelEditBoxes)
    panel:SetScript("OnHide", function()
        Components.ClearEditBoxFocus()
        BR.HideOptionsTooltip()
    end)

    -- ====================================================================
    -- TOP BAR: title + version + Discord + Ko-fi
    -- ====================================================================
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", panel, "TOPLEFT", COL_PADDING, -HEADER_HEIGHT / 2)
    local brand = Theme.headerBrand
    title:SetText(BR.ColorCode(brand[1]) .. "Buff|r" .. BR.ColorCode(brand[2]) .. "Reminders|r")

    local version = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    version:SetPoint("LEFT", title, "RIGHT", HEADER_GAP_TEXT, 0)
    local addonVersion = C_AddOns.GetAddOnMetadata("BuffReminders", "Version") or ""
    version:SetText(addonVersion)
    SetTextColor(version, Theme.version)

    local dotAnchor = version ---@type Region
    local logoWidth = Theme.headerLogoWidth
    local expansionInfo = logoWidth > 0 and GetExpansionDisplayInfo(GetClientDisplayExpansionLevel())
    if expansionInfo and expansionInfo.logo then
        local logo = panel:CreateTexture(nil, "ARTWORK")
        logo:SetTexture(expansionInfo.logo)
        -- The client logo texture is 256x128.
        logo:SetSize(logoWidth, logoWidth / 2)
        logo:SetPoint("LEFT", version, "RIGHT", HEADER_GAP_TEXT, 0)
        dotAnchor = logo
    end

    local linkDot = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    linkDot:SetPoint("LEFT", dotAnchor, "RIGHT", HEADER_GAP_TEXT, 0)
    linkDot:SetText(BR.ColorCode(Theme.headerDot) .. "\194\183|r")

    local discordLink = Components.TextLink(panel, {
        text = function()
            return L["Options.JoinDiscord"]
        end,
        tooltip = { title = L["Options.JoinDiscord"], desc = L["Options.JoinDiscord.Desc"] },
        onClick = function()
            StaticPopup_Show("BUFFREMINDERS_DISCORD_URL")
        end,
    })
    discordLink:SetPoint("LEFT", linkDot, "RIGHT", HEADER_GAP_TEXT, 0)

    local kofiLink = Components.TextLink(panel, {
        text = function()
            return L["Options.SupportKofi"]
        end,
        onClick = function()
            StaticPopup_Show("BUFFREMINDERS_KOFI_URL")
        end,
    })
    kofiLink:SetPoint("LEFT", discordLink, "RIGHT", HEADER_GAP_CONTROL, 0)

    -- ====================================================================
    -- TOP BAR: zoom control + close button
    -- ====================================================================
    local MIN_PCT, MAX_PCT = PANEL_ZOOM.MIN, PANEL_ZOOM.MAX

    local closeButton = BR.AddCloseButton(panel)

    local zoomHolder = CreateFrame("Frame", nil, panel)
    zoomHolder:SetPoint("RIGHT", closeButton, "LEFT", -HEADER_GAP_CONTROL, 0)

    ---@return boolean
    local function CanZoomIn()
        local zoom = BR.GetPanelZoom()
        return zoom < MAX_PCT and BR.PanelZoomFits(panel, zoom + PANEL_ZOOM.STEP)
    end

    local zoomValue = zoomHolder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    zoomValue:SetPoint("CENTER")
    SetTextColor(zoomValue, Theme.text)

    local zoomOut, zoomIn ---@type ArrowButton, ArrowButton

    local function UpdateZoom()
        local zoom = BR.GetPanelZoom()
        zoomValue:SetText(zoom .. "%")
        zoomOut:SetEnabled(zoom > MIN_PCT)
        zoomIn:SetEnabled(CanZoomIn())
    end

    ---@param delta number
    local function StepZoom(delta)
        BR.SetPanelZoom(BR.GetPanelZoom() + delta)
        BR.RefreshScaledFrames()
        UpdateZoom()
    end

    local limitReason = string.format(L["Options.PanelZoom.AtLimit"], MIN_PCT, MAX_PCT)

    zoomOut = Components.ArrowButton(zoomHolder, {
        direction = "left",
        label = L["Options.ZoomOut"],
        disabledReason = limitReason,
        onClick = function()
            StepZoom(-PANEL_ZOOM.STEP)
        end,
    })
    zoomOut:SetPoint("LEFT")

    zoomIn = Components.ArrowButton(zoomHolder, {
        direction = "right",
        label = L["Options.ZoomIn"],
        disabledReason = function()
            return BR.GetPanelZoom() < MAX_PCT and L["Options.PanelZoom.AtFit"] or limitReason
        end,
        onClick = function()
            StepZoom(PANEL_ZOOM.STEP)
        end,
    })
    zoomIn:SetPoint("RIGHT")
    zoomHolder:SetSize(zoomOut:GetWidth() * 2 + ZOOM_VALUE_WIDTH, zoomOut:GetHeight())

    zoomHolder:EnableMouse(true)
    BR.SetupTooltip(zoomHolder, L["Options.PanelZoom"], nil, "ANCHOR_TOP")
    zoomHolder:EnableMouseWheel(true)
    zoomHolder:SetScript("OnMouseWheel", function(_, delta)
        if delta > 0 and zoomIn:IsEnabled() then
            StepZoom(PANEL_ZOOM.STEP)
        elseif delta < 0 and zoomOut:IsEnabled() then
            StepZoom(-PANEL_ZOOM.STEP)
        end
    end)

    UpdateZoom()

    local searchHolder, UpdateSearchBar = CreateSearchBar(panel)
    local searchEdit = searchHolder.editBox
    searchHolder:SetPoint("RIGHT", zoomHolder, "LEFT", -HEADER_GAP_CONTROL, 0)

    BR.CallbackRegistry:RegisterCallback("PixelGridChanged", function()
        if panel:IsShown() then
            UpdateZoom()
        end
    end)

    -- The header divider is the top layout primitive: the sidebar hangs from it, and the
    -- content area hangs from the sidebar.
    local headerSep = panel.headerLine
    local shellInset = panel.shellInset

    -- ====================================================================
    -- SIDEBAR
    -- ====================================================================
    local sidebar = CreateFrame("Frame", nil, panel)
    sidebar:SetPoint("TOPLEFT", headerSep, "BOTTOMLEFT", 0, 0)
    sidebar:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", shellInset, shellInset)
    sidebar:SetWidth(SIDEBAR_X + SIDEBAR_WIDTH - shellInset)
    -- The pane runs flush to the frame lines, and the labels keep the column of the panel title.
    local labelX = SIDEBAR_X - shellInset

    -- The inset keeps the recess clear of the shade line under the header groove.
    local sidebarColors = Theme.sidebar
    local sidebarTop = -sidebarColors.inset

    -- The pane paints on the panel, under the corner brackets, because a child frame draws over them.
    local sidebarBg = panel:CreateTexture(nil, "BORDER", nil, -1)
    sidebarBg:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 0, sidebarTop)
    sidebarBg:SetPoint("BOTTOMRIGHT", sidebar, "BOTTOMRIGHT", 0, 0)

    local sidebarBorder = panel:CreateTexture(nil, "BORDER")
    sidebarBorder:SetWidth(1)
    sidebarBorder:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", 0, sidebarTop)
    sidebarBorder:SetPoint("BOTTOMRIGHT", sidebar, "BOTTOMRIGHT", 0, 0)
    PaintGradient(sidebarBg, "VERTICAL", sidebarColors.bottom, sidebarColors.top)
    SetColorTexture(sidebarBorder, sidebarColors.edge)

    -- ====================================================================
    -- CONTENT AREA
    -- ====================================================================
    local contentArea = CreateFrame("Frame", nil, panel)
    contentArea:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 6, 0)
    contentArea:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -COL_PADDING + 4, PANEL_BOTTOM_MARGIN)

    local pageContainers = {} -- pageId -> scrollFrame
    local pageBuilt = {} -- pageId -> bool
    local activePageId = nil

    local function CreatePageContainer(pageId)
        local scrollFrame, content = Components.ScrollableContainer(contentArea, {
            contentHeight = 600,
            scrollbarWidth = SCROLLBAR_WIDTH,
        })
        scrollFrame:SetPoint("TOPLEFT", 0, 0)
        scrollFrame:SetPoint("BOTTOMRIGHT", 0, 0)
        scrollFrame:Hide()
        pageContainers[pageId] = scrollFrame
        scrollFrame.content = content
        return scrollFrame, content
    end

    local function GetPage(pageId)
        return BR.Options.Pages[pageId]
    end

    local function BuildPageIfNeeded(pageId)
        if pageBuilt[pageId] then
            return
        end
        local page = GetPage(pageId)
        local scrollFrame = pageContainers[pageId]
        if not page or not scrollFrame then
            return
        end
        if page.Build then
            page.Build(scrollFrame.content, scrollFrame)
        end
        pageBuilt[pageId] = true
    end

    local sidebarButtons = {} -- pageId -> button
    local function ActivatePage(pageId)
        if activePageId == pageId then
            return
        end
        activePageId = pageId
        -- The search filters one page, so a kept query would hide rows on the next visit with no visible reason.
        if pageId ~= SEARCH_PAGE_ID and searchEdit:GetText() ~= "" then
            searchEdit:SetText("")
        end
        for id, scrollFrame in pairs(pageContainers) do
            if id == pageId then
                BuildPageIfNeeded(id)
                scrollFrame:Show()
            else
                scrollFrame:Hide()
            end
        end
        for id, btn in pairs(sidebarButtons) do
            btn:SetActive(id == pageId)
        end
        -- The first activation runs while the panel builds, before the OnShow session starts.
        if panel:IsShown() then
            BR.Options.WhatsNew.VisitPage(pageId)
        end
        Components.RefreshAll()
    end

    -- ====================================================================
    -- BUILD SIDEBAR FROM GROUPS REGISTRY
    -- ====================================================================
    local sidebarY = -8
    local firstPageId = nil
    for _, group in ipairs(BR.Options.Sidebar) do
        local hasAnyPage = false
        for _, pageId in ipairs(group.pages) do
            if BR.Options.Pages[pageId] then
                hasAnyPage = true
                break
            end
        end
        if hasAnyPage then
            local header = CreateSidebarGroupHeader(sidebar, L[group.titleKey] or group.titleKey, labelX)
            header:SetPoint("TOPLEFT", 0, sidebarY)
            header:SetPoint("TOPRIGHT", 0, sidebarY)
            sidebarY = sidebarY - 22

            for _, pageId in ipairs(group.pages) do
                local page = BR.Options.Pages[pageId]
                if page then
                    local btn = CreateSidebarButton(sidebar, page.title or pageId, labelX)
                    btn:SetPoint("TOPLEFT", 0, sidebarY)
                    btn:SetPoint("TOPRIGHT", 0, sidebarY)
                    btn:SetScript("OnClick", function()
                        ActivatePage(pageId)
                    end)
                    sidebarButtons[pageId] = btn
                    BR.Options.WhatsNew.AttachPageTag(btn, pageId)
                    sidebarY = sidebarY - 24
                    -- ActivatePage shows and builds only pages that have a container.
                    CreatePageContainer(pageId)
                    if not firstPageId then
                        firstPageId = pageId
                    end
                end
            end
            sidebarY = sidebarY - 6
        end
    end

    panel:SetScript("OnShow", function()
        BR.Options.WhatsNew.BeginSession()
        -- A caller can switch the page right after the show, so the visit waits for the page that stays.
        C_Timer.After(0, function()
            if panel:IsShown() and activePageId then
                BR.Options.WhatsNew.VisitPage(activePageId)
                Components.RefreshAll()
            end
        end)
        Components.RefreshAll()
    end)
    -- After SetScript, which drops the hooks of an earlier script.
    BR.RegisterScaledFrame(panel)

    local backHint = Components.KeyFace(panel, {
        artSize = 20,
        tab = Theme.editBox.normal,
        textColor = Theme.text,
    })
    backHint:SetKeys({ BR.Gamepad.BACK_KEY })
    backHint:SetPoint("RIGHT", closeButton, "LEFT", -HEADER_GAP_TEXT, 0)
    backHint:Hide()
    BR.Gamepad.CloseOnBack(panel, function(isBound)
        backHint:SetShown(isBound)
        zoomHolder:SetPoint("RIGHT", isBound and backHint or closeButton, "LEFT", -HEADER_GAP_CONTROL, 0)
    end)
    panel:HookScript("OnShow", UpdateZoom)
    panel:HookScript("OnShow", function()
        BR.CallbackRegistry:TriggerEvent("OptionsShownChanged", true)
    end)
    panel:HookScript("OnHide", function()
        BR.CallbackRegistry:TriggerEvent("OptionsShownChanged", false)
    end)

    -- ====================================================================
    -- SIDEBAR FOOTER (global tools: Lock + Test)
    -- ====================================================================
    -- Both are global mode toggles, so they stay reachable from every page.
    local FOOTER_SIDE_PAD = 18
    local FOOTER_PAD = 10 -- gap from the toggles up to the divider and down to the sidebar edge

    local testToggle = CreateFooterToggle(sidebar, {
        tooltip = { title = L["Options.Test"], desc = L["Options.TestAppearance.Desc"] },
        onClick = function(self)
            ToggleTestMode()
        end,
    })
    testToggle:SetPoint("BOTTOMLEFT", sidebar, "BOTTOMLEFT", FOOTER_SIDE_PAD, FOOTER_PAD)
    testToggle:SetPoint("BOTTOMRIGHT", sidebarBorder, "BOTTOMLEFT", -FOOTER_SIDE_PAD, FOOTER_PAD)
    function testToggle:Refresh()
        local on = BR.Display.IsTestMode()
        self:SetLabel(on and L["Options.StopTest"] or L["Options.Test"])
        self:SetActive(on)
    end
    testToggle:Refresh()
    table.insert(BR.RefreshableComponents, testToggle)
    BR.CallbackRegistry:RegisterCallback("TestModeChanged", function()
        testToggle:Refresh()
    end)
    panel.testToggle = testToggle

    local lockToggle = CreateFooterToggle(sidebar, {
        tooltip = { title = L["Options.LockUnlock"], desc = L["Options.LockUnlock.Desc"] },
        onClick = function()
            BR.Display.ToggleLock()
        end,
    })
    lockToggle:SetPoint("BOTTOMLEFT", testToggle, "TOPLEFT", 0, 6)
    lockToggle:SetPoint("BOTTOMRIGHT", testToggle, "TOPRIGHT", 0, 6)
    function lockToggle:Refresh()
        local locked = BR.Display.IsFrameLocked()
        self:SetLabel(locked and L["Options.Unlock"] or L["Options.Lock"])
        self:SetActive(not locked)
    end
    lockToggle:Refresh()
    table.insert(BR.RefreshableComponents, lockToggle)

    local footerSepLeft, footerSepRight = BR.CreateRule(sidebar, "ARTWORK", Theme.footerRule)
    footerSepLeft:SetPoint("BOTTOMLEFT", lockToggle, "TOPLEFT", 0, FOOTER_PAD)
    footerSepLeft:SetPoint("BOTTOMRIGHT", lockToggle, "TOP", 0, FOOTER_PAD)
    footerSepRight:SetPoint("BOTTOMLEFT", lockToggle, "TOP", 0, FOOTER_PAD)
    footerSepRight:SetPoint("BOTTOMRIGHT", lockToggle, "TOPRIGHT", 0, FOOTER_PAD)

    local unlockHint = BR.Options.AttachHint(sidebar, lockToggle, "unlock", {
        look = "light",
        text = L["Hint.Unlock"],
        width = SIDEBAR_WIDTH,
        pointsDown = true,
    }, BR.Display.IsFrameLocked)
    unlockHint:SetPoint("BOTTOM", lockToggle, "TOP")

    BR.CallbackRegistry:RegisterCallback("FrameLockChanged", function(_, locked)
        lockToggle:Refresh()
        if not locked then
            unlockHint:Hide()
        end
    end)

    -- A query typed on another page opens the search page first.
    searchEdit:HookScript("OnTextChanged", function(self)
        local text = self:GetText()
        if text ~= "" and activePageId ~= SEARCH_PAGE_ID and BR.Options.Pages[SEARCH_PAGE_ID] then
            ActivatePage(SEARCH_PAGE_ID)
        end
        local matches, searching = 0, false
        if pageBuilt[SEARCH_PAGE_ID] then
            matches, searching = BR.Options.Pages[SEARCH_PAGE_ID].Search(text)
        end
        UpdateSearchBar(matches, searching)
    end)
    panel:HookScript("OnHide", function()
        searchEdit:SetText("")
    end)

    if firstPageId then
        ActivatePage(firstPageId)
    end

    panel.ActivatePage = ActivatePage
    BR.Options.ActivatePage = ActivatePage
    ---@param text string
    BR.Options.SetSearch = function(text)
        searchEdit:SetText(text)
    end

    return panel
end

-- ============================================================================
-- PUBLIC API
-- ============================================================================

BR.CallbackRegistry:RegisterCallback("ProfileRefreshed", Components.RefreshAll)

local function ShowOptions()
    ControllerMenu.Hide()
    if not optionsPanel then
        optionsPanel = CreateOptionsPanel()
    end
    if not optionsPanel:IsShown() then
        optionsPanel:Show()
    end
end

BR.CallbackRegistry:RegisterCallback("OptionsRequested", ShowOptions)

local function HideOptions()
    if optionsPanel and optionsPanel:IsShown() then
        optionsPanel:Hide()
    end
end

local function ToggleOptions()
    if optionsPanel and optionsPanel:IsShown() then
        HideOptions()
    elseif ControllerMenu.IsShown() then
        ControllerMenu.Hide()
    elseif BR.Client.IsGamepadUIOn() then
        ControllerMenu.Show()
    else
        ShowOptions()
    end
end

---Open the settings of one reminder: its drawer on the All Buffs page, or the
---editor of a custom or a loadout reminder.
---@param entry BuffIndexEntry
local function OpenReminderSettings(entry)
    ShowOptions()
    local refresh = BR.Components.RefreshAll
    local category = entry.category
    if category == "custom" then
        BR.Options.ActivatePage("custom")
        BR.Options.Dialogs.CustomBuff.Show(entry.def.key, refresh)
        return
    end
    if category == "loadout" then
        local dialog = BR.Options.Dialogs.LoadoutReminder
        if dialog then
            BR.Options.ActivatePage("loadout")
            dialog.Show(entry.def.key, refresh)
        end
        return
    end
    BR.Options.SetSearch(entry.name)
    -- The drawer anchors to the row, which the filter places on the next layout pass.
    C_Timer.After(0, function()
        BR.Options.BuffRow.OpenSettings(entry.settingKey)
    end)
end

BR.Options.Toggle = ToggleOptions
BR.Options.OpenReminderSettings = OpenReminderSettings
BR.Options.Show = ShowOptions
BR.Options.Hide = HideOptions
