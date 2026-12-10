local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- GENERAL PAGE
-- ============================================================================
-- The values that every category shares and none can change.

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers

local LSM = LibStub("LibSharedMedia-3.0")
local IsFontPathValid = BR.DisplayFonts.IsFontPathValid

local LayoutSectionHeader = Helpers.LayoutSectionHeader
local LayoutSectionNote = Helpers.LayoutSectionNote
local MakeDefaultsGetter = Helpers.MakeDefaultsGetter
local MakeDefaultsSetter = Helpers.MakeDefaultsSetter
local FormatMinutes = Helpers.FormatMinutes
local AuraLead = BR.Auras.Lead.Of

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local COL_PADDING = BR.Options.Constants.COL_PADDING
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT

local FIELD_W = 200

local ChatRequestMessages = BR.Options.Dialogs.ChatRequestMessages

local function BuildFontOptions()
    local fontList = LSM:List("font")
    local opts = { { label = L["Options.Default"], value = nil } }
    for _, name in ipairs(fontList) do
        if IsFontPathValid(LSM:Fetch("font", name)) then
            tinsert(opts, { label = name, value = name })
        end
    end
    return opts
end

local getThreshold = MakeDefaultsGetter("expirationThreshold")
local getShare = MakeDefaultsGetter("expirationShare")

---The share rule at the current settings, with a short and a long example buff.
---@param threshold number Minutes
---@param share number Percent
---@return string
local function DescribeShare(threshold, share)
    if threshold == 0 then
        return L["Options.ExpirationShare.Off"]
    end
    local function Example(minutes)
        local lead = AuraLead(minutes * 60, threshold * 60, 0, share / 100) / 60
        return string.format(
            L["Options.ExpirationShare.Example"],
            minutes .. " " .. L["Options.Min"],
            FormatMinutes(lead)
        )
    end
    return string.format(L["Options.ExpirationShare.Note"], share, FormatMinutes(threshold))
        .. "\n"
        .. Example(10)
        .. "  "
        .. Example(60)
end

local hasKeystones = BR.BuffData.instanceContent.keystones

---The lines of the page. The name width fits every named control that the client shows.
---@param contentWidth number
---@return ColumnGrid
local function Columns(contentWidth)
    local names = {
        L["Options.IconStyle"],
        L["Options.Font"],
        L["Options.TextOutline"],
        L["Options.CountdownStyle"],
        L["Options.SubIconReveal"],
        L["Options.SubIconSide"],
        L["Options.TooltipModifier"],
    }
    if hasKeystones then
        tinsert(names, L["Options.PreKeyThreshold"])
    end
    local name = math.max(
        Components.MeasureSharedLabelWidth(names),
        Components.MeasureSharedLabelWidth({ L["Options.ExpirationShare"] }) + DEPENDENT_INDENT
    )
    return BR.Options.Helpers.PageColumns(contentWidth, {
        name = name,
        mid1 = Components.DropdownHolderWidth(0, FIELD_W),
        field = FIELD_W,
        tail = Components.TextLinkWidth(L["Options.Customize"]),
    })
end

---@param content Frame
---@param scrollFrame table
local function Build(content, scrollFrame)
    local columns = Columns(scrollFrame:GetContentWidth())
    local labelWidth = columns:LabelWidth()
    local fieldWidth = columns:FieldWidth()
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING })
    LayoutSectionHeader(layout, content, L["Options.Appearance"])

    local iconStyleChoice = Helpers.IconStyleChoice
    local iconStyleHolder = Components.Dropdown(content, {
        label = L["Options.IconStyle"],
        labelWidth = labelWidth,
        tooltip = { title = L["Options.IconStyle"], desc = L["Options.IconStyle.Desc"] },
        options = iconStyleChoice.options,
        width = fieldWidth,
        get = iconStyleChoice.get,
        onChange = iconStyleChoice.onChange,
        enabled = iconStyleChoice.enabled,
        disabledReason = iconStyleChoice.disabledReason,
    })
    layout:Add(iconStyleHolder, nil, COMPONENT_GAP)

    local defFontHolder = Components.Dropdown(content, {
        label = L["Options.Font"],
        labelWidth = labelWidth,
        options = BuildFontOptions(),
        width = fieldWidth,
        maxItems = 15,
        itemInit = function(_, itemLabel, opt)
            if opt.value then
                local path = LSM:Fetch("font", opt.value)
                if path then
                    itemLabel:SetFont(path, 12, "")
                end
            end
        end,
        get = MakeDefaultsGetter("fontFace"),
        onChange = MakeDefaultsSetter("fontFace"),
    })
    layout:Add(defFontHolder, nil, COMPONENT_GAP)

    local defOutlineHolder = Components.Dropdown(content, {
        label = L["Options.TextOutline"],
        labelWidth = labelWidth,
        options = {
            { label = L["Options.TextOutline.None"], value = "NONE" },
            { label = L["Options.TextOutline.Outline"], value = "OUTLINE" },
            { label = L["Options.TextOutline.Thick"], value = "THICKOUTLINE" },
            { label = L["Options.TextOutline.Monochrome"], value = "MONOCHROME" },
            { label = L["Options.TextOutline.OutlineMono"], value = "OUTLINE, MONOCHROME" },
            { label = L["Options.TextOutline.ThickMono"], value = "THICKOUTLINE, MONOCHROME" },
        },
        width = fieldWidth,
        get = MakeDefaultsGetter("textOutline"),
        onChange = function(value)
            BR.Config.Set("defaults.textOutline", value)
            Components.RefreshAll()
        end,
    })
    layout:Add(defOutlineHolder, nil, COMPONENT_GAP)

    -- Only the plain and thick outlines draw a smooth outline, so the option shares the Outline row
    -- and hides at the other values.
    local slugOutlineHolder = Components.Checkbox(content, {
        label = L["Options.SlugOutline"],
        tooltip = { title = L["Options.SlugOutline"], desc = L["Options.SlugOutline.Desc"] },
        get = MakeDefaultsGetter("slugOutline"),
        shown = function()
            local outline = BR.profile.defaults.textOutline
            return outline == "OUTLINE" or outline == "THICKOUTLINE"
        end,
        onChange = MakeDefaultsSetter("slugOutline"),
    })
    slugOutlineHolder:SetPoint("LEFT", defOutlineHolder, "LEFT", columns:X(2), 0)

    LayoutSectionHeader(layout, content, L["Options.ExpirationReminder"])

    local setShare = MakeDefaultsSetter("expirationShare")
    local shareNote
    local advancedOpen = false
    local ToggleAdvanced ---@type fun()
    local advanced = CreateFrame("Frame", nil, content)
    local advancedToggle = Components.Disclosure(content, {
        label = L["Options.ExpirationAdvanced"],
        get = function()
            return advancedOpen
        end,
        onToggle = function(open)
            advancedOpen = open
            ToggleAdvanced()
        end,
    })
    layout:Add(advancedToggle, nil, COMPONENT_GAP)

    advanced:SetSize(content:GetWidth() - COL_PADDING * 2, 1)
    advanced:SetClipsChildren(true)
    local advancedLayout = Components.VerticalLayout(advanced, { x = DEPENDENT_INDENT, y = 0 })
    shareNote = LayoutSectionNote(advancedLayout, advanced, DescribeShare(getThreshold(), getShare()))
    function shareNote:Refresh()
        self:SetText(DescribeShare(getThreshold(), getShare()))
    end
    tinsert(BR.RefreshableComponents, shareNote)
    advancedLayout:Add(
        Components.Slider(advanced, {
            label = L["Options.ExpirationShare"],
            labelWidth = columns:LabelWidth(DEPENDENT_INDENT),
            width = columns:RowWidth(DEPENDENT_INDENT),
            sliderWidth = fieldWidth,
            min = 10,
            max = 50,
            step = 5,
            get = getShare,
            formatValue = function(val)
                return val .. "%"
            end,
            onChange = function(val)
                setShare(val)
                shareNote:SetText(DescribeShare(getThreshold(), val))
            end,
        }),
        nil,
        0
    )
    local advancedHeight = math.abs(advancedLayout:GetY())
    local shownHeight = 0
    advanced:Hide()
    layout:AddDynamic(advanced, function()
        return shownHeight
    end, 0)

    ---@param height number
    local function PaintAdvanced(height)
        shownHeight = height
        advanced:SetHeight(math.max(height, 1))
        advanced:SetAlpha(height / advancedHeight)
        advancedToggle:SetProgress(height / advancedHeight)
        layout:Reflow()
        content:SetHeight(math.abs(layout:GetY()) + 20)
    end

    ToggleAdvanced = function()
        local from, target = shownHeight, advancedOpen and advancedHeight or 0
        advanced:Show()
        PaintAdvanced(from)
        Components.Tween(advanced, function(e)
            PaintAdvanced(from + (target - from) * e)
        end, function()
            advanced:SetShown(advancedOpen)
        end)
    end

    if hasKeystones then
        local preKeyThresholdHolder = Components.Slider(content, {
            label = L["Options.PreKeyThreshold"],
            labelWidth = labelWidth,
            width = columns:RowWidth(),
            sliderWidth = fieldWidth,
            tooltip = { title = L["Options.PreKeyThreshold"], desc = L["Options.PreKeyThreshold.Desc"] },
            min = 0,
            max = 60,
            step = 5,
            get = MakeDefaultsGetter("preKeyThreshold"),
            formatValue = FormatMinutes,
            onChange = MakeDefaultsSetter("preKeyThreshold"),
        })
        layout:Add(preKeyThresholdHolder, nil, COMPONENT_GAP)
    end

    local countdownStyleHolder = Components.Dropdown(content, {
        label = L["Options.CountdownStyle"],
        labelWidth = labelWidth,
        tooltip = { title = L["Options.CountdownStyle"], desc = L["Options.CountdownStyle.Desc"] },
        options = {
            { label = L["Options.CountdownStyle.Minutes"], value = "minutes" },
            { label = L["Options.CountdownStyle.Seconds"], value = "seconds" },
        },
        width = fieldWidth,
        get = MakeDefaultsGetter("countdownStyle"),
        onChange = MakeDefaultsSetter("countdownStyle"),
    })
    layout:Add(countdownStyleHolder, nil, COMPONENT_GAP)

    local roundMinutesHolder = Components.Checkbox(content, {
        label = L["Options.RoundMinutesUp"],
        tooltip = { title = L["Options.RoundMinutesUp"], desc = L["Options.RoundMinutesUp.Desc"] },
        get = MakeDefaultsGetter("roundMinutesUp"),
        onChange = MakeDefaultsSetter("roundMinutesUp"),
    })
    layout:Add(roundMinutesHolder, nil, COMPONENT_GAP)

    LayoutSectionHeader(layout, content, L["Options.Interaction"])

    local menuHolder = Components.Checkbox(content, {
        label = L["Options.RightClickMenu"],
        tooltip = { title = L["Options.RightClickMenu"], desc = L["Options.RightClickMenu.Desc"] },
        get = MakeDefaultsGetter("rightClickMenu"),
        onChange = MakeDefaultsSetter("rightClickMenu"),
    })
    BR.Options.WhatsNew.AttachTag(menuHolder.label, "defaults.rightClickMenu")
    layout:Add(menuHolder, nil, COMPONENT_GAP)

    local requestsHolder = Components.Checkbox(content, {
        label = L["Options.RequestBuffInChat"],
        get = function()
            return BR.profile.requestBuffInChat
        end,
        tooltip = { title = L["Options.RequestBuffInChat"], desc = L["Options.RequestBuffInChat.Tooltip"] },
        onChange = function(checked)
            BR.Config.Set("requestBuffInChat", checked)
            Components.RefreshAll()
        end,
    })
    layout:Add(requestsHolder, nil, COMPONENT_GAP)

    local customizeLink = Components.TextLink(content, {
        text = function()
            return L["Options.Customize"]
        end,
        isSet = function()
            return ChatRequestMessages.Changes() ~= nil
        end,
        shown = function()
            return BR.profile.requestBuffInChat
        end,
        onClick = ChatRequestMessages.Show,
        tooltip = {
            title = L["Options.Customize"],
            desc = function()
                local changes = ChatRequestMessages.Changes()
                if changes then
                    return L["ChatRequests.Customize.Desc"] .. "\n\n" .. changes
                end
                return L["ChatRequests.Customize.Desc"]
            end,
        },
    })
    customizeLink:SetPoint("LEFT", requestsHolder, "LEFT", columns:X(3), 0)

    local revealHolder = Components.Dropdown(content, {
        label = L["Options.SubIconReveal"],
        labelWidth = labelWidth,
        tooltip = { title = L["Options.SubIconReveal"], desc = L["Options.SubIconReveal.Desc"] },
        options = {
            { label = L["Options.SubIconReveal.Hover"], value = "hover" },
            { label = L["Options.SubIconReveal.Always"], value = "always" },
        },
        width = fieldWidth,
        get = MakeDefaultsGetter("subIconReveal"),
        onChange = MakeDefaultsSetter("subIconReveal"),
    })
    layout:Add(revealHolder, nil, COMPONENT_GAP)

    local sideHolder = Components.Dropdown(content, {
        label = L["Options.SubIconSide"],
        labelWidth = labelWidth,
        options = {
            { label = L["Options.SubIconSide.Bottom"], value = "BOTTOM" },
            { label = L["Options.SubIconSide.Top"], value = "TOP" },
            { label = L["Options.SubIconSide.Left"], value = "LEFT" },
            { label = L["Options.SubIconSide.Right"], value = "RIGHT" },
        },
        width = fieldWidth,
        get = MakeDefaultsGetter("subIconSide"),
        onChange = MakeDefaultsSetter("subIconSide"),
    })
    layout:Add(sideHolder, nil, COMPONENT_GAP)

    local tooltipModifierHolder = Components.Dropdown(content, {
        label = L["Options.TooltipModifier"],
        labelWidth = labelWidth,
        width = fieldWidth,
        options = {
            { label = L["Options.TooltipModifier.None"], value = "NONE" },
            { label = L["Options.TooltipModifier.Shift"], value = "SHIFT" },
            { label = L["Options.TooltipModifier.Ctrl"], value = "CTRL" },
            { label = L["Options.TooltipModifier.Alt"], value = "ALT" },
        },
        tooltip = { title = L["Options.TooltipModifier"], desc = L["Options.TooltipModifier.Desc"] },
        get = function()
            return BR.Config.Get("defaults.tooltipModifier") or "NONE"
        end,
        onChange = function(value)
            BR.Config.Set("defaults.tooltipModifier", value ~= "NONE" and value or nil)
        end,
    })
    layout:Add(tooltipModifierHolder, nil, COMPONENT_GAP)

    content:SetHeight(math.abs(layout:GetY()) + 20)
end

BR.Options.Pages.general = {
    title = L["Page.General"],
    Build = Build,
}

BR.Options.WhatsNew.Register({ pageId = "general", key = "defaults.rightClickMenu", expires = "2027-01-06" })
