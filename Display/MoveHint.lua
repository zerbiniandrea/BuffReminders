local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- MOVE HINT
-- ============================================================================
-- After a first install, the frames start unlocked, and a callout under the box of Main tells the
-- player to drag it. That player did not ask for the unlock, so combat locks the frames again.

local L = BR.L
local Groups = BR.Groups
local Hints = BR.Hints

local LOGIN_DELAY = 1 -- seconds
local WIDTH = 300
-- The coordinate button of the box sits between the box and the callout.
local COORD_BUTTON_ROOM = 26

local callout ---@type Frame?

local function Finish()
    BR.Display.SetFrameLocked(true)
    print("|cff00ccffBuffReminders:|r " .. L["Display.LoginFirstInstall"])
end

local function Start()
    if BR.GameContext.IsInCombat() or not Groups.Get(Groups.MAIN).enabled or not Hints.Take("move") then
        return
    end
    BR.Display.SetFrameLocked(false)
    local mover = BR.Movers.GetMoverFrames()[Groups.MAIN]
    if not callout then
        local brand = BR.Theme.headerBrand
        callout = BR.Components.Callout(mover, {
            look = "dark",
            title = BR.ColorCode(brand[1]) .. "Buff|r" .. BR.ColorCode(brand[2]) .. "Reminders|r",
            text = L["Hint.Move"] .. "\n\n" .. BR.ColorCode(BR.Theme.tooltip.desc) .. L["Hint.Move.Later"] .. "|r",
            width = WIDTH,
            actions = {
                {
                    label = L["Display.OpenOptions"],
                    onClick = function()
                        BR.CallbackRegistry:TriggerEvent("OptionsRequested")
                        Hints.End("move")
                        callout:Hide()
                    end,
                },
                { label = L["Options.Lock"], onClick = Finish },
            },
        })
        callout:SetPoint("TOP", mover, "BOTTOM", 0, -COORD_BUTTON_ROOM)
        -- The callout has its own Lock button.
        callout:HookScript("OnShow", function()
            BR.MoveBar.SetBlocked("moveHint", true)
        end)
        callout:HookScript("OnHide", function()
            BR.MoveBar.SetBlocked("moveHint", false)
        end)
    end
    callout:Show()
end

BR.CallbackRegistry:RegisterCallback("FrameLockChanged", function(_, locked)
    if locked and callout and callout:IsShown() then
        callout:Hide()
        Hints.End("move")
    end
end)

BR.CallbackRegistry:RegisterCallback("GroupsChanged", function(_, groupId, key)
    if callout and callout:IsShown() and groupId == Groups.MAIN and key == "position" then
        Hints.End("move")
    end
end)

local events = CreateFrame("Frame")
BR.Client.RegisterEvent(events, "PLAYER_ENTERING_WORLD")
BR.Client.RegisterEvent(events, "PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        C_Timer.After(LOGIN_DELAY, Start)
    elseif callout and callout:IsShown() then
        -- Hidden before the lock, so that the lock does not end the hint.
        callout:Hide()
        BR.Display.SetFrameLocked(true)
    end
end)
