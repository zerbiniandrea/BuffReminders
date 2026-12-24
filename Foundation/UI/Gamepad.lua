local _, ns = ...
---@class BR
local BR = ns

-- Puts a window of the addon under the cursor of the Gamepad UI, which only WoW Forever has.

---@class Gamepad
local Gamepad = { BACK_KEY = "PAD2" }

---Let the controller move through a window while it shows. The Gamepad UI takes no call from an addon in
---combat, so the window closes when combat starts. Show it only out of combat.
---@param window Frame It holds no scroll frame, because the Gamepad UI finds no position for a control in one
---@param start Frame The control that has the cursor when the window opens
---@param ignored Frame The cursor stops on neither this frame nor its children
function Gamepad.Follow(window, start, ignored)
    local isAnnounced = false

    -- XXX: Only these functions of the Gamepad UI take a call from an addon. Any other write into it taints
    -- the gamepad action bar.
    local function Announce()
        if isAnnounced or not window:IsVisible() or not BR.Client.IsGamepadUIOn() then
            return
        end
        isAnnounced = true
        SmartNavigation_MarkFrameIgnored(ignored)
        GamepadMode.FrameControlsManager:FrameShown(window)
        SmartNavigation:SetTargetButtonForFrame(window, start)
    end

    ---@diagnostic disable-next-line: inject-field
    window.SmartNavigationCloseHandler = function()
        window:Hide()
        return true
    end
    window:HookScript("OnShow", function()
        -- The controls have their positions only on the next frame.
        C_Timer.After(0, Announce)
    end)
    window:HookScript("OnHide", function()
        if isAnnounced then
            isAnnounced = false
            GamepadMode.FrameControlsManager:FrameHidden(window)
        end
    end)

    local events = CreateFrame("Frame")
    BR.Client.RegisterEvent(events, "INPUT_DEVICE_INTERFACE_TRANSITION")
    BR.Client.RegisterEvent(events, "PLAYER_REGEN_DISABLED")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            -- This event fires before the lockdown.
            window:Hide()
            return
        end
        -- The Gamepad UI forgets its windows when it turns off. It sets itself up inside this event.
        isAnnounced = false
        C_Timer.After(0, Announce)
    end)
end

---Let the back button of the controller close a window that the cursor does not follow. A popup over the
---window closes first. Call it for one window only.
---@param window Frame
---@param onChange fun(isBound: boolean) Runs when the back button starts or stops to close the window
function Gamepad.CloseOnBack(window, onChange)
    local BUTTON_NAME = "BuffRemindersBackButton"
    local button = CreateFrame("Button", BUTTON_NAME, window)
    -- The game acts on the press too. A click on the release would follow a press that closed something else.
    button:RegisterForClicks("AnyDown")
    button:SetScript("OnClick", function()
        if not BR.CloseTopPopup() then
            window:Hide()
        end
    end)

    local isBound = false
    ---@param wanted boolean
    local function SetBound(wanted)
        if wanted == isBound or InCombatLockdown() then
            return
        end
        isBound = wanted
        if wanted then
            -- The Gamepad UI hides a normal binding of a controller key, so only a priority override works.
            SetOverrideBindingClick(button, true, Gamepad.BACK_KEY, BUTTON_NAME)
        else
            ClearOverrideBindings(button)
        end
        onChange(wanted)
    end
    local function Update()
        SetBound(window:IsVisible() and BR.Client.IsGamepadUIOn())
    end
    window:HookScript("OnShow", Update)
    window:HookScript("OnHide", Update)

    local events = CreateFrame("Frame")
    BR.Client.RegisterEvent(events, "INPUT_DEVICE_INTERFACE_TRANSITION")
    BR.Client.RegisterEvent(events, "PLAYER_REGEN_DISABLED")
    BR.Client.RegisterEvent(events, "PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            -- A fight needs the button back, and no override can change after the lockdown starts.
            SetBound(false)
        else
            C_Timer.After(0, Update)
        end
    end)
end

BR.Gamepad = Gamepad
