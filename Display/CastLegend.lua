local _, ns = ...
---@class BR
local BR = ns

-- The strip of select mode. It names the keys that the mode takes from the game.

local L = BR.L
local Components = BR.Components

local HEIGHT, PAD, PROMPT_GAP, BOX_GAP = 26, 9, 12, 8
-- The part of the marker that stands out over the icon.
local MARKER_ROOM = 20
local TOKENS = BR.Theme.callout.dark

---@class CastLegendFrame : Frame
---@field move KeyPrompt
---@field cast KeyPrompt
---@field close KeyPrompt

---@type CastLegendFrame?
local legend

-- The box around the icons of the marked group, in screen units. It only grows, so an opened row does
-- not make the strip jump back.
---@class LegendBox
---@field groupId? string
---@field left number
---@field right number
---@field bottom number
---@field top number
local box = { left = 0, right = 0, bottom = 0, top = 0 }

---@return CastLegendFrame
local function CreateLegend()
    local frame = CreateFrame("Frame", nil, UIParent) --[[@as CastLegendFrame]]
    frame:SetFrameStrata("HIGH")
    frame:SetHeight(HEIGHT)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(false)
    BR.PaintSurface(BR.CreateSurface(frame), BR.Theme.keyTab)
    ---@param name string
    ---@return KeyPrompt
    local function CreatePrompt(name)
        return Components.KeyPrompt(frame, {
            name = name,
            artSize = 20,
            tab = BR.Theme.keyTab,
            textColor = TOKENS.text,
            applyFont = BR.CastMarker.ApplyFont,
        })
    end
    frame.move = CreatePrompt(L["KeyPrompt.Move"])
    frame.cast = CreatePrompt(L["KeyPrompt.Cast"])
    frame.close = CreatePrompt(L["Dialog.Close"])
    return frame
end

---@param targets SelectTarget[]
---@param groupId string
local function GrowBox(targets, groupId)
    if box.groupId ~= groupId then
        box.groupId = groupId
        box.left, box.right, box.bottom, box.top = math.huge, -math.huge, math.huge, -math.huge
    end
    for _, target in ipairs(targets) do
        local left, bottom, width, height = target.region:GetScaledRect()
        if target.groupId == groupId and left then
            local scale = target.region:GetEffectiveScale()
            local above = math.max(target.region._br_labelsAbove or 0, MARKER_ROOM) * scale
            local below = math.max(target.region._br_labelsBelow or 0, MARKER_ROOM) * scale
            box.left, box.right = math.min(box.left, left), math.max(box.right, left + width)
            box.bottom, box.top = math.min(box.bottom, bottom - below), math.max(box.top, bottom + height + above)
        end
    end
end

local CastLegend = {}

---@param targets SelectTarget[]
---@param selected SelectTarget
---@param keys SelectKeys
---@param canCast boolean
function CastLegend.Show(targets, selected, keys, canCast)
    legend = legend or CreateLegend()
    local moveKeys = keys.moveKeys
    if type(moveKeys) == "string" then
        legend.move:SetWord(L["KeyPrompt.Arrows"])
    else
        legend.move:SetKeys(moveKeys)
    end
    legend.cast:SetKeys({ keys.cast })
    legend.close:SetKeys({ keys.exit })
    local action = selected.action
    legend.cast:SetName(action and action.chatKey and L["KeyPrompt.Ask"] or L["KeyPrompt.Cast"], not canCast)

    legend.move:SetShown(#targets > 1)
    local x = PAD
    for _, prompt in ipairs({ legend.move, legend.cast, legend.close }) do
        if prompt:IsShown() then
            prompt:SetPoint("LEFT", x, 0)
            x = x + prompt:GetWidth() + PROMPT_GAP
        end
    end
    legend:SetWidth(x - PROMPT_GAP + PAD)

    GrowBox(targets, selected.groupId)
    if box.top < box.bottom then
        legend:Hide()
        return
    end
    local scale = legend:GetEffectiveScale()
    local center, top, bottom = (box.left + box.right) / 2 / scale, box.top / scale, box.bottom / scale
    legend:ClearAllPoints()
    if top + BOX_GAP + HEIGHT <= UIParent:GetHeight() then
        legend:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", center, top + BOX_GAP)
    else
        legend:SetPoint("TOP", UIParent, "BOTTOMLEFT", center, bottom - BOX_GAP)
    end
    legend:Show()
end

function CastLegend.Hide()
    box.groupId = nil
    if legend then
        legend:Hide()
    end
end

BR.CastLegend = CastLegend
