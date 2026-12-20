local _, ns = ...
---@class BR
local BR = ns

-- Test mode publishes sample entries in place of the computed state, and the options preview
-- draws the same samples. The sample entries stay out of Reminders.entries, so that no click acts
-- on a fake state.

local Reminders = BR.Reminders
local TextPositions = BR.TextPositions
local CallbackRegistry = BR.CallbackRegistry
local IsBuffEnabled = BR.Config.IsBuffEnabled
local SettingKeyOf = BR.BuffIndex.SettingKeyOf
local BUFF_TABLES = BR.BuffData.buffTables
local CATEGORY_ORDER = BR.CATEGORY_ORDER
local PLAYER_CLASS = BR.GameContext.PLAYER_CLASS
local GetTime = GetTime
local max, min = math.max, math.min
local random = math.random

local on = false

---@class TestModeSeed
---@field fakeTotal number Group size of the fake counts
---@field fakeRemaining number Seconds left on the fake expiring buffs at startedAt
---@field startedAt number GetTime() at the toggle, so that a recompute keeps the countdown running
---@field fakeMissing table<number, number> Fake missing count of each raid buff, by its index

---@type TestModeSeed?
local seed = nil
---@type table<string, ReminderEntry>
local entries = {}

---The warning lead of a sample buff that lasts 60 minutes, for the fake expiring icons.
---@param category CategoryName
---@return number lead Seconds. 0 when the category never warns
local function SampleExpiringLead(category)
    local threshold = BR.Config.GetCategorySetting(category, "expirationThreshold")
    local share = BR.profile.defaults.expirationShare / 100
    return BR.Auras.Lead.Of(3600, threshold * 60, nil, share) or 0
end

---Whether a sample of the buff can show the expiration countdown.
---@param category CategoryName
---@param def BuffDef
---@return boolean
local function SampleCanExpire(category, def)
    -- Pet data sets no expiryWarning, because a pet never expires.
    return category ~= "pet" and def.expiryWarning ~= "never" and TextPositions.HasLabel(category, "timer")
end

---Fill the fake entry of a sample buff: its text, and the icon and the label of a loadout rule.
---@param entry ReminderEntry Its category is set
---@param def BuffDef
---@param expiresAt? number Shows the expiration countdown, if the buff can expire
---@return boolean expiring
local function FillSampleEntry(entry, def, expiresAt)
    local category = entry.category
    entry.overlayText = BR.OverlayTextOf(def)
    -- A loadout rule has no saved icon.
    if category == "loadout" then
        entry.dynamicIcon = BR.Loadouts.GetRuleIcon(def --[[@as LoadoutRule]])
        entry.subLabel = def.name
    end
    if expiresAt and SampleCanExpire(category, def) then
        entry.displayType = "expiring"
        entry.expiresAt = expiresAt
        return true
    end
    entry.displayType = "text"
    return false
end

---Fill the sample entry of each enabled buff, then publish them as the state.
local function Compute()
    assert(seed, "TestMode.Compute called while test mode is off")
    for _, entry in pairs(entries) do
        Reminders.ResetEntry(entry)
    end

    local raidIndex = 1
    for _, category in ipairs(CATEGORY_ORDER) do
        local lead = SampleExpiringLead(category)
        local remaining = min(seed.fakeRemaining, lead)
        local expiringShown = false

        for i, buff in ipairs(BUFF_TABLES[category]) do
            if IsBuffEnabled(SettingKeyOf(buff.key)) then
                local entry = entries[buff.key]
                if not entry then
                    entry = {
                        key = buff.key,
                        category = category,
                        sortOrder = i,
                        visible = false,
                        displayType = "text",
                    }
                    entries[buff.key] = entry
                end
                entry.category = category
                entry.sortOrder = i
                entry.visible = true

                if category == "raid" then
                    if lead > 0 and not expiringShown then
                        entry.displayType = "expiring"
                        entry.expiresAt = seed.startedAt + remaining
                        expiringShown = true
                    else
                        entry.displayType = "count"
                        entry.countText = BR.GroupCountText(
                            seed.fakeMissing[raidIndex],
                            seed.fakeTotal,
                            BR.profile.showMissingCountOnly
                        )
                    end
                    raidIndex = raidIndex + 1
                elseif category == "pet" then
                    FillSampleEntry(entry, buff, nil)
                    local actions = BR.PetHelpers.GetBuffPetActions(buff, PLAYER_CLASS)
                    if actions and #actions > 0 then
                        entry.petActions = actions
                    end
                else
                    -- The first buff that can expire previews the expiration countdown.
                    local expiresAt = lead > 0 and not expiringShown and seed.startedAt + remaining or nil
                    if FillSampleEntry(entry, buff, expiresAt) then
                        expiringShown = true
                    end
                end
            end
        end
    end

    Reminders.PublishSamples(entries)
end

---Turn test mode on or off, then request a compute of the state that the new mode shows.
---@return boolean on
local function Toggle()
    if on then
        on = false
        seed = nil
        wipe(entries)
        CallbackRegistry:TriggerEvent("TestModeChanged", false)
    else
        -- Seed the fake values before the flag turns on, so that a seed that throws leaves it off.
        local threshold = max(1, BR.profile.defaults.expirationThreshold)
        ---@type TestModeSeed
        local data = {
            fakeTotal = random(10, 20),
            fakeRemaining = random(1, threshold) * 60,
            fakeMissing = {},
            startedAt = GetTime(),
        }
        for i = 1, #BUFF_TABLES.raid do
            data.fakeMissing[i] = random(1, 5)
        end
        seed = data
        on = true
        CallbackRegistry:TriggerEvent("TestModeChanged", true)
    end
    -- The compute runs after the TestModeChanged handlers, so that their frame cleanup precedes the render.
    CallbackRegistry:TriggerEvent("RenderRequested", true)
    return on
end

-- The timer label decides which sample buff shows the countdown, and a label change computes nothing.
CallbackRegistry:RegisterCallback("VisualsRefresh", function()
    if on then
        CallbackRegistry:TriggerEvent("RenderRequested", true)
    end
end)

BR.TestMode = {
    SampleExpiringLead = SampleExpiringLead,
    FillSampleEntry = FillSampleEntry,
    Compute = Compute,
    Toggle = Toggle,
    IsOn = function()
        return on
    end,
}
