local addonName, ns = ...
---@class BR
local BR = ns

local L = BR.L

-- ============================================================================
-- ADDON BOOTSTRAP
-- ============================================================================

local defaults = BR.defaults

local bootstrapFrame = CreateFrame("Frame")
BR.Client.RegisterEvent(bootstrapFrame, "ADDON_LOADED")
bootstrapFrame:SetScript("OnEvent", function(_, event, arg1)
    if event ~= "ADDON_LOADED" or arg1 ~= addonName then
        return
    end
    bootstrapFrame:UnregisterEvent("ADDON_LOADED")

    -- A database without profiles and global predates AceDB and starts fresh.
    local isFirstInstall = not BuffRemindersDB or (not BuffRemindersDB.profiles and not BuffRemindersDB.global)
    if not BuffRemindersDB then
        BuffRemindersDB = {}
    elseif isFirstInstall then
        wipe(BuffRemindersDB)
    end

    BR.Migrations.StampUnversionedProfiles(BuffRemindersDB.profiles)
    BR.Migrations.RunAllProfiles(BuffRemindersDB.profiles)

    local aceDefaults = {
        profile = {},
        global = { minimap = defaults.minimap },
    }
    for k, v in pairs(defaults) do
        if k ~= "minimap" then
            aceDefaults.profile[k] = v
        end
    end

    BR.Profiles.Initialize(aceDefaults)

    local db = BR.profile

    if not db.customBuffs then
        db.customBuffs = {}
    end
    BR.UserBuffs.RebuildCustom()

    if not db.loadoutReminders then
        db.loadoutReminders = {}
    end
    BR.UserBuffs.RebuildLoadout()

    BR.Options.WhatsNew.Initialize(isFirstInstall)

    -- The glow registry reads the profile and the custom-buff array, so it must build after both.
    BR.GameContext.RebuildGlowRegistry()

    local settingsPanel = CreateFrame("Frame")
    settingsPanel.name = "BuffReminders"

    local title = settingsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("BuffReminders")
    BR.ApplyTitleColor(title)

    local desc = settingsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetText(L["Display.Description"])

    local openBtn = CreateFrame("Button", nil, settingsPanel, "UIPanelButtonTemplate")
    openBtn:SetSize(150, 24)
    openBtn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
    openBtn:SetText(L["Display.OpenOptions"])
    openBtn:SetScript("OnClick", function()
        BR.Options.Toggle()
        -- HideUIPanel also cleans up the keyboard focus of the settings panel.
        if SettingsPanel then
            HideUIPanel(SettingsPanel)
        end
    end)

    local slashInfo = settingsPanel:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    slashInfo:SetPoint("TOPLEFT", openBtn, "BOTTOMLEFT", 0, -12)
    slashInfo:SetText(L["Display.SlashCommands"])

    local category = Settings.RegisterCanvasLayoutCategory(settingsPanel, settingsPanel.name)
    Settings.RegisterAddOnCategory(category)

    local LDB = LibStub("LibDataBroker-1.1", true)
    local LDBIcon = LDB and LibStub("LibDBIcon-1.0", true)
    if LDB and LDBIcon then
        local dataObj = LDB:NewDataObject("BuffReminders", {
            type = "launcher",
            label = "BuffReminders",
            icon = "Interface\\AddOns\\BuffReminders\\icon",
            OnClick = function(_, button)
                if button == "LeftButton" then
                    BR.Options.Toggle()
                elseif button == "RightButton" then
                    BR.Display.ToggleTestMode()
                    BR.Components.RefreshAll()
                end
            end,
            OnTooltipShow = function(tooltip)
                tooltip:AddLine("BuffReminders")
                tooltip:AddLine(L["Display.MinimapLeftClick"])
                tooltip:AddLine(L["Display.MinimapRightClick"])
                local owner = tooltip:GetOwner()
                if owner and owner:GetParent() == Minimap then
                    tooltip:AddLine("|cFF808080/br minimap|r |cFF808080to toggle this icon|r")
                end
            end,
        })
        LDBIcon:Register("BuffReminders", dataObj, BR.aceDB.global.minimap)
        LDBIcon:AddButtonToCompartment("BuffReminders")
        BR.MinimapButton = { Icon = LDBIcon, DataObj = dataObj }
    end

    C_Timer.After(5, function()
        local glob = BR.aceDB.global
        if isFirstInstall then
            print("|cff00ccffBuffReminders:|r " .. L["Display.LoginFirstInstall"])
        end
        -- Dead keys: nothing reads them.
        glob.snoozeNoticeShown = nil
        glob.seenVersions = nil
        glob.casterNameNoticeShown = nil
        glob.reminderMenuNoticeShown = nil
        glob.smartModeNoticeShown = nil
    end)

    -- Last, so that a missing registration cannot stop the setup above.
    BR.GameContext.AssertCachesRegistered()
    BR.Reminders.AssertCategoriesRegistered()
end)
