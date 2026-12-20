local _, ns = ...
---@class BR
local BR = ns

-- The snoozes of reminders, held in memory. A snooze ends at the next loading screen. A reload
-- clears it.

local GameContext = BR.GameContext
local SettingKeyOf = BR.BuffIndex.SettingKeyOf

---@alias SnoozeScope "reminder"|"category"|"all"

---@class SnoozeRecord
---@field rest? boolean The snooze started in a rest area and ends when the player leaves it

---@type table<SnoozeScope, table<string, SnoozeRecord>> Id: the reminder key, the category, or "all"
local snoozes = { reminder = {}, category = {}, all = {} }

local Snoozes = {}

---@param record SnoozeRecord
---@return boolean
local function HasEnded(record)
    return record.rest == true and not GameContext.IsResting()
end

---Start a snooze. A new snooze replaces the snooze of the same scope and id.
---@param scope SnoozeScope
---@param id? string The reminder key or the category. Ignored for "all"
---@return SnoozeRecord? record nil when a "reminder" or "category" snooze has no id
function Snoozes.Start(scope, id)
    if scope == "all" then
        id = "all"
    elseif not id then
        return nil
    end
    ---@type SnoozeRecord
    local record = { rest = GameContext.IsResting() or nil }
    snoozes[scope][id] = record
    return record
end

function Snoozes.EndAll()
    for _, records in pairs(snoozes) do
        wipe(records)
    end
end

---End the snoozes whose rest area the player left.
---@return number remaining
function Snoozes.PruneEnded()
    local remaining = 0
    for _, records in pairs(snoozes) do
        for id, record in pairs(records) do
            if HasEnded(record) then
                records[id] = nil
            else
                remaining = remaining + 1
            end
        end
    end
    return remaining
end

---@return number count The active snoozes. Changes no state
function Snoozes.Count()
    local count = 0
    for _, records in pairs(snoozes) do
        for _, record in pairs(records) do
            if not HasEnded(record) then
                count = count + 1
            end
        end
    end
    return count
end

---A reminder snooze of a grouped buff is stored under its groupId.
---@param entry ReminderEntry
---@return boolean
function Snoozes.IsEntrySnoozed(entry)
    if snoozes.all.all or snoozes.category[entry.category] or snoozes.reminder[entry.key] then
        return true
    end
    return snoozes.reminder[SettingKeyOf(entry.key)] ~= nil
end

BR.Snoozes = Snoozes
