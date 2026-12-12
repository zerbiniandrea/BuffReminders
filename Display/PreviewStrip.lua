local _, ns = ...
---@class BR
local BR = ns

local max, min = math.max, math.min

local L = BR.L
local Pixels = BR.Pixels
local TextPositions = BR.TextPositions
local SetRowCover = BR.TextAnchors.SetRowCover
local SetExpirationGlow = BR.Glow.SetExpiration
local IsCategorySplit = BR.Helpers.IsCategorySplit

local Internals = BR.Display.Internals
local masqueGroup = Internals.masqueGroup
local CreateIconFrame = Internals.CreateIconFrame
local StyleIconFrame = Internals.StyleIconFrame
local RenderVisibleEntry = Internals.RenderVisibleEntry
local UpdatePetLabels = Internals.UpdatePetLabels
local ApplyConsumableDisplayMode = Internals.ApplyConsumableDisplayMode
local ApplyPetDisplayMode = Internals.ApplyPetDisplayMode
local PositionFrames = Internals.PositionFrames
local GetCategorySettings = Internals.GetCategorySettings
local SampleExpiringLead = Internals.SampleExpiringLead
local FillSampleEntry = Internals.FillSampleEntry
local ResolveDefTexture = Internals.ResolveDefTexture
local WipeStyleCaches = Internals.WipeStyleCaches

-- ============================================================================
-- PREVIEW STRIP
-- ============================================================================
-- Sample icons for the options panel. They are plain frames outside buffFrames, so no mover,
-- click overlay, snooze or render pass reaches them. The render functions of Display paint fake
-- entries on them, and the display modes draw plain sub-icons on a frame with _br_sample.

---@alias PreviewScope "all"|CategoryName|AuraTrackerScope
---@alias PreviewSampleState "missing"|"expiring"|"count"
---@alias PreviewRefreshCause "setting"|"profile"|"buffLists"

---@class PreviewSample
---@field category CategoryName
---@field def BuffDef
---@field state PreviewSampleState
---@field givenByOthers? boolean

---@class PreviewStrip: Frame
---@field scope? PreviewScope nil shows no icon
---@field maxWidth number Parent units
---@field onMeasure fun(need: number, widthFit: number, cause: PreviewRefreshCause?): number
---@field onFit fun(fit: number)
---@field canvas Frame
---@field row Frame
---@field icons BuffFrame[]
---@field entries ReminderEntry[]
---@field names string[] The tooltip of each icon
---@field countdownTimer? FunctionContainer Shows the expiring sample again when its countdown ends
---@field SetScope fun(self: PreviewStrip, scope: PreviewScope)

local PREVIEW_KEY = "preview"
---@type table<PreviewSampleState, string>
local STATE_NAMES = {
    missing = L["Options.Preview.Missing"],
    expiring = L["Options.Preview.Expiring"],
    count = L["Options.Preview.Count"],
}
local SAMPLE_FORMAT = L["Options.Preview.Sample"]
local SAMPLE_GIVER_FORMAT = L["Options.Preview.SampleGiver"]
local GIVEN_BY_YOU = L["Options.Preview.GivenByYou"]
local GIVEN_BY_OTHERS = L["Options.Preview.GivenByOthers"]

local strips = {} ---@type PreviewStrip[]
-- The size at which Masque last skinned each preview icon.
local skinnedWidths = {} ---@type table<BuffFrame, number>
local skinnedHeights = {} ---@type table<BuffFrame, number>

---The states of a missing buff that a category can show on its main samples with its current label
---settings, main state first.
---@param category CategoryName
---@return PreviewSampleState[]
local function SampleStates(category)
    local states = {}
    -- A category without a status word shows a missing buff as its count.
    if TextPositions.HasLabel(category, "statusWord") then
        states[#states + 1] = "missing"
    end
    if TextPositions.IsShown(category, "count") and not BR.PreviewSamples.HasOwnCountSample(category) then
        states[#states + 1] = "count"
    end
    if #states == 0 then
        states[1] = "missing"
    end
    return states
end

---Whether the caption of a category marks the buffs that the player gives, so that a buff of
---another player draws differently.
---@param category CategoryName
---@return boolean
local function ShowsOwnBuff(category)
    return TextPositions.ShownCaption(category) == "ownBuff"
end

---The tooltip of a sample icon.
---@param sample PreviewSample
---@return string
local function SampleName(sample)
    local category = sample.category
    local categoryName, stateName = BR.CATEGORY_LABELS[category], STATE_NAMES[sample.state]
    if not ShowsOwnBuff(category) then
        return SAMPLE_FORMAT:format(categoryName, stateName)
    end
    return SAMPLE_GIVER_FORMAT:format(categoryName, stateName, sample.givenByOthers and GIVEN_BY_OTHERS or GIVEN_BY_YOU)
end

---Draw a sample on an icon through the real render, and add the icon and the extra frames of its
---display mode to frames.
---@param strip PreviewStrip
---@param icon BuffFrame
---@param entry ReminderEntry
---@param sample PreviewSample
---@param frames BuffFrame[]
---@return number? countdown Seconds of the expiration countdown. nil shows no countdown
local function ShowSample(strip, icon, entry, sample, frames)
    local category, def, state = sample.category, sample.def, sample.state
    icon.buffCategory = category
    icon.buffDef = def
    icon._cachedItems = BR.PreviewSamples.Items(def)
    icon.displayName = def.name
    StyleIconFrame(icon)
    UpdatePetLabels(icon, nil)
    if icon.extraFrames then
        for _, extra in ipairs(icon.extraFrames) do
            extra.buffCategory = category
            StyleIconFrame(extra)
            UpdatePetLabels(extra, nil)
            extra:Hide()
        end
    end
    -- The sub-icons take their place from the size of the icon, so the icon takes its size first.
    local settings = GetCategorySettings(category)
    icon:SetSize(Pixels.Snap(settings.iconWidth, strip.row), Pixels.Snap(settings.iconSize, strip.row))

    entry.category = category
    entry.countText = nil
    entry.overlayText = nil
    entry.expiresAt = nil
    entry.dynamicIcon = nil
    entry.subLabel = nil
    entry.glowKindOverride = nil
    entry.petActions = BR.PreviewSamples.PetActions(def)
    local countdown
    local lead = state == "expiring" and SampleExpiringLead(category) or 0
    if FillSampleEntry(entry, def, lead > 0 and GetTime() + lead or nil) then
        countdown = lead
    end
    if category ~= "loadout" then
        entry.dynamicIcon = ResolveDefTexture(def)
    end
    if state == "count" then
        entry.displayType = "count"
        entry.countText = BR.PreviewSamples.Count(category)
        -- An own count sample shows a low stock.
        if BR.PreviewSamples.HasOwnCountSample(category) then
            entry.glowKindOverride = BR.Reminders.LOW_STOCK_GLOW
        end
    end
    if RenderVisibleEntry(icon, entry) then
        frames[#frames + 1] = icon
    end
    if category == "consumable" then
        ApplyConsumableDisplayMode(icon, entry, frames, strip.row)
    elseif category == "pet" then
        ApplyPetDisplayMode(icon, entry, frames)
    else
        SetRowCover(icon, false)
    end
    return countdown
end

---The x and the y of an anchor point of a box, from its bottom left corner.
---@param point FramePoint
---@param width number
---@param height number
---@return number x
---@return number y
local function PointOffset(point, width, height)
    local x = point:find("LEFT") and 0 or point:find("RIGHT") and width or width / 2
    local y = point:find("BOTTOM") and 0 or point:find("TOP") and height or height / 2
    return x, y
end

---How far the plain sub-icons of a frame reach past each edge of the frame.
---@param frame BuffFrame
---@param width number
---@param height number
---@return number left
---@return number right
---@return number above
---@return number below
local function SubIconReach(frame, width, height)
    local minX, minY, maxX, maxY = 0, 0, width, height
    for _, extra in ipairs(frame.extraFrames or {}) do
        if extra._br_subIcon and extra:IsShown() then
            local _, _, _, x, y = extra:GetPoint(1)
            local size = extra:GetWidth()
            minX, minY = min(minX, x), min(minY, y)
            maxX, maxY = max(maxX, x + size), max(maxY, y + size)
        end
    end
    return -minX, maxX - width, maxY - height, -minY
end

---Place the frames like the display frame of a layout category, then fit the canvas around them,
---with the labels and the sub-icons outside the frames.
---@param strip PreviewStrip
---@param frames BuffFrame[]
---@param layoutCategory string
---@return number width Canvas units
---@return number height Canvas units. 0 for no frame
local function LayoutIcons(strip, frames, layoutCategory)
    if #frames == 0 then
        return 0, 0
    end
    local canvas, row = strip.canvas, strip.row
    PositionFrames(row, frames, layoutCategory)
    local rowWidth, rowHeight = row:GetSize()
    local minX, minY, maxX, maxY = 0, 0, rowWidth, rowHeight
    for _, frame in ipairs(frames) do
        local w, h = frame:GetSize()
        if masqueGroup and BR.Masque.IsActive() and (skinnedWidths[frame] ~= w or skinnedHeights[frame] ~= h) then
            skinnedWidths[frame], skinnedHeights[frame] = w, h
            masqueGroup:ReSkin(frame)
        end
        local point, _, _, x, y = frame:GetPoint(1)
        local rowX, rowY = PointOffset(point, rowWidth, rowHeight)
        local frameX, frameY = PointOffset(point, w, h)
        local left, bottom = rowX + x - frameX, rowY + y - frameY
        local subLeft, subRight, subAbove, subBelow = SubIconReach(frame, w, h)
        local above = max(Pixels.Snap(frame._br_labelsAbove or 0, canvas), subAbove)
        local below = max(Pixels.Snap(frame._br_labelsBelow or 0, canvas), subBelow)
        minX, maxX = min(minX, left - subLeft), max(maxX, left + w + subRight)
        minY, maxY = min(minY, bottom - below), max(maxY, bottom + h + above)
    end
    row:ClearAllPoints()
    row:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", -minX, -minY)
    return maxX - minX, maxY - minY
end

---Size the canvas to its samples, and center it in the strip.
---@param strip PreviewStrip
---@param width number Canvas units
---@param height number Canvas units
---@return number width Parent units
---@return number height Parent units
local function PlaceCanvas(strip, width, height)
    local canvas = strip.canvas
    local toParent = canvas:GetEffectiveScale() / strip:GetEffectiveScale()
    canvas:SetSize(max(width, 1), max(height, 1))
    canvas:SetPoint("TOP", strip, "TOP", Pixels.CenterOffset(strip.maxWidth / toParent, width, canvas), 0)
    return width * toParent, height * toParent
end

---@param strip PreviewStrip
local function CancelCountdownTimer(strip)
    if strip.countdownTimer then
        strip.countdownTimer:Cancel()
        strip.countdownTimer = nil
    end
end

---@param strip PreviewStrip
---@param samples PreviewSample[]
---@param frames BuffFrame[] Gets the shown icons and their extra frames, in display order
---@return number? restartIn Seconds until the first expiring sample ends its countdown
local function ShowSamples(strip, samples, frames)
    local restartIn ---@type number?
    for i, sample in ipairs(samples) do
        local icon = strip.icons[i]
        if not icon then
            icon = CreateIconFrame(strip.row, nil, sample.category)
            icon.key = PREVIEW_KEY
            icon._br_sample = true
            icon:SetMouseMotionEnabled(true)
            icon:SetMouseClickEnabled(false)
            icon:SetScript("OnEnter", function(self)
                BR.ShowTooltip(self, strip.names[i], nil, "ANCHOR_TOP")
            end)
            icon:SetScript("OnLeave", BR.HideTooltip)
            strip.icons[i] = icon
            strip.entries[i] = {
                key = PREVIEW_KEY,
                category = sample.category,
                sortOrder = 1,
                visible = true,
                displayType = "text",
            }
        end
        icon.isPlayerBuff = not sample.givenByOthers
        strip.names[i] = SampleName(sample)
        local countdown = ShowSample(strip, icon, strip.entries[i], sample, frames)
        if countdown and (not restartIn or countdown < restartIn) then
            restartIn = countdown
        end
    end
    for i = #samples + 1, #strip.icons do
        local icon = strip.icons[i]
        SetExpirationGlow(icon, false)
        icon:Hide()
        -- The expanded extras hang from the row, not from the icon.
        for _, extra in ipairs(icon.extraFrames or {}) do
            SetExpirationGlow(extra, false)
            extra:Hide()
        end
    end
    return restartIn
end

---The category whose frame layout the icons of a scope take: a split category, or else the main display.
---@param scope PreviewScope
---@return string
local function ScopeLayoutCategory(scope)
    return scope ~= "all" and IsCategorySplit(scope) and scope or "main"
end

---Show and place the samples of the scope of a strip.
---@param strip PreviewStrip
---@param samples PreviewSample[]
---@param tracker? AuraTrackerScope
---@return number width Parent units
---@return number height Parent units. 0 for no icon
---@return number? restartIn Seconds until the first countdown of a sample ends
local function DrawStrip(strip, samples, tracker)
    local frames = {} ---@type BuffFrame[]
    local restartIn = ShowSamples(strip, samples, frames)
    local width, height, trackerRestart = BR.AuraTracker.ShowPreview(strip.canvas, tracker)
    if tracker then
        restartIn = trackerRestart
    else
        width, height = LayoutIcons(strip, frames, ScopeLayoutCategory(strip.scope))
    end
    width, height = PlaceCanvas(strip, width, height)
    return width, height, restartIn
end

---@param strip PreviewStrip
---@param cause? PreviewRefreshCause
local function RefreshStrip(strip, cause)
    CancelCountdownTimer(strip)
    if not strip:IsVisible() then
        return
    end
    -- A refresh can run before the render that wipes the per-cycle caches.
    WipeStyleCaches()

    local samples = {} ---@type PreviewSample[]
    local scope = strip.scope
    local tracker ---@type AuraTrackerScope?
    if scope == "all" then
        for _, category in ipairs(BR.AVAILABLE_CATEGORIES) do
            local def = BR.PreviewSamples.Buff(category)
            if def then
                samples[#samples + 1] = { category = category, def = def, state = SampleStates(category)[1] }
            end
        end
    elseif scope and BR.AURA_TRACKER_SCOPES[scope] then
        tracker = scope --[[@as AuraTrackerScope]]
    elseif scope then
        local category = scope --[[@as CategoryName]]
        local states = SampleStates(category)
        for _, def in ipairs(BR.PreviewSamples.Buffs(category)) do
            for _, state in ipairs(states) do
                samples[#samples + 1] = { category = category, def = def, state = state }
            end
        end
        local countBuff = BR.PreviewSamples.CountBuff(category)
        if countBuff and TextPositions.IsShown(category, "count") then
            samples[#samples + 1] = { category = category, def = countBuff, state = "count" }
        end
        local others = BR.PreviewSamples.OthersBuff(category)
        if others and ShowsOwnBuff(category) then
            samples[#samples + 1] = { category = category, def = others, state = states[1], givenByOthers = true }
        end
        -- A threshold of 0 turns the warning off, so no icon expires.
        local expiring = BR.PreviewSamples.ExpiringBuff(category)
        if expiring and SampleExpiringLead(category) > 0 then
            samples[#samples + 1] = {
                category = category,
                def = expiring,
                state = "expiring",
                givenByOthers = BR.PreviewSamples.IsExpiringOthers(category),
            }
        end
    end

    local canvas = strip.canvas
    local baseScale = UIParent:GetEffectiveScale()
    canvas:SetScale(baseScale)
    local needWidth, need, restartIn = DrawStrip(strip, samples, tracker)
    local widthFit = needWidth > 0 and min(1, strip.maxWidth / needWidth) or 1
    local room = strip.onMeasure(need, widthFit, cause)
    local fit = widthFit
    -- A room within 0.01 parent units of the need draws at full size, so that float error shows no scale.
    if need > 0 and room < need * widthFit - 0.01 then
        fit = max(0, room) / need
    end
    -- The styles and the layout snap to pixels at the scale that draws them.
    if fit < 1 then
        canvas:SetScale(baseScale * fit)
        _, _, restartIn = DrawStrip(strip, samples, tracker)
    end
    strip:SetHeight(max(need * fit, 1))
    strip.onFit(fit)
    if restartIn then
        strip.countdownTimer = C_Timer.NewTimer(restartIn, function()
            RefreshStrip(strip)
        end)
    end
end

-- A change of what the strip shows outranks a setting edit in the same frame.
---@type table<PreviewRefreshCause, number>
local CAUSE_RANK = { setting = 1, buffLists = 2, profile = 2 }
local pendingCause ---@type PreviewRefreshCause?
local refreshPending = false
local function RefreshAllStrips()
    local cause = pendingCause
    refreshPending = false
    pendingCause = nil
    for _, strip in ipairs(strips) do
        RefreshStrip(strip, cause)
    end
end

-- The refresh waits one frame, so that the handlers of the same change run first.
---@param cause? PreviewRefreshCause
local function SchedulePreviewRefresh(cause)
    if cause and (not pendingCause or CAUSE_RANK[cause] > CAUSE_RANK[pendingCause]) then
        pendingCause = cause
    end
    if not refreshPending then
        refreshPending = true
        C_Timer.After(0, RefreshAllStrips)
    end
end
BR.CallbackRegistry:RegisterCallback("SettingChanged", function()
    SchedulePreviewRefresh("setting")
end)
BR.CallbackRegistry:RegisterCallback("ProfileChanged", function()
    SchedulePreviewRefresh("profile")
end)
BR.CallbackRegistry:RegisterCallback("BuffListsChanged", function()
    SchedulePreviewRefresh("buffLists")
end)

---Create a strip of sample icons that shows the look of a scope, styled like the real icons.
---The icons draw at their size on the screen, whatever the scale of the parent, while they fit
---the width and the height that the caller gives. Past it, they scale down.
---The strip refreshes only while it is visible, and it measures each time it shows.
---@param parent Frame
---@param maxWidth number Parent units
---@param onMeasure fun(need: number, widthFit: number, cause: PreviewRefreshCause?): number Gets the
---height of the icons at their size on the screen, the scale that fits their width, and the change
---that caused the layout, nil for a show, a scope or a countdown. Returns the height that the strip
---can take. All heights are in parent units
---@param onFit fun(fit: number) Gets the scale that the icons draw at, after each layout
---@return PreviewStrip
local function CreatePreviewStrip(parent, maxWidth, onMeasure, onFit)
    local strip = CreateFrame("Frame", nil, parent) --[[@as PreviewStrip]]
    strip:SetSize(maxWidth, 1)
    strip.maxWidth = maxWidth
    strip.onMeasure = onMeasure
    strip.onFit = onFit
    strip.icons = {}
    strip.entries = {}
    strip.names = {}
    local canvas = CreateFrame("Frame", nil, strip)
    canvas:SetIgnoreParentScale(true)
    canvas:SetSize(1, 1)
    strip.canvas = canvas
    -- The container that the icons grow in, like the container of the real display.
    local row = CreateFrame("Frame", nil, canvas)
    row:SetSize(1, 1)
    row:SetPoint("BOTTOMLEFT")
    strip.row = row
    function strip:SetScope(scope)
        self.scope = scope
        RefreshStrip(self)
    end
    strip:SetScript("OnShow", RefreshStrip)
    strip:SetScript("OnHide", CancelCountdownTimer)
    strips[#strips + 1] = strip
    return strip
end

BR.Display.CreatePreviewStrip = CreatePreviewStrip
BR.Display.SchedulePreviewRefresh = SchedulePreviewRefresh
