local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- ============================================================================
-- LOADOUT ACTIONS (click-to-fix)
-- ============================================================================
-- The write half of the loadout category: equip a gear set, load a talent
-- loadout, or open the talent UI. Core/Loadouts.lua stays read-only detection.
--
-- The client blocks gear swaps and talent edits in combat, so ApplyFix guards on
-- lockdown and tells the user instead of failing in silence.

local LoadoutActions = {}

local InCombatLockdown = InCombatLockdown
local C_ClassTalents = C_ClassTalents
local C_EquipmentSet = C_EquipmentSet
local C_Timer = C_Timer
local Enum = Enum

local Loadouts = BR.Loadouts

-- The talent loadout dropdown shows the last selected saved config of the spec. A stamp
-- before the config commits is lost, so a LoadInProgress swap defers the stamp to the
-- next TRAIT_CONFIG_UPDATED. A generation token and a timeout drop a pending stamp when
-- the cast never completes, so it cannot land on an unrelated later commit.
local dropdownSyncFrame = CreateFrame("Frame")
local pendingSync
local syncGen = 0

local function StampLastSelected(specID, configID)
    if C_ClassTalents.UpdateLastSelectedSavedConfigID then
        -- A failure here leaves only the dropdown label stale. The loadout itself is applied.
        pcall(C_ClassTalents.UpdateLastSelectedSavedConfigID, specID, configID)
    end
    -- A talent frame that is already open does not read the last selected config again
    -- after an API change, so the module sets its dropdown. PlayerSpellsFrame is nil
    -- until the first open, and the dropdown reads the new config on that open.
    local tab = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
    local dropdown = tab and tab.LoadSystem
    if dropdown and dropdown.SetSelectionID then
        -- As with the stamp above, a failure leaves only the label stale.
        pcall(dropdown.SetSelectionID, dropdown, configID)
    end
end

dropdownSyncFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("TRAIT_CONFIG_UPDATED")
    local sync = pendingSync
    pendingSync = nil
    if sync then
        StampLastSelected(sync.specID, sync.configID)
    end
end)

local function QueueDropdownSync(specID, configID)
    syncGen = syncGen + 1
    local myGen = syncGen
    pendingSync = { specID = specID, configID = configID }
    BR.Client.RegisterEvent(dropdownSyncFrame, "TRAIT_CONFIG_UPDATED")
    C_Timer.After(8, function()
        -- A newer queue bumps syncGen, so clear only a stamp from this generation.
        if myGen == syncGen and pendingSync then
            pendingSync = nil
            dropdownSyncFrame:UnregisterEvent("TRAIT_CONFIG_UPDATED")
        end
    end)
end

-- Load a WoW named talent loadout in place. Re-resolve the configID by name for
-- the current spec first: configIDs are per-character, so the id snapshotted on the
-- rule can be stale on an alt that shares the loadout name. Falls back to the stored
-- id, and returns false when no configID resolves.
---@param rule LoadoutRule
---@return boolean
local function LoadWoWLoadout(rule)
    if not (C_ClassTalents and C_ClassTalents.LoadConfig) then
        return false
    end
    local specID = rule.specID or Loadouts.GetCurrentSpecID()
    local name = rule.loadout and rule.loadout.name
    local configID
    if name then
        for _, entry in ipairs(Loadouts.ListLoadouts(specID)) do
            if entry.name == name then
                configID = entry.configID
                break
            end
        end
    end
    configID = configID or (rule.loadout and rule.loadout.configID)
    if not configID then
        return false
    end
    local result = C_ClassTalents.LoadConfig(configID, true)
    if result == nil or result == Enum.LoadConfigResult.Error then
        return false
    end
    if result == Enum.LoadConfigResult.LoadInProgress then
        QueueDropdownSync(specID, configID)
    else
        StampLastSelected(specID, configID) -- Ready and NoChangesNecessary apply synchronously.
    end
    return true
end

---@return boolean opened
local function OpenTalentUI()
    if PlayerSpellsUtil and PlayerSpellsUtil.OpenToClassTalentsTab then
        PlayerSpellsUtil.OpenToClassTalentsTab()
        return true
    elseif ToggleTalentFrame then
        ToggleTalentFrame()
        return true
    end
    return false
end

---Act on a clicked reminder: equip the gear set, load the talent loadout, or open
---the talent UI.
---@param rule LoadoutRule
function LoadoutActions.ApplyFix(rule)
    if InCombatLockdown() then
        print("|cff00ccffBuffReminders:|r " .. BR.L["Loadout.CombatBlocked"])
        return
    end
    if rule.require == "gear" and rule.gear and rule.gear.setID then
        local ok, equipped = pcall(C_EquipmentSet.UseEquipmentSet, rule.gear.setID)
        -- Only an explicit false is a failure. The return value of a successful
        -- equip is not documented.
        if not ok or equipped == false then
            print("|cff00ccffBuffReminders:|r " .. BR.L["Loadout.EquipFailed"])
        end
        return
    end
    -- Talent Loadout Ex loadouts are not WoW configs, so they fall through to
    -- opening the UI.
    if rule.require == "loadout" and rule.loadout and not Loadouts.IsTLXRule(rule) then
        local ok, loaded = pcall(LoadWoWLoadout, rule)
        if ok and loaded then
            return
        end
    end
    -- A talent rule, a Talent Loadout Ex loadout, or a failed load opens the talent UI
    -- for a manual fix.
    local ok, opened = pcall(OpenTalentUI)
    if not (ok and opened) then
        print("|cff00ccffBuffReminders:|r " .. BR.L["Loadout.OpenTalentsFailed"])
    end
end

BR.LoadoutActions = LoadoutActions
