local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- PREVIEW HEADER (Categories)
-- ============================================================================
-- The preview part of the pinned header of Categories: the stage of sample icons, the scale chip,
-- and the disclosure that hides the stage. The module owns the height of the pinned bar. The page
-- places its body under that height, and the parts of the title row left of the chip.

local L = BR.L
local Components = BR.Components

local COL_PADDING = BR.Options.Constants.COL_PADDING

local CHIP_GAP = 10
-- The gap above and below the stage in the header.
local STAGE_GAP = 2
-- The least icon height, in screen units, that the stage leaves room for.
local STAGE_MIN_ICON = 16
-- The least gap between the header and the control in use after a resize during an edit.
local GUARD_MARGIN = 8

---@alias PinnedLayoutCause
---| "boundary" # Sizes the stage fresh, with no scroll compensation
---| "reveal" # Sizes the stage fresh, and moves the header to it in one motion
---| "edit" # Sizes the stage fresh, and scrolls the body by the change

---@type table<PreviewRefreshCause, PinnedLayoutCause>
local LAYOUT_BY_CAUSE = { setting = "edit", profile = "boundary", buffLists = "boundary" }

-- The choice lasts the session, so it survives a scope switch and a panel close.
local previewHidden = false

---@class PreviewHeaderOpts
---@field bar Frame The pinned bar of the page
---@field scrollFrame ScrollableContainerFrame
---@field restHeight number The height of the bar without the stage
---@field rowY number The y of the title row center, from the top of the bar
---@field onResize fun(height: number) Places the body under the new height of the bar
---@field onPartsChange fun(endPart: Frame) Ends the title row before the leftmost shown part

---@class PreviewHeader
---@field Activate fun(self: PreviewHeader, scope: PreviewScope)
---@field GetHeight fun(self: PreviewHeader): number The height of the pinned bar, which the body starts under

---@param opts PreviewHeaderOpts
---@return PreviewHeader
local function Create(opts)
    local bar, scrollFrame, restHeight = opts.bar, opts.scrollFrame, opts.restHeight

    local pinnedHeight = restHeight
    -- The layout of the next stage measure, beside the cause that the strip reports. nil keeps the height.
    local pending = "boundary" ---@type PinnedLayoutCause?
    -- The control that made the last write, captured during the write.
    local editHolder ---@type Frame?
    local stageHeight = 0
    -- The motion of a click on the disclosure, absent at rest.
    local previewTween ---@type PanelTween?
    -- The scroll that the motion moved so far.
    local motionScroll = 0
    local scalePercent = 100

    local ApplyPreviewShown ---@type fun(animate?: boolean)
    local toggle = Components.Disclosure(bar, {
        label = L["Options.Preview"],
        get = function()
            return not previewHidden
        end,
        onToggle = function(open)
            previewHidden = not open
            ApplyPreviewShown(true)
        end,
    })
    toggle:SetPoint("RIGHT", bar, "TOPRIGHT", -COL_PADDING, opts.rowY)

    local iconStyleChoice = BR.Options.IconStyleChoice
    local styleChoice = Components.SegmentedChoice(bar, {
        tooltip = { title = L["Options.IconStyle"], desc = L["Options.IconStyle.Desc"] },
        options = iconStyleChoice.options,
        get = iconStyleChoice.get,
        onChange = iconStyleChoice.onChange,
        enabled = iconStyleChoice.enabled,
        disabledReason = iconStyleChoice.disabledReason,
    })
    styleChoice:SetPoint("RIGHT", toggle, "LEFT", -CHIP_GAP, 0)

    -- The chip sits in the title row, so that it hides no sample.
    local scaleChip = CreateFrame("Frame", nil, bar)
    scaleChip:SetPoint("RIGHT", styleChoice, "LEFT", -CHIP_GAP, 0)
    scaleChip:SetHeight(18)
    BR.PaintSurface(BR.CreateSurface(scaleChip), BR.Theme.segmentBar)
    scaleChip:EnableMouse(true)
    scaleChip:Hide()
    local scaleText = scaleChip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleText:SetPoint("CENTER")
    BR.ApplyNoteColor(scaleText)
    scaleChip:SetScript("OnEnter", function(self)
        BR.ShowTooltip(self, L["Options.Preview"], L["Options.Preview.Scale.Desc"], "ANCHOR_TOP")
    end)
    scaleChip:SetScript("OnLeave", BR.HideTooltip)

    local stageTokens = BR.Theme.previewStrip
    local stagePadding = stageTokens.padding
    local stage = CreateFrame("Frame", nil, bar)
    stage:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -(restHeight + STAGE_GAP))
    stage:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, -(restHeight + STAGE_GAP))
    stage:SetHeight(1)
    -- The padding holds the glows above and below the row. A text that sits far outside its icon gets cut.
    stage:SetClipsChildren(true)

    local function PlaceParts()
        opts.onPartsChange(scaleChip:IsShown() and scaleChip or styleChoice)
    end

    ---@param height number
    ---@param compensation? number The scroll that follows the resize, absent for none
    local function SetPinnedHeight(height, compensation)
        pinnedHeight = height
        bar:SetHeight(height)
        opts.onResize(height)
        if compensation then
            scrollFrame:CompensatePinnedResize(compensation)
        end
    end

    ---The room between the bottom of the header and the control of an edit, less the margin.
    ---@param holder Frame
    ---@return number
    local function GuardRoom(holder)
        local top = holder:IsVisible() and holder:GetTop()
        if not top then
            return math.huge
        end
        local room = bar:GetBottom() - top * holder:GetEffectiveScale() / bar:GetEffectiveScale() - GUARD_MARGIN
        return math.max(room, 0)
    end

    ---The header height with the whole stage.
    ---@return number
    local function OpenHeight()
        return restHeight + (stageHeight > 0 and stageHeight + 2 * STAGE_GAP or 0)
    end

    ---The height that the strip can take.
    ---@return number
    local function StageRoom()
        return math.max(0, stageHeight - 2 * stagePadding)
    end

    ---The stage shows the part of its height that the header holds, and fades with it.
    ---The chevron turns by the same part.
    ---@param height number The header height
    local function PaintHeader(height)
        local shown = math.max(height - restHeight - 2 * STAGE_GAP, 0)
        stage:SetHeight(math.max(shown, 1))
        stage:SetAlpha(stageHeight > 0 and math.min(shown / stageHeight, 1) or 1)
        local span = OpenHeight() - restHeight
        toggle:SetProgress(span > 0 and math.min((height - restHeight) / span, 1) or (previewHidden and 0 or 1))
    end

    local function ShowChip()
        scaleChip:SetShown(stageHeight > 0 and scalePercent < 100 and not previewTween and not previewHidden)
        PlaceParts()
    end

    ---Move the header to a height in one motion, and scroll by a budget in step with the progress.
    ---A collapse moves the body with the header edge. A reveal scrolls by at most the scroll at its start.
    ---A turn back scrolls back what the turned motion scrolled, so the body returns to its start.
    ---@param target number
    ---@param onDone fun()
    local function TweenHeader(target, onDone)
        local from = pinnedHeight
        local budget
        if previewTween then
            budget = -motionScroll
        elseif target < from then
            budget = target - from
        else
            budget = math.min(target - from, scrollFrame:GetVerticalScroll())
        end
        motionScroll = 0
        PaintHeader(from)
        previewTween = Components.Tween(bar, function(e)
            local height = from + (target - from) * e
            PaintHeader(height)
            local before = scrollFrame:GetVerticalScroll()
            SetPinnedHeight(height, budget * e - motionScroll)
            motionScroll = motionScroll + scrollFrame:GetVerticalScroll() - before
        end, function()
            previewTween = nil
            onDone()
        end)
    end

    local function HideStage()
        stage:Hide()
        PlaceParts()
    end

    local function Snap()
        if previewTween then
            previewTween:Stop(true)
        end
    end

    ---@param stageNeed number
    ---@return number
    local function FreshHeight(stageNeed)
        if stageNeed <= 0 then
            return 0
        end
        local least = STAGE_MIN_ICON * UIParent:GetEffectiveScale() / stage:GetEffectiveScale() + 2 * stagePadding
        return math.max(least, math.min(stageTokens.maxHeight, stageNeed))
    end

    ---@param need number
    ---@param widthFit number
    ---@param cause? PreviewRefreshCause
    ---@return number
    local function OnPreviewMeasure(need, widthFit, cause)
        local stageNeed = need > 0 and need * widthFit + 2 * stagePadding or 0
        local layout = pending or (cause and LAYOUT_BY_CAUSE[cause])
        -- A measure with a cause lands at once, so the motion ends first. A countdown keeps the motion.
        if previewTween then
            if not layout then
                return StageRoom()
            end
            Snap()
        end
        pending = nil
        local holder = editHolder
        if layout then
            editHolder = nil
            stageHeight = FreshHeight(stageNeed)
        end
        if previewHidden then
            return StageRoom()
        end

        local newHeight = OpenHeight()
        if layout == "reveal" then
            TweenHeader(newHeight, ShowChip)
            return StageRoom()
        end
        PaintHeader(newHeight)
        local delta = newHeight - pinnedHeight
        local compensation ---@type number?
        if layout ~= "boundary" then
            -- The part of the growth past the room would put the control in use under the header.
            compensation = holder and math.min(delta, GuardRoom(holder)) or delta
        end
        SetPinnedHeight(newHeight, compensation)
        return StageRoom()
    end

    ---@param fit number
    local function OnPreviewFit(fit)
        scalePercent = math.floor(fit * 100)
        scaleText:SetText(L["Options.Preview.Scaled"]:format(scalePercent))
        scaleChip:SetWidth(scaleText:GetStringWidth() + 14)
        ShowChip()
    end

    -- The strip hangs from the top of the stage, so a stage held at its minimum leaves the room under the samples.
    local strip = BR.Display.CreatePreviewStrip(
        stage,
        scrollFrame:GetContentWidth() - 2 * COL_PADDING,
        OnPreviewMeasure,
        OnPreviewFit
    )
    strip:SetPoint("TOP", stage, "TOP", 0, -stagePadding)

    ---@param animate? boolean
    ApplyPreviewShown = function(animate)
        if previewHidden then
            scaleChip:Hide()
            PlaceParts()
            if animate then
                TweenHeader(restHeight, HideStage)
            else
                HideStage()
                SetPinnedHeight(restHeight, restHeight - pinnedHeight)
            end
        elseif previewTween then
            -- A click during the collapse turns the motion back from where it is.
            TweenHeader(OpenHeight(), ShowChip)
        elseif not stage:IsShown() then
            -- An edit made while the stage hid has no control to guard.
            pending = "reveal"
            editHolder = nil
            PaintHeader(pinnedHeight)
            stage:Show()
        end
    end
    ApplyPreviewShown()

    ---@param scope PreviewScope
    local function Activate(_, scope)
        Snap()
        pending = "boundary"
        strip:SetScope(scope)
        PlaceParts()
    end

    -- The control is known only during the write. The strip reports the write later as its cause.
    BR.CallbackRegistry:RegisterCallback("SettingChanged", function()
        editHolder = Components.ActiveHolder() or editHolder
    end)
    -- The panel opens with a fresh stage.
    scrollFrame:HookScript("OnHide", function()
        Snap()
        pending = "boundary"
    end)

    local function GetHeight()
        return pinnedHeight
    end

    ---@type PreviewHeader
    return { Activate = Activate, GetHeight = GetHeight }
end

BR.Options.PreviewHeader.Create = Create
