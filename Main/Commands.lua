local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

local function SnoozeCommand()
    if BR.Snoozes.Count() > 0 then
        BR.Display.ClearSnoozes()
    else
        BR.Display.Snooze("all", nil, L["Menu.AllReminders"])
    end
end

---The first argument after the command word.
---@param msg string
---@return string?
local function SlashArg(msg)
    return msg:match("^%S+%s+(%S+)")
end

---@type table<string, fun(msg: string)>
local SLASH_COMMANDS = {
    test = function()
        BR.TestMode.Toggle()
        BR.Components.RefreshAll()
    end,
    snooze = SnoozeCommand,
    lock = function()
        BR.Display.SetFrameLocked(true)
        print("|cff00ccffBuffReminders:|r " .. L["Display.FramesLocked"])
    end,
    unlock = function()
        BR.Display.SetFrameLocked(false)
        print("|cff00ccffBuffReminders:|r " .. L["Display.FramesUnlocked"])
    end,
    minimap = function()
        BR.aceDB.global.minimap.hide = not BR.aceDB.global.minimap.hide
        if BR.MinimapButton then
            if BR.aceDB.global.minimap.hide then
                BR.MinimapButton.Icon:Hide("BuffReminders")
                print("|cff00ccffBuffReminders:|r " .. L["Display.MinimapHidden"])
            else
                BR.MinimapButton.Icon:Show("BuffReminders")
                print("|cff00ccffBuffReminders:|r " .. L["Display.MinimapShown"])
            end
        end
        BR.Components.RefreshAll()
    end,
    runedebug = function()
        BR.Display.PrintRuneDebug()
    end,
    secretdebug = function(msg)
        BR.Display.PrintSecretDebug(SlashArg(msg))
    end,
    spelldebug = function()
        BR.Display.ShowSpellDebug()
    end,
    clickdebug = function()
        BR.Display.ShowClickDebug()
    end,
    debug = function()
        BR.CastDebug.Toggle()
    end,
    auras = function(msg)
        BR.Options.Dialogs.AuraPicker.Show(SlashArg(msg))
    end,
    shownew = function(msg)
        local WhatsNew = BR.Options.WhatsNew
        local arg = SlashArg(msg)
        local PREFIX = "|cff00ccffBuffReminders what's-new:|r "
        if arg == "all" then
            WhatsNew.Reset()
            print(PREFIX .. "restarted every tag - open options to view.")
        elseif arg == "hints" then
            BR.Hints.Start()
            print(PREFIX .. "restarted the first-use hints - reload to view.")
        elseif arg then
            if WhatsNew.Reset(arg) then
                print(PREFIX .. "restarted " .. arg .. " - open options to view.")
            else
                print(PREFIX .. "unknown tag '" .. arg .. "'.")
            end
        else
            local any = false
            for id, state in pairs(WhatsNew.GetStates()) do
                any = true
                print(PREFIX .. id .. " - " .. state)
            end
            print(PREFIX .. (any and "usage: /br shownew <tag>|all|hints" or "no tags registered."))
        end
    end,
}

---@param msg string
local function SlashHandler(msg)
    local command = SLASH_COMMANDS[(msg:match("^(%S*)") or ""):lower()]
    if command then
        command(msg)
    else
        BR.Options.Toggle()
    end
end

SLASH_BUFFREMINDERS1 = "/br"
SLASH_BUFFREMINDERS2 = "/buffreminders"
SlashCmdList["BUFFREMINDERS"] = SlashHandler
