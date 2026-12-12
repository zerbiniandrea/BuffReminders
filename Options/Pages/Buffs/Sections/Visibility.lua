local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Visibility
-- ============================================================================
-- The content bar, the ready check choice and the PvP match choice, for one category or for
-- All categories. The PvP choice is disabled while the PvP segment is off.

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers

local GetCategoryVisibility = BR.Config.GetCategoryVisibility
local VisibilityKey = BR.Config.VisibilityKey

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local COL_PADDING = BR.Options.Constants.COL_PADDING
local LABEL_GAP = Components.LABEL_GAP
local SECTION_GAP = BR.Options.Constants.SECTION_GAP

local LEAVES = Components.CONTENT_BAR_LEAVES
local LEAF_KEYS = {}
for i, leaf in ipairs(LEAVES) do
    LEAF_KEYS[i] = VisibilityKey(leaf.key, leaf.diffKey)
end
local PVP_MATCH_KEY = VisibilityKey("hideInPvPMatch")

---@class ContentLeafGroup
---@field title string
---@field keys string[] The key of the content type, then the keys of its difficulties
---@field labels table<integer, string> The segment text of each difficulty, by its index in keys

-- One group per content type, in the order of the bar.
---@type ContentLeafGroup[]
local GROUPS = {}
for i, leaf in ipairs(LEAVES) do
    if not leaf.diffKey then
        GROUPS[#GROUPS + 1] = { title = leaf.title, keys = {}, labels = {} }
    end
    local group = GROUPS[#GROUPS]
    group.keys[#group.keys + 1] = LEAF_KEYS[i]
    if leaf.diffKey then
        group.labels[#group.keys] = leaf.label
    end
end

---@alias AllDifficulties "allDifficulties"

---@type AllDifficulties
local ALL_DIFFICULTIES = "allDifficulties"

---The difficulties of a content type that a scope shows in, for example "M, M+".
---@param group ContentLeafGroup
---@param read fun(key: string): any
---@return AllDifficulties|string|nil difficulties nil when the content type is off
local function GroupState(group, read)
    if not read(group.keys[1]) then
        return nil
    end
    local on, allOn = {}, true
    for i = 2, #group.keys do
        if read(group.keys[i]) then
            on[#on + 1] = group.labels[i]
        else
            allOn = false
        end
    end
    if allOn then
        return ALL_DIFFICULTIES
    end
    return table.concat(on, ", ")
end

---The content types that a scope shows in, one per line, each with the difficulties that it shows in.
---@param read fun(key: string): any
---@return string
local function BarFormat(read)
    local parts = {}
    for _, group in ipairs(GROUPS) do
        local state = GroupState(group, read)
        if state == ALL_DIFFICULTIES then
            parts[#parts + 1] = group.title
        elseif state then
            parts[#parts + 1] = L["Content.WithDifficulties"]:format(group.title, state)
        end
    end
    if #parts == 0 then
        return L["Options.Off"]
    end
    return table.concat(parts, "\n")
end

---The content visibility of a category, or of All categories, which the categories follow.
---@param scope SectionScope
---@return VisibilityStore
local function MakeStore(scope)
    local category = scope.category
    ---@type VisibilityStore
    local store = {
        getContent = function(key)
            return GetCategoryVisibility(category, key)
        end,
        setContent = function(key)
            BR.Config.Set(scope.path(VisibilityKey(key)), not GetCategoryVisibility(category, key))
        end,
        getDifficulty = function(dbKey, key)
            return GetCategoryVisibility(category, dbKey, key)
        end,
        setDifficulty = function(dbKey, key, on)
            local leafKey = VisibilityKey(dbKey, key)
            -- nil in a category means that it follows All categories, so only All stores an on difficulty as nil.
            if category or not on then
                BR.Config.Set(scope.path(leafKey), on)
                return
            end
            BR.Config.Set(scope.path(leafKey), nil)
            BR.Config.PruneEmptyTables(BR.profile.defaults, leafKey)
        end,
    }
    if category then
        store.isOwn = function(key, diffKey)
            return Helpers.MarkOverride(category, { VisibilityKey(key, diffKey) }).isOwn()
        end
    end
    return store
end

local FREE_PATH = "defaults.freeConsumableVisibility."

---@type VisibilityStore
local FREE_STORE = {
    getContent = function(key)
        return BR.profile.defaults.freeConsumableVisibility[key] ~= false
    end,
    setContent = function(key)
        BR.Config.Set(FREE_PATH .. key, BR.profile.defaults.freeConsumableVisibility[key] == false)
    end,
    getDifficulty = function(dbKey, key)
        local difficulties = BR.profile.defaults.freeConsumableVisibility[dbKey]
        return not difficulties or difficulties[key] ~= false
    end,
    setDifficulty = function(dbKey, key, on)
        BR.Config.Set(FREE_PATH .. dbKey .. "." .. key, on)
    end,
}

---The note on the consumables that narrow the bar on All Buffs, or nil while none narrows.
---@return string?
local function NarrowedNote()
    if not BR.profile.consumableContent then
        return nil
    end
    local names, seen = {}, {}
    for _, buff in ipairs(BR.BuffData.buffTables.consumable) do
        local key = buff.groupId or buff.key
        local content = BR.Options.Dialogs.BuffPanel.GetWhere(key)
        if content and not seen[key] then
            seen[key] = true
            local group = buff.groupId and BR.BuffGroups[buff.groupId]
            names[content] = names[content] or {}
            table.insert(names[content], group and group.displayName or buff.name)
        end
    end
    local clauses = {}
    for _, option in ipairs(BR.Options.Dialogs.BuffPanel.WHERE_OPTIONS) do
        local list = names[option.value]
        if list then
            clauses[#clauses + 1] = L["Content.WithDifficulties"]:format(option.label, table.concat(list, ", ")) .. "."
        end
    end
    if #clauses == 0 then
        return nil
    end
    return L["Options.ConsumableWhere.Note"]:format(table.concat(clauses, " "))
end

local function IsFreeSeparate()
    return BR.Config.Get("defaults.freeConsumableMode") == "override"
end

---@param parent Frame
---@param layout table
local function AddFreeConsumablesRow(parent, layout)
    local label = L["Options.FreeConsumables.Separate"]
    local items = BR.ByClient({
        retail = L["Options.FreeConsumables.Items"],
        forever = L["Options.FreeConsumables.Items.Forever"],
    })
    local checkbox = Components.Checkbox(parent, {
        label = label,
        holderWidth = Components.CHECKBOX_LABEL_X
            + Components.MeasureSharedLabelWidth({ label }, "GameFontHighlightSmall", 0),
        get = IsFreeSeparate,
        tooltip = {
            title = L["Options.FreeConsumables"],
            desc = items .. "\n\n" .. L["Options.FreeConsumables.Separate.Desc"],
        },
        onChange = function(checked)
            BR.Config.Set("defaults.freeConsumableMode", checked and "override" or "follow")
            Components.RefreshAll()
        end,
    })
    local bar = Components.VisibilityToggles(parent, {
        store = FREE_STORE,
        shown = IsFreeSeparate,
        onChange = Components.RefreshAll,
    })
    local x = layout:GetX()
    layout:AddRow({ { checkbox, x }, { bar, x + checkbox:GetWidth() + LABEL_GAP } }, SECTION_GAP)
end

---@param ctx table
---@param layout table
local function Build(ctx, layout)
    local category = ctx.category ---@type CategoryName?
    local parent = ctx.content
    local scope = Helpers.SectionScope(category)

    ---The mark of a checkbox.
    ---@param key string
    ---@param label string
    ---@return OverrideState?
    local function ToggleOverride(key, label)
        return scope.mark({ key }, label, { format = Helpers.ToggleFormat(key) })
    end

    Helpers.LayoutSectionHeader(layout, parent, L["Options.Visibility"])

    local barOverride = scope.mark(LEAF_KEYS, L["Options.Visibility"], { format = BarFormat, list = true })
    local visToggles = Components.VisibilityToggles(parent, {
        store = MakeStore(scope),
        label = L["Content.ShowIn"],
        override = barOverride,
        onChange = Components.RefreshAll,
    })
    if category == "consumable" then
        layout:Add(visToggles, nil, COMPONENT_GAP)
        Helpers.LayoutDynamicNote(
            layout,
            parent,
            COL_PADDING,
            parent:GetWidth() - COL_PADDING * 2,
            NarrowedNote,
            ctx.relayout
        )
        AddFreeConsumablesRow(parent, layout)
    else
        layout:Add(visToggles, nil, SECTION_GAP)
    end

    local readyCheckHolder = Components.Checkbox(parent, {
        label = L["Options.ReadyCheckOnly"],
        get = function()
            return scope.read("showOnlyOnReadyCheck")
        end,
        override = ToggleOverride("showOnlyOnReadyCheck", L["Options.ReadyCheckOnly"]),
        tooltip = {
            title = L["Options.ReadyCheckOnly"],
            desc = L["Options.ReadyCheckOnly.Desc"],
        },
        onChange = function(checked)
            BR.Config.Set(scope.path("showOnlyOnReadyCheck"), checked)
        end,
    })
    layout:Add(readyCheckHolder, nil, COMPONENT_GAP)

    local hideInPvPMatchHolder = Components.Checkbox(parent, {
        label = L["Options.HidePvPMatchStart"],
        get = function()
            return GetCategoryVisibility(category, "hideInPvPMatch")
        end,
        enabled = function()
            return GetCategoryVisibility(category, "pvp")
        end,
        override = ToggleOverride(PVP_MATCH_KEY, L["Options.HidePvPMatchStart"]),
        disabledReason = L["DisabledReason.PvPDisabled"],
        tooltip = {
            title = L["Options.HidePvPMatchStart"],
            desc = L["Options.HidePvPMatchStart.Desc"],
        },
        onChange = function(checked)
            BR.Config.Set(scope.path(PVP_MATCH_KEY), checked)
        end,
    })
    layout:Add(hideInPvPMatchHolder, nil, COMPONENT_GAP)
end

BR.Options.BuffSections.Visibility = Build

---The content types that a category shows in, one per line, each with the difficulties that it shows in.
---@param category CategoryName
---@return string
function BR.Options.BuffSections.VisibilityFormat(category)
    return BarFormat(function(key)
        return BR.Config.GetScopeSetting(category, key)
    end)
end
