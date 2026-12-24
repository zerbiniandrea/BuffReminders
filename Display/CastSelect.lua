local _, ns = ...
---@class BR
local BR = ns

-- Select mode: the player moves a ring over the icons and their alternatives, and casts the ringed one.
-- The arrow keys or the D-pad move it. The cast itself stays on the "cast next" button, because only
-- that button is secure. Out of combat only.

local SecureButtons = BR.SecureButtons
local LiveAction = SecureButtons.LiveAction

local NAV_NAME = "BuffRemindersSelectButton"

---@alias SelectCommand "left"|"right"|"up"|"down"|"exit"

---@class SelectKeys
---@field cast string
---@field exit string
---@field moveKeys string[]|"arrows" The keys that the legend shows for a move
---@field nav table<string, SelectCommand>

---@type SelectKeys
local PAD_KEYS = {
    cast = "PAD1",
    exit = "PAD2",
    moveKeys = { "PADDLEFT", "PADDRIGHT" },
    nav = { PADDLEFT = "left", PADDRIGHT = "right", PADDUP = "up", PADDDOWN = "down", PAD2 = "exit" },
}
---@type SelectKeys
local BOARD_KEYS = {
    cast = "ENTER",
    exit = "ESCAPE",
    moveKeys = "arrows",
    nav = { LEFT = "left", RIGHT = "right", UP = "up", DOWN = "down", ESCAPE = "exit" },
}

---@type table<SelectCommand, number[]>
local DIRECTIONS = { left = { -1, 0 }, right = { 1, 0 }, up = { 0, 1 }, down = { 0, -1 } }

---@class SelectTarget
---@field region BuffFrame|SubIconButton The icon that the ring marks
---@field frame BuffFrame The buff frame of the icon
---@field groupId string
---@field action? BRSecureAction nil when a press casts nothing

---@type SelectTarget?
local selected
-- The place of the selected icon, which its successor takes when the icon goes away.
local selectedIndex = 1
---@type SelectKeys?
local activeKeys

local keyOwner = CreateFrame("Frame")

---@type Frame?
local ring

---@param region BuffFrame|SubIconButton
local function ShowRing(region)
    if not ring then
        ring = CreateFrame("Frame", nil, UIParent)
        ring:EnableMouse(false)
        for inset = 0, 1 do
            BR.PaintRing(BR.CreateRing(ring, "OVERLAY", 0, inset, true), BR.Colors.Accent)
        end
    end
    ring:SetParent(region.labelHost)
    ring:SetFrameLevel(region.labelHost:GetFrameLevel() + 1)
    ring:ClearAllPoints()
    ring:SetPoint("TOPLEFT", region, -2, 2)
    ring:SetPoint("BOTTOMRIGHT", region, 2, -2)
    ring:Show()
end

---Every icon on screen that casts something or holds a row, in screen order, each with its open row.
---@return SelectTarget[]
local function Collect()
    local targets = {}
    for _, groupId in ipairs(BR.Groups.Ids()) do
        for _, frame in ipairs(BR.Display.ShownFrames(groupId)) do
            local action = LiveAction(frame)
            if frame:IsVisible() and (action or SecureButtons.HasRowChoice(frame)) then
                targets[#targets + 1] = { region = frame, frame = frame, groupId = groupId, action = action }
                for _, btn in ipairs(SecureButtons.OpenChoices(frame)) do
                    targets[#targets + 1] = { region = btn, frame = frame, groupId = groupId, action = btn._br_action }
                end
            end
        end
    end
    return targets
end

---@param targets SelectTarget[]
---@param region? Frame
---@return integer? index
local function IndexOf(targets, region)
    for i, target in ipairs(targets) do
        if target.region == region then
            return i
        end
    end
    return nil
end

---@param target SelectTarget
---@param index integer
local function Select(target, index)
    local old = selected
    selected, selectedIndex = target, index
    if not old or old.region ~= target.region then
        if old then
            SecureButtons.EndSelect(old.frame, old.region, old.frame == target.frame)
        end
        SecureButtons.BeginSelect(target.frame, target.region)
    end
    ShowRing(target.region)
end

---@param region Frame
---@return number x
---@return number y
local function Center(region)
    local left, bottom, width, height = region:GetScaledRect()
    return (left or 0) + (width or 0) / 2, (bottom or 0) + (height or 0) / 2
end

---Select the nearest icon in a direction. An icon off the axis counts as farther away.
---@param direction number[]
local function Move(direction)
    if not selected then
        return
    end
    local x, y = Center(selected.region)
    local best, bestIndex, bestScore
    for i, target in ipairs(Collect()) do
        if target.region ~= selected.region then
            local tx, ty = Center(target.region)
            local dx, dy = tx - x, ty - y
            local along = dx * direction[1] + dy * direction[2]
            local across = math.abs(dx * direction[2]) + math.abs(dy * direction[1])
            if along > 1 then
                local score = along + 2 * across
                if not bestScore or score < bestScore then
                    best, bestIndex, bestScore = target, i, score
                end
            end
        end
    end
    if best then
        Select(best, bestIndex)
        SecureButtons.ScheduleSecureSync("castNext")
    end
end

local CastSelect = {}

-- The mouse button of a press on the cast key of select mode, which tells it from the bound key.
CastSelect.CAST_BUTTON = "MiddleButton"

---@param isMatch fun(target: SelectTarget): boolean
---@return BuffFrame? frame The icon of the first target that matches
function CastSelect.FindFrame(isMatch)
    for _, target in ipairs(Collect()) do
        if isMatch(target) then
            return target.frame
        end
    end
    return nil
end

---@param frame BuffFrame The icon that a tap casts
---@return boolean hasChoice A hold can mark another icon
function CastSelect.HasChoice(frame)
    return SecureButtons.HasRowChoice(frame)
        or CastSelect.FindFrame(function(target)
            return target.region ~= frame
        end) ~= nil
end

---@return boolean
function CastSelect.IsOn()
    return selected ~= nil
end

---Out of combat only.
function CastSelect.Exit()
    if not selected then
        return
    end
    local old = selected
    selected, activeKeys = nil, nil
    if ring then
        ring:Hide()
    end
    BR.CastLegend.Hide()
    SecureButtons.EndSelect(old.frame, old.region, false)
    ClearOverrideBindings(keyOwner)
    SecureButtons.ScheduleSecureSync("castNext")
end

---@type Button?
local navButton

---Start on an icon, or on the first one. Out of combat only.
---@param frame? BuffFrame
---@param gamepad boolean The player holds a controller button
---@return boolean entered false when no icon can be selected
function CastSelect.Enter(frame, gamepad)
    local targets = Collect()
    if #targets == 0 then
        return false
    end
    local start = IndexOf(targets, frame) or 1
    if not navButton then
        navButton = CreateFrame("Button", NAV_NAME, UIParent)
        navButton:RegisterForClicks("AnyDown")
        navButton:SetScript("OnClick", function(_, command)
            if command == "exit" then
                CastSelect.Exit()
            else
                Move(DIRECTIONS[command])
            end
        end)
    end
    local keys = gamepad and PAD_KEYS or BOARD_KEYS
    activeKeys = keys
    SetOverrideBindingClick(keyOwner, true, keys.cast, BR.CastNextKey.BUTTON_NAME, CastSelect.CAST_BUTTON)
    for key, command in pairs(keys.nav) do
        SetOverrideBindingClick(keyOwner, true, key, NAV_NAME, command)
    end
    Select(targets[start], start)
    return true
end

---The selected icon with its current action. When the icon is gone, the next one takes its place.
---When no icon is left, select mode ends.
---@return SelectTarget?
function CastSelect.Current()
    if not selected then
        return nil
    end
    local targets = Collect()
    if #targets == 0 then
        CastSelect.Exit()
        return nil
    end
    local index = IndexOf(targets, selected.region) or math.min(selectedIndex, #targets)
    Select(targets[index], index)
    return selected
end

---@param canCast boolean A press on the selected icon can run now
function CastSelect.ShowLegend(canCast)
    if selected and activeKeys then
        BR.CastLegend.Show(Collect(), selected, activeKeys, canCast)
    end
end

---@return string? key The key that casts the selected icon
function CastSelect.CastKey()
    return activeKeys and activeKeys.cast
end

BR.CastSelect = CastSelect
