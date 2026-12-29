local _, ns = ...
---@class BR
local BR = ns

-- The key on the edge of the icon that the next press uses. A bar under the key shows that a hold does
-- something too, and it fills while the key is down.

local L = BR.L
local CastNextHint = BR.CastNextHint

local BUTTON_ART_SIZE = 24
local WORD_GAP = 4
-- Pulls the marker over the border and the edge of the art.
local MARKER_OVERLAP = 6
local DIMMED_ALPHA = 0.4

---@alias MarkerPress
---| "tap" A tap casts, and a hold does nothing else
---| "tapOrHold" A hold can choose another icon
---| "hold" Only a hold does something
---| "select" The key casts the icon that select mode marks

---@class CastNextMarker : Frame
---@field word FontString
---@field face KeyFace
---@field bar HoldBar
---@field host? BuffFrame|SubIconButton

---@type CastNextMarker?
local marker

local TEXT_COLOR = BR.Theme.callout.dark.text

local CastMarker = {}

---The font of a key on the game screen.
---@param text FontString
function CastMarker.ApplyFont(text)
    BR.DisplayFonts.Apply(text, 12, "")
end

---@return CastNextMarker
local function CreateMarker()
    local frame = CreateFrame("Frame", nil, UIParent) --[[@as CastNextMarker]]
    frame:EnableMouse(false)
    frame.word = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.word:SetPoint("LEFT")
    frame.face = BR.Components.KeyFace(frame, {
        artSize = BUTTON_ART_SIZE,
        tab = BR.Theme.keyTab,
        textColor = TEXT_COLOR,
        applyFont = CastMarker.ApplyFont,
    })
    frame.face:SetPoint("RIGHT")
    -- Under the face, so that both dim together.
    frame.bar = BR.Components.HoldBar(frame.face)
    return frame
end

function CastMarker.Hide()
    if marker then
        marker:Hide()
        marker.bar:Empty()
        marker.host = nil
    end
end

---@param frame BuffFrame|SubIconButton
---@param category CategoryName
---@param key string?
---@param press MarkerPress
---@param dimmed boolean Dims the key and its bar, and keeps the first-use hint readable
function CastMarker.Show(frame, category, key, press, dimmed)
    if not key or (press ~= "select" and not BR.profile.showCastKey) then
        CastMarker.Hide()
        return
    end
    marker = marker or CreateMarker()
    marker:SetParent(frame.labelHost)
    local face, bar, word = marker.face, marker.bar, marker.word
    face:SetKeys({ key })
    face:SetAlpha(dimmed and DIMMED_ALPHA or 1)
    local width = face:GetWidth()
    word:SetShown(press == "hold")
    if press == "hold" then
        BR.DisplayFonts.Apply(word, 12, "OUTLINE")
        BR.SetThemeTextColor(word, TEXT_COLOR)
        word:SetText(L["KeyPrompt.Hold"])
        width = width + WORD_GAP + math.ceil(word:GetStringWidth())
    end
    marker:SetSize(width, face:GetHeight())

    local isPad = BR.CastNextKey.IsGamepadKey(key)
    if marker.host ~= frame then
        marker.host = frame
        bar:Empty()
    end
    BR.Components.PlaceHoldBar(bar, face)
    -- A keyboard player can click an icon, so the bar shows only during a press.
    bar:SetQuiet(not isPad)
    local hasBar = press == "tapOrHold" or press == "hold"
    bar:SetShown(hasBar)
    if not hasBar then
        bar:Empty()
    end

    local above, below = frame._br_labelsAbove or 0, frame._br_labelsBelow or 0
    local isBelow = BR.TextPositions.RowCovers(category, "ABOVE_C")
    if isBelow then
        BR.TextAnchors.Apply(marker, frame, "BELOW_C", 0, below > 0 and -below or MARKER_OVERLAP)
    else
        BR.TextAnchors.Apply(marker, frame, "ABOVE_C", 0, above > 0 and above or -MARKER_OVERLAP)
    end
    marker:Show()
    if press == "tapOrHold" and isPad then
        CastNextHint.Show(marker, frame, isBelow, key)
    else
        CastNextHint.Hide()
    end
end

---Start to fill the bar.
---@param seconds number
function CastMarker.Fill(seconds)
    if marker then
        marker.bar:Fill(seconds)
    end
end

function CastMarker.Drain()
    if marker then
        marker.bar:Drain()
    end
end

BR.CastMarker = CastMarker
