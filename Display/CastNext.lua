local _, ns = ...
---@class BR
local BR = ns

-- The button that casts the next missing buff. It carries the action of the first icon on screen that
-- it can use, or of the icon that select mode marks. A keybinding presses it, or the macro
-- /click BuffRemindersNextButton. It acts on the up event, because a hold starts select mode instead.

local L = BR.L

local GetTime = GetTime
local Plain = BR.Secret.Plain
local CastNextKey = BR.CastNextKey
local SecureButtons = BR.SecureButtons
local CanRunNow = BR.ClickActions.CanRunNow
local CastSelect = BR.CastSelect
local CastNextHint = BR.CastNextHint
local CastMarker = BR.CastMarker

-- A repeated press after the last cast must not reach the normal action of the key.
local KEY_RELEASE_DELAY = 1
local MENU_CHECK_INTERVAL = 0.3
local HOLD_SECONDS = 0.3
-- An item has no global cooldown, so a second press uses it again before its aura arrives.
local ITEM_PAUSE = 3
-- A cast that keeps failing, for example with no line of sight, must not block the later icons.
local STUCK_PRESSES = 3
local STUCK_SECONDS = 3
local STUCK_PAUSE = 6
-- A longer gap between two presses starts a new count.
local RUN_GAP = 5

---@type CastButton?
local button

-- ============================================================================
-- CONTROLLER KEYS
-- ============================================================================
-- With the Gamepad UI on, the game hides a normal binding of a controller key behind its own
-- binding of that key. Only a priority override wins, so the button takes its keys while it has
-- a cast.

local keyOwner = CreateFrame("Frame")
---@type string? The overridden keys, nil when the button holds none
local heldKeys
-- The back button closes the options panel, so the cast leaves that key alone while the panel shows.
local isPanelShown = false
---@type FunctionContainer?
local menuTicker
---@type FunctionContainer? Runs while no icon has a use for the button
local releaseTimer

-- XXX: Only read from the binding manager. A callback registered on it taints the gamepad action bar.
---Whether the Gamepad UI is on and no gamepad menu uses the controller.
---@return boolean
local function IsGamepadInWorld()
    return BR.Client.IsGamepadUIOn() and GamepadSharedUtility.InputBindingManager:IsOnlyCoreBindingSetActive()
end

-- Out of combat only.
local function DropOverrides()
    if heldKeys then
        heldKeys = nil
        ClearOverrideBindings(keyOwner)
    end
end

local function CancelRelease()
    if releaseTimer then
        releaseTimer:Cancel()
        releaseTimer = nil
    end
end

-- Out of combat only.
local function ReleaseKeys()
    CancelRelease()
    if menuTicker then
        menuTicker:Cancel()
        menuTicker = nil
    end
    DropOverrides()
end

---Override the keys of the binding while no gamepad menu is open. Out of combat only.
local function HoldKeys()
    if not IsGamepadInWorld() then
        DropOverrides()
        return
    end
    local keys = CastNextKey.Keys()
    if isPanelShown then
        tDeleteItem(keys, BR.Gamepad.BACK_KEY)
    end
    local signature = table.concat(keys, " ")
    if signature == heldKeys then
        return
    end
    DropOverrides()
    if signature == "" then
        return
    end
    heldKeys = signature
    for _, key in ipairs(keys) do
        SetOverrideBindingClick(keyOwner, true, key, CastNextKey.BUTTON_NAME, "LeftButton")
    end
end

---A gamepad menu needs the keys that select mode holds. Out of combat only.
local function ExitSelectInMenu()
    if BR.Client.IsGamepadUIOn() and not IsGamepadInWorld() then
        CastSelect.Exit()
    end
end

---Hold the keys, and follow the gamepad menus until ReleaseKeys. Out of combat only.
local function StartHoldingKeys()
    HoldKeys()
    if not menuTicker and BR.Client.IsGamepadUIOn() then
        menuTicker = C_Timer.NewTicker(MENU_CHECK_INTERVAL, function()
            ExitSelectInMenu()
            HoldKeys()
        end)
    end
end

-- ============================================================================
-- PAUSED ICONS
-- ============================================================================

---@type table<string, number> Buff key -> GetTime() at which the button can use the icon again
local pausedUntil = {}

---The run of presses on one action.
---@class PressRun
---@field key? string
---@field unit? string
---@field spellID? number
---@field start number
---@field last number Time of the last press
---@field count integer
local run = { start = 0, last = 0, count = 0 }

---The extra icons of a buff share the pause of its main icon.
---@param frame BuffFrame
---@return string
local function PauseKey(frame)
    return (frame.isExtraFrame and frame.mainFrame or frame).key
end

---@param key string
---@param seconds number
local function Pause(key, seconds)
    pausedUntil[key] = GetTime() + seconds
    C_Timer.After(seconds, function()
        SecureButtons.ScheduleSecureSync("castNext")
    end)
end

---@param key string
---@return boolean
local function IsPaused(key)
    local untilTime = pausedUntil[key]
    if not untilTime then
        return false
    end
    if GetTime() >= untilTime then
        pausedUntil[key] = nil
        return false
    end
    return true
end

---@param key string
---@param action BRSecureAction
local function CountPress(key, action)
    if action.itemID or action.pausesCastNext then
        Pause(key, ITEM_PAUSE)
        return
    end
    local now = GetTime()
    local isSameAction = run.key == key and run.unit == action.unit and run.spellID == action.spellID
    if not isSameAction or now - run.last > RUN_GAP then
        run.key, run.unit, run.spellID, run.start, run.count = key, action.unit, action.spellID, now, 0
    end
    run.count, run.last = run.count + 1, now
    if run.count >= STUCK_PRESSES and now - run.start >= STUCK_SECONDS and not Plain((UnitCastingInfo("player"))) then
        run.key = nil
        Pause(key, STUCK_PAUSE)
    end
end

-- ============================================================================
-- BUTTON
-- ============================================================================

---@param frame BuffFrame
---@param action BRSecureAction
---@return boolean
local function CanPress(frame, action)
    return not IsPaused(PauseKey(frame)) and CanRunNow(frame.key, action)
end

---Whether the action waits until the player stops.
---@param action BRSecureAction?
---@return boolean
local function IsMovementBlocked(action)
    return action ~= nil and action.needsStandstill == true and BR.GameContext.IsMoving()
end

---@return BuffFrame? frame
---@return BRSecureAction? action
local function FindNext()
    if BR.GameContext.Eating.IsEating() then
        return nil
    end
    for _, groupId in ipairs(BR.Groups.Ids()) do
        for _, frame in ipairs(BR.Display.ShownFrames(groupId)) do
            local action = SecureButtons.LiveAction(frame)
            -- A chat request does not clear its icon, so a tap would send it again.
            if action and not action.chatKey and CanPress(frame, action) then
                return frame, action
            end
        end
    end
    return nil
end

-- Out of combat only.
local function ClearAction()
    if button then
        SecureButtons.ApplyAction(button, SecureButtons.NO_ACTION)
    end
end

-- A hold can choose an icon that a tap does not cast.
local canHold = false
-- A start or a stop of movement changes the action of the button.
local followsMovement = false

---Take the action off the button until the next Update, and release the keys a moment later. Out of
---combat only.
local function Clear()
    canHold = false
    followsMovement = false
    CastMarker.Hide()
    CastSelect.Exit()
    ClearAction()
    if menuTicker and not releaseTimer then
        releaseTimer = C_Timer.NewTimer(KEY_RELEASE_DELAY, ReleaseKeys)
    end
end

local Update

---@type FunctionContainer? Runs while a press can still become a hold
local holdTimer
---@type KeyDevice? The device of the last press
local pressedDevice
-- The key that started select mode is still down, and its up event must not cast.
local isEntering = false

local function CancelHold()
    if holdTimer then
        holdTimer:Cancel()
        holdTimer = nil
    end
end

---@param self CastButton
---@param mouseButton string
local function OnDown(self, mouseButton)
    if mouseButton == CastSelect.CAST_BUTTON then
        return
    end
    CancelHold()
    pressedDevice = CastNextKey.PressedDevice() or pressedDevice
    -- The up event of the hold got lost.
    if isEntering then
        isEntering = false
        Update()
    end
    -- With nothing else to choose, a slow press still casts on release.
    if CastSelect.IsOn() or not canHold then
        return
    end
    CastMarker.Fill(HOLD_SECONDS)
    holdTimer = C_Timer.NewTimer(HOLD_SECONDS, function()
        holdTimer = nil
        local key = CastNextKey.DeviceKey(pressedDevice)
        if CastSelect.Enter(self._br_hostFrame, key ~= nil and CastNextKey.IsGamepadKey(key)) then
            isEntering = true
            CastNextHint.End()
            Update()
        end
    end)
end

---@param self CastButton
---@param mouseButton string
local function OnUp(self, mouseButton)
    -- The key that started select mode can still be down while the cast key goes up.
    local isBoundKey = mouseButton ~= CastSelect.CAST_BUTTON
    if isBoundKey then
        CancelHold()
        CastMarker.Drain()
    end
    if InCombatLockdown() then
        return
    end
    if isBoundKey and not isEntering then
        CastNextHint.Dismiss()
    end
    if isEntering then
        isEntering = not isBoundKey
    elseif self._br_action_type ~= "none" then
        CountPress(PauseKey(self._br_hostFrame), self._br_action)
    end
    Update()
end

---@return CastButton
local function CreateCastButton()
    local btn = CreateFrame("Button", CastNextKey.BUTTON_NAME, UIParent, "SecureActionButtonTemplate") --[[@as CastButton]]
    btn:RegisterForClicks("AnyDown", "AnyUp")
    btn:SetAttribute("useOnKeyDown", false)
    btn:SetScript("PreClick", SecureButtons.PrepareCast)
    btn:SetScript("PostClick", function(self, mouseButton, down)
        SecureButtons.FinishCast(self, mouseButton, down)
        if down then
            OnDown(self, mouseButton)
        else
            OnUp(self, mouseButton)
        end
    end)
    return btn
end

---Whether a press on the selected icon can run now.
---@param target SelectTarget
---@return boolean
local function CanCastSelected(target)
    local action, overlay = target.action, target.frame.clickOverlay
    if not action or not CanPress(target.frame, action) or IsMovementBlocked(action) then
        return false
    end
    return not (action.chatKey and overlay and SecureButtons.IsRequestLocked(overlay))
end

---@param frame BuffFrame
---@param action? BRSecureAction nil when a press casts nothing
local function Wire(frame, action)
    CancelRelease()
    button = button or CreateCastButton()
    button._br_hostFrame = frame
    SecureButtons.ApplyAction(button, action or SecureButtons.NO_ACTION)
    StartHoldingKeys()
end

local suggested = false

-- One message for each login or reload, when the button would have its first use.
local function SuggestKey()
    if not suggested and BR.Client.IsGamepadUIOn() and not CastNextKey.KeyOf("gamepad") then
        suggested = true
        print("|cff00ccffBuffReminders:|r " .. L["Display.BindController"])
    end
end

---Whether only a hold has a use for the icon: a chat request, or an alternative in its row.
---@param target SelectTarget
---@return boolean
local function NeedsHold(target)
    if target.action and target.action.chatKey then
        return true
    end
    return SecureButtons.HasRowChoice(target.frame)
        and not IsPaused(PauseKey(target.frame))
        and not BR.GameContext.Eating.IsEating()
end

---Give the button the action of the selected icon, else of the next icon. Out of combat only.
Update = function()
    ExitSelectInMenu()
    local target = CastSelect.Current()
    if target then
        local canCast = CanCastSelected(target)
        followsMovement = target.action ~= nil and target.action.needsStandstill == true
        Wire(target.frame, canCast and not isEntering and target.action or nil)
        CastSelect.ShowLegend(canCast)
        CastMarker.Show(
            target.region,
            target.frame.buffCategory,
            CastSelect.CastKey(),
            "select",
            IsMovementBlocked(target.action)
        )
        return
    end
    local frame, action = FindNext()
    if frame and action then
        local isBlocked = IsMovementBlocked(action)
        followsMovement = action.needsStandstill == true
        Wire(frame, not isEntering and not isBlocked and action or nil)
        canHold = CastSelect.HasChoice(frame)
        CastMarker.Show(
            frame,
            frame.buffCategory,
            CastNextKey.DeviceKey(pressedDevice),
            canHold and "tapOrHold" or "tap",
            isBlocked
        )
        SuggestKey()
        return
    end
    local selectable = CastSelect.FindFrame(NeedsHold)
    if not selectable then
        Clear()
        return
    end
    -- A tap has nothing to cast, but a hold can still select, for example a chat request.
    Wire(selectable, nil)
    followsMovement = false
    canHold = true
    CastMarker.Show(selectable, selectable.buffCategory, CastNextKey.DeviceKey(pressedDevice), "hold", false)
end

---Like Clear, but release the keys at once, for the start of combat before the lockdown.
local function Stop()
    CancelHold()
    isEntering = false
    Clear()
    ReleaseKeys()
end

BR.CallbackRegistry:RegisterCallback("OptionsShownChanged", function(_, shown)
    isPanelShown = shown
    if heldKeys and not InCombatLockdown() then
        CastSelect.Exit()
        HoldKeys()
    end
end)

local events = CreateFrame("Frame")
BR.Client.RegisterEvent(events, "UPDATE_BINDINGS")
BR.Client.RegisterEvent(events, "INPUT_DEVICE_INTERFACE_TRANSITION")
events:SetScript("OnEvent", function(_, event)
    -- Select mode holds the keys of the device that started it.
    if event == "INPUT_DEVICE_INTERFACE_TRANSITION" then
        CastSelect.Exit()
        pressedDevice = nil
    end
    SecureButtons.ScheduleSecureSync("castNext")
end)

local function OnMovementChanged()
    if followsMovement and not InCombatLockdown() then
        Update()
    end
end

BR.Scheduler.AddEventListener({
    PLAYER_REGEN_DISABLED = Stop,
    PLAYER_STARTED_MOVING = OnMovementChanged,
    PLAYER_STOPPED_MOVING = OnMovementChanged,
})

BR.CastNext = {
    Update = Update,
    Clear = Clear,
}
