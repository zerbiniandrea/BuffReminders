local _, ns = ...
---@class BR
local BR = ns

-- Test mode publishes sample entries in place of the computed state. The sample entries stay out
-- of Reminders.entries, so that no click acts on a fake state.

local Reminders = BR.Reminders
local CallbackRegistry = BR.CallbackRegistry
local IsBuffEnabled = BR.Config.IsBuffEnabled
local SettingKeyOf = BR.BuffIndex.SettingKeyOf
local CanBuffExpire = BR.CanBuffExpire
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
    return BR.WarningLead.Of(3600, { threshold = threshold, floor = 0, share = BR.profile.defaults.expirationShare })
        or 0
end

---Fill the fake entry of a sample buff: its text, and the icon and the label of a loadout rule.
---@param entry ReminderEntry Its category is set
---@param def BuffDef
---@param expiresAt? number Shows the expiration countdown, if the buff can expire
---@return boolean expiring
local function FillSampleEntry(entry, def, expiresAt)
    local category = entry.category
    if category == "loadout" then
        local rule = def --[[@as LoadoutRule]]
        entry.overlayText = BR.LoadoutTagOf(rule)
        -- A loadout rule has no saved icon.
        entry.dynamicIcon = BR.GameContext.Loadouts.GetRuleIcon(rule)
        entry.subLabel = rule.name
    else
        entry.overlayText = BR.OverlayTextOf(def)
    end
    if expiresAt and CanBuffExpire(category, def) then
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
                    if lead > 0 and not expiringShown and CanBuffExpire(category, buff) then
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
                    entry.petActions = BR.PetSummons.GetBuffPetActions(buff, PLAYER_CLASS)
                else
                    -- The first buff that can expire previews the expiration countdown.
                    local expiresAt = lead > 0 and not expiringShown and seed.startedAt + remaining or nil
                    if FillSampleEntry(entry, buff, expiresAt) then
                        expiringShown = true
                    end
                    local conjures = buff.conjures and buff.conjures.sample()
                    if conjures and conjures[1] then
                        entry.conjures = conjures
                        entry.dynamicIcon = BR.GameContext.Items.Icon(conjures[1].itemID)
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

BR.TestMode = {
    SampleExpiringLead = SampleExpiringLead,
    FillSampleEntry = FillSampleEntry,
    Compute = Compute,
    Toggle = Toggle,
    IsOn = function()
        return on
    end,
}
