local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

local function SnoozeCommand()
    if BR.Reminders.CountSnoozes() > 0 then
        BR.Display.ClearSnoozes()
    else
        BR.Snooze("all", nil, L["Menu.AllReminders"])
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
        BR.Display.ToggleTestMode()
        BR.Components.RefreshAll()
    end,
    snooze = SnoozeCommand,
    lock = function()
        BR.Display.SetFrameLocked(true)
        BR.Components.RefreshAll()
        print("|cff00ccffBuffReminders:|r " .. L["Display.FramesLocked"])
    end,
    unlock = function()
        BR.Display.SetFrameLocked(false)
        BR.Components.RefreshAll()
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
    auras = function(msg)
        BR.Options.Dialogs.AuraPicker.Show(SlashArg(msg))
    end,
    shownew = function(msg)
        local WhatsNew = BR.Options.WhatsNew
        local arg = SlashArg(msg)
        local counts = WhatsNew.GetCohorts()
        local seen = BR.aceDB.global.seenVersions or {}
        local PREFIX = "|cff00ccffBuffReminders what's-new:|r "
        if arg == "all" then
            BR.aceDB.global.seenVersions = {}
            WhatsNew.Refresh()
            print(PREFIX .. "cleared every cohort - all tagged features will show as new (open options).")
        elseif arg then
            if counts[arg] then
                WhatsNew.Unsee(arg)
                print(PREFIX .. "un-acknowledged " .. arg .. " (" .. counts[arg] .. " item(s)) - open options to view.")
            else
                local known = {}
                for cohort in pairs(counts) do
                    known[#known + 1] = cohort
                end
                print(PREFIX .. "unknown cohort '" .. arg .. "'. Known: " .. table.concat(known, ", "))
            end
        else
            local any = false
            for cohort, n in pairs(counts) do
                any = true
                print(PREFIX .. cohort .. " - " .. n .. " item(s) - " .. (seen[cohort] and "seen" or "UNSEEN"))
            end
            print(PREFIX .. (any and "usage: /br shownew <cohort>|all" or "no cohorts registered."))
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
