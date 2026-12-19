local _, ns = ...
---@class BR
local BR = ns

-- Must load before every Options/Dialogs and Options/Pages file, which fill these tables.
BR.Options = BR.Options or {}
BR.Options.Dialogs = BR.Options.Dialogs or {}
BR.Options.Pages = BR.Options.Pages or {}
BR.Options.Helpers = BR.Options.Helpers or {}
BR.Options.BuffSections = {}
BR.Options.BuffRow = {}
BR.Options.PreviewHeader = {}

-- ============================================================================
-- SHARED CONSTANTS
-- ============================================================================

BR.Options.Constants = {
    PANEL_WIDTH = 920,
    PANEL_HEIGHT = 670,
    SIDEBAR_WIDTH = 160,
    SIDEBAR_X = 14,
    CONTENT_TOP_OFFSET = 48, -- y offset of the content top, below the header bar
    PANEL_BOTTOM_MARGIN = 14,
    -- The x inset of page content and the right margin of the panel chrome.
    -- 28 aligns the panel title with the sidebar button labels.
    COL_PADDING = 28,
    SECTION_SPACING = 12,
    ITEM_HEIGHT = 22,
    ROW_HOVER_ALPHA = 0.04, -- white tint of a list row under the pointer
    SCROLLBAR_WIDTH = 24,
    COMPONENT_GAP = 6,
    SECTION_GAP = 8,
    BEFORE_HEADER_GAP = 16, -- between the last item of a section and the next section header
    AFTER_HEADER_GAP = 8, -- between the accent line of a section header and its first row
    DROPDOWN_EXTRA = 8, -- extra clearance after a dropdown, except the last row of a group
    DEPENDENT_INDENT = 16, -- x indent of a control under the checkbox that gates it
    CONTENT_INDENT = 10, -- how far content nests under each section header
    PAGE_TOP_PADDING = -16, -- start y of the top VerticalLayout of a page

    -- A dialog declares its own width. These metrics cover the chrome that Helpers.CreateDialog draws.
    DIALOG_MARGIN = 16,
    DIALOG_TITLE_TOP = -12, -- y offset of the dialog title from TOP
    DIALOG_ICON_SIZE = 18,
    DIALOG_MIN_HEIGHT = 80, -- height of a dialog before its body sizes it
    DIALOG_LEVEL = 200,
    DIALOG_FOOTER_H = 44, -- height of the strip under the body that holds the buttons
    DIALOG_FOOTER_INSET = 12, -- y offset of a footer button from the bottom edge
}

-- ============================================================================
-- LOADOUT SCOPES
-- ============================================================================

-- Content tiers where a loadout rule applies, in dropdown order. A key insert or a match
-- start locks gear and talents, so no scope splits by difficulty. Dungeon covers every
-- difficulty, including M+. Arena and Battleground are separate, because their setups differ.
---@type { value: string, labelKey: string }[]
BR.Options.LoadoutScopes = {
    { value = "openWorld", labelKey = "Content.OpenWorld" },
    { value = "dungeon", labelKey = "Content.Dungeon" },
    { value = "delve", labelKey = "Content.Delve" },
    { value = "raid", labelKey = "Content.Raid" },
    { value = "arena", labelKey = "Content.Arena" },
    { value = "battleground", labelKey = "Content.Battleground" },
}

-- Scope to locale key, for a summary line that names one scope.
---@type table<string, string>
BR.Options.LoadoutScopeLabel = {}
for _, scope in ipairs(BR.Options.LoadoutScopes) do
    BR.Options.LoadoutScopeLabel[scope.value] = scope.labelKey
end

-- ============================================================================
-- SIDEBAR GROUPS / PAGE ORDER
-- ============================================================================
-- A page ID must match the key that the page registers on BR.Options.Pages.
-- Each group answers one user question:
--   Buffs:             WHAT do I track?
--   Look & Behavior:   HOW does a reminder look and act?
--   Where & When:      WHEN and WHERE do reminders show?
--   Addon Settings:    WHAT does the addon itself do?
BR.Options.Sidebar = {
    {
        titleKey = "Sidebar.Buffs",
        -- The aura trackers go last, because they show buffs that are present, not missing buffs.
        pages = { "allBuffs", "custom", "loadout", "externals", "combatBuffs" },
    },
    {
        titleKey = "Sidebar.LookBehavior",
        pages = { "general", "categories" },
    },
    {
        titleKey = "Sidebar.WhereWhen",
        pages = { "visibility", "groups" },
    },
    {
        titleKey = "Sidebar.AddonSettings",
        pages = { "addon", "profiles" },
    },
}

-- ============================================================================
-- SHARED HELPERS
-- ============================================================================

local ceil = math.ceil

---The layout height of a text row: the string height, at least 12.
---@param fontString FontString
---@return number
local function TextHeight(fontString)
    local h = ceil(fontString:GetStringHeight())
    if h < 12 then
        return 12
    end
    return h
end
local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local COL_PADDING = BR.Options.Constants.COL_PADDING
local SECTION_GAP = BR.Options.Constants.SECTION_GAP
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING
local Theme = BR.Theme
local TITLE_COLOR_CODE = BR.TITLE_COLOR_CODE

-- The section header owns the vertical rhythm:
--   * It adds BEFORE_HEADER_GAP before every header but the first. The start y of the
--     VerticalLayout supplies the space above the first one.
--   * It resets layout x to COL_PADDING, so the accent line spans the full content width.
--   * It starts the rows at COL_PADDING + CONTENT_INDENT after the header, so later content
--     nests under the accent line. A marked layout adds the mark gutter there. A caller can
--     override this with layout:SetX.
local SEP_OFFSET = 4
local SEP_HEIGHT = 1
local TRAILING_GAP = 8
local AFTER_HEADER_GAP = BR.Options.Constants.AFTER_HEADER_GAP
local BEFORE_HEADER_GAP = BR.Options.Constants.BEFORE_HEADER_GAP
local CONTENT_INDENT = BR.Options.Constants.CONTENT_INDENT

---The count of the own units of a section, at the right end of its title line. A click makes every
---own unit of the section follow All categories.
---@param container table
---@param collect fun(): SectionMark[] The marks of the section now
---@return table count
local function AddOwnCount(container, collect)
    ---The scope of the section, the own units of its marks, and the marks.
    ---@return InheritingScope?, OwnSetting[], ScopeMark[]
    local function Own()
        local states, keys = {}, {}
        for i, mark in ipairs(collect()) do
            local state = mark.state --[[@as ScopeMark]]
            states[i] = state
            for _, key in ipairs(state.keys) do
                keys[#keys + 1] = key
            end
        end
        local entry = states[1] and states[1].scope
        return entry, entry and Helpers.OwnSettings(entry, keys) or {}, states
    end
    local count = Components.FollowCount(container, {
        count = function()
            local _, settings = Own()
            return #settings
        end,
        label = function(n)
            return n == 1 and L["Scope.Status.Own.One"] or L["Scope.Status.Own"]:format(n)
        end,
        follow = function()
            local entry = Own() --[[@as InheritingScope]]
            return L["Override.Section.Follow"]:format(entry.widerName)
        end,
        desc = function()
            local entry, settings = Own()
            entry = entry --[[@as InheritingScope]]
            local lines = {}
            for _, setting in ipairs(settings) do
                local values = {}
                for i, unit in ipairs(setting.units) do
                    values[i] = unit.format(entry.read)
                end
                lines[#lines + 1] =
                    L["Override.Section.Value"]:format(setting.name, table.concat(values, L["Keep.Own.Separator"]))
            end
            return table.concat(lines, "\n")
        end,
        onClick = function()
            local entry, _, states = Own()
            local scope = entry --[[@as InheritingScope]]
            for _, state in ipairs(states) do
                if #Helpers.OwnUnits(scope, state.keys) > 0 then
                    state.reset()
                end
            end
        end,
    })
    return count
end

---A one-line text whose tooltip shows the whole text while it is cut, and the extra tooltip lines.
---@param parent Frame
---@param font string
---@return FontString text
---@return fun(tip?: string) setTip Sets the extra tooltip lines, which show also while the text is whole
function Helpers.TruncatingText(parent, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    local tip ---@type string?
    local hit = CreateFrame("Frame", nil, parent)
    hit:SetAllPoints(text)
    hit:EnableMouse(true)
    hit:SetScript("OnEnter", function()
        if tip or text:IsTruncated() then
            BR.ShowTooltip(hit, text:GetText(), tip, "ANCHOR_TOP")
        end
    end)
    hit:SetScript("OnLeave", BR.HideTooltip)
    return text, function(value)
        tip = value
    end
end

---@param layout table
---@param parent table
---@param text string
---@param trailing? Frame Sits at the right end of the title line. The title is cut before it, with a tooltip
---@return FontString header
function Helpers.LayoutSectionHeader(layout, parent, text, trailing)
    layout:SetX(COL_PADDING)

    layout._sectionCount = layout._sectionCount or 0
    if layout._sectionCount > 0 then
        layout:Space(BEFORE_HEADER_GAP)
    end
    layout._sectionCount = layout._sectionCount + 1

    local container = CreateFrame("Frame", nil, parent)

    local header = trailing and Helpers.TruncatingText(container, "GameFontNormal")
        or container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetWordWrap(false)
    header:SetText(TITLE_COLOR_CODE .. text .. "|r")

    local headerH = ceil(header:GetStringHeight())
    if headerH < 14 then
        headerH = 14
    end

    local sepY = -(headerH + SEP_OFFSET)
    local sepLeft, sepRight = BR.CreateRule(container, "ARTWORK", Theme.sectionRule)
    sepLeft:SetPoint("TOPLEFT", 0, sepY)
    sepLeft:SetPoint("TOPRIGHT", container, "TOP", 0, sepY)
    sepRight:SetPoint("TOPLEFT", container, "TOP", 0, sepY)
    sepRight:SetPoint("TOPRIGHT", 0, sepY)

    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local containerW = parentWidth - COL_PADDING * 2
    if containerW < 1 then
        containerW = 1
    end
    container:SetSize(containerW, headerH + SEP_OFFSET + SEP_HEIGHT)

    layout:Add(container, headerH + SEP_OFFSET + SEP_HEIGHT, AFTER_HEADER_GAP)

    layout:StartRows(COL_PADDING + CONTENT_INDENT)
    local collect = layout:SectionMarks()
    if trailing then
        trailing:SetParent(container)
        header:SetPoint("RIGHT", trailing, "LEFT", -TRAILING_GAP, 0)
    elseif collect then
        trailing = AddOwnCount(container, collect)
    end
    if trailing then
        trailing:ClearAllPoints()
        trailing:SetPoint("RIGHT", container, "TOPRIGHT", 0, -headerH / 2)
    end

    return header
end

---The growth directions of a frame, as dropdown options.
---@param withCenter boolean False for a flow layout, which has no centered growth
---@return DropdownOption[]
function Helpers.DirectionOptions(withCenter)
    local options = { { label = L["Direction.Left"], value = "LEFT" } }
    if withCenter then
        options[#options + 1] = { label = L["Direction.Center"], value = "CENTER" }
    end
    options[#options + 1] = { label = L["Direction.Right"], value = "RIGHT" }
    options[#options + 1] = { label = L["Direction.Up"], value = "UP" }
    options[#options + 1] = { label = L["Direction.Down"], value = "DOWN" }
    return options
end

-- A band groups the sections above one question, for example how the icons look. Its
-- label sits above the first section header of the band, which then adds no gap.
function Helpers.LayoutBandHeader(layout, parent, text)
    layout:SetX(COL_PADDING)
    if (layout._sectionCount or 0) > 0 then
        layout:Space(BEFORE_HEADER_GAP + SECTION_GAP)
    end
    layout._sectionCount = 0
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(label)
    label:SetText(text:upper())
    local h = TextHeight(label)
    layout:AddText(label, h, COMPONENT_GAP)
    return label
end

-- Compact header with no accent line, at the current layout x. It adds the space above
-- itself, so every subsection boundary has the same height. A caller adds no space before it.
function Helpers.LayoutSubsectionHeader(layout, parent, text)
    layout:Space(SECTION_GAP)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    header:SetText(TITLE_COLOR_CODE .. text .. "|r")
    local h = TextHeight(header)
    layout:AddText(header, h, COMPONENT_GAP)
    return header
end

-- Like LayoutSectionNote, but anchored at the current layout x. Use it under a
-- LayoutSubsectionHeader.
function Helpers.LayoutSubsectionNote(layout, parent, text)
    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetJustifyH("LEFT")
    BR.ApplyNoteColor(note)
    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local noteWidth = parentWidth - layout:GetX() - COL_PADDING
    if noteWidth < 1 then
        noteWidth = 1
    end
    note:SetWidth(noteWidth)
    note:SetText(text)
    local h = TextHeight(note)
    layout:AddText(note, h, COMPONENT_GAP)
    return note
end

-- Anchored at COL_PADDING, so the note aligns with the section header and does not nest
-- under it. The layout x stays unchanged, so later controls stay nested.
function Helpers.LayoutSectionNote(layout, parent, text)
    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetJustifyH("LEFT")
    BR.ApplyNoteColor(note)

    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local noteWidth = parentWidth - COL_PADDING * 2
    if noteWidth < 1 then
        noteWidth = 1
    end
    note:SetWidth(noteWidth)
    note:SetText(text)

    local h = TextHeight(note)

    local prevX = layout:GetX()
    layout:SetX(COL_PADDING)
    layout:AddText(note, h, COMPONENT_GAP)
    layout:SetX(prevX)
    return note
end

---A note at x with the text of getText. While the text is nil, the note hides and takes no height.
---@param layout table
---@param parent table
---@param x number
---@param width number
---@param getText fun(): string?
---@param relayout? fun() Called when :Refresh changes the text
---@return table holder Registered in BR.RefreshableComponents, with :Refresh
function Helpers.LayoutDynamicNote(layout, parent, x, width, getText, relayout)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, 1)
    local note = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT")
    note:SetWidth(width)
    note:SetJustifyH("LEFT")
    BR.ApplyNoteColor(note)
    local text = getText()
    local height = 0
    local function Paint()
        note:SetText(text or "")
        height = 0
        if text then
            height = TextHeight(note) + COMPONENT_GAP
        end
        holder:SetShown(text ~= nil)
    end
    Paint()
    local prevX = layout:GetX()
    layout:SetX(x)
    layout:AddDynamic(holder, function()
        return height
    end, 0)
    layout:SetX(prevX)
    function holder:Refresh()
        local now = getText()
        if now ~= text then
            text = now
            Paint()
            if relayout then
                relayout()
            end
        end
    end
    table.insert(BR.RefreshableComponents, holder)
    return holder
end

---The override state of keys that form one unit in one scope: own while the scope stores any
---of them, and a reset removes them all.
---@param getSettings fun(): table? The stored table of the scope
---@param pathOf fun(key: string): string
---@param keys string[] Dotted keys reach into nested tables, for example a content visibility leaf
---@return OverrideState
local function ScopeOverride(getSettings, pathOf, keys)
    local ValueAt = BR.Config.ValueAt
    return {
        isOwn = function()
            local settings = getSettings()
            for _, key in ipairs(keys) do
                if ValueAt(settings, key) ~= nil then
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
                if ValueAt(settings, key) ~= nil then
                    BR.Config.Set(pathOf(key), nil)
                    BR.Config.PruneEmptyTables(settings, key)
                end
            end
        end,
    }
end

-- ============================================================================
-- CASCADE SCOPES
-- ============================================================================
-- The scopes that inherit the values of All categories, for the controls of that scope.

local SCOPE_LABEL_KEYS = {
    all = "Scope.AllCategories",
    raid = "Category.Raid",
    presence = "Category.Presence",
    targeted = "Category.Targeted",
    self = "Category.Self",
    pet = "Category.Pet",
    consumable = "Category.Consumable",
    utility = "Category.Utility",
    custom = "Category.Custom",
    loadout = "Category.Loadout",
    externals = "Externals.Title",
    combatBuffs = "CombatBuffs.Title",
}

-- The content visibility keys with a control on this client. A category can store others, for
-- example from an import of the other client, and they count as no own value.
local CONTROLLED_VISIBILITY_KEYS = { [BR.Config.VisibilityKey("hideInPvPMatch")] = true }
for _, leaf in ipairs(Components.CONTENT_BAR_LEAVES) do
    CONTROLLED_VISIBILITY_KEYS[BR.Config.VisibilityKey(leaf.key, leaf.diffKey)] = true
end

---@param scope PreviewScope
---@return string
function Helpers.ScopeLabel(scope)
    return L[SCOPE_LABEL_KEYS[scope]]
end

---@class InheritingScope
---@field scope CategoryName|AuraTrackerScope
---@field tracker? AuraTrackerScope Absent for a category
---@field settings fun(): table? The stored table of the scope
---@field read fun(key: string): any The value that the scope uses, own or inherited
---@field wider fun(key: string): any The value that the scope inherits
---@field widerName string Names the scope that wider reads
---@field path fun(key: string): string
---@field inherits fun(key: string): boolean

---The column grid of a settings page, over the width of its rows.
---@param contentWidth number
---@param tracks ColumnTracks
---@return ColumnGrid
function Helpers.PageColumns(contentWidth, tracks)
    return Components.ColumnGrid({ width = contentWidth - COL_PADDING * 2 - CONTENT_INDENT, tracks = tracks })
end

---In the order of the scope bar.
---@type InheritingScope[]
Helpers.INHERITING_SCOPES = {}
for _, category in ipairs(BR.AVAILABLE_CATEGORIES) do
    Helpers.INHERITING_SCOPES[#Helpers.INHERITING_SCOPES + 1] = {
        scope = category,
        settings = function()
            return BR.profile.categorySettings[category]
        end,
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
    Helpers.INHERITING_SCOPES[#Helpers.INHERITING_SCOPES + 1] = {
        scope = tracker,
        tracker = tracker,
        settings = function()
            return BR.GetTrackerSettings(tracker)
        end,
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

---@type table<CategoryName|AuraTrackerScope, InheritingScope>
local scopeByName = {}
for _, entry in ipairs(Helpers.INHERITING_SCOPES) do
    scopeByName[entry.scope] = entry
end

---@param scope CategoryName|AuraTrackerScope
---@return InheritingScope
function Helpers.InheritingScopeOf(scope)
    return scopeByName[scope]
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
---@param scope CategoryName|AuraTrackerScope
---@param keys string[]
---@param text? MarkText Without it, the state has no tooltip text
---@return ScopeMark
function Helpers.MarkOverride(scope, keys, text)
    local entry = scopeByName[scope]
    local state = ScopeOverride(entry.settings, entry.path, keys) --[[@as ScopeMark]]
    state.scope, state.keys = entry, keys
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
                if not Helpers.SameValue(read(key), widerRead(key)) then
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
            local own = format(entry.read, function(key)
                local stored = entry.settings()
                return stored ~= nil and BR.Config.ValueAt(stored, key) ~= nil
            end)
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
    return ScopeOverride(entry.settings, entry.path, inherited)
end

---The scopes that inherit a key of the unit, split by whether they store their own value of it.
---@param keys string[]
---@param own boolean True for the scopes with an own value, false for the scopes that follow it
---@return InheritingScope[]
function Helpers.InheritingScopes(keys, own)
    local result = {}
    for _, entry in ipairs(Helpers.INHERITING_SCOPES) do
        local override = UnitOverride(entry, keys)
        if override and override.isOwn() == own then
            result[#result + 1] = entry
        end
    end
    return result
end

---The text that names a set of scopes, and its argument: the name of a single scope, or the count.
---@param base string A locale key with the variants ".One" (a scope name) and ".Trackers"
---@param entries InheritingScope[]
---@return string pattern, string|number scopes
function Helpers.ScopesText(base, entries)
    if #entries == 1 then
        return L[base .. ".One"], Helpers.ScopeLabel(entries[1].scope)
    end
    for _, entry in ipairs(entries) do
        if entry.tracker then
            return L[base .. ".Trackers"], #entries
        end
    end
    return L[base], #entries
end

---@param key string
---@return CascadeFormat
function Helpers.ToggleFormat(key)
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
function Helpers.CascadeUnitOf(key)
    return unitByKey[key]
end

---True for two setting values that are equal, tables such as colors by their contents.
---@param a any
---@param b any
---@return boolean
function Helpers.SameValue(a, b)
    return a == b or (type(a) == "table" and type(b) == "table" and tCompare(a, b))
end

---The names of the scopes as one list, for example "Raid, Pet and Loadout".
---@param entries InheritingScope[]
---@return string
local function JoinScopeNames(entries)
    local names = {}
    for i, entry in ipairs(entries) do
        names[i] = Helpers.ScopeLabel(entry.scope)
    end
    local count = #names
    if count == 1 then
        return names[1]
    end
    return L["Keep.Own.And"]:format(table.concat(names, L["Keep.Own.Separator"], 1, count - 1), names[count])
end

---The sentence that names the scopes that keep their own value of a unit, or nil for no scope.
---@param owners InheritingScope[] The scopes that store their own value of the unit
---@return string?
function Helpers.KeepOwnText(owners)
    if #owners == 0 then
        return nil
    end
    local pattern = #owners == 1 and L["Keep.Own.One"] or L["Keep.Own"]
    return pattern:format(JoinScopeNames(owners))
end

---@class SectionScope
---@field category? CategoryName nil is All categories
---@field path fun(key: string): string The saved path of the key in the scope
---@field read fun(key: string): any The value that the scope uses, own or inherited
---@field settings fun(): table? The table that stores the own values of the scope
---@field write fun(key: string, value: any) Stores the value, then refreshes the panel
---@field set fun(key: string, value: any) Stores the value with no panel refresh, for a slider that writes on each drag
---step. Only for a control whose value no other control reads
---@field mark fun(keys: string[], name: string, text: MarkText, setting?: string): OverrideState? The mark of a control. In All categories, it registers the cascade unit and returns nil
---@field markToggle fun(key: string, name: string): OverrideState? The mark of a checkbox of one key

---The reads, writes and marks of a section body in a category or in All categories.
---@param category? CategoryName nil is All categories
---@return SectionScope
function Helpers.SectionScope(category)
    local path, read, settings
    if category then
        local entry = Helpers.InheritingScopeOf(category)
        path, read, settings = entry.path, entry.read, entry.settings
    else
        path = BR.Config.AllSettingPath
        read = function(key)
            return BR.Config.GetScopeSetting(nil, key)
        end
        settings = function()
            return BR.profile.defaults
        end
    end
    local function mark(keys, name, text, setting)
        if category then
            return Helpers.MarkOverride(category, keys, text)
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
        settings = settings,
        write = function(key, value)
            BR.Config.Set(path(key), value)
            Components.RefreshAll()
        end,
        set = function(key, value)
            BR.Config.Set(path(key), value)
        end,
        mark = mark,
        markToggle = function(key, name)
            return mark({ key }, name, { format = Helpers.ToggleFormat(key) })
        end,
    }
end

---The units among the keys that the scope stores itself: the units that one dot marks. A key outside
---every cascade unit follows no value of All categories, so it counts as no own value.
---@param entry InheritingScope
---@param keys string[]
---@return CascadeUnit[]
function Helpers.OwnUnits(entry, keys)
    local settings = entry.settings()
    local units, seen = {}, {}
    if not settings then
        return units
    end
    for _, key in ipairs(keys) do
        if entry.inherits(key) and BR.Config.ValueAt(settings, key) ~= nil then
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
function Helpers.OwnSettings(entry, keys)
    local settings, byId = {}, {}
    for _, unit in ipairs(Helpers.OwnUnits(entry, keys)) do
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
function Helpers.FollowUnit(keys)
    for _, entry in ipairs(Helpers.InheritingScopes(keys, true)) do
        local override = UnitOverride(entry, keys) --[[@as OverrideState]]
        override.reset()
    end
end

---@param parts table[] Color textures or lines
---@param color RGBA
function Helpers.PaintParts(parts, color)
    for _, part in ipairs(parts) do
        BR.SetThemeColorTexture(part, color)
    end
end

-- ============================================================================
-- SHARED ROWS
-- ============================================================================

---@class IconStyleChoice
---@field options DropdownOption[]
---@field get fun(): IconStyle
---@field onChange fun(value: IconStyle)
---@field enabled fun(): boolean
---@field disabledReason fun(): string

---The icon style choice: its options and its gate, the same on every page that offers it.
---@type IconStyleChoice
Helpers.IconStyleChoice = {
    options = {
        { label = L["Options.IconStyle.Modern"], value = "modern" },
        {
            -- One stored value. The label names the art that the client draws.
            label = BR.ByClient({ retail = L["Options.IconStyle.Blizzard"], forever = L["Options.IconStyle.Forever"] }),
            value = "blizzard",
        },
    },
    get = function()
        return BR.profile.defaults.iconStyle
    end,
    -- The style gates other controls, for example the border of Custom Appearance.
    onChange = function(value)
        BR.Config.Set("defaults.iconStyle", value)
        BR.Components.RefreshAll()
    end,
    enabled = function()
        return BR.Display.IconStyleLock() == nil
    end,
    disabledReason = function()
        if BR.Display.IconStyleLock() == "noArt" then
            return L["DisabledReason.IconStyleNoArt"]
        end
        return L["DisabledReason.IconStyleMasque"]
    end,
}

---@return string
function Helpers.IconStyleBorderReason()
    return L["DisabledReason.IconStyleFrame"]:format(L["Options.IconStyle.Modern"])
end

---Override checkbox plus a live inheritance state label, added to the layout.
---The wording is generic, so every override in the panel reads the same way.
---@param parent table
---@param layout table
---@param opts table Fields: get (fun(): boolean), desc (string tooltip text), onChange (fun(checked: boolean)), enabled? (fun(): boolean), disabledReason? (string)
---@return table holder
function Helpers.AddOverrideRow(parent, layout, opts)
    local holder = Components.Checkbox(parent, {
        label = L["Options.Override"],
        get = opts.get,
        tooltip = { title = L["Options.Override"], desc = opts.desc },
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
        onChange = opts.onChange,
    })

    local stateText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    stateText:SetPoint("LEFT", holder.infoIcon or holder.label, "RIGHT", 10, 0)

    local function refreshState()
        if opts.get() then
            stateText:SetText(L["Options.Override.Overriding"])
            stateText:SetTextColor(1, 0.82, 0)
        else
            stateText:SetText(L["Options.Override.Inherited"])
            stateText:SetTextColor(0.55, 0.55, 0.55)
        end
    end
    refreshState()
    stateText.Refresh = refreshState
    table.insert(BR.RefreshableComponents, stateText)

    layout:Add(holder, nil, COMPONENT_GAP)
    return holder
end

-- ============================================================================
-- GLOW
-- ============================================================================

---Whether the icons of a category warn that a buff runs out.
---@param category CategoryName
---@return boolean
function Helpers.HasExpiration(category)
    return BR.PreviewSamples.ExpiringBuff(category) ~= nil
end

---Whether All categories shows a control: every category of the client uses it, or all but one.
---@param uses fun(category: CategoryName): boolean
---@return boolean shown
---@return CategoryName? lacking The one category that does not use the control, which its tooltip names
function Helpers.InEveryCategory(uses)
    local lacking
    for _, category in ipairs(BR.AVAILABLE_CATEGORIES) do
        if not uses(category) then
            if lacking then
                return false, nil
            end
            lacking = category
        end
    end
    return true, lacking
end

-- ============================================================================
-- SUMMARIES
-- ============================================================================

---Parts of a printed value, joined in one line.
---@param parts string[]
---@return string
function Helpers.JoinParts(parts)
    local text = parts[1] or ""
    for i = 2, #parts do
        text = L["Options.SummaryJoin"]:format(text, parts[i])
    end
    return text
end

-- ============================================================================
-- OFFSET LINK
-- ============================================================================

local OFFSET_NAME = L["Options.TextPositions.Offset"]

---@class OffsetKeys
---@field x string
---@field y string

---The X and Y offsets of a text, which a row opens in the drawer.
---@class OffsetLinkConfig
---@field title string The drawer title: the name of the row
---@field keys OffsetKeys
---@field max number Each field takes -max to max
---@field read fun(key: string): number
---@field write fun(key: string, value: number) Stores the value, then refreshes the panel
---@field reset fun()
---@field canReset? fun(): boolean Default: while an offset is not 0
---@field unit? OverrideState The mark of the offset unit, for the link and the fields. Absent where the scope inherits no key

---The state of the row that holds the link.
---@class OffsetLinkGate
---@field enabled? fun(): boolean
---@field shown? fun(): boolean
---@field disabledReason? string|fun(): string

---@param n number
---@return string
local function Signed(n)
    return n == 0 and "0" or ("%+d"):format(n)
end

---The offsets as the link and the mark tooltip print them.
---@param keys OffsetKeys
---@return CascadeFormat
function Helpers.OffsetFormat(keys)
    return function(read)
        return Helpers.JoinParts({ Signed(read(keys.x)), Signed(read(keys.y)) })
    end
end

---The width of the link at its widest values, for the tail demand of a page grid.
---@param max number
---@return number
function Helpers.OffsetLinkWidth(max)
    return Components.TextLinkWidth(Helpers.OffsetFormat({ x = "x", y = "y" })(function()
        return -max
    end))
end

---@param config OffsetLinkConfig
---@return boolean
local function HasOffset(config)
    return config.read(config.keys.x) ~= 0 or config.read(config.keys.y) ~= 0
end

---@param config OffsetLinkConfig
---@param anchor table
local function OpenOffsetDrawer(config, anchor)
    local Drawer = BR.Options.Dialogs.Drawer
    local fields = {
        {
            key = config.keys.x,
            name = L["Options.TextPositions.OffsetX"],
            desc = L["Options.TextPositions.OffsetX.Desc"],
        },
        {
            key = config.keys.y,
            name = L["Options.TextPositions.OffsetY"],
            desc = L["Options.TextPositions.OffsetY.Desc"],
        },
    }
    Drawer.Open(config.title, nil, anchor, function(layout, body)
        layout:SetX(Components.MARK_GUTTER)
        local labelWidth =
            Components.MeasureSharedLabelWidth({ fields[1].name, fields[2].name }, "GameFontHighlightSmall", 0)
        for _, spec in ipairs(fields) do
            local key = spec.key
            local field = Components.NumberField(body, {
                label = spec.name,
                labelWidth = labelWidth,
                min = -config.max,
                max = config.max,
                unit = "px",
                tooltip = { title = spec.name, desc = spec.desc },
                get = function()
                    return config.read(key)
                end,
                onChange = function(value)
                    config.write(key, value)
                end,
                override = config.unit,
            })
            Drawer.Track(field)
            layout:Add(field, nil, COMPONENT_GAP)
        end
        local reset = BR.CreateButton(body, L["Options.Labels.ResetOffset"], config.reset)
        reset:BindEnabled(config.canReset or function()
            return HasOffset(config)
        end)
        Drawer.Track(reset)
        layout:Add(reset, nil, COMPONENT_GAP)
    end)
end

---The link that opens the offsets of a text in the drawer. The caller places it.
---@param parent table
---@param config OffsetLinkConfig
---@param gate? OffsetLinkGate
---@return TextLink
function Helpers.OffsetLink(parent, config, gate)
    gate = gate or {}
    local format = Helpers.OffsetFormat(config.keys)
    return Components.TextLink(parent, {
        text = function()
            if HasOffset(config) then
                return format(config.read)
            end
            return OFFSET_NAME
        end,
        isSet = function()
            return HasOffset(config)
        end,
        onClick = function(anchor)
            OpenOffsetDrawer(config, anchor)
        end,
        enabled = gate.enabled,
        shown = gate.shown,
        disabledReason = gate.disabledReason,
        name = OFFSET_NAME,
        override = config.unit,
    })
end

-- ============================================================================
-- TEXT ROWS
-- ============================================================================
-- Rows of one element type share their label width, so their controls line up.

local TEXT_ROW_HEIGHT = 26
local TEXT_ROW_LIST_W = 92
local TEXT_ROW_GAP = 14
local TEXT_ROW_INNER_GAP = 4

---@class TextRowField
---@field label string
---@field min number
---@field max number
---@field step? number
---@field unit? string
---@field get fun(): number
---@field set fun(value: number)

---@class TextRowList
---@field options table[]
---@field get fun(): string
---@field set fun(value: string)

---The checkbox at the start of a row. Unticked, it hides every other control of the row.
---@class TextRowToggle
---@field get fun(): boolean
---@field set fun(checked: boolean)
---@field kinds? TextRowList The kinds of "on", in a dropdown beside the checkbox

---@class TextRowBase: MarkConfig
---@field label string
---@field labelWidth number Shared by the rows of one element type
---@field enabled? fun(): boolean
---@field disabledReason? string|fun(): string
---@field tooltip? TooltipText

---A number field of a text row.
---@param frame table
---@param labelWidth number
---@param spec TextRowField
---@param opts TextRowBase
---@return table holder
local function NewTextField(frame, labelWidth, spec, opts)
    return Components.NumberField(frame, {
        label = spec.label,
        labelWidth = labelWidth,
        min = spec.min,
        max = spec.max,
        step = spec.step or 1,
        unit = spec.unit,
        get = spec.get,
        onChange = spec.set,
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
    })
end

---@param label string
---@return number
local function FieldLabelWidth(label)
    return Components.MeasureSharedLabelWidth({ label }, "GameFontHighlightSmall", 0) + TEXT_ROW_INNER_GAP
end

---The checkbox at the start of a row, at its left edge, and the dropdown of `toggle.kinds` in the list column.
---@param row table
---@param opts TextRowBase
---@param toggle TextRowToggle
---@param tooltip? TooltipText
---@return table check
---@return table? dropdown
local function NewRowHead(row, opts, toggle, tooltip)
    local check = Components.Checkbox(row, {
        label = opts.label,
        labelWidth = opts.labelWidth,
        holderWidth = opts.labelWidth + TEXT_ROW_GAP + 10,
        tooltip = tooltip,
        get = toggle.get,
        onChange = toggle.set,
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
    })
    check:SetPoint("LEFT", row, "LEFT", 0, 0)

    local listX = check.labelOffset + opts.labelWidth + TEXT_ROW_GAP
    local kinds = toggle.kinds
    local dropdown
    if kinds then
        dropdown = Components.Dropdown(row, {
            label = "",
            labelWidth = 0,
            width = TEXT_ROW_LIST_W,
            options = kinds.options,
            get = kinds.get,
            onChange = kinds.set,
            enabled = opts.enabled,
            disabledReason = opts.disabledReason,
        })
        dropdown:SetPoint("LEFT", row, "LEFT", listX, 0)
    end
    return check, dropdown
end

---@class TextRowOpts: TextRowBase
---@field toggle? TextRowToggle
---@field sizes? TextRowField[]
---@field offsets? OffsetLinkConfig

---One text row with every control on its line, added to the layout. A row with marks is one
---cascade unit: one dot covers all its controls.
---@param layout table
---@param parent table
---@param opts TextRowOpts
---@return table row
---@return table last The rightmost control, for a caller that appends one
function Helpers.LayoutTextRow(layout, parent, opts)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(parent:GetWidth(), TEXT_ROW_HEIGHT)

    local toggle = opts.toggle
    local tooltip = opts.tooltip
    local check, dropdown, position
    if toggle then
        check, dropdown = NewRowHead(row, opts, toggle, tooltip)
        position = check
    else
        position = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        position:SetWidth(opts.labelWidth)
        position:SetJustifyH("LEFT")
        position:SetText(opts.label)
        -- A checkbox carries its own tooltip. A plain label gets one over it.
        position:SetPoint("LEFT", row, "LEFT", 0, 0)
        if tooltip then
            Components.LabelTooltip(row, position, tooltip)
        end
    end

    local controls = {}
    local last = position
    ---@param control table
    ---@param gap number
    local function Append(control, gap)
        control:SetPoint("LEFT", last, "RIGHT", gap, 0)
        controls[#controls + 1] = control
        last = control
    end
    local function LineField(spec, gap)
        Append(NewTextField(row, FieldLabelWidth(spec.label), spec, opts), gap)
    end
    local firstGap = 5
    if dropdown then
        controls[#controls + 1] = dropdown
        last = dropdown
        firstGap = TEXT_ROW_GAP
    end
    for _, size in ipairs(opts.sizes or {}) do
        LineField(size, firstGap)
        firstGap = TEXT_ROW_GAP
    end

    local offsets = opts.offsets
    if offsets then
        local link = Helpers.OffsetLink(row, offsets, {
            enabled = opts.enabled,
            shown = toggle and toggle.get,
            disabledReason = opts.disabledReason,
        })
        link:SetPoint("LEFT", last, "RIGHT", TEXT_ROW_GAP, 0)
        last = link
    end

    if toggle or opts.enabled then
        function row:Refresh()
            local shown = not toggle or toggle.get()
            for _, control in ipairs(controls) do
                control:SetShown(shown)
            end
            -- A checkbox head dims itself.
            if not toggle then
                local color = (not opts.enabled or opts.enabled()) and Theme.text or Theme.textDisabled
                BR.SetThemeTextColor(position, color)
            end
        end
        row:Refresh()
        table.insert(BR.RefreshableComponents, row)
    end
    Components.AttachMark(row, opts)

    layout:Add(row, TEXT_ROW_HEIGHT, COMPONENT_GAP)
    return row, last
end

local SUB_ICON_SIDE_LABEL = L["Options.SubIconSide"]
---The four sides of an icon, as dropdown options.
---@type DropdownOption[]
Helpers.ICON_SIDE_OPTIONS = {
    { label = L["Direction.Bottom"], value = "BOTTOM" },
    { label = L["Direction.Top"], value = "TOP" },
    { label = L["Direction.Left"], value = "LEFT" },
    { label = L["Direction.Right"], value = "RIGHT" },
}

---@return number
local function SubIconSideFieldWidth()
    local names = {}
    for i, option in ipairs(Helpers.ICON_SIDE_OPTIONS) do
        names[i] = option.label
    end
    return Components.DropdownWidth(names, 60)
end

---The track demands of Helpers.SubIconSideDropdown, indented under its gate.
---@return ColumnTracks
function Helpers.SubIconSideColumns()
    return {
        name = BR.Options.Constants.DEPENDENT_INDENT + Components.DropdownLabelWidth(SUB_ICON_SIDE_LABEL),
        field = SubIconSideFieldWidth(),
    }
end

---@alias GatedStyle "dim"|"hide"

---A dropdown of the side where the row of alternatives of a category opens.
---@param parent table
---@param category CategoryName
---@param labelWidth number
---@param width number
---@param gate GatedStyle How the dropdown shows while the row cannot open
---@param disabledReason? string The reason of a dimmed dropdown
---@return table holder
function Helpers.SubIconSideDropdown(parent, category, labelWidth, width, gate, disabledReason)
    local function canOpen()
        return BR.Config.CanOpenRow(category)
    end
    local enabled, shown
    if gate == "dim" then
        enabled = canOpen
    else
        shown = canOpen
    end
    return Components.Dropdown(parent, {
        label = SUB_ICON_SIDE_LABEL,
        labelWidth = labelWidth,
        width = width,
        options = Helpers.ICON_SIDE_OPTIONS,
        get = function()
            return BR.profile.categorySettings[category].subIconSide
        end,
        enabled = enabled,
        disabledReason = disabledReason,
        shown = shown,
        onChange = function(value)
            BR.Config.Set("categorySettings." .. category .. ".subIconSide", value)
        end,
    })
end

---@class IconDisplayModeRowOpts
---@field tooltipDesc? string
---@field setting string Path of the IconDisplayMode setting under BR.Config
---@field category CategoryName Owns the side of the alternatives
---@field descs table<IconDisplayMode, string>
---@field columns ColumnGrid

local DISPLAY_MODE_LABELS = {
    { value = "sub_icons", key = "Options.DisplayMode.SubIcons" },
    { value = "icon_only", key = "Options.DisplayMode.IconOnly" },
    { value = "expanded", key = "Options.DisplayMode.Expanded" },
}

local DISPLAY_MODE_FIELD_W = 130

local DISPLAY_MODE_LABEL = L["Options.DisplayMode"]

---@return number
local function DisplayModeFieldWidth()
    local names = {}
    for i, mode in ipairs(DISPLAY_MODE_LABELS) do
        names[i] = L[mode.key]
    end
    return Components.DropdownWidth(names, DISPLAY_MODE_FIELD_W)
end

---The track demands of Helpers.LayoutIconDisplayModeRow.
---@return ColumnTracks
function Helpers.IconDisplayModeColumns()
    return {
        name = Components.DropdownLabelWidth(DISPLAY_MODE_LABEL),
        mid1 = Components.DropdownHolderWidth(0, DisplayModeFieldWidth()),
        name2 = Components.MeasureSharedLabelWidth({ SUB_ICON_SIDE_LABEL }, "GameFontHighlightSmall", 0),
    }
end

---The row of the icon display mode, with the side of the alternatives on line 2.
---@param layout table
---@param parent table
---@param opts IconDisplayModeRowOpts
function Helpers.LayoutIconDisplayModeRow(layout, parent, opts)
    local columns = opts.columns
    local options = {}
    for i, mode in ipairs(DISPLAY_MODE_LABELS) do
        options[i] = { value = mode.value, label = L[mode.key], desc = opts.descs[mode.value] }
    end
    local modeHolder = Components.Dropdown(parent, {
        label = DISPLAY_MODE_LABEL,
        labelWidth = columns:LabelWidth(),
        width = DisplayModeFieldWidth(),
        get = function()
            return BR.Config.Get(opts.setting)
        end,
        options = options,
        tooltip = opts.tooltipDesc and { title = DISPLAY_MODE_LABEL, desc = opts.tooltipDesc },
        onChange = function(val)
            BR.Config.Set(opts.setting, val)
            Components.RefreshAll()
        end,
    })
    local sideHolder =
        Helpers.SubIconSideDropdown(parent, opts.category, columns:Line2LabelWidth(), SubIconSideFieldWidth(), "hide")
    local x = layout:GetX()
    layout:AddRow({ { modeHolder, x }, { sideHolder, x + columns:X(2) } }, COMPONENT_GAP)
end

---A small speaker button that plays the current sound.
---@param parent table
---@param getValue fun(): string? Stored sound value
---@return table button
function Helpers.SoundPreviewButton(parent, getValue)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(16, 16)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetAtlas("chatframe-button-icon-voicechat")
    icon:SetVertexColor(0.72, 0.72, 0.76)

    button:SetScript("OnEnter", function(self)
        icon:SetVertexColor(1, 1, 1)
        BR.ShowTooltip(self, L["Options.Sound.Preview"], nil, "ANCHOR_RIGHT")
    end)
    button:SetScript("OnLeave", function()
        icon:SetVertexColor(0.72, 0.72, 0.76)
        BR.HideTooltip()
    end)
    button:SetScript("OnClick", function()
        local file = BR.Sounds.Resolve(getValue())
        if file then
            PlaySoundFile(file, "Master")
        end
    end)

    return button
end

-- ============================================================================
-- LIST EDITOR
-- ============================================================================
-- The Add button sits above the list, so it stays reachable when the list grows.

local LIST_ADD_BUTTON_HEIGHT = 22
local LIST_ROW_HOVER_ALPHA = BR.Options.Constants.ROW_HOVER_ALPHA

-- Default row frame: a plain, full-width hover strip. A page that needs
-- persistent child widgets passes its own config.createRow.
local function DefaultListRow(parent)
    local row = CreateFrame("Frame", nil, parent)

    local hover = row:CreateTexture(nil, "BACKGROUND")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0)
    row.hover = hover

    row:SetScript("OnEnter", function(self)
        self.hover:SetColorTexture(1, 1, 1, LIST_ROW_HOVER_ALPHA)
    end)
    row:SetScript("OnLeave", function(self)
        self.hover:SetColorTexture(1, 1, 1, 0)
    end)
    row:EnableMouse(true)

    return row
end

---@class ListEditorSecondaryButton
---@field label string
---@field width? number
---@field onClick fun(render: fun())

---@class ListEditorConfig
---@field header? string
---@field note? string
---@field warning? string Amber note under the note
---@field addLabel string
---@field addWidth? number
---@field onAdd fun(render: fun()) Opens the editor dialog, with render as its refresh callback
---@field secondaryButton? ListEditorSecondaryButton Sits right of the Add button
---@field rowHeight number
---@field emptyText string
---@field createRow? fun(parent: table): table For rows with persistent child widgets
---@field getItems fun(): table[] Sorted, opaque to the editor
---@field fillRow fun(row: table, item: table, render: fun()) Fills a pooled row

---Builds a list-editor page body. The returned render has run one time and reruns when the page shows.
---@param content table Page content frame (scroll child)
---@param scrollFrame table Page ScrollableContainer (for GetContentWidth)
---@param config ListEditorConfig
---@return function render
function Helpers.ListEditor(content, scrollFrame, config)
    local contentWidth = scrollFrame:GetContentWidth()
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING })

    if config.header then
        Helpers.LayoutSectionHeader(layout, content, config.header)
    end
    if config.note then
        Helpers.LayoutSectionNote(layout, content, config.note)
    end
    if config.warning then
        Helpers.LayoutSectionNote(layout, content, "|cffe0b34d" .. config.warning .. "|r")
    end

    local rowHeight = config.rowHeight
    local createRow = config.createRow or DefaultListRow

    local Render
    local addBtn = BR.CreateButton(content, config.addLabel, function()
        config.onAdd(Render)
    end)
    addBtn:SetSize(config.addWidth or 160, LIST_ADD_BUTTON_HEIGHT)
    layout:Add(addBtn, LIST_ADD_BUTTON_HEIGHT, SECTION_GAP)

    if config.secondaryButton then
        local secondary = BR.CreateButton(content, config.secondaryButton.label, function()
            config.secondaryButton.onClick(Render)
        end)
        secondary:SetSize(config.secondaryButton.width or 100, LIST_ADD_BUTTON_HEIGHT)
        secondary:SetPoint("LEFT", addBtn, "RIGHT", COMPONENT_GAP, 0)
    end

    local listX = layout:GetX()
    local listWidth = contentWidth - listX - COL_PADDING
    local listTopY = layout:GetY()
    local listContainer = CreateFrame("Frame", nil, content)
    listContainer:SetPoint("TOPLEFT", content, "TOPLEFT", listX, listTopY)
    listContainer:SetWidth(listWidth)
    listContainer:SetHeight(1)

    local rowPool = {}
    local rowCount = 0

    local emptyText = listContainer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    emptyText:SetPoint("TOPLEFT", 8, -8)
    emptyText:SetJustifyH("LEFT")
    emptyText:SetText(config.emptyText)
    emptyText:Hide()

    local function UpdateContentHeight()
        content:SetHeight(math.abs(listTopY) + listContainer:GetHeight() + 30)
    end

    local function AcquireRow(index)
        local row = rowPool[index]
        if not row then
            row = createRow(listContainer)
            rowPool[index] = row
        end
        row:SetHeight(rowHeight)
        row:SetWidth(listWidth)
        row:ClearAllPoints()
        row:Show()
        return row
    end

    Render = function()
        for i = 1, rowCount do
            rowPool[i]:Hide()
        end
        rowCount = 0

        local items = config.getItems()

        if #items == 0 then
            emptyText:Show()
            listContainer:SetHeight(rowHeight)
            UpdateContentHeight()
            return
        end
        emptyText:Hide()

        local y = 0
        for _, item in ipairs(items) do
            rowCount = rowCount + 1
            local row = AcquireRow(rowCount)
            row:SetPoint("TOPLEFT", listContainer, "TOPLEFT", 0, y)
            config.fillRow(row, item, Render)
            y = y - rowHeight
        end

        listContainer:SetHeight(-y)
        UpdateContentHeight()
    end

    Render()

    -- Re-render when the page becomes active. A slash command or a dialog on
    -- another page can change the list while the page is hidden.
    local refreshHook = CreateFrame("Frame", nil, listContainer)
    refreshHook:SetSize(1, 1)
    function refreshHook:Refresh()
        Render()
    end
    table.insert(BR.RefreshableComponents, refreshHook)

    return Render
end

-- ============================================================================
-- ROOT-PROFILE & DEFAULTS GETTERS / SETTERS
-- ============================================================================
-- Use these only for a plain truthy or equality read. If an onChange has side effects,
-- write an explicit closure, so the call site shows them.

function Helpers.MakeProfileGetter(key)
    return function()
        return BR.profile[key]
    end
end

function Helpers.MakeProfileSetter(key)
    return function(value)
        BR.Config.Set(key, value)
    end
end

function Helpers.MakeDefaultsGetter(key)
    return function()
        return BR.profile.defaults[key]
    end
end

function Helpers.MakeDefaultsSetter(key)
    return function(value)
        BR.Config.Set("defaults." .. key, value)
    end
end

---@param minutes number
---@return string
function Helpers.FormatMinutes(minutes)
    if minutes == 0 then
        return L["Common.Off"]
    end
    return string.format("%.1f", minutes):gsub("%.0$", "") .. " " .. L["Options.Min"]
end

-- ============================================================================
-- DIALOG SHELL HELPERS
-- ============================================================================

-- For a dialog whose body differs per open. A frame is never destroyed, so the shell
-- builds on the first open and stays. The body is replaced on each open and released on close.
-- Every component registers itself, and RefreshAll drops a holder only when its parent is nil.
-- So the caller must Track every holder of the body, or the holder refreshes after the close.
---@class DialogController
---@field dialog table? panel frame, nil until the first Open
---@field Open fun(self: table, titleText?: string): table, table body, dialog
---@field Track fun(self: table, holder: table): table
---@field SetIcon fun(self: table, texture: string|number)
---@field Close fun(self: table)

---@class DialogConfig
---@field name string Global frame name
---@field width number
---@field height? number A caller that sizes per open can omit it
---@field level? number
---@field strata? string
---@field titleY? number Title offset from TOP
---@field icon? boolean Reserves a header icon, set per open with :SetIcon
---@field bodyInset? {x: number, y: number} TOPLEFT inset of the body, which otherwise fills the panel
---@field onTearDown? fun() Runs before the body is released, for per-open state that :Track does not cover

---@param config DialogConfig
---@return DialogController
function Helpers.CreateDialog(config)
    local C = BR.Options.Constants
    local controller = { holders = {} }
    local dialog, titleFS, iconTex, body

    local function TearDown()
        BR.HideOptionsTooltip()
        if config.onTearDown then
            config.onTearDown()
        end
        for _, holder in ipairs(controller.holders) do
            Components.Unregister(holder)
        end
        wipe(controller.holders)
        if body then
            body:Hide()
            body:SetParent(nil)
            body = nil
            Components.PruneEditBoxes()
        end
    end

    local function Ensure()
        if dialog then
            return dialog
        end

        dialog = BR.CreatePanel(config.name, config.width, config.height or C.DIALOG_MIN_HEIGHT, {
            level = config.level or C.DIALOG_LEVEL,
            strata = config.strata,
            dialog = true,
        })
        -- CreateFrame returns a shown frame, and the body is built after this.
        dialog:Hide()

        if config.icon then
            iconTex = BR.CreateBuffIcon(dialog, C.DIALOG_ICON_SIZE)
            iconTex:SetPoint("TOPLEFT", (config.bodyInset and config.bodyInset.x) or C.DIALOG_MARGIN, -7)
        end

        titleFS = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        BR.ApplyTitleColor(titleFS)
        if iconTex then
            titleFS:SetPoint("LEFT", iconTex, "RIGHT", 8, 0)
        else
            titleFS:SetPoint("TOP", 0, config.titleY or C.DIALOG_TITLE_TOP)
        end

        BR.AddCloseButton(dialog)
        dialog:SetScript("OnHide", TearDown)

        controller.dialog = dialog
        return dialog
    end

    ---Discard the previous body and start a fresh one. Parent every widget of
    ---this open to the returned body, never to the dialog.
    function controller:Open(titleText)
        Ensure()
        -- Hide first: OnHide releases the previous body.
        dialog:Hide()
        TearDown()

        if titleText then
            titleFS:SetText(titleText)
        end

        body = CreateFrame("Frame", nil, dialog)
        local inset = config.bodyInset
        if inset then
            body:SetPoint("TOPLEFT", inset.x, -inset.y)
            body:SetSize(config.width - inset.x * 2, 1)
        else
            body:SetAllPoints()
        end
        return body, dialog
    end

    ---Register a component holder for release on close.
    function controller:Track(holder)
        controller.holders[#controller.holders + 1] = holder
        return holder
    end

    function controller:SetIcon(texture)
        if not iconTex then
            return
        end
        iconTex:SetTexture(texture)
    end

    function controller:Close()
        if dialog then
            dialog:Hide()
        end
    end

    return controller
end

-- ============================================================================
-- PAGE CONTEXT
-- ============================================================================

-- Built on first use, after BR.L holds the locale strings.
local categoryLabelsCache = nil
local function GetCategoryLabels()
    if categoryLabelsCache then
        return categoryLabelsCache
    end
    categoryLabelsCache = {
        raid = L["Category.RaidBuffs"],
        presence = L["Category.PresenceBuffs"],
        targeted = L["Category.TargetedBuffs"],
        self = L["Category.SelfBuffs"],
        pet = L["Category.PetReminders"],
        consumable = L["Category.Consumables"],
        utility = L["Category.UtilityReminders"],
        custom = L["Category.CustomBuffs"],
        loadout = L["Category.LoadoutReminders"],
    }
    return categoryLabelsCache
end

BR.Options.GetCategoryLabels = GetCategoryLabels

-- ============================================================================
-- GROUP CHOICES
-- ============================================================================

local CHOICE_CATEGORY = "category"
local CHOICE_NEW = "new"

---A group id, "category" for a buff that shows with its category, or "new" for a new group.
---@alias GroupChoiceValue string|"category"|"new"

---@class GroupChoice : ContextMenuButton
---@field value GroupChoiceValue
---@field name string The label without the " (here)" suffix

---@class BuffOfKey
---@field name string
---@field category CategoryName
---@field def BuffDef

---The buff of a setting key.
---@param settingKey string The groupId of the buff, else its key
---@return BuffOfKey? nil when the client lacks the buff
function Helpers.BuffOfKey(settingKey)
    for category, buffs in pairs(BR.BuffData.buffTables) do
        for _, def in ipairs(buffs) do
            if BR.Config.GetBuffSettingKey(def) == settingKey then
                local group = def.groupId and BR.BuffGroups[def.groupId]
                return { name = group and group.displayName or def.name, category = category, def = def }
            end
        end
    end
    return nil
end

---Move a member to the group of a choice. "New group" creates a group named after the member, with the
---layout of the group that it leaves.
---@param member GroupMember
---@param value GroupChoiceValue
local function ChooseGroup(member, value)
    local Groups = BR.Groups
    if member.kind == "category" then
        local toId = value
        if value == CHOICE_NEW then
            toId = Groups.Create(Groups.OfCategory(member.key), BR.CATEGORY_LABELS[member.key])
        end
        Groups.MoveCategory(member.key, toId)
    else
        local buff = Helpers.BuffOfKey(member.key) --[[@as BuffOfKey]]
        local toId = value ---@type string?
        if value == CHOICE_NEW then
            toId = Groups.Create(Groups.OfBuff(member.key, buff.category), buff.name)
        elseif value == CHOICE_CATEGORY then
            toId = nil
        end
        Groups.MoveBuff(member.key, buff.category, toId)
    end
    Components.RefreshAll()
end

---The tooltip line that names the group of the category of a buff.
---@param buff BuffOfKey
---@return string
function Helpers.CategoryShowsIn(buff)
    local Groups = BR.Groups
    return L["Groups.CategoryShowsIn"]:format(Groups.Name(Groups.OfCategory(buff.category)))
end

---Every choice of where a member shows: the groups in page order, a divider, then "New group". A buff
---gets "With its category" first. Each choice moves the member on click.
---@param member GroupMember A buff member only of a buff that the client has
---@return (GroupChoice|"divider")[] choices
---@return GroupChoiceValue current
function Helpers.GroupChoices(member)
    local Groups = BR.Groups
    local choices = {}
    local current ---@type GroupChoiceValue
    if member.kind == "category" then
        current = Groups.OfCategory(member.key)
    else
        current = Groups.OwnGroup(member.key) or CHOICE_CATEGORY
        local buff = Helpers.BuffOfKey(member.key) --[[@as BuffOfKey]]
        local label = L["Groups.WithCategory"]:format(Groups.Name(Groups.OfCategory(buff.category)))
        local here = current == CHOICE_CATEGORY
        choices[1] = {
            label = here and L["Groups.Here"]:format(label) or label,
            name = label,
            value = CHOICE_CATEGORY,
            disabled = here,
            onClick = function()
                ChooseGroup(member, CHOICE_CATEGORY)
            end,
        }
        choices[2] = "divider"
    end
    for _, id in ipairs(Groups.Ids()) do
        local name = Groups.Name(id)
        if not Groups.Get(id).enabled then
            name = L["Groups.Off"]:format(name)
        end
        choices[#choices + 1] = {
            label = id == current and L["Groups.Here"]:format(name) or name,
            name = name,
            value = id,
            disabled = id == current,
            onClick = function()
                ChooseGroup(member, id)
            end,
        }
    end
    choices[#choices + 1] = "divider"
    choices[#choices + 1] = {
        label = L["Groups.NewGroupEntry"],
        name = L["Groups.NewGroupEntry"],
        value = CHOICE_NEW,
        onClick = function()
            ChooseGroup(member, CHOICE_NEW)
        end,
    }
    return choices, current
end

---@class GroupDropdownConfig
---@field label string
---@field labelWidth number
---@field width number
---@field tooltip? TooltipText

---A dropdown of the group choices of a member. Its check marks the current choice, so the entries
---leave out the " (here)" suffix.
---@param parent table
---@param member GroupMember A buff member only of a buff that the client has
---@param config GroupDropdownConfig
---@return table holder
function Helpers.GroupDropdown(parent, member, config)
    local choices ---@type (GroupChoice|"divider")[]
    local current ---@type GroupChoiceValue
    ---@return DropdownEntry[]
    local function options()
        choices, current = Helpers.GroupChoices(member)
        local list = {}
        for i, choice in ipairs(choices) do
            list[i] = choice == "divider" and choice or { label = choice.name, value = choice.value }
        end
        return list
    end
    local holder = Components.Dropdown(parent, {
        label = config.label,
        labelWidth = config.labelWidth,
        width = config.width,
        tooltip = config.tooltip,
        options = options(),
        get = function()
            return current
        end,
        onChange = function(value)
            if value == current then
                return
            end
            for _, choice in ipairs(choices) do
                if choice ~= "divider" and choice.value == value then
                    choice.onClick()
                    return
                end
            end
        end,
    })
    local refresh = holder.Refresh
    function holder:Refresh()
        self.dropdown:SetOptions(options())
        refresh(self)
    end
    return holder
end
