local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- USER BUFF LISTS
-- ============================================================================
-- Builds the custom buff and loadout rule arrays of BR.BuffData.buffTables from the profile,
-- sorted by key. Other modules hold references to these arrays, so a rebuild keeps their identity.

local GameContext = BR.GameContext
local CallbackRegistry = BR.CallbackRegistry

local BUFF_TABLES = BR.BuffData.buffTables
local CustomBuffs = BUFF_TABLES.custom
local LoadoutRules = BUFF_TABLES.loadout

---@alias UserBuffList "custom"|"loadout"

local UserBuffs = {}

---@param array (CustomBuff|LoadoutRule)[]
---@param saved? table<string, CustomBuff|LoadoutRule>
local function FillSorted(array, saved)
    wipe(array)
    if not saved then
        return
    end
    local sortedKeys = {}
    for k in pairs(saved) do
        sortedKeys[#sortedKeys + 1] = k
    end
    table.sort(sortedKeys)
    for _, k in ipairs(sortedKeys) do
        array[#array + 1] = saved[k]
    end
end

function UserBuffs.RebuildCustom()
    local db = BR.profile
    FillSorted(CustomBuffs, db and db.customBuffs)
end

function UserBuffs.RebuildLoadout()
    -- The cached per-rule verdicts can belong to the definitions of the previous rule set.
    GameContext.Invalidate("loadout")
    local db = BR.profile
    FillSorted(LoadoutRules, BR.IsCategoryAvailable("loadout") and db and db.loadoutReminders or nil)
end

---@param list UserBuffList
---@param path? string The config path of the edit. Without an entry key, the whole list changed.
local function ApplyEdit(list, path)
    local db = BR.profile
    local root = list == "custom" and "customBuffs" or "loadoutReminders"
    local key = path and path:match("^" .. root .. "%.([^.]+)")
    if key and db.detachedIcons and not (db[root] and db[root][key]) then
        db.detachedIcons[key] = nil
    end
    if list == "custom" then
        UserBuffs.RebuildCustom()
        GameContext.RebuildGlowRegistry()
    else
        UserBuffs.RebuildLoadout()
    end
    CallbackRegistry:TriggerEvent("BuffListsChanged", list, key)
    CallbackRegistry:TriggerEvent("DisplayRefresh")
end

CallbackRegistry:RegisterCallback("CustomBuffsChanged", function(_, path)
    ApplyEdit("custom", path)
end)

CallbackRegistry:RegisterCallback("LoadoutRulesChanged", function(_, path)
    ApplyEdit("loadout", path)
end)

CallbackRegistry:RegisterCallback("ProfileChanged", function()
    UserBuffs.RebuildCustom()
    UserBuffs.RebuildLoadout()
    CallbackRegistry:TriggerEvent("BuffListsChanged", "custom")
    CallbackRegistry:TriggerEvent("BuffListsChanged", "loadout")
end)

BR.UserBuffs = UserBuffs
