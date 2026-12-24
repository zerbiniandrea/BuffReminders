local _, ns = ...
---@class BR
local BR = ns

-- The first-use hint of the hold: a bubble at the marker that names the tap and the hold. Only a
-- controller gets it, because a keyboard player can click an icon. A controller has no cursor on the game
-- screen, so a press closes the bubble, and it has no close button.

local L = BR.L
local Hints = BR.Hints

local ART_SIZE = 18
-- The room that the bubble needs on its side of the marker.
local ROOM = 70
local BAR_ROOM = 8

---@type table<"above"|"below", Callout>
local callouts = {}
---@type boolean? One session counts as one show. nil: not asked yet
local isGranted
local hasEnded = false

local CastNextHint = {}

function CastNextHint.Hide()
    for _, callout in pairs(callouts) do
        callout:Hide()
    end
end

---Close the hint for this session. A press before its first show has no effect.
function CastNextHint.Dismiss()
    if isGranted then
        isGranted = false
        CastNextHint.Hide()
    end
end

---End the hint for good: the player used the hold.
function CastNextHint.End()
    if not hasEnded then
        hasEnded = true
        Hints.End("hold")
    end
    isGranted = false
    CastNextHint.Hide()
end

---@param side "above"|"below"
---@param marker Frame
---@return Callout
local function GetCallout(side, marker)
    local callout = callouts[side]
    if not callout then
        callout = BR.Components.Callout(marker, {
            look = "dark",
            text = "",
            pointsDown = side == "above",
        })
        callouts[side] = callout
    end
    return callout
end

---@param marker Frame
---@param host BuffFrame|SubIconButton The icon under the marker
---@param isBelow boolean The marker sits on the bottom edge of the icon
---@param key string A controller button
function CastNextHint.Show(marker, host, isBelow, key)
    if isGranted == nil then
        isGranted = Hints.Take("hold")
    end
    if not isGranted then
        return
    end
    local _, bottom, _, height = marker:GetScaledRect()
    local top = (bottom or 0) + (height or 0)
    local room = ROOM * marker:GetEffectiveScale()
    local screenTop = UIParent:GetHeight() * UIParent:GetEffectiveScale()
    local side = isBelow and "below" or "above"
    if side == "above" and top + room > screenTop then
        side = "below"
    elseif side == "below" and (bottom or 0) < room then
        side = "above"
    end
    local art = BR.Components.KeyLabel(key, ART_SIZE)
    local callout = GetCallout(side, marker)
    callout:SetText(
        ("%s %s %s\n%s %s %s"):format(
            L["KeyPrompt.Tap"],
            art,
            L["KeyPrompt.CastNext"],
            L["KeyPrompt.Hold"],
            art,
            L["KeyPrompt.Choose"]
        )
    )
    callout:ClearAllPoints()
    if side == "above" then
        callout:SetPoint("BOTTOM", isBelow and host or marker, "TOP", 0, isBelow and (host._br_labelsAbove or 0) or 0)
    elseif isBelow then
        callout:SetPoint("TOP", marker, "BOTTOM", 0, -BAR_ROOM)
    else
        callout:SetPoint("TOP", host, "BOTTOM", 0, -(host._br_labelsBelow or 0))
    end
    local other = callouts[side == "above" and "below" or "above"]
    if other then
        other:Hide()
    end
    callout:Show()
end

BR.CastNextHint = CastNextHint
