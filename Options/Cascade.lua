local _, ns = ...
---@class BR
local BR = ns

-- The setting inheritance of the options UI: which scope owns a value, the override marks of the
-- controls, the units that group keys, and the own values of a scope.

BR.Options = BR.Options or {}

local L = BR.L
local Components = BR.Components

---@class OptionsCascade
local Cascade = {}

---The override state of keys that form one unit in one scope: own while the scope stores any
---of them, and a reset removes them all.
---@param entry InheritingScope
---@param keys string[] Dotted keys reach into nested tables, for example a content visibility leaf
---@return ScopeMark
local function ScopeOverride(entry, keys)
    local getSettings, pathOf, stores = entry.settings, entry.path, entry.stores
    ---@type ScopeMark
    return {
        scope = entry,
        keys = keys,
        isOwn = function()
            for _, key in ipairs(keys) do
                if stores(key) then
                    return true
                end
            end
            return false
        end,
        reset = function()
            local settings = getSettings()
            if not settings then
                return
            end
            for _, key in ipairs(keys) do
                -- A write of nil creates the tables on its path, so an absent value stays untouched.
                if stores(key) then
                    BR.Config.Set(pathOf(key), nil)
                    BR.Config.PruneEmptyTables(settings, key)
                end
            end
        end,
    }
end

-- The scopes that are no category.
local SCOPE_LABEL_KEYS = {
    all = "Scope.AllCategories",
    externals = "Externals.Title",
    combatBuffs = "CombatBuffs.Title",
}

-- The content visibility keys with a control on this client. A category can store others, for
-- example from an import of the other client, and they count as no own value.
local CONTROLLED_VISIBILITY_KEYS = {}
for _, leaf in ipairs(Components.CONTENT_BAR_LEAVES) do
    CONTROLLED_VISIBILITY_KEYS[BR.Config.VisibilityKey(leaf.key, leaf.diffKey)] = true
end

---@param scope PreviewScope
---@return string
function Cascade.ScopeLabel(scope)
    local category = BR.CATEGORIES[scope]
    if category then
        return category.label
    end
    return L[SCOPE_LABEL_KEYS[scope]]
end

---@param settings fun(): CategorySetting|TrackerSettings|DefaultSettings The stored table of a scope
---@return fun(key: string): boolean
local function StoresIn(settings)
    return function(key)
        return BR.Config.ValueAt(settings(), key) ~= nil
    end
end

---@class InheritingScope
---@field scope InheritingScopeName
---@field tracker? AuraTrackerScope Absent for a category
---@field settings fun(): CategorySetting|TrackerSettings The stored table of the scope
---@field stores fun(key: string): boolean True while the scope stores its own value of the key
---@field read fun(key: string): any The value that the scope uses, own or inherited
---@field wider fun(key: string): any The value that the scope inherits
---@field widerName string Names the scope that wider reads
---@field path fun(key: string): string
---@field inherits fun(key: string): boolean

---In the order of the scope bar.
---@type InheritingScope[]
Cascade.INHERITING_SCOPES = {}
for _, category in ipairs(BR.AvailableCategories()) do
    local function settings()
        return BR.profile.categorySettings[category]
    end
    Cascade.INHERITING_SCOPES[#Cascade.INHERITING_SCOPES + 1] = {
        scope = category,
        settings = settings,
        stores = StoresIn(settings),
        read = function(key)
            return BR.Config.GetScopeSetting(category, key)
        end,
        wider = function(key)
            return BR.Config.GetScopeSetting(nil, key)
        end,
        widerName = L["Scope.AllCategories"],
        path = function(key)
            return "categorySettings." .. category .. "." .. key
        end,
        inherits = function(key)
            if BR.Config.ParseVisibilityKey(key) and not CONTROLLED_VISIBILITY_KEYS[key] then
                return false
            end
            return BR.Config.IsInheritedKey(category, key)
        end,
    }
end
for _, tracker in ipairs(BR.AURA_TRACKER_SCOPE_ORDER) do
    local function settings()
        return BR.profile[tracker]
    end
    Cascade.INHERITING_SCOPES[#Cascade.INHERITING_SCOPES + 1] = {
        scope = tracker,
        tracker = tracker,
        settings = settings,
        stores = StoresIn(settings),
        read = function(key)
            return BR.GetTrackerSetting(tracker, key)
        end,
        wider = function(key)
            return BR.Config.GetScopeSetting(nil, key)
        end,
        widerName = L["Scope.AllCategories"],
        path = function(key)
            return tracker .. "." .. key
        end,
        inherits = BR.IsTrackerInheritedKey,
    }
end

---@type table<InheritingScopeName, InheritingScope>
local scopeByName = {}
for _, entry in ipairs(Cascade.INHERITING_SCOPES) do
    scopeByName[entry.scope] = entry
end

---@param scope InheritingScopeName
---@return InheritingScope
function Cascade.InheritingScopeOf(scope)
    return scopeByName[scope]
end

---@param name? string
---@return InheritingScope? scope nil for a name with no scope on this client
function Cascade.FindInheritingScope(name)
    return scopeByName[name]
end

---@param matches fun(category: CategoryName): boolean?
---@return string[] labels The names of the available categories that match
function Cascade.CategoryLabels(matches)
    local labels = {}
    for _, category in ipairs(BR.AvailableCategories()) do
        if matches(category) then
            labels[#labels + 1] = BR.CATEGORIES[category].label
        end
    end
    return labels
end

---The reset tooltip of a mark.
---@class MarkText
---@field format CascadeFormat The value of the unit as its control shows it
---@field listOwn? boolean True for a control that does not show every value of its unit: the tooltip also prints the own values
---@field wider? CascadeRead The value of a key of the unit after a reset. Default: the value that the scope inherits
---@field widerName? string Names the scope that wider reads. Required with wider
---@field list? boolean True for a format that prints one value per line
---@field equal? CascadeEqual Default: each key of the unit equals the wider value

---@class ScopeMark : OverrideState
---@field scope InheritingScope
---@field keys string[]

---The mark of a control in a scope that inherits: the override state of the keys of its unit.
---@param scope InheritingScopeName
---@param keys string[]
---@param text? MarkText Without it, the state has no tooltip text
---@return ScopeMark
function Cascade.MarkOverride(scope, keys, text)
    local entry = scopeByName[scope]
    local state = ScopeOverride(entry, keys)
    if not text then
        return state
    end
    local format = text.format
    local wider = text.wider or entry.wider
    local widerName = text.widerName or entry.widerName
    local follow = text.list and L["Override.Mark.FollowList"] or L["Override.Mark.Follow"]
    local unitKeys = {}
    for _, key in ipairs(keys) do
        unitKeys[key] = true
    end
    -- A reset clears only the keys of the unit, so every other key keeps the value of the scope.
    local function afterReset(key)
        if unitKeys[key] then
            return wider(key)
        end
        return entry.read(key)
    end
    state.follows = function()
        return follow:format(widerName, format(afterReset))
    end
    local equal = text.equal
        or function(read, widerRead)
            for _, key in ipairs(keys) do
                if not Cascade.SameValue(read(key), widerRead(key)) then
                    return false
                end
            end
            return true
        end
    state.settle = function()
        if equal(entry.read, wider) then
            state.reset()
        end
    end
    if text.listOwn then
        state.values = function()
            local own = format(entry.read, entry.stores)
            return own ~= "" and own or nil
        end
    end
    return state
end

---The override state of the keys of the unit that the scope inherits, or nil if it inherits none.
---@param entry InheritingScope
---@param keys string[]
---@return OverrideState?
local function UnitOverride(entry, keys)
    local inherited = {}
    for _, key in ipairs(keys) do
        if entry.inherits(key) then
            inherited[#inherited + 1] = key
        end
    end
    if #inherited == 0 then
        return nil
    end
    return ScopeOverride(entry, inherited)
end

---The scopes that inherit a key of the unit, split by whether they store their own value of it.
---@param keys string[]
---@param own boolean True for the scopes with an own value, false for the scopes that follow it
---@return InheritingScope[]
function Cascade.InheritingScopes(keys, own)
    local result = {}
    for _, entry in ipairs(Cascade.INHERITING_SCOPES) do
        local override = UnitOverride(entry, keys)
        if override and override.isOwn() == own then
            result[#result + 1] = entry
        end
    end
    return result
end

---Parts of a printed value, joined in one line.
---@param parts string[]
---@return string
function Cascade.JoinParts(parts)
    local text = parts[1] or ""
    for i = 2, #parts do
        text = L["Options.SummaryJoin"]:format(text, parts[i])
    end
    return text
end

---@param minutes number
---@return string
function Cascade.MinutesFormat(minutes)
    if minutes == 0 then
        return L["Common.Off"]
    end
    return string.format("%.1f", minutes):gsub("%.0$", "") .. " " .. L["Options.Min"]
end

---@param count number
---@return string
function Cascade.CountFormat(count)
    if count == 0 then
        return L["Common.Off"]
    end
    return tostring(count)
end

---@param key string
---@return CascadeFormat
function Cascade.ToggleFormat(key)
    return function(read)
        return read(key) and L["Common.On"] or L["Common.Off"]
    end
end

---The keys that a control of All categories edits as one unit. The keep bar finds the unit by any of its keys.
---@class CascadeUnit
---@field keys string[]
---@field label string Names the unit in the text that follows an edit
---@field format CascadeFormat
---@field setting? string Names the setting of a control with no name: the setting of its row. Absent for a control that is its own setting
---@field list? boolean True for a format that prints one value per line, too long for the keep bar

---@type table<string, CascadeUnit>
local unitByKey = {}

---The unit of a key that a control of All categories edits, or nil before that control exists.
---@param key string
---@return CascadeUnit?
function Cascade.UnitOf(key)
    return unitByKey[key]
end

---True for two setting values that are equal, tables such as colors by their contents.
---@param a any
---@param b any
---@return boolean
function Cascade.SameValue(a, b)
    return a == b or (type(a) == "table" and type(b) == "table" and tCompare(a, b))
end

---@class SectionScope
---@field category? CategoryName nil is All categories
---@field path fun(key: string): string The saved path of the key in the scope
---@field read fun(key: string): any The value that the scope uses, own or inherited
---@field stores fun(key: string): boolean True while the scope stores its own value of the key
---@field write fun(key: string, value: any) Stores the value, then refreshes the panel
---@field set fun(key: string, value: any) Stores the value with no panel refresh, for a slider that writes on each drag
---step. Only for a control whose value no other control reads
---@field mark fun(keys: string[], name: string, text: MarkText, setting?: string): OverrideState? The mark of a control. In All categories, it registers the cascade unit and returns nil
---@field markToggle fun(key: string, name: string): OverrideState? The mark of a checkbox of one key

---The reads, writes and marks of a section body in a category or in All categories.
---@param category? CategoryName nil is All categories
---@return SectionScope
function Cascade.SectionScope(category)
    local path, read, stores
    if category then
        local entry = Cascade.InheritingScopeOf(category)
        path, read, stores = entry.path, entry.read, entry.stores
    else
        path = BR.Config.AllSettingPath
        read = function(key)
            return BR.Config.GetScopeSetting(nil, key)
        end
        stores = StoresIn(function()
            return BR.profile.defaults
        end)
    end
    local function mark(keys, name, text, setting)
        if category then
            return Cascade.MarkOverride(category, keys, text)
        end
        ---@type CascadeUnit
        local unit = { keys = keys, label = name, format = text.format, setting = setting, list = text.list }
        for _, key in ipairs(keys) do
            unitByKey[key] = unit
        end
    end
    ---@type SectionScope
    return {
        category = category,
        path = path,
        read = read,
        stores = stores,
        write = function(key, value)
            BR.Config.Set(path(key), value)
            Components.RefreshAll()
        end,
        set = function(key, value)
            BR.Config.Set(path(key), value)
        end,
        mark = mark,
        markToggle = function(key, name)
            return mark({ key }, name, { format = Cascade.ToggleFormat(key) })
        end,
    }
end

---The units among the keys that the scope stores itself: the units that one dot marks. A key outside
---every cascade unit follows no value of All categories, so it counts as no own value.
---@param entry InheritingScope
---@param keys string[]
---@return CascadeUnit[]
function Cascade.OwnUnits(entry, keys)
    local units, seen = {}, {}
    for _, key in ipairs(keys) do
        if entry.inherits(key) and entry.stores(key) then
            local unit = unitByKey[key]
            if unit and not seen[unit] then
                seen[unit] = true
                units[#units + 1] = unit
            end
        end
    end
    return units
end

---A setting that stores own values, with its own units.
---@class OwnSetting
---@field name string
---@field units CascadeUnit[]

---The settings among the keys that the scope stores itself, in the order of the units. A setting is
---what one name labels. Every count of own values counts them.
---@param entry InheritingScope
---@param keys string[]
---@return OwnSetting[]
function Cascade.OwnSettings(entry, keys)
    local settings, byId = {}, {}
    for _, unit in ipairs(Cascade.OwnUnits(entry, keys)) do
        local id = unit.setting or unit
        local setting = byId[id]
        if not setting then
            setting = { name = unit.setting or unit.label, units = {} }
            byId[id] = setting
            settings[#settings + 1] = setting
        end
        setting.units[#setting.units + 1] = unit
    end
    return settings
end

---Remove the own values of the keys in every scope that stores them, so that each scope follows
---All categories again.
---@param keys string[]
function Cascade.FollowUnit(keys)
    for _, entry in ipairs(Cascade.INHERITING_SCOPES) do
        local override = UnitOverride(entry, keys)
        if override then
            override.reset()
        end
    end
end

BR.Options.Cascade = Cascade
