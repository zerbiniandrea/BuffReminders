local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- SUB-ICON ROWS
-- The small icons around a reminder icon: the secure buttons of consumable items and
-- choice rows, and the layout and item labels that the plain sub-icons of test mode and the
-- preview share.
-- Each secure button anchors to UIParent, never to the buff frame, because an anchor
-- protects the buff frame hierarchy. Call CreateButton, Activate and Park only out of combat.
-- ============================================================================

local floor, max, min = math.floor, math.max, math.min
local select = select
local SetBounce = BR.Bounce.Set
local Pixels = BR.Pixels

local SubIcons = {}

local ICON_SCALE = 0.45
local ICON_MIN = 18
local EDGE_OFFSET = -6
local FADE_IN_DURATION = 0.12
SubIcons.FADE_OUT_DURATION = 0.2

-- A choice row can lie over a neighbor icon. One strata up, no overlay takes its mouse.
SubIcons.STRATA_ABOVE = {
    BACKGROUND = "LOW",
    LOW = "MEDIUM",
    MEDIUM = "HIGH",
    HIGH = "DIALOG",
    DIALOG = "FULLSCREEN",
    FULLSCREEN = "FULLSCREEN_DIALOG",
    FULLSCREEN_DIALOG = "TOOLTIP",
    TOOLTIP = "TOOLTIP",
}

---The size and spacing of the sub-icons of a host, on its pixel grid.
---@param host BuffFrame
---@param iconHeight number Icon height of the host category, border included
---@return number size Side of one sub-icon
---@return number spacing Gap between two sub-icons
function SubIcons.Metrics(host, iconHeight)
    local artHeight = iconHeight - 2 * (host._br_artBorder or 0)
    local size = max(ICON_MIN, floor(artHeight * ICON_SCALE))
    return Pixels.Snap(size, host), Pixels.Snap(max(2, floor(size * 0.2)), host)
end

---Screen position of one sub-icon. Rows wrap at the host width (TOP, BOTTOM) or
---the host height (LEFT, RIGHT), and each line is centered on the host.
---@param idx number Zero-based index among the shown sub-icons
---@param count number Number of shown sub-icons
---@param side IconSide
---@param left number Host rect, screen coordinates
---@param bottom number
---@param width number
---@param height number
---@param size number From Metrics
---@param spacing number From Metrics
---@return number x Bottom-left corner of the sub-icon
---@return number y
function SubIcons.Position(idx, count, side, left, bottom, width, height, size, spacing)
    local step = size + spacing
    if side == "LEFT" or side == "RIGHT" then
        local perLine = max(1, floor((height + spacing) / step))
        local line = floor(idx / perLine)
        local lineCount = min(perLine, count - line * perLine)
        local lineStart = bottom + (height - (lineCount * size + (lineCount - 1) * spacing)) / 2
        local y = lineStart + (idx % perLine) * step
        if side == "LEFT" then
            return left + EDGE_OFFSET - size - line * step, y
        end
        return left + width - EDGE_OFFSET + line * step, y
    end
    local perLine = max(1, floor((width + spacing) / step))
    local line = floor(idx / perLine)
    local lineCount = min(perLine, count - line * perLine)
    local lineStart = left + (width - (lineCount * size + (lineCount - 1) * spacing)) / 2
    local x = lineStart + (idx % perLine) * step
    if side == "TOP" then
        return x, bottom + height - EDGE_OFFSET + line * step
    end
    return x, bottom + EDGE_OFFSET - size - line * step
end

---@class SubIconButton: SecureActionButton
---@field icon Texture
---@field count FontString
---@field highlight Texture
---@field _br_buff_frame? BuffFrame
---@field _br_fadeIn AnimationGroup
---@field _br_alphaIn Alpha
---@field _br_fadeOut AnimationGroup
---@field _br_alphaOut Alpha
---@field _br_alpha number
---@field _br_blizzardArt? boolean
---@field _br_textInsetRatio? number
---@field _br_driver_active? boolean
---@field _br_x? number
---@field _br_y? number
---@field _br_size? number
---@field iconFrameArt? Texture
---@field iconMask? MaskTexture
---@field _br_masked? boolean
---@field _br_visible? boolean
---@field _br_choice? boolean
---@field _br_showTip? fun() Draws the tooltip of a choice
---@field _br_subChoice? SubChoice The choice that the button casts or uses
---@field _br_item? BagItem The consumable item that the button uses, absent in a pet row
---@field _br_petSpellID? number
---@field subQualityIcon? Texture
---@field subBadgeLabel? FontString
---@field _br_needs_sync? boolean
---@field _br_font_size? number
---@field _br_badge_font_size? number
---@field _br_stack_shown? boolean Stack count setting the count text was last written with
---@field _br_stack_zone? TextZone
---@field _br_stack_x? number
---@field _br_stack_y? number
---@field _br_quality_shown? boolean Quality icon setting the quality art was last drawn with
---@field _br_badge_shown? boolean Badge setting the quality letter was last drawn with
---@field _br_badge_zone? TextZone
---@field _br_badge_x? number
---@field _br_badge_y? number
---@field _br_font_outline? string
---@field itemCooldown? ArtCooldown
---@field labelHost Frame

---A hidden sub-icon button with its icon, count and highlight. The caller adds the
---click and hover scripts. The sync positions it, then calls Activate.
---@return SubIconButton btn
function SubIcons.CreateButton()
    local btn = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate") --[[@as SubIconButton]]
    btn:RegisterForClicks("AnyDown", "AnyUp")
    btn:Hide()
    RegisterStateDriver(btn, "visibility", "hide")
    -- IsVisible(), not IsShown(): the host can be shown inside a hidden container.
    btn:SetScript("OnShow", function(self)
        local host = self._br_buff_frame
        if not host or not host:IsVisible() then
            self:Hide()
        end
    end)

    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetAllPoints()
    BR.IconStyle.CreateArt(btn)

    btn.labelHost = BR.IconStyle.CreateLabelHost(btn)
    btn.count = btn.labelHost:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")

    btn.highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    btn.highlight:SetAllPoints()
    btn.highlight:SetTexCoord(BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET, BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET)
    btn.highlight:SetColorTexture(1, 1, 1, 0.2)

    -- Alpha animations only: a moving secure button can miss the click.
    local fadeIn = btn:CreateAnimationGroup()
    local alphaIn = fadeIn:CreateAnimation("Alpha")
    alphaIn:SetFromAlpha(0)
    alphaIn:SetToAlpha(1)
    alphaIn:SetDuration(FADE_IN_DURATION)
    btn._br_fadeIn = fadeIn
    btn._br_alphaIn = alphaIn
    -- The final alpha holds until the sync hides the button.
    local fadeOut = btn:CreateAnimationGroup()
    fadeOut:SetToFinalAlpha(true)
    local alphaOut = fadeOut:CreateAnimation("Alpha")
    alphaOut:SetFromAlpha(1)
    alphaOut:SetToAlpha(0)
    alphaOut:SetDuration(SubIcons.FADE_OUT_DURATION)
    btn._br_fadeOut = fadeOut
    btn._br_alphaOut = alphaOut
    btn._br_alpha = 1
    return btn
end

---Give a sized button the icon style of the buff icons. The Blizzard style shows
---the full icon, because its frame art covers the icon edge.
---@param btn SubIconButton
---@param blizzardArt boolean
function SubIcons.ApplyStyle(btn, blizzardArt)
    local inset = blizzardArt and 0 or BR.TEXCOORD_INSET
    btn.icon:SetTexCoord(inset, 1 - inset, inset, 1 - inset)
    BR.IconStyle.SetArt(btn, blizzardArt)
    btn._br_blizzardArt = blizzardArt
end

---Stack count text for a bag item. A permanent item shows none.
---@param item BagItem?
---@return string
function SubIcons.FormatStackCount(item)
    if not item or item.permanent then
        return ""
    end
    return tostring(item.count)
end

---Place the quality icon of an item in the bottom-left corner of its owner, partly outside it.
---@param icon Texture
---@param owner Frame
---@param size number Side of the icon art
---@param minSize number Smallest side of the quality icon
---@param inset number Distance of the corner of the art from the corner of the owner
function SubIcons.PlaceQualityIcon(icon, owner, size, minSize, inset)
    local offset = inset - floor(size * 0.125)
    local side = max(minSize, floor(size * 0.45))
    icon:ClearAllPoints()
    icon:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", offset, offset)
    icon:SetSize(side, side)
end

---Draw the item labels of a sub-icon as the consumable settings set them: the stack count,
---the crafted quality icon, and the quality letter.
---@param btn SubIconButton|BuffFrame
---@param countText FontString
---@param item? BagItem nil draws no label
---@param size number Side of the sub-icon
---@param labels table<SubIconLabel, LabelStyle>
---@param showQuality boolean The sub-icons show the crafted quality icon
function SubIcons.ApplyItemLabels(btn, countText, item, size, labels, showQuality)
    local stack, badge = labels.stackCount, labels.badge
    BR.TextAnchors.Apply(countText, btn, stack.zone, stack.x, stack.y)
    countText:SetText(stack.shown and SubIcons.FormatStackCount(item) or "")
    countText:Show()
    if stack.shown and stack.size then
        BR.DisplayFonts.ApplyPixels(countText, stack.size)
    end
    local qualityAtlas = item and showQuality and item.qualityAtlas
    local qualityIcon = btn.subQualityIcon
    if qualityAtlas then
        if not qualityIcon then
            qualityIcon = btn.labelHost:CreateTexture(nil, "OVERLAY", nil, 7)
            btn.subQualityIcon = qualityIcon
        end
        SubIcons.PlaceQualityIcon(qualityIcon, btn, size, 10, 0)
        qualityIcon:SetAtlas(qualityAtlas)
        qualityIcon:Show()
    elseif qualityIcon then
        qualityIcon:Hide()
    end
    local letter = item and item.badge
    local color = letter and badge.shown and BR.ConsumableData.badgeColors[letter]
    local badgeLabel = btn.subBadgeLabel
    if color then
        if not badgeLabel then
            ---@diagnostic disable-next-line: redundant-parameter
            badgeLabel = btn.labelHost:CreateFontString(nil, "OVERLAY", nil, 7)
            btn.subBadgeLabel = badgeLabel
        end
        BR.TextAnchors.Apply(badgeLabel, btn, badge.zone, badge.x, badge.y)
        if badge.size then
            BR.DisplayFonts.ApplyPixels(badgeLabel, badge.size)
        end
        badgeLabel:SetTextColor(color[1], color[2], color[3], color[4])
        badgeLabel:SetText(letter)
        badgeLabel:Show()
    elseif badgeLabel then
        badgeLabel:Hide()
    end
end

---Match the alpha of a button to its host icon. A button is a child of UIParent, so
---it does not inherit the icon alpha or a container dim. The fades end at this alpha.
---@param btn SubIconButton
---@param alpha number
function SubIcons.SetAlpha(btn, alpha)
    if btn._br_alpha ~= alpha then
        btn._br_alpha = alpha
        btn._br_alphaIn:SetToAlpha(alpha)
        btn._br_alphaOut:SetFromAlpha(alpha)
    end
    -- A finished fade-out holds alpha 0 on a button that stays active.
    if not btn._br_fadeOut:IsPlaying() and btn:GetAlpha() ~= alpha then
        btn:SetAlpha(alpha)
    end
end

---@param on boolean
---@param ... Region
local function BounceRegions(on, ...)
    for i = 1, select("#", ...) do
        SetBounce((select(i, ...)), on)
    end
end

---@param on boolean
---@param ... Frame
local function BounceChildren(on, ...)
    for i = 1, select("#", ...) do
        local child = select(i, ...)
        if child:IsProtected() then
            BounceRegions(on, child:GetRegions())
        else
            SetBounce(child, on)
        end
    end
end

---Make the art of a button hop with its host icon. Only the regions and the unprotected child
---frames move, so the hit box stays still and no protected call runs. Safe to call on every sync.
---@param btn Frame
---@param on boolean
function SubIcons.SetArtBounce(btn, on)
    BounceRegions(on, btn:GetRegions())
    BounceChildren(on, btn:GetChildren())
end

---Hand the visibility of a placed button to the combat driver.
---@param btn SubIconButton
---@return boolean activated True when the button was parked before this call
function SubIcons.Activate(btn)
    if btn._br_driver_active then
        return false
    end
    RegisterStateDriver(btn, "visibility", "[combat] hide; show")
    btn._br_driver_active = true
    btn:SetAlpha(btn._br_alpha)
    return true
end

---Hide a button until the next Activate. An active button forgets its position.
---@param btn SubIconButton
function SubIcons.Park(btn)
    SubIcons.SetArtBounce(btn, false)
    if btn._br_driver_active then
        RegisterStateDriver(btn, "visibility", "hide")
        btn._br_driver_active = false
        btn._br_x = nil
    else
        btn:Hide()
    end
end

BR.SubIcons = SubIcons
