local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- MOVE BAR
-- ============================================================================
-- While the frames are unlocked and no other surface says so, a bar at the top of the screen names
-- the mode and offers Lock.

local L = BR.L
local pairs = pairs
local abs = math.abs

local TOP_OFFSET = 64
local MIN_HEIGHT = 36
local MAX_TEXT_WIDTH = 420
local TEXT_INSET = 14
local BUTTON_INSET = 7
local GAP = 10
local BOX_GAP = 8

---@alias MoveBarBlocker
---| "options"
---| "moveHint"
---| "pick"

local blockers = {} ---@type table<MoveBarBlocker, true>
local bar ---@type Frame?

---@type {left: number, right: number, height: number, gap: number}
local span = { left = 0, right = 0, height = 0, gap = 0 } -- The bar in PlaceBar, in screen coordinates

---The top of a bar that covers no part of a region.
---@param region Region
---@param top number
---@return number top Below the region if the bar at the given top covers it
local function TopBelow(region, top)
    local left, bottom, width, height = BR.Movers.ScreenRect(region)
    if not (left and bottom and width and height) then
        return top
    end
    local clear = left >= span.right
        or left + width <= span.left
        or bottom - span.gap >= top
        or bottom + height + span.gap <= top - span.height
    return clear and top or bottom - span.gap
end

---Move the bar down to the first place where it covers no box, name, coordinates or popup.
---@param frame Frame
local function PlaceBar(frame)
    local left, bottom, width, height = BR.Movers.ScreenRect(frame)
    local _, screenBottom, _, screenHeight = BR.Movers.ScreenRect(UIParent)
    if not (left and bottom and width and height and screenBottom and screenHeight) then
        return
    end
    local boxes = BR.Movers.GetBoxes()
    for _, box in pairs(boxes) do
        -- During a drag the bar stays, so that it does not jump under the cursor.
        if box.isDragging then
            return
        end
    end

    local scale = frame:GetEffectiveScale()
    local screenTop = screenBottom + screenHeight
    local default = screenTop - TOP_OFFSET * scale
    span.left, span.right, span.height, span.gap = left, left + width, height, BOX_GAP * scale
    local popup = BR.Movers.GetShownPopup()
    local top = default
    -- Each move can bring the bar over another box, so the pass repeats until nothing overlaps.
    local previous
    repeat
        previous = top
        for _, box in pairs(boxes) do
            if box:IsVisible() then
                top = TopBelow(box, top)
                top = TopBelow(box.label, top)
                top = TopBelow(box.coordButton, top)
            end
        end
        if popup then
            top = TopBelow(popup, top)
        end
    until top == previous
    if top - height < screenBottom then
        top = default
    end
    if abs(top - (bottom + height)) > 0.5 then
        frame:SetPoint("TOP", 0, (top - screenTop) / scale)
    end
end

---@return Frame
local function CreateBar()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("TOP", 0, -TOP_OFFSET)
    frame:EnableMouse(true)
    BR.PaintSurface(BR.CreateSurface(frame), BR.Theme.menu)

    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", TEXT_INSET, 0)
    text:SetJustifyH("LEFT")
    text:SetText(L["Mover.DragHint"])
    BR.SetThemeTextColor(text, BR.Theme.text)
    local textWidth = math.ceil(text:GetStringWidth())
    if textWidth > MAX_TEXT_WIDTH then
        textWidth = MAX_TEXT_WIDTH
        text:SetWidth(textWidth)
    end

    local lock = BR.CreateButton(frame, L["Options.Lock"], function()
        BR.Display.SetFrameLocked(true)
    end, { title = L["Options.LockUnlock"], desc = L["Options.LockUnlock.Desc"] })
    lock:SetPoint("RIGHT", -BUTTON_INSET, 0)

    frame:SetSize(
        TEXT_INSET + textWidth + GAP + lock:GetWidth() + BUTTON_INSET,
        math.max(MIN_HEIGHT, math.ceil(text:GetStringHeight()) + 2 * BUTTON_INSET)
    )
    frame:SetScript("OnHide", function()
        BR.HideTooltipOf(lock)
    end)
    -- No single event covers every move of a box.
    frame:SetScript("OnUpdate", PlaceBar)
    BR.RegisterScaledFrame(frame)
    return frame
end

local function Update()
    local shown = not BR.Display.IsFrameLocked() and next(blockers) == nil
    if shown and not bar then
        bar = CreateBar()
    end
    if bar then
        bar:SetShown(shown)
    end
end

---Keep the bar hidden while another surface needs the screen or offers Lock itself.
---@param blocker MoveBarBlocker
---@param blocked boolean
local function SetBlocked(blocker, blocked)
    blockers[blocker] = blocked or nil
    Update()
end

BR.CallbackRegistry:RegisterCallback("FrameLockChanged", Update)
BR.CallbackRegistry:RegisterCallback("OptionsShownChanged", function(_, shown)
    SetBlocked("options", shown)
end)

BR.MoveBar = { SetBlocked = SetBlocked }
