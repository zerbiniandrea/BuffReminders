local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- PER-BUFF SETTINGS: DRAWER + EDITOR
-- ============================================================================
-- An All Buffs row link opens one of two surfaces. The drawer is a popover beside
-- the row with the small settings of the buff. The editor is a focused panel for a
-- special section that is a full editor. Neither surface holds Enable, because the
-- row checkbox owns it. The module builds the body on each open of the shared drawer or
-- of the editor. Teardown must unregister every holder that the body created.

local L = BR.L
local Components = BR.Components
local CreateButton = BR.CreateButton
local Classes = BR.Classes
local Sounds = BR.Sounds
local Drawer = BR.Options.Dialogs.Drawer
local ConsumableWhere = BR.Options.ConsumableWhere

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT

local Theme = BR.Theme
local CELL_EDGE = Theme.cell.edge
local CELL_EDGE_SELECTED = Theme.cell.selected
local CELL_CHECK = Theme.cell.check

---What a buff row passes to the drawer and the editor.
---@class BuffPanelInfo
---@field entry BuffIndexEntry
---@field icons number[]
---@field readyCheckOnly boolean
---@field freeConsumable? boolean

-- ============================================================================
-- SHOW MODELS
-- ============================================================================
-- Each model gives the values of a Show dropdown, ordered from least to most visible.

---@class ShowOption
---@field value string
---@field label string
---@field desc? string Only where the label leaves out who sees the reminder or where it shows

---@class ShowModel
---@field label? string The row label. nil: "Show"
---@field hint? string A line above the row
---@field desc? string The first part of the label tooltip
---@field options ShowOption[]
---@field get fun(): string
---@field set fun(value: string)

local SHOW_READY_CHECK = { value = "readyCheck", label = L["BuffPanel.Show.ReadyCheck"] }
local SHOW_READY_CHECK_SOLO = { value = "readyCheckSolo", label = L["BuffPanel.Show.ReadyCheckSolo"] }
local SHOW_CASTER = { value = "casterOnly", label = L["BuffPanel.Show.Caster"], desc = L["BuffPanel.Show.Caster.Desc"] }
local SHOW_ALWAYS = { value = "always", label = L["BuffPanel.Show.Always"] }
local SHOW_ALWAYS_PLAIN = { value = "always", label = L["Common.Always"] }

-- A buff with no mode setting of its own. readyCheckOnlyOverrides[key]: nil = ready check only, false = always.
---@return ShowModel
local function MakePerBuffShowModel(key)
    return {
        options = { SHOW_READY_CHECK, SHOW_ALWAYS },
        get = function()
            local overrides = BR.profile.readyCheckOnlyOverrides
            return overrides and overrides[key] == false and "always" or "readyCheck"
        end,
        set = function(value)
            local override
            if value == "always" then
                override = false
            end
            BR.Config.Set("readyCheckOnlyOverrides." .. key, override)
        end,
    }
end

---@param configKey ReadyCheckSettingKey|StockPlaceSettingKey
---@param options ShowOption[]
---@param extras? { label?: string, hint?: string, desc?: string }
---@return ShowModel
local function MakeModeShowModel(configKey, options, extras)
    local path = "defaults." .. configKey
    extras = extras or {}
    return {
        label = extras.label,
        hint = extras.hint,
        desc = extras.desc,
        options = options,
        get = function()
            return BR.Config.Get(path)
        end,
        set = function(value)
            BR.Config.Set(path, value)
        end,
    }
end

---@param configKey ReadyCheckSettingKey
---@param hint string
---@param desc string
---@return ShowModel
local function MakeConjureShowModel(configKey, hint, desc)
    return MakeModeShowModel(configKey, {
        { value = "casterOnly", label = L["BuffPanel.Show.ReadyCheck"] },
        {
            value = "casterInstance",
            label = L["Content.DungeonsAndRaids"],
            desc = L["BuffPanel.Show.Instance.Desc"],
        },
        SHOW_ALWAYS_PLAIN,
    }, { label = L["BuffPanel.Show.Others"], hint = hint, desc = desc })
end

---@param configKey StockPlaceSettingKey
---@param hint? string
---@return ShowModel
local function MakeStockShowModel(configKey, hint)
    return MakeModeShowModel(configKey, {
        { value = "rested", label = L["BuffPanel.Show.Rested"] },
        {
            value = "restedOrDrop",
            label = L["BuffPanel.Show.RestedOrDrop"],
            desc = L["BuffPanel.Show.RestedOrDrop.Desc"]:format(BR.DROP_WARNING_SECONDS),
        },
        SHOW_ALWAYS_PLAIN,
    }, { hint = hint, desc = L["BuffPanel.Show.Rested.Desc"] })
end

---@type table<string, fun(info: BuffPanelInfo): ShowModel>
local SHOW_MODELS = {
    healthstone = function()
        return MakeModeShowModel("healthstoneVisibility", { SHOW_READY_CHECK, SHOW_CASTER, SHOW_ALWAYS })
    end,
    soulstone = function()
        return MakeModeShowModel(
            "soulstoneVisibility",
            { SHOW_READY_CHECK, SHOW_READY_CHECK_SOLO, SHOW_CASTER, SHOW_ALWAYS }
        )
    end,
    manaGem = function()
        return MakeModeShowModel("manaGemVisibility", { SHOW_READY_CHECK, SHOW_ALWAYS_PLAIN })
    end,
    conjuredFood = function()
        return MakeConjureShowModel(
            "conjuredFoodVisibility",
            L["BuffPanel.ConjuredFood.Hint"],
            L["BuffPanel.ConjuredFood.Others.Desc"]
        )
    end,
    conjuredWater = function()
        return MakeConjureShowModel(
            "conjuredWaterVisibility",
            L["BuffPanel.ConjuredWater.Hint"],
            L["BuffPanel.ConjuredWater.Others.Desc"]
        )
    end,
    lowWater = function()
        return MakeStockShowModel(
            "lowWaterPlace",
            BR.ByClient({ retail = L["Tooltip.HealersOnly.Desc"], forever = BR.NONE })
        )
    end,
    lowReagents = function()
        return MakeStockShowModel("reagentPlace")
    end,
}

local DRAWER_LABEL_W = Drawer.LABEL_WIDTH
local DRAWER_FIELD_W = Drawer.FIELD_WIDTH
local EDITOR_BODY_X = 16
local EDITOR_BODY_TOP = 44

-- ============================================================================
-- BUFF-SPECIFIC SECTIONS
-- ============================================================================
-- Each builder appends this buff's extra controls to the body layout.

local function AddSpecialCheckbox(surface, opts)
    local holder = Components.Checkbox(surface.body, {
        label = opts.label,
        get = opts.get,
        tooltip = opts.tooltip,
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
        onChange = opts.onChange,
    })
    Drawer.Track(holder)
    surface.layout:Add(holder, nil, COMPONENT_GAP)
    return holder
end

---@class CountFieldOptions
---@field label string
---@field desc string
---@field min number
---@field max number
---@field get fun(): number
---@field onChange fun(value: number)
---@field formatValue? fun(value: number): string

---@param opts CountFieldOptions
local function AddCountField(surface, opts)
    local field = Components.NumberField(surface.body, {
        label = opts.label,
        labelWidth = Components.MeasureSharedLabelWidth({ opts.label }, "GameFontHighlightSmall", DRAWER_LABEL_W),
        min = opts.min,
        max = opts.max,
        step = 1,
        formatValue = opts.formatValue,
        get = opts.get,
        tooltip = { title = opts.label, desc = opts.desc },
        onChange = opts.onChange,
    })
    Drawer.Track(field)
    surface.layout:Add(field, nil, COMPONENT_GAP)
end

---@class GridRowInfo
---@field key string
---@field label string
---@field desc? string
---@field choices? ContentGridChoice[] The row ignores the shared choices of the grid

---@type GridRowInfo[]
local GRID_ROWS = {
    { key = "world", label = L["BuffPanel.WarlockDemon.World"] },
    {
        key = "dungeon",
        label = L["Content.Dungeon"],
        desc = BR.ByClient({ retail = L["BuffPanel.WarlockDemon.Dungeon.Desc"], forever = BR.NONE }),
    },
    { key = "raid", label = L["Content.Raid"] },
    { key = "pvp", label = L["Content.PvP"] },
}
---@type GridRowInfo[]
local TALENT_GROUP_ROWS = {
    { key = "spec1", label = L["Core.TalentGroup.Primary"] },
    { key = "spec2", label = L["Core.TalentGroup.Secondary"] },
}
-- An imported profile can hold lowWaterSpecs on retail, so the setting does not tell the client.
local LOW_WATER_BY_TALENT_GROUP = BR.ByClient({ retail = false, forever = true })
local GRID_CELL = 24
local GRID_GAP = 4
local GRID_INFO_ICON = 14

-- Class-colored header above controls that apply to one class only.
local function AddClassHeader(surface, classToken)
    local color = Classes.Color(classToken)
    local r, g, b = 1, 1, 1
    if color then
        r, g, b = color:GetRGB()
    end

    local head = CreateFrame("Frame", nil, surface.body)
    head:SetSize(surface.width, 14)
    local name = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    name:SetPoint("LEFT")
    name:SetText(Classes.Name(classToken))
    name:SetTextColor(r, g, b)
    local rule = head:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("LEFT", name, "RIGHT", 6, 0)
    rule:SetPoint("RIGHT", head, "RIGHT")
    BR.SetThemeColorTexture(rule, { r, g, b, 0.25 })
    surface.layout:Add(head, 14, COMPONENT_GAP)
end

local function AddDrawerHint(surface, text)
    local hint = surface.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetWidth(surface.width)
    hint:SetJustifyH("LEFT")
    hint:SetText(text)
    surface.layout:AddRegion(hint, math.max(12, math.ceil(hint:GetStringHeight())), GRID_GAP + 2)
end

---@class ContentGridChoice
---@field key string Saved-variable key in the grid rows
---@field label string
---@field icon number?

---@class ChoiceCell : Button, BackdropTemplate
---@field icon Texture
---@field check Texture
---@field row string
---@field choiceKey string

-- One row of choice toggles per row of the grid in profile.defaults[setting].
---@param surface DrawerSurface
---@param setting string
---@param hintText? string
---@param choices ContentGridChoice[]
---@param pick GridPickMode? nil: a row holds any number of choices
---@param rows GridRowInfo[] Cells wrap at the body width.
local function AddContentGrid(surface, setting, hintText, choices, pick, rows)
    if hintText then
        AddDrawerHint(surface, hintText)
    end

    local rowLabels = {}
    for i, row in ipairs(rows) do
        rowLabels[i] = row.label
    end
    local labelW = Components.MeasureSharedLabelWidth(rowLabels, "GameFontHighlightSmall", DRAWER_LABEL_W)
    for _, row in ipairs(rows) do
        if row.desc then
            local w = Components.MeasureSharedLabelWidth({ row.label }, "GameFontHighlightSmall", 0)
            labelW = math.max(labelW, w + GRID_INFO_ICON)
        end
    end

    local holder = CreateFrame("Frame", nil, surface.body)
    local step = GRID_CELL + GRID_GAP
    local perLine = math.max(1, math.floor((surface.width - labelW) / step))
    local rowY, height = {}, 0
    for r, row in ipairs(rows) do
        rowY[r] = -height
        height = height + math.ceil(#(row.choices or choices) / perLine) * step
    end
    holder:SetSize(surface.width, height - GRID_GAP)
    local cells = {}

    function holder:Refresh()
        for _, cell in ipairs(cells) do
            local selected = BR.ContentGrids.IsChoiceAllowed(setting, cell.row, cell.choiceKey)
            cell.icon:SetDesaturated(not selected)
            cell.icon:SetAlpha(selected and 1 or 0.45)
            cell.check:SetShown(selected)
            cell:SetBackdropBorderColor(unpack(selected and CELL_EDGE_SELECTED or CELL_EDGE))
        end
    end

    for r, row in ipairs(rows) do
        local y = rowY[r]
        local rowChoices = row.choices or choices
        local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", holder, "TOPLEFT", 0, y - GRID_CELL / 2)
        label:SetWidth(labelW)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label:SetText(row.label)
        if row.desc then
            local info = holder:CreateTexture(nil, "ARTWORK")
            info:SetSize(GRID_INFO_ICON, GRID_INFO_ICON)
            info:SetAtlas("QuestNormal")
            info:SetPoint("LEFT", holder, "TOPLEFT", label:GetStringWidth() + 2, y - GRID_CELL / 2)
            local hit = CreateFrame("Frame", nil, holder)
            hit:SetPoint("TOPLEFT", label, "TOPLEFT")
            hit:SetPoint("BOTTOMRIGHT", info, "BOTTOMRIGHT")
            hit:EnableMouse(true)
            hit:SetScript("OnEnter", function(self)
                BR.ShowTooltip(self, row.label, row.desc, "ANCHOR_TOP")
            end)
            hit:SetScript("OnLeave", BR.HideTooltip)
        end

        for c, choice in ipairs(rowChoices) do
            local cell = CreateFrame("Button", nil, holder, "BackdropTemplate") --[[@as ChoiceCell]]
            cell:SetSize(GRID_CELL, GRID_CELL)
            local line, column = math.floor((c - 1) / perLine), (c - 1) % perLine
            cell:SetPoint("TOPLEFT", labelW + GRID_GAP + column * step, y - line * step)
            BR.SetThemeBackdrop(cell, { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
            cell.icon = BR.CreateBuffIcon(cell, GRID_CELL - 2, choice.icon)
            cell.icon:SetPoint("CENTER")
            cell.check = cell:CreateTexture(nil, "OVERLAY")
            cell.check:SetSize(14, 14)
            cell.check:SetPoint("BOTTOMRIGHT", 4, -4)
            cell.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
            BR.SetThemeVertexColor(cell.check, CELL_CHECK)
            cell.row = row.key
            cell.choiceKey = choice.key
            cell:SetScript("OnClick", function()
                local allowed = BR.ContentGrids.IsChoiceAllowed(setting, row.key, choice.key)
                local rowPath = "defaults." .. setting .. "." .. row.key .. "."
                if pick == "exactlyOne" and allowed then
                    return
                elseif pick then
                    -- Every choice gets an explicit value, because a missing key reads the code default.
                    local changes = {}
                    for _, other in ipairs(rowChoices) do
                        changes[rowPath .. other.key] = other == choice and not allowed
                    end
                    BR.Config.SetMulti(changes)
                else
                    BR.Config.Set(rowPath .. choice.key, not allowed)
                end
                Components.RefreshAll()
            end)
            cell:SetScript("OnEnter", function(self)
                self.icon:SetAlpha(1)
                BR.ShowTooltip(self, choice.label, nil, "ANCHOR_TOP")
            end)
            cell:SetScript("OnLeave", function()
                BR.HideTooltip()
                holder:Refresh()
            end)
            cells[#cells + 1] = cell
        end
    end

    holder:Refresh()
    tinsert(BR.RefreshableComponents, holder)
    Drawer.Track(holder)
    surface.layout:Add(holder, holder:GetHeight(), GRID_GAP + 2)
end

---@param choice PickChoice
---@return string name
---@return number? texture
local function ChoiceLook(choice)
    local ranks = choice.spellIDs
    local nameSpellID = choice.labelSpellID or (ranks and ranks[#ranks])
    local iconSpellID = choice.iconSpellID or nameSpellID
    local name = nameSpellID and BR.GetSpellName(nameSpellID) or choice.label or choice.key
    return name, choice.icon or (iconSpellID and C_Spell.GetSpellTexture(iconSpellID))
end

---@param choice PickChoice
---@return ContentGridChoice
local function GridChoice(choice)
    local name, texture = ChoiceLook(choice)
    return { key = choice.key, label = name, icon = texture }
end

---@param surface DrawerSurface
---@param grid PickGrid
local function AddPickGrid(surface, grid)
    local choices = {}
    for i, choice in ipairs(grid.choices) do
        choices[i] = GridChoice(choice)
    end
    local rows = grid.rows == "talentGroup" and TALENT_GROUP_ROWS or GRID_ROWS
    AddContentGrid(surface, grid.setting, grid.hint, choices, grid.pick, rows)
end

---One row for each class with ranked buffs.
---@param surface DrawerSurface
local function AddDriveByGrid(surface)
    ---@type GridRowInfo[]
    local rows = {}
    ---@type table<ClassName, ContentGridChoice[]>
    local choicesByClass = {}
    for _, buff in ipairs(BR.BuffData.buffTables.raid) do
        for _, ranked in ipairs(BR.RankedSpellsOf(buff)) do
            local choices = choicesByClass[buff.class]
            if not choices then
                choices = {}
                choicesByClass[buff.class] = choices
                rows[#rows + 1] = { key = buff.class, label = Classes.Name(buff.class), choices = choices }
            end
            choices[#choices + 1] = GridChoice(ranked)
        end
    end
    AddContentGrid(surface, "driveByOffers", L["BuffPanel.DriveBy.Offers.Hint"], {}, nil, rows)
end

---@param surface DrawerSurface
---@param gems ManaGem[]
local function AddManaGemRows(surface, gems)
    local function IsEachMode()
        return BR.profile.defaults.manaGemMode == "each"
    end
    ---@param key ManaGemKey
    ---@return boolean
    local function IsSelected(key)
        return BR.profile.defaults.manaGems[key]
    end
    ---@param key ManaGemKey
    ---@return boolean
    local function IsLastSelected(key)
        for _, gem in ipairs(gems) do
            if gem.key ~= key and IsSelected(gem.key) then
                return false
            end
        end
        return IsSelected(key)
    end

    local drop = Components.Dropdown(surface.body, {
        label = L["BuffPanel.ManaGem.Mode"],
        labelWidth = DRAWER_LABEL_W,
        width = DRAWER_FIELD_W,
        options = {
            { label = L["BuffPanel.ManaGem.Mode.Any"], value = "any" },
            { label = L["BuffPanel.ManaGem.Mode.Each"], value = "each" },
        },
        get = function()
            return BR.profile.defaults.manaGemMode
        end,
        onChange = function(value)
            BR.Config.Set("defaults.manaGemMode", value)
            Components.RefreshAll()
        end,
    })
    Drawer.Track(drop)
    surface.layout:Add(drop, 26, COMPONENT_GAP)

    local x = surface.layout:GetX()
    surface.layout:SetX(x + DEPENDENT_INDENT)
    for _, gem in ipairs(gems) do
        AddSpecialCheckbox(surface, {
            label = BR.GetSpellName(gem.spellID) or gem.key,
            get = function()
                return IsSelected(gem.key)
            end,
            enabled = function()
                return IsEachMode() and not IsLastSelected(gem.key)
            end,
            disabledReason = function()
                if IsEachMode() then
                    return L["DisabledReason.ManaGemLast"]
                end
                return L["DisabledReason.ManaGemMode"]:format(
                    L["BuffPanel.ManaGem.Mode"],
                    L["BuffPanel.ManaGem.Mode.Each"]
                )
            end,
            onChange = function(checked)
                BR.Config.Set("defaults.manaGems." .. gem.key, checked)
                Components.RefreshAll()
            end,
        })
    end
    surface.layout:SetX(x)
end

local function AddWarlockDemonGrid(surface)
    AddPickGrid(surface, {
        setting = "warlockDemons",
        hint = L["BuffPanel.WarlockDemon.Hint"],
        choices = BR.WarlockDemonChoices,
        rows = "content",
    })

    local felguardSpellID = BR.BuffData.petSpells.felguard
    if not felguardSpellID then
        return
    end
    local felguard = CreateFrame("Frame", nil, surface.body)
    felguard:SetSize(surface.width, 16)
    local fgIcon = BR.CreateBuffIcon(felguard, 16, C_Spell.GetSpellTexture(felguardSpellID))
    fgIcon:SetPoint("LEFT")
    local fgText = felguard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fgText:SetPoint("LEFT", fgIcon, "RIGHT", 6, 0)
    fgText:SetPoint("RIGHT", felguard, "RIGHT")
    fgText:SetJustifyH("LEFT")
    fgText:SetText(L["BuffPanel.WarlockDemon.Felguard"])
    surface.layout:Add(felguard, 16, COMPONENT_GAP)
end

---The panel rebuilds its body and the editor on every open, so an editor keeps no widget state between builds.
---@class InlineEditorOpts
---@field x number
---@field y number
---@field width number
---@field registerHolder fun(holder: Frame) The panel unregisters each holder on teardown

---@class InlineEditorModule
---@field Name string
---@field Width number Width of the editor panel, not of the body
---@field BuildInline fun(parent: Frame, opts: InlineEditorOpts): number Returns the height of the content

-- ============================================================================
-- ROW WARNING
-- ============================================================================

-- True when no poison column has an enabled entry, so no reminder can
-- fire. GetSpecialState colors the All Buffs row link orange for it.
local function PoisonNeedsSetup()
    for _, column in ipairs(BR.BuffData.poisonColumns) do
        for _, entry in ipairs(BR.PoisonPreferences.List(column.key)) do
            if entry.enabled and entry.spellID then
                return false
            end
        end
    end
    return true
end

-- Stance grids of the client. A client with spec-based stance rules has none.
local WARRIOR_STANCE_GRID = BR.BuffData.stanceRules.WARRIOR.grid
local DRUID_FORM_GRID = BR.BuffData.stanceRules.DRUID.grid
-- Minimap tracking spells. nil on a client without the tracking reminder.
local TRACKING_SPELLS = BR.TRACKING_SPELLS

---True when no row of the grid allows a choice, so no reminder can fire.
---@param setting string Key of the grid in profile.defaults
---@return boolean
local function GridNeedsSetup(setting)
    local grid = BR.profile.defaults[setting]
    -- The stance grids have no default, so they are nil until the first selection.
    if not grid then
        return true
    end
    for _, row in pairs(grid) do
        for _, allowed in pairs(row) do
            if allowed then
                return false
            end
        end
    end
    return true
end

---A stored list without unknown keys, repeats and empty slots.
---@param grid ChoiceOrderGrid
---@param stored any
---@return string[]
local function CleanChoiceOrder(grid, stored)
    local order = {}
    if type(stored) ~= "table" then
        return order
    end
    for i = 1, grid.slots do
        local key = stored[i]
        local valid, listed = false, false
        for _, choice in ipairs(grid.choices) do
            valid = valid or choice.key == key
        end
        for _, other in ipairs(order) do
            listed = listed or other == key
        end
        if valid and not listed then
            order[#order + 1] = key
        end
    end
    return order
end

---@param grid ChoiceOrderGrid
---@param rowKey string
---@return string[]
local function RowChoiceOrder(grid, rowKey)
    local byRow = BR.Config.Get("defaults." .. grid.setting)
    return CleanChoiceOrder(grid, type(byRow) == "table" and byRow[rowKey])
end

---@param grid ChoiceOrderGrid
---@param rowKey string
---@return string[]
local function DefaultChoiceOrder(grid, rowKey)
    local byRow = BR.defaults.defaults[grid.setting]
    return CleanChoiceOrder(grid, type(byRow) == "table" and byRow[rowKey])
end

---@param a string[]
---@param b string[]
---@return boolean
local function SameOrder(a, b)
    if #a ~= #b then
        return false
    end
    for i = 1, #a do
        if a[i] ~= b[i] then
            return false
        end
    end
    return true
end

---Store the list of every row. A slot past the end of a list stores false, so that
---AceDB cannot fill it from the default.
---@param grid ChoiceOrderGrid
---@param orderFor fun(rowKey: string): string[]
local function WriteChoiceRows(grid, orderFor)
    local map = {}
    for _, rowKey in ipairs(grid.rows) do
        local order = orderFor(rowKey)
        local slots = {}
        for i = 1, grid.slots do
            slots[i] = order[i] or false
        end
        map[rowKey] = slots
    end
    BR.Config.Set("defaults." .. grid.setting, map)
end

---Write one row list and keep the others.
---@param grid ChoiceOrderGrid
---@param rowKey string
---@param order string[]
local function WriteRowOrder(grid, rowKey, order)
    WriteChoiceRows(grid, function(other)
        return other == rowKey and order or RowChoiceOrder(grid, other)
    end)
    Components.RefreshAll()
end

---Put a key in a slot of the list. A key that is in another slot swaps with the slot.
---A key for the first empty slot appends. A nil key removes the slot, and later slots
---shift left.
---@param order string[]
---@param slot number
---@param key string?
local function SetChoiceSlot(order, slot, key)
    if not key then
        table.remove(order, slot)
        return
    end
    local from
    for i, other in ipairs(order) do
        if other == key then
            from = i
        end
    end
    if slot > #order then
        if from then
            table.remove(order, from)
        end
        order[#order + 1] = key
        return
    end
    if from then
        order[from] = order[slot]
    end
    order[slot] = key
end

---True when every row list is empty, so no reminder can fire.
---@param grid ChoiceOrderGrid
---@return boolean
local function ChoiceOrderNeedsSetup(grid)
    for _, rowKey in ipairs(grid.rows) do
        if #RowChoiceOrder(grid, rowKey) > 0 then
            return false
        end
    end
    return true
end

local CHOICE_SLOT_SIZES = { 26, 20, 20 }
local CHOICE_SLOT_ALPHA = { 1, 0.85, 0.7 }
local CHOICE_ROW_H = 28
local CHOICE_CLUSTER_GAP = 6
local CHOICE_HEADER_H = 14
local CHOICE_DOT_W = 12
local CHOICE_MAIN_W = 34
local CHOICE_ARROW_W = 14
local CHOICE_BACKUP_W = 26
local CHOICE_RESET_W = 14
local CHOICE_DIM_ALPHA = 0.35
local FLYOUT_ITEM_H = 20
local FLYOUT_PAD = 4
local WHITE8 = "Interface\\Buttons\\WHITE8x8"

---A thin diagonal slash over an icon: the choice is not learned.
---@param frame Frame
---@return Line line
local function AddNotLearnedSlash(frame)
    local slash = frame:CreateLine(nil, "OVERLAY")
    slash:SetThickness(2)
    slash:SetStartPoint("TOPRIGHT", frame, -2, -2)
    slash:SetEndPoint("BOTTOMLEFT", frame, 2, 2)
    BR.SetThemeColorTexture(slash, Theme.cell.unlearned)
    return slash
end

---A dashed 1 px edge of short textures around the frame.
---@param frame Frame
---@param size number Side length of the square frame
---@return Texture[] dashes
local function AddDashedEdge(frame, size)
    local dashes = {}
    for offset = 0, size - 3, 5 do
        for side = 1, 4 do
            local dash = frame:CreateTexture(nil, "BORDER")
            if side <= 2 then
                dash:SetSize(3, 1)
                dash:SetPoint(side == 1 and "TOPLEFT" or "BOTTOMLEFT", offset, 0)
            else
                dash:SetSize(1, 3)
                dash:SetPoint(side == 3 and "TOPLEFT" or "TOPRIGHT", 0, -offset)
            end
            dashes[#dashes + 1] = dash
        end
    end
    return dashes
end

---@param parts TextureBase[]
---@param color RGBA
local function PaintParts(parts, color)
    for _, part in ipairs(parts) do
        BR.SetThemeColorTexture(part, color)
    end
end

---Paint an icon as learned or not learned.
---@param icon Texture
---@param slash Line
---@param learned boolean
local function PaintLearned(icon, slash, learned)
    icon:SetDesaturated(not learned)
    local shade = learned and 1 or 0.55
    icon:SetVertexColor(shade, shade, shade)
    slash:SetShown(not learned)
end

---@class ChoiceFlyoutRow
---@field item MenuItem
---@field icon? Texture
---@field slash? Line
---@field note FontString
---@field choice? StanceChoice nil for the Clear row
---@field textLeft number

---The picker under a slot: every choice, a separator, then Clear. Escape or a click
---outside closes it.
---@param parent Frame
---@param grid ChoiceOrderGrid
---@param isLearned fun(choice: StanceChoice): boolean
---@param inMainNote string Note of a choice that the main slot holds
---@return table flyout With :Open(anchor, rowKey, slot) and :Close()
local function CreateChoiceFlyout(parent, grid, isLearned, inMainNote)
    local flyout = CreateFrame("Frame", nil, parent)
    flyout:SetFrameStrata("FULLSCREEN_DIALOG")
    flyout:SetClampedToScreen(true)
    flyout:EnableMouse(true)
    flyout:Hide()
    BR.PaintSurface(BR.CreateSurface(flyout), Theme.menu)
    local itemColors = Theme.menuItem

    local inBackupNote = L["BuffPanel.Blessing.InBackup"]
    local rows = {} ---@type ChoiceFlyoutRow[]
    ---@param choice? StanceChoice nil for the Clear row
    ---@return ChoiceFlyoutRow
    local function AddRow(choice)
        local item = BR.CreateMenuItem(flyout)
        item:SetHeight(FLYOUT_ITEM_H)
        item.check:Hide()
        local textLeft = 6
        local text = L["BuffPanel.Blessing.Clear"]
        local icon, slash
        if choice then
            local name, texture = ChoiceLook(choice)
            text = name
            local iconHolder = CreateFrame("Frame", nil, item)
            iconHolder:SetSize(16, 16)
            iconHolder:SetPoint("LEFT", 6, 0)
            icon = BR.CreateBuffIcon(iconHolder, 16, texture)
            icon:SetPoint("CENTER")
            slash = AddNotLearnedSlash(iconHolder)
            textLeft = 28
        end
        item.label:ClearAllPoints()
        item.label:SetPoint("LEFT", textLeft, 0)
        item.label:SetText(text)
        local note = item:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        note:SetPoint("RIGHT", -6, 0)
        note:SetJustifyH("RIGHT")
        item:SetScript("OnClick", function()
            local order = RowChoiceOrder(grid, flyout.rowKey)
            SetChoiceSlot(order, flyout.slot, choice and choice.key)
            flyout:Close()
            WriteRowOrder(grid, flyout.rowKey, order)
        end)
        ---@type ChoiceFlyoutRow
        local row = { item = item, icon = icon, slash = slash, note = note, choice = choice, textLeft = textLeft }
        rows[#rows + 1] = row
        return row
    end
    for _, choice in ipairs(grid.choices) do
        AddRow(choice)
    end
    local separator = flyout:CreateTexture(nil, "ARTWORK")
    separator:SetHeight(1)
    BR.SetThemeColorTexture(separator, Theme.cell.separator)
    local clearRow = AddRow(nil)

    BR.CloseOnOutsideClick(flyout, function()
        local anchor = flyout.anchor
        return flyout:IsMouseOver() or (anchor ~= nil and anchor:IsMouseOver())
    end, function()
        flyout:Close()
    end)
    BR.CloseOnEscape(flyout, function()
        flyout:Close()
    end)

    function flyout:Close()
        self.anchor = nil
        self:Hide()
    end

    function flyout:Open(anchor, rowKey, slot)
        self.anchor, self.rowKey, self.slot = anchor, rowKey, slot
        local order = RowChoiceOrder(grid, rowKey)
        local width = 0
        for _, row in ipairs(rows) do
            local item, choice = row.item, row.choice
            local note
            local isCurrent = false
            if choice then
                local learned = isLearned(choice)
                PaintLearned(row.icon, row.slash, learned)
                isCurrent = order[slot] == choice.key
                for i, key in ipairs(order) do
                    if key == choice.key and i ~= slot then
                        note = i == 1 and inMainNote or inBackupNote
                    end
                end
                note = note or (not learned and L["BuffPanel.Blessing.NotLearnedShort"]) or nil
            end
            item.idleColor = isCurrent and Theme.cell.check or itemColors.text
            item:PaintIdle()
            row.note:SetText(note or "")
            local noteW = note and row.note:GetStringWidth() + 12 or 0
            width = math.max(width, row.textLeft + item.label:GetStringWidth() + noteW + 10)
        end
        local hasClear = slot <= #order
        local y = -FLYOUT_PAD
        for _, row in ipairs(rows) do
            local item = row.item
            if row == clearRow then
                item:SetShown(hasClear)
                if hasClear then
                    separator:ClearAllPoints()
                    separator:SetPoint("TOPLEFT", 6, y - 3)
                    separator:SetPoint("TOPRIGHT", -6, y - 3)
                    y = y - 7
                end
                separator:SetShown(hasClear)
            end
            if item:IsShown() then
                item:ClearAllPoints()
                item:SetPoint("TOPLEFT", 1, y)
                item:SetPoint("TOPRIGHT", -1, y)
                y = y - FLYOUT_ITEM_H
            end
        end
        self:SetSize(math.max(140, math.ceil(width)), -y + FLYOUT_PAD)
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
        self:SetFrameLevel(anchor:GetFrameLevel() + 50)
        BR.HideTooltip()
        self:Show()
    end

    return flyout
end

---@class ChoiceOrderSpec
---@field ownerClass string The class that casts the choices
---@field rowLabel fun(rowKey: string): string
---@field rowColor? fun(rowKey: string): table? A color with GetRGB
---@field selfOnly? fun(): boolean Only the row of ownerClass applies
---@field hint? string
---@field mainHeader string
---@field inMainNote string Flyout note of a choice that the main slot holds
---@field notLearned string Format with the name of the next learned choice
---@field none string
---@field noneDesc string
---@field defaultsReason string

---@class ChoiceOrderRow : Frame
---@field key string
---@field labelText string
---@field dot Texture
---@field label FontString
---@field slots ChoiceSlot[]
---@field reset Button
---@field order string[]
---@field changed boolean
---@field dimmed boolean

---@class ChoiceSlot : Button, BackdropTemplate
---@field size number
---@field icon Texture
---@field slash Line
---@field plus FontString
---@field row ChoiceOrderRow
---@field index integer
---@field edge RGBA
---@field hovered? boolean
---@field isAdd? boolean
---@field dashes? Texture[]

-- One row per grid row: the main choice, then the backups. A backup applies when
-- another caster already gives the choice before it.
---@param surface DrawerSurface
---@param grid ChoiceOrderGrid
---@param spec ChoiceOrderSpec
local function AddChoiceOrderGrid(surface, grid, spec)
    local ownerClass = spec.ownerClass
    if spec.hint then
        AddDrawerHint(surface, spec.hint)
    end

    -- The spellbook of another class tells nothing, so there every choice reads as learned.
    local _, playerClass = UnitClass("player")
    local function IsLearned(choice)
        return playerClass ~= ownerClass or grid.castID(choice) ~= nil
    end
    local function ChoiceName(key)
        for _, choice in ipairs(grid.choices) do
            if choice.key == key then
                return ChoiceLook(choice), choice
            end
        end
        return key
    end

    local names = {}
    for i, rowKey in ipairs(grid.rows) do
        names[i] = spec.rowLabel(rowKey)
    end
    local labelW = Components.MeasureSharedLabelWidth(names, "GameFontHighlightSmall", 60)
    local mainX = CHOICE_DOT_W + labelW
    local backupX = mainX + CHOICE_MAIN_W + CHOICE_ARROW_W
    local resetX = backupX + (grid.slots - 1) * CHOICE_BACKUP_W + 4
    local clusterEnds = grid.clusterEnds

    local height = CHOICE_HEADER_H + #grid.rows * CHOICE_ROW_H
    for _, rowKey in ipairs(grid.rows) do
        if clusterEnds and clusterEnds[rowKey] then
            height = height + CHOICE_CLUSTER_GAP
        end
    end
    local holder = CreateFrame("Frame", nil, surface.body)
    holder:SetSize(surface.width, height)
    local flyout = CreateChoiceFlyout(surface.body, grid, IsLearned, spec.inMainNote)

    local giveHead = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    giveHead:SetPoint("TOP", holder, "TOPLEFT", mainX + CHOICE_MAIN_W / 2, 0)
    giveHead:SetText(spec.mainHeader)
    BR.ApplyNoteColor(giveHead)
    local backupHead = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    backupHead:SetPoint("TOP", holder, "TOPLEFT", backupX + (grid.slots - 1) * CHOICE_BACKUP_W / 2, 0)
    backupHead:SetText(L["BuffPanel.Blessing.IfTaken"])
    BR.ApplyNoteColor(backupHead)

    local rows = {}

    local function PaintSlot(slot)
        local hovered = slot.hovered and slot:IsMouseEnabled()
        local color = slot.edge
        if hovered then
            color = slot.isAdd and Theme.cell.addHover or Theme.cell.hover
        end
        if slot.isAdd then
            slot.dashes = slot.dashes or AddDashedEdge(slot, slot.size)
            PaintParts(slot.dashes, color)
            slot:SetBackdropBorderColor(0, 0, 0, 0)
        else
            slot:SetBackdropBorderColor(unpack(color))
        end
        if slot.dashes then
            for _, dash in ipairs(slot.dashes) do
                dash:SetShown(slot.isAdd)
            end
        end
        BR.SetThemeTextColor(slot.plus, hovered and Theme.cell.addHover or Theme.cell.add)
    end

    local function UpdateRowHover(row)
        local over = row:IsMouseOver()
        row.reset:SetShown(row.changed and not row.dimmed and over)
        if row.dimmed and over then
            BR.ShowTooltip(row, row.labelText, L["DisabledReason.BlessSelfOnly"], "ANCHOR_TOP")
        elseif row.dimmed then
            BR.HideTooltip()
        end
    end

    local function SlotTooltip(slot)
        local row = slot.row
        local order = row.order
        local key = order[slot.index]
        if not key then
            if slot.index == 1 then
                BR.ShowTooltip(slot, spec.none, spec.noneDesc, "ANCHOR_TOP")
            else
                BR.ShowTooltip(slot, L["BuffPanel.Blessing.AddBackup"], nil, "ANCHOR_TOP")
            end
            return
        end
        local title, choice = ChoiceName(key)
        local desc
        if choice and not IsLearned(choice) then
            local nextName
            for i = slot.index + 1, #order do
                local nextTitle, nextChoice = ChoiceName(order[i])
                if not nextName and nextChoice and IsLearned(nextChoice) then
                    nextName = nextTitle
                end
            end
            desc = nextName and string.format(spec.notLearned, nextName) or L["BuffPanel.Blessing.NotLearnedNone"]
        end
        BR.ShowTooltip(slot, title, desc, "ANCHOR_TOP")
    end

    local y = -CHOICE_HEADER_H
    for r, rowKey in ipairs(grid.rows) do
        local row = CreateFrame("Frame", nil, holder) --[[@as ChoiceOrderRow]]
        row:SetPoint("TOPLEFT", 0, y)
        row:SetSize(surface.width, CHOICE_ROW_H)
        row:EnableMouse(true)
        row.key = rowKey
        row.labelText = names[r]
        row:SetScript("OnEnter", UpdateRowHover)
        row:SetScript("OnLeave", UpdateRowHover)

        row.dot = Components.Dot(row, 5, Theme.cell.changed)
        row.dot:SetPoint("CENTER", row, "LEFT", CHOICE_DOT_W / 2, 0)

        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", CHOICE_DOT_W, 0)
        row.label:SetWidth(labelW)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)
        row.label:SetText(names[r])
        local color = spec.rowColor and spec.rowColor(rowKey)
        if color then
            row.label:SetTextColor(color:GetRGB())
        end

        local arrow = Components.Chevron(row, Components.CHEVRON_INLINE, "right", "ARTWORK")
        arrow:SetPoint("CENTER", row, "LEFT", mainX + CHOICE_MAIN_W + CHOICE_ARROW_W / 2, 0)
        local arrowColor = Theme.cell.arrow
        BR.SetThemeVertexColor(arrow, arrowColor)

        row.slots = {}
        for s = 1, grid.slots do
            local size = CHOICE_SLOT_SIZES[s]
            local slot = CreateFrame("Button", nil, row, "BackdropTemplate") --[[@as ChoiceSlot]]
            slot:SetSize(size, size)
            slot.size = size
            local colX = s == 1 and mainX + (CHOICE_MAIN_W - size) / 2
                or backupX + (s - 2) * CHOICE_BACKUP_W + (CHOICE_BACKUP_W - size) / 2
            slot:SetPoint("LEFT", colX, 0)
            BR.SetThemeBackdrop(slot, { bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 })
            slot:SetBackdropColor(unpack(Theme.cell.well))
            slot.icon = BR.CreateBuffIcon(slot, size - 2)
            slot.icon:SetPoint("CENTER")
            slot.slash = AddNotLearnedSlash(slot)
            slot.plus = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            slot.plus:SetPoint("CENTER", 0, 1)
            slot.plus:SetText("+")
            slot.row = row
            slot.index = s
            slot:SetScript("OnClick", function(self)
                if flyout:IsShown() and flyout.anchor == self then
                    flyout:Close()
                else
                    flyout:Open(self, rowKey, s)
                end
            end)
            slot:SetScript("OnEnter", function(self)
                self.hovered = true
                PaintSlot(self)
                UpdateRowHover(row)
                if not flyout:IsShown() then
                    SlotTooltip(self)
                end
            end)
            slot:SetScript("OnLeave", function(self)
                self.hovered = false
                PaintSlot(self)
                BR.HideTooltip()
                UpdateRowHover(row)
            end)
            row.slots[s] = slot
        end

        row.reset = Components.ResetButton(row, CHOICE_RESET_W, L["Common.ResetToDefault"], nil, function()
            WriteRowOrder(grid, rowKey, DefaultChoiceOrder(grid, rowKey))
        end, function()
            UpdateRowHover(row)
        end)
        row.reset:SetPoint("LEFT", resetX, 0)
        row.reset:Hide()

        rows[r] = row
        y = y - CHOICE_ROW_H
        if clusterEnds and clusterEnds[rowKey] then
            y = y - CHOICE_CLUSTER_GAP
        end
    end

    local function AnyRowChanged()
        for _, rowKey in ipairs(grid.rows) do
            if not SameOrder(RowChoiceOrder(grid, rowKey), DefaultChoiceOrder(grid, rowKey)) then
                return true
            end
        end
        return false
    end

    local resetRow = CreateFrame("Frame", nil, surface.body)
    resetRow:SetSize(surface.width, 22)
    local resetAll = CreateButton(resetRow, L["Options.ResetToDefaults"], function()
        flyout:Close()
        WriteChoiceRows(grid, function(rowKey)
            return DefaultChoiceOrder(grid, rowKey)
        end)
        Components.RefreshAll()
    end)
    resetAll:SetPoint("LEFT")
    resetAll:SetDisabledReason(spec.defaultsReason)
    resetAll:BindEnabled(AnyRowChanged)
    Drawer.Track(resetAll)

    function holder:Refresh()
        local dimOthers = spec.selfOnly ~= nil and spec.selfOnly()
        for _, row in ipairs(rows) do
            local order = RowChoiceOrder(grid, row.key)
            row.order = order
            row.changed = not SameOrder(order, DefaultChoiceOrder(grid, row.key))
            row.dimmed = dimOthers and row.key ~= ownerClass
            row:SetAlpha(row.dimmed and CHOICE_DIM_ALPHA or 1)
            row.dot:SetShown(row.changed)
            row.label:SetAlpha(#order == 0 and 0.5 or 1)
            for s, slot in ipairs(row.slots) do
                local key = order[s]
                local _, choice = ChoiceName(key)
                local isAdd = not key and s == #order + 1
                slot.isAdd = isAdd
                slot.icon:SetShown(choice ~= nil)
                slot.plus:SetShown(isAdd)
                slot.slash:SetShown(false)
                if choice then
                    local _, texture = ChoiceLook(choice)
                    slot.icon:SetTexture(texture)
                    PaintLearned(slot.icon, slot.slash, IsLearned(choice))
                    slot.edge = s == 1 and Theme.cell.selected or Theme.cell.edge
                    slot:SetAlpha(CHOICE_SLOT_ALPHA[s])
                elseif isAdd then
                    slot.edge = Theme.cell.add
                    slot:SetAlpha(1)
                else
                    slot.edge = Theme.cell.wellEdge
                    slot:SetAlpha(1)
                end
                slot:EnableMouse(not row.dimmed and (choice ~= nil or isAdd))
                PaintSlot(slot)
            end
            row.reset:SetShown(row.changed and not row.dimmed and row:IsMouseOver())
        end
    end

    holder:Refresh()
    tinsert(BR.RefreshableComponents, holder)
    Drawer.Track(holder)
    surface.layout:Add(holder, height, GRID_GAP + 2)
    surface.layout:Add(resetRow, 22, COMPONENT_GAP)
end

local function AddPlacedItemControls(surface)
    AddSpecialCheckbox(surface, {
        label = L["Options.PlaceAtPlayer"],
        get = function()
            return BR.profile.defaults.placeAtPlayer
        end,
        tooltip = { title = L["Options.PlaceAtPlayer"], desc = L["Options.PlaceAtPlayer.Desc"] },
        onChange = function(checked)
            BR.Config.Set("defaults.placeAtPlayer", checked)
        end,
    })
    local drop = Components.Dropdown(surface.body, {
        label = L["Options.PlacedItemOrder"],
        labelWidth = DRAWER_LABEL_W,
        width = DRAWER_FIELD_W,
        options = {
            { label = L["Options.PlacedItemOrder.First"], value = "first" },
            { label = L["Options.PlacedItemOrder.Last"], value = "last" },
        },
        get = function()
            return BR.profile.defaults.placedItemOrder
        end,
        tooltip = { title = L["Options.PlacedItemOrder"], desc = L["Options.PlacedItemOrder.Desc"] },
        onChange = function(value)
            BR.Config.Set("defaults.placedItemOrder", value)
        end,
    })
    Drawer.Track(drop)
    surface.layout:Add(drop, 26, COMPONENT_GAP)
end

-- `build(surface)` appends this buff's extra controls to the panel body. A
-- section too big for the drawer names an `editor` module instead: the drawer
-- shows a door to the focused editor, which renders that module inline.
-- `drawer(surface)` adds controls above that door, and `build` adds them below it.
---@class SpecialSection
---@field build? fun(surface: DrawerSurface, info: BuffPanelInfo)
---@field drawer? fun(surface: DrawerSurface)
---@field editor? string The key of the module in BR.Options.Dialogs
---@field warn? fun(): boolean

---@type table<string, SpecialSection?>
local SPECIAL_SECTIONS = {
    rune = {
        build = function(surface)
            AddSpecialCheckbox(surface, {
                label = L["Options.PreferReusableRunes"],
                get = function()
                    return BR.profile.defaults.preferReusableRunes
                end,
                tooltip = { title = L["Options.PreferReusableRunes"], desc = L["Options.PreferReusableRunes.Desc"] },
                onChange = function(checked)
                    BR.Config.Set("defaults.preferReusableRunes", checked)
                end,
            })
        end,
    },

    repairGear = {
        build = function(surface)
            local thresholdHolder = Components.Slider(surface.body, {
                label = L["Options.Repair.Threshold"],
                labelWidth = 110,
                min = 5,
                max = 95,
                step = 5,
                unit = "%",
                get = function()
                    return BR.profile.defaults.repairThreshold
                end,
                onChange = function(val)
                    BR.Config.Set("defaults.repairThreshold", val)
                end,
            })
            Drawer.Track(thresholdHolder)
            surface.layout:Add(thresholdHolder, nil, COMPONENT_GAP)
            AddSpecialCheckbox(surface, {
                label = L["Common.HideInCombat"],
                get = function()
                    return BR.profile.defaults.repairHideInCombat
                end,
                onChange = function(checked)
                    BR.Config.Set("defaults.repairHideInCombat", checked)
                end,
            })
        end,
    },

    lowReagents = {
        editor = "Reagents",
    },

    lowWater = {
        build = function(surface)
            AddCountField(surface, {
                label = L["Options.LowWater.Threshold"],
                desc = L["Options.LowWater.Threshold.Desc"],
                min = 1,
                max = 200,
                get = function()
                    return BR.profile.defaults.lowWaterThreshold
                end,
                onChange = function(val)
                    BR.Config.Set("defaults.lowWaterThreshold", val)
                end,
            })

            if not LOW_WATER_BY_TALENT_GROUP then
                return
            end
            AddDrawerHint(surface, L["Options.LowWater.Specs"])
            for _, row in ipairs(TALENT_GROUP_ROWS) do
                AddSpecialCheckbox(surface, {
                    label = row.label,
                    get = function()
                        return BR.profile.defaults.lowWaterSpecs[row.key]
                    end,
                    onChange = function(checked)
                        BR.Config.Set("defaults.lowWaterSpecs." .. row.key, checked)
                        Components.RefreshAll()
                    end,
                })
            end
        end,
        warn = function()
            if not LOW_WATER_BY_TALENT_GROUP or not BR.Config.IsBuffEnabled("lowWater") then
                return false
            end
            for _, on in pairs(BR.profile.defaults.lowWaterSpecs) do
                if on then
                    return false
                end
            end
            return true
        end,
    },

    camp = {
        build = function(surface)
            AddSpecialCheckbox(surface, {
                label = L["Options.Camp.LightFire"],
                get = function()
                    return BR.profile.defaults.campLightFire
                end,
                tooltip = { title = L["Options.Camp.LightFire"], desc = L["Options.Camp.LightFire.Desc"] },
                onChange = function(checked)
                    BR.Config.Set("defaults.campLightFire", checked)
                end,
            })
            AddSpecialCheckbox(surface, {
                label = L["Options.Camp.OfferUpgrade"],
                get = function()
                    return BR.profile.defaults.campOfferUpgrade
                end,
                tooltip = { title = L["Options.Camp.OfferUpgrade"], desc = L["Options.Camp.OfferUpgrade.Desc"] },
                onChange = function(checked)
                    BR.Config.Set("defaults.campOfferUpgrade", checked)
                end,
            })
        end,
    },

    sleepingBag = {
        build = function(surface)
            local minutesHolder = Components.Slider(surface.body, {
                label = L["BuffPanel.SleepingBagMinutes"],
                labelWidth = 110,
                sliderWidth = 90,
                min = 0,
                max = 10,
                step = 1,
                formatValue = function(val)
                    return val == 0 and L["BuffPanel.SleepingBagMinutes.Inherited"] or (val .. " " .. L["Options.Min"])
                end,
                get = function()
                    local seconds = BR.profile.defaults.sleepingBagSeconds
                    return seconds and math.floor(seconds / 60) or 0
                end,
                tooltip = { title = L["BuffPanel.SleepingBagMinutes"], desc = L["BuffPanel.SleepingBagMinutes.Desc"] },
                onChange = function(val)
                    BR.Config.Set("defaults.sleepingBagSeconds", val > 0 and val * 60 or nil)
                end,
            })
            Drawer.Track(minutesHolder)
            surface.layout:Add(minutesHolder, nil, COMPONENT_GAP)
        end,
    },

    lowAmmo = {
        build = function(surface)
            local thresholdHolder = Components.Slider(surface.body, {
                label = L["Options.Ammo.Threshold"],
                labelWidth = 110,
                min = 1,
                max = 10,
                step = 1,
                get = function()
                    return BR.profile.defaults.ammoThresholdStacks
                end,
                tooltip = { title = L["Options.Ammo.Threshold"], desc = L["Options.Ammo.Threshold.Desc"] },
                onChange = function(val)
                    BR.Config.Set("defaults.ammoThresholdStacks", val)
                end,
            })
            Drawer.Track(thresholdHolder)
            surface.layout:Add(thresholdHolder, nil, COMPONENT_GAP)
            local shotsHolder = Components.Slider(surface.body, {
                label = L["Options.Ammo.Shots"],
                labelWidth = 110,
                min = 5,
                max = 200,
                step = 5,
                get = function()
                    return BR.profile.defaults.ammoThresholdShots
                end,
                tooltip = { title = L["Options.Ammo.Shots"], desc = L["Options.Ammo.Shots.Desc"] },
                onChange = function(val)
                    BR.Config.Set("defaults.ammoThresholdShots", val)
                end,
            })
            Drawer.Track(shotsHolder)
            surface.layout:Add(shotsHolder, nil, COMPONENT_GAP)
        end,
    },

    manaGem = {
        build = function(surface)
            local entry = BR.BuffIndex.BySettingKey("manaGem")
            local conjures = entry and entry.def.conjures
            if conjures then
                AddManaGemRows(surface, conjures.choices)
            end
        end,
    },

    soulstone = {
        build = function(surface)
            AddSpecialCheckbox(surface, {
                label = L["Options.Soulstone.HideCooldown"],
                get = function()
                    return BR.profile.defaults.soulstoneHideCooldown
                end,
                onChange = function(checked)
                    BR.Config.Set("defaults.soulstoneHideCooldown", checked)
                end,
            })
            local pinHolder = Components.TextInput(surface.body, {
                label = L["Options.Soulstone.PinnedTarget"],
                width = 120,
                get = function()
                    return BR.profile.defaults.soulstonePinnedTarget
                end,
                onChange = function(text)
                    text = strtrim(text or "")
                    BR.Config.Set("defaults.soulstonePinnedTarget", text ~= "" and text or nil)
                    Components.RefreshAll()
                end,
            })
            pinHolder.editBox:SetMaxLetters(48)
            Drawer.Track(pinHolder)
            surface.layout:Add(pinHolder, nil, COMPONENT_GAP)
        end,
    },

    bronze = {
        build = function(surface)
            AddSpecialCheckbox(surface, {
                label = L["Common.HideInCombat"],
                get = function()
                    return BR.profile.bronzeHideInCombat
                end,
                onChange = function(checked)
                    BR.Config.Set("bronzeHideInCombat", checked)
                end,
            })
        end,
    },

    druidWrongForm = {
        build = function(surface)
            if DRUID_FORM_GRID then
                AddPickGrid(surface, DRUID_FORM_GRID)
            end
            AddSpecialCheckbox(surface, {
                label = L["Options.DruidIgnoreTravelForm"],
                get = function()
                    return BR.profile.druidIgnoreTravelForm
                end,
                tooltip = {
                    title = L["Options.DruidIgnoreTravelForm"],
                    desc = L["Options.DruidIgnoreTravelForm.Desc"],
                },
                onChange = function(checked)
                    BR.Config.Set("druidIgnoreTravelForm", checked)
                end,
            })
        end,
        warn = DRUID_FORM_GRID and function()
            return BR.Config.IsBuffEnabled("druidWrongForm") and GridNeedsSetup(DRUID_FORM_GRID.setting)
        end,
    },

    attackPower = BR.ByClient({
        retail = BR.NONE,
        forever = {
            build = function(surface)
                local drop = Components.Dropdown(surface.body, {
                    label = L["BuffPanel.BattleShoutWithoutRage"],
                    labelWidth = 110,
                    width = DRAWER_LABEL_W + DRAWER_FIELD_W - 110,
                    options = {
                        { label = L["BuffPanel.BattleShoutWithoutRage.Hide"], value = "hide" },
                        { label = L["BuffPanel.BattleShoutWithoutRage.Combat"], value = "combat" },
                        { label = L["BuffPanel.BattleShoutWithoutRage.Show"], value = "show" },
                    },
                    get = function()
                        return BR.profile.defaults.battleShoutWithoutRage
                    end,
                    tooltip = {
                        title = L["BuffPanel.BattleShoutWithoutRage"],
                        desc = L["BuffPanel.BattleShoutWithoutRage.Desc"],
                    },
                    onChange = function(val)
                        BR.Config.Set("defaults.battleShoutWithoutRage", val)
                    end,
                })
                Drawer.Track(drop)
                surface.layout:Add(drop, 26, COMPONENT_GAP)
                local secondsHolder = Components.Slider(surface.body, {
                    label = L["BuffPanel.BattleShoutSeconds"],
                    labelWidth = 110,
                    min = 5,
                    max = 60,
                    step = 5,
                    get = function()
                        return BR.profile.defaults.battleShoutSeconds
                    end,
                    tooltip = {
                        title = L["BuffPanel.BattleShoutSeconds"],
                        desc = L["BuffPanel.BattleShoutSeconds.Desc"],
                    },
                    onChange = function(val)
                        BR.Config.Set("defaults.battleShoutSeconds", val)
                    end,
                })
                Drawer.Track(secondsHolder)
                surface.layout:Add(secondsHolder, nil, COMPONENT_GAP)
            end,
        },
    }),

    righteousFury = {
        build = function(surface)
            AddDrawerHint(surface, L["BuffPanel.RighteousFuryShow.Hint"])
            for _, row in ipairs(TALENT_GROUP_ROWS) do
                local drop = Components.Dropdown(surface.body, {
                    label = row.label,
                    labelWidth = DRAWER_LABEL_W,
                    width = DRAWER_FIELD_W,
                    options = {
                        { label = L["BuffPanel.RighteousFuryShow.Tank"], value = "tank" },
                        { label = L["BuffPanel.RighteousFuryShow.Group"], value = "group" },
                        { label = L["BuffPanel.RighteousFuryShow.Always"], value = "always" },
                        { label = L["Common.Never"], value = "never" },
                    },
                    get = function()
                        return BR.profile.defaults.righteousFuryShow[row.key]
                    end,
                    onChange = function(val)
                        BR.Config.Set("defaults.righteousFuryShow." .. row.key, val)
                        Components.RefreshAll()
                    end,
                })
                Drawer.Track(drop)
                surface.layout:Add(drop, 26, COMPONENT_GAP)
            end
        end,
        warn = function()
            if not BR.Config.IsBuffEnabled("righteousFury") then
                return false
            end
            for _, row in ipairs(TALENT_GROUP_ROWS) do
                if BR.profile.defaults.righteousFuryShow[row.key] ~= "never" then
                    return false
                end
            end
            return true
        end,
    },

    thorns = {
        build = function(surface)
            AddSpecialCheckbox(surface, {
                label = L["BuffPanel.ThornsRequest"],
                get = function()
                    return BR.profile.defaults.thornsRequest
                end,
                tooltip = { title = L["BuffPanel.ThornsRequest"], desc = L["BuffPanel.ThornsRequest.Desc"] },
                enabled = function()
                    return BR.profile.requestBuffInChat
                end,
                disabledReason = L["DisabledReason.ChatRequestsOff"],
                onChange = function(checked)
                    BR.Config.Set("defaults.thornsRequest", checked)
                end,
            })
        end,
    },

    warriorWrongStance = WARRIOR_STANCE_GRID and {
        build = function(surface)
            AddPickGrid(surface, WARRIOR_STANCE_GRID)
        end,
        warn = function()
            return BR.Config.IsBuffEnabled("warriorWrongStance") and GridNeedsSetup(WARRIOR_STANCE_GRID.setting)
        end,
    },

    petPassive = {
        build = function(surface)
            AddSpecialCheckbox(surface, {
                label = L["Options.PetPassiveCombat"],
                get = function()
                    return BR.profile.petPassiveOnlyInCombat
                end,
                onChange = function(checked)
                    BR.Config.Set("petPassiveOnlyInCombat", checked)
                end,
            })
        end,
    },

    pets = {
        build = function(surface)
            AddClassHeader(surface, "WARLOCK")
            AddSpecialCheckbox(surface, {
                label = L["Options.FelDomination"],
                get = function()
                    return BR.profile.defaults.useFelDomination
                end,
                tooltip = { title = L["Options.FelDomination"], desc = L["Options.FelDomination.Desc"] },
                onChange = function(checked)
                    BR.Config.Set("defaults.useFelDomination", checked)
                end,
            })
            AddWarlockDemonGrid(surface)
            AddSpecialCheckbox(surface, {
                label = L["BuffPanel.WarlockDemon.Warn"],
                get = function()
                    return BR.profile.defaults.warlockWrongDemon
                end,
                onChange = function(checked)
                    BR.Config.Set("defaults.warlockWrongDemon", checked)
                end,
            })
        end,
    },

    food = {
        drawer = BR.ConsumableData.features.placedItems and AddPlacedItemControls or nil,
        editor = "FoodMacro",
    },

    flask = BR.ConsumableData.features.placedItems and { build = AddPlacedItemControls } or nil,

    delveFood = {
        build = function(surface)
            AddSpecialCheckbox(surface, {
                label = L["Options.DelveFoodTimer"],
                get = function()
                    return BR.profile.defaults.delveFoodTimer
                end,
                tooltip = { title = L["Options.DelveFoodTimer"], desc = L["Options.DelveFoodTimer.Desc"] },
                onChange = function(checked)
                    BR.Config.Set("defaults.delveFoodTimer", checked)
                end,
            })
        end,
    },

    driveByBuffs = {
        build = function(surface)
            local function GreetingMode()
                return BR.profile.defaults.driveByGreeting
            end
            local function EmoteChoice()
                return BR.profile.defaults.driveByEmote
            end
            -- The chat server rejects a message with an escape sequence. nil keeps the localized default.
            local function CleanGreetingText(text, defaultText)
                text = strtrim(((text or ""):gsub("|", "")))
                if text == "" or text == defaultText then
                    return nil
                end
                return text
            end
            AddDriveByGrid(surface)
            local tokenLegend = { title = L["BuffPanel.DriveBy.Whisper"], desc = L["BuffPanel.DriveBy.Tokens"] }
            AddSpecialCheckbox(surface, {
                label = L["BuffPanel.DriveBy.AllowPvP"],
                get = function()
                    return BR.profile.defaults.driveByAllowPvP
                end,
                tooltip = { title = L["BuffPanel.DriveBy.AllowPvP"], desc = L["BuffPanel.DriveBy.AllowPvP.Desc"] },
                onChange = function(checked)
                    BR.Config.Set("defaults.driveByAllowPvP", checked)
                end,
            })
            local greeting = Components.Dropdown(surface.body, {
                label = L["BuffPanel.DriveBy.Greeting"],
                labelWidth = DRAWER_LABEL_W,
                width = DRAWER_FIELD_W,
                options = {
                    { label = L["BuffPanel.DriveBy.Greeting.None"], value = "none" },
                    { label = L["BuffPanel.DriveBy.Greeting.Whisper"], value = "whisper" },
                    { label = L["BuffPanel.DriveBy.Greeting.Emote"], value = "emote" },
                },
                get = GreetingMode,
                tooltip = { title = L["BuffPanel.DriveBy.Greeting"], desc = L["BuffPanel.DriveBy.Greeting.Desc"] },
                onChange = function(val)
                    BR.Config.Set("defaults.driveByGreeting", val)
                    Components.RefreshAll()
                end,
            })
            Drawer.Track(greeting)
            surface.layout:Add(greeting, 26, COMPONENT_GAP)

            -- One slot holds the detail control of the selected mode.
            local slot = CreateFrame("Frame", nil, surface.body)
            slot:SetSize(surface.width, 26)
            local whisper = Components.TextInput(slot, {
                label = L["BuffPanel.DriveBy.Whisper"],
                labelWidth = DRAWER_LABEL_W,
                width = DRAWER_FIELD_W,
                tooltip = tokenLegend,
                get = function()
                    return BR.profile.defaults.driveByWhisper or L["DriveBy.WhisperDefault"]
                end,
                onChange = function(text)
                    BR.Config.Set("defaults.driveByWhisper", CleanGreetingText(text, L["DriveBy.WhisperDefault"]))
                end,
            })
            whisper.editBox:SetMaxLetters(200)
            whisper:SetPoint("TOPLEFT")
            Drawer.Track(whisper)
            local emote = Components.Dropdown(slot, {
                label = L["BuffPanel.DriveBy.Emote"],
                labelWidth = DRAWER_LABEL_W,
                width = DRAWER_FIELD_W,
                options = {
                    { label = L["BuffPanel.DriveBy.Emote.Wave"], value = "WAVE" },
                    { label = L["BuffPanel.DriveBy.Emote.Hello"], value = "HELLO" },
                    { label = L["BuffPanel.DriveBy.Emote.Bow"], value = "BOW" },
                    { label = L["BuffPanel.DriveBy.Emote.Salute"], value = "SALUTE" },
                    { label = L["BuffPanel.DriveBy.Emote.Smile"], value = "SMILE" },
                    { label = L["BuffPanel.DriveBy.Emote.Cheer"], value = "CHEER" },
                    { label = L["BuffPanel.DriveBy.Emote.Custom"], value = "CUSTOM" },
                },
                get = EmoteChoice,
                onChange = function(val)
                    BR.Config.Set("defaults.driveByEmote", val)
                    Components.RefreshAll()
                end,
            })
            emote:SetPoint("TOPLEFT")
            Drawer.Track(emote)
            local emoteText = Components.TextInput(slot, {
                label = L["BuffPanel.DriveBy.Whisper"],
                labelWidth = DRAWER_LABEL_W,
                width = DRAWER_FIELD_W,
                tooltip = tokenLegend,
                get = function()
                    return BR.profile.defaults.driveByEmoteText or L["DriveBy.EmoteDefault"]
                end,
                onChange = function(text)
                    BR.Config.Set("defaults.driveByEmoteText", CleanGreetingText(text, L["DriveBy.EmoteDefault"]))
                end,
            })
            emoteText.editBox:SetMaxLetters(200)
            emoteText:SetPoint("TOPLEFT", 0, -(26 + COMPONENT_GAP))
            Drawer.Track(emoteText)

            local function CustomEmote()
                return GreetingMode() == "emote" and EmoteChoice() == "CUSTOM"
            end
            local function SlotHeight()
                local mode = GreetingMode()
                if mode == "none" then
                    return 0
                end
                return CustomEmote() and 2 * (26 + COMPONENT_GAP) or 26 + COMPONENT_GAP
            end
            local shownHeight
            function slot:Refresh()
                local mode = GreetingMode()
                whisper:SetShown(mode == "whisper")
                emote:SetShown(mode == "emote")
                emoteText:SetShown(CustomEmote())
                local height = SlotHeight()
                slot:SetHeight(math.max(height - COMPONENT_GAP, 1))
                if shownHeight ~= nil and shownHeight ~= height then
                    surface.relayout()
                end
                shownHeight = height
            end
            slot:Refresh()
            tinsert(BR.RefreshableComponents, slot)
            Drawer.Track(slot)
            surface.layout:AddDynamic(slot, SlotHeight)
        end,
        warn = function()
            return BR.Config.IsBuffEnabled("driveByBuffs") and GridNeedsSetup("driveByOffers")
        end,
    },

    tracking = TRACKING_SPELLS and {
        build = function(surface)
            local pvp = Components.Dropdown(surface.body, {
                label = L["BuffPanel.Tracking.PvP"],
                labelWidth = DRAWER_LABEL_W,
                width = DRAWER_FIELD_W,
                options = {
                    { label = L["Common.Always"], value = "always" },
                    { label = L["BuffPanel.Tracking.PvP.Class"], value = "class" },
                    { label = L["Common.Never"], value = "never" },
                },
                get = function()
                    return BR.profile.defaults.trackingPvP
                end,
                tooltip = {
                    title = L["BuffPanel.Tracking.PvP"],
                    desc = L["BuffPanel.Tracking.PvP.Desc"],
                },
                onChange = function(val)
                    BR.Config.Set("defaults.trackingPvP", val)
                end,
            })
            Drawer.Track(pvp)
            surface.layout:Add(pvp, 26, COMPONENT_GAP)
            local rows = {
                { key = "profession", label = L["BuffPanel.Tracking.Profession"], choices = {} },
                { key = "racial", label = L["BuffPanel.Tracking.Racial"], choices = {} },
                { key = "class", label = L["Common.Class"], choices = {} },
            }
            local rowByKind = {}
            for _, row in ipairs(rows) do
                rowByKind[row.key] = row
            end
            for _, spell in ipairs(TRACKING_SPELLS) do
                local row = rowByKind[spell.kind]
                row.choices[#row.choices + 1] = {
                    key = spell.key,
                    label = BR.GetSpellName(spell.spellID) or spell.key,
                    icon = C_Spell.GetSpellTexture(spell.spellID),
                }
            end
            AddContentGrid(surface, "trackingSpells", nil, {}, nil, rows)
        end,
        warn = function()
            return BR.Config.IsBuffEnabled("tracking") and GridNeedsSetup("trackingSpells")
        end,
    },

    dkRunes = {
        editor = "Runeforge",
    },

    roguePoisons = {
        warn = PoisonNeedsSetup,
        editor = "RoguePoison",
        drawer = function(surface)
            local poisons = BR.BuffIndex.BySettingKey("roguePoisons")
            if not poisons or not BR.HasChoiceRow(poisons.def) then
                return
            end
            local category = poisons.category
            AddSpecialCheckbox(surface, {
                label = L["Options.PoisonChoiceRow"],
                tooltip = { title = L["Options.PoisonChoiceRow"], desc = L["Options.PoisonChoiceRow.Desc"] },
                get = function()
                    return BR.profile.defaults.poisonChoiceRow
                end,
                enabled = function()
                    return BR.Config.CanOpenRow(category)
                end,
                disabledReason = L["DisabledReason.CategoryClickToCast"]:format(BR.CATEGORIES[category].label),
                onChange = function(checked)
                    BR.Config.Set("defaults.poisonChoiceRow", checked)
                end,
            })
        end,
    },
}

for _, buff in ipairs(BR.BuffData.buffTables.raid) do
    local grid = buff.classChoices
    if grid then
        SPECIAL_SECTIONS[buff.key] = {
            build = function(surface)
                local function IsSelfOnly()
                    return BR.profile.defaults.paladinBlessingScope == "self"
                end
                AddChoiceOrderGrid(surface, grid, {
                    ownerClass = buff.class,
                    rowLabel = Classes.Name,
                    rowColor = Classes.Color,
                    selfOnly = IsSelfOnly,
                    mainHeader = L["BuffPanel.Blessing.Give"],
                    inMainNote = L["BuffPanel.Blessing.InGive"],
                    notLearned = L["BuffPanel.Blessing.NotLearned"],
                    none = L["BuffPanel.Blessing.None"],
                    noneDesc = L["BuffPanel.Blessing.None.Desc"],
                    defaultsReason = L["DisabledReason.BlessingDefaults"],
                })
                AddSpecialCheckbox(surface, {
                    label = L["BuffPanel.BlessSelfOnly"],
                    get = IsSelfOnly,
                    onChange = function(checked)
                        BR.Config.Set("defaults.paladinBlessingScope", checked and "self" or "group")
                        Components.RefreshAll()
                    end,
                })
            end,
            warn = function()
                return BR.Config.IsBuffEnabled(buff.key) and ChoiceOrderNeedsSetup(grid)
            end,
        }
    end
end

for _, buff in ipairs(BR.BuffData.buffTables.self) do
    local grid = buff.pickGrid
    if grid then
        SPECIAL_SECTIONS[buff.key] = {
            build = function(surface)
                AddPickGrid(surface, grid)
            end,
        }
    end
end

-- An empty presence row accepts any choice, so the grid never needs setup.
local CONTENT_ROW_LABELS = {}
for _, row in ipairs(GRID_ROWS) do
    CONTENT_ROW_LABELS[row.key] = row.label
end
for _, buff in ipairs(BR.BuffData.buffTables.presence) do
    local grid = buff.choiceOrder
    if grid then
        SPECIAL_SECTIONS[buff.key] = {
            build = function(surface)
                AddChoiceOrderGrid(surface, grid, {
                    ownerClass = buff.class,
                    rowLabel = function(rowKey)
                        return CONTENT_ROW_LABELS[rowKey] or rowKey
                    end,
                    hint = L["BuffPanel.PaladinAura.Hint"],
                    mainHeader = L["BuffPanel.PaladinAura.Run"],
                    inMainNote = L["BuffPanel.PaladinAura.InRun"],
                    notLearned = L["BuffPanel.PaladinAura.NotLearned"],
                    none = L["BuffPanel.PaladinAura.None"],
                    noneDesc = L["BuffPanel.PaladinAura.None.Desc"],
                    defaultsReason = L["DisabledReason.AuraDefaults"],
                })
            end,
        }
    end
end

-- The row of a consumable buff opens the item list of its category.
local ConsumableItems = BR.Options.Dialogs.ConsumableItems
local itemListRows = {}
for _, entry in ipairs(BR.BuffIndex.EntriesOf("consumable")) do
    local category = entry.def.consumableCategory
    local rowKey = entry.settingKey
    if category and not itemListRows[rowKey] then
        itemListRows[rowKey] = true
        local section = SPECIAL_SECTIONS[rowKey] or {}
        local baseBuild = section.build
        ---@param info BuffPanelInfo
        section.build = function(surface, info)
            if baseBuild then
                baseBuild(surface, info)
            end
            local ignored = ConsumableItems.CountIgnored(category)
            local label = ignored > 0 and L["BuffPanel.TrackedItems.Ignored"]:format(ignored)
                or L["BuffPanel.TrackedItems"]
            local button = CreateButton(surface.body, label, function()
                Drawer.Hide()
                ConsumableItems.Show(category, info.entry.name, info.icons and info.icons[1])
            end)
            button:SetSize(surface.width, 24)
            surface.layout:Add(button, 24, COMPONENT_GAP)
        end
        SPECIAL_SECTIONS[rowKey] = section
    end
end

local LOW_STOCK_SETTING = BR.LOW_STOCK_CONSUMABLE.lowStockSetting
local LOW_STOCK_MAX = BR.ByClient({ retail = 2, forever = 200 })
local LOW_STOCK_DESC = BR.ByClient({
    retail = L["Options.Healthstone.Threshold.Desc"],
    forever = L["Options.ConjuredWater.Threshold.Desc"],
})

SPECIAL_SECTIONS[BR.LOW_STOCK_CONSUMABLE.key] = {
    build = function(surface)
        AddCountField(surface, {
            label = L["Common.WarnWhenLow"],
            desc = LOW_STOCK_DESC,
            min = 0,
            max = LOW_STOCK_MAX,
            formatValue = BR.Options.Cascade.CountFormat,
            get = function()
                return BR.profile.defaults[LOW_STOCK_SETTING]
            end,
            onChange = function(val)
                BR.Config.Set("defaults." .. LOW_STOCK_SETTING, val)
            end,
        })
    end,
}

---Editor module of a section, or nil when the section builds inline or the
---client does not load the module. The section holds the module name, not the
---table, so a load-order change cannot break the link.
---@param section SpecialSection
---@return InlineEditorModule? module
local function EditorModule(section)
    return section.editor and BR.Options.Dialogs[section.editor] or nil
end

-- ============================================================================
-- DRAWER + EDITOR
-- ============================================================================

-- ---- Shared row builders -----------------------------------------------------

---The drawer takes a sound model, not a buff key, so a caller with its own
---storage can reuse the row.
---@param key string
---@return SoundModel
local function MakeBuffSoundModel(key)
    return {
        get = function()
            local sounds = BR.profile.buffSounds
            return sounds and sounds[key] or Sounds.NO_SOUND
        end,
        set = function(value)
            -- An absent key means that the buff has no alert sound.
            BR.Config.Set("buffSounds." .. key, value ~= Sounds.NO_SOUND and value or nil)
        end,
    }
end

---A note under the field of a drawer dropdown, hidden while getText returns nil.
---@param surface DrawerSurface
---@param getText fun(): string?
local function AddFieldNote(surface, getText)
    local x = DRAWER_LABEL_W + 4
    Drawer.Track(
        BR.Options.SectionLayout.DynamicNote(
            surface.layout,
            surface.body,
            x,
            surface.width - x,
            getText,
            surface.relayout
        )
    )
end

---@param surface DrawerSurface
---@param info BuffPanelInfo
local function AddShowRow(surface, info)
    local key = info.entry.settingKey
    local showModelFactory = SHOW_MODELS[key]
    local showModel
    if showModelFactory then
        showModel = showModelFactory(info)
    elseif info.readyCheckOnly and not info.freeConsumable then
        showModel = MakePerBuffShowModel(key)
    end
    if not showModel then
        return
    end

    if showModel.hint then
        AddDrawerHint(surface, showModel.hint)
    end

    local descLines = {}
    for _, option in ipairs(showModel.options) do
        if option.desc then
            descLines[#descLines + 1] = option.label .. ": " .. option.desc
        end
    end
    local descParts = { showModel.desc }
    if #descLines > 0 then
        descParts[#descParts + 1] = table.concat(descLines, "\n")
    end
    local desc = table.concat(descParts, "\n\n")
    local label = showModel.label or L["BuffPanel.Show"]
    local drop = Components.Dropdown(surface.body, {
        label = label,
        labelWidth = DRAWER_LABEL_W,
        width = DRAWER_FIELD_W,
        options = showModel.options,
        get = showModel.get,
        tooltip = desc ~= "" and { title = label, desc = desc } or nil,
        onChange = showModel.set,
    })
    Drawer.Track(drop)
    surface.layout:Add(drop, 26, COMPONENT_GAP)
end

---@param surface DrawerSurface
---@param key string
local function AddWhereRow(surface, key)
    if not BR.NARROWABLE_CONSUMABLES[key] then
        return
    end
    local drop = Components.Dropdown(surface.body, {
        label = L["BuffPanel.Where"],
        labelWidth = DRAWER_LABEL_W,
        width = DRAWER_FIELD_W,
        options = ConsumableWhere.OPTIONS,
        get = function()
            return ConsumableWhere.Get(key) or ConsumableWhere.CATEGORY
        end,
        tooltip = {
            title = L["BuffPanel.Where"],
            desc = function()
                return L["BuffPanel.Where.Desc"]
                    .. "\n\n"
                    .. L["BuffPanel.Where.Current"]:format(BR.Options.BuffSections.VisibilityFormat("consumable"))
            end,
        },
        onChange = function(value)
            local content
            if value ~= ConsumableWhere.CATEGORY then
                content = value
            end
            BR.Config.Set("consumableContent." .. key, content)
            Components.RefreshAll()
        end,
    })
    Drawer.Track(drop)
    surface.layout:Add(drop, 26, COMPONENT_GAP)
    AddFieldNote(surface, function()
        local _, empty = ConsumableWhere.Get(key)
        return empty and L["BuffPanel.Where.Empty"] or nil
    end)
end

---@class OverrideRowOpts
---@field get fun(): boolean
---@field desc string Tooltip text
---@field onChange fun(checked: boolean)
---@field enabled? fun(): boolean
---@field disabledReason? string

---Override checkbox plus a live inheritance state label, added to the layout.
---The wording is generic, so every override in the panel reads the same way.
---@param surface DrawerSurface
---@param opts OverrideRowOpts
local function AddOverrideRow(surface, opts)
    local holder = Components.Checkbox(surface.body, {
        label = L["Options.Override"],
        get = opts.get,
        tooltip = { title = L["Options.Override"], desc = opts.desc },
        enabled = opts.enabled,
        disabledReason = opts.disabledReason,
        onChange = opts.onChange,
    })

    local stateText = surface.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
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
    local refresh = holder.Refresh
    function holder:Refresh()
        refresh(self)
        refreshState()
    end
    Drawer.Track(holder)

    surface.layout:Add(holder, nil, COMPONENT_GAP)
end

---@class SoundOverride
---@field isOn fun(): boolean
---@field setOn fun(on: boolean)
---@field desc string

---@class SoundModel
---@field get fun(): string The sound that plays, inherited or not
---@field set fun(value: string)
---@field override? SoundOverride

---@class SoundRowColumns
---@field labelWidth number
---@field fieldWidth number The dropdown, the gap and the preview button together

local SOUND_PREVIEW_GAP = 8

---One sound control. With `model.override`, the row gains an Override checkbox, and while the
---override is off the dropdown shows the inherited sound, dimmed.
---@param surface DrawerSurface
---@param model SoundModel
---@param columns? SoundRowColumns nil = the widths that the drawer rows share
local function AddSoundRow(surface, model, columns)
    local labelWidth = columns and columns.labelWidth or DRAWER_LABEL_W
    local dropdownWidth = DRAWER_FIELD_W
    local override = model.override
    if override then
        AddOverrideRow(surface, {
            get = override.isOn,
            desc = override.desc,
            onChange = function(checked)
                override.setOn(checked)
                Components.RefreshAll()
            end,
        })
    end

    local soundRow = CreateFrame("Frame", nil, surface.body)
    soundRow:SetSize(surface.width, 24)
    local soundLabel = soundRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    soundLabel:SetPoint("LEFT", 0, 0)
    soundLabel:SetWidth(labelWidth)
    soundLabel:SetJustifyH("LEFT")
    soundLabel:SetText(L["BuffPanel.Sound"])
    BR.SetThemeTextColor(soundLabel, Theme.text)

    local playBtn = Components.SoundPreviewButton(soundRow, function()
        return BR.Sounds.Resolve(model.get())
    end)
    if columns then
        dropdownWidth = columns.fieldWidth - SOUND_PREVIEW_GAP - playBtn:GetWidth()
    end

    local soundDrop = Components.Dropdown(soundRow, {
        label = "",
        labelWidth = 0,
        width = dropdownWidth,
        maxItems = 15,
        options = Sounds.BuildOptions(),
        unlistedLabel = Sounds.Label,
        enabled = override and override.isOn or nil,
        disabledReason = override and L["DisabledReason.SoundOverride"] or nil,
        get = model.get,
        onChange = function(val)
            model.set(val)
            -- Repaint the row that opened the drawer so its sound glyph follows.
            Components.RefreshAll()
        end,
    })
    -- The field lines up with the fields of the drawer dropdowns that carry their own label.
    soundDrop:SetPoint("LEFT", soundRow, "LEFT", labelWidth + Components.LABEL_GAP, 0)
    Drawer.Track(soundDrop)

    if columns then
        -- The dropdown holder is wider than its field, so its right edge is not the edge of the column.
        playBtn:SetPoint("RIGHT", soundRow, "LEFT", labelWidth + Components.LABEL_GAP + columns.fieldWidth, 0)
    else
        playBtn:SetPoint("LEFT", soundDrop, "RIGHT", SOUND_PREVIEW_GAP, 0)
    end
    surface.layout:Add(soundRow, 24, COMPONENT_GAP)
end

---@param surface DrawerSurface
---@param entry BuffIndexEntry
local function AddGroupRow(surface, entry)
    local drop = BR.Options.GroupChoices.Dropdown(surface.body, { kind = "buff", entry = entry }, {
        label = L["Groups.Group"],
        labelWidth = DRAWER_LABEL_W,
        width = DRAWER_FIELD_W,
        tooltip = { title = L["Groups.Group"], desc = L["Groups.Group.BuffDesc"] },
    })
    Drawer.Track(drop)
    surface.layout:Add(drop, 26, COMPONENT_GAP)
end

-- ---- Focused editor (poison / runeforge) --------------------------------------

local EditorDialog = BR.Options.DialogShell.Create({
    name = "BuffRemindersBuffEditor",
    width = 378,
    height = 200,
    level = 220,
    icon = true,
    bodyInset = { x = EDITOR_BODY_X, y = EDITOR_BODY_TOP },
})

---@param info BuffPanelInfo
---@param module InlineEditorModule
local function OpenEditor(info, module)
    local body, editor = EditorDialog:Open(BR.TITLE_COLOR_CODE .. info.entry.name .. "|r")
    EditorDialog:SetIcon(info.icons and info.icons[1] or 134400)

    -- The width varies per section, so the body is resized after Open sized it
    -- from the configured default.
    editor:SetWidth(module.Width)
    local width = module.Width - EDITOR_BODY_X * 2
    body:SetWidth(width)

    local height = module.BuildInline(body, {
        x = 0,
        y = 0,
        width = width,
        registerHolder = function(holder)
            EditorDialog:Track(holder)
        end,
    })
    body:SetHeight(height)
    editor:SetHeight(EDITOR_BODY_TOP + height + 16)
    BR.ApplyPanelScale(editor)
    editor:Show()
    Components.RefreshAll()
end

-- ---- Drawer (quick-settings popover) ------------------------------------------

---Open the quick-settings drawer for a buff, anchored beside the row link.
---@param info BuffPanelInfo
---@param anchor? Frame The drawer opens beside it (the row's link)
local function Show(info, anchor)
    local key = info.entry.settingKey
    Drawer.Open(info.entry.name, info.icons and info.icons[1], anchor, function(surface)
        local layout, body, width = surface.layout, surface.body, surface.width
        local special = SPECIAL_SECTIONS[key]
        if special then
            local module = EditorModule(special)
            if special.drawer then
                special.drawer(surface)
            end
            if module then
                local editBtn = CreateButton(body, string.format(L["BuffPanel.EditOption"], module.Name), function()
                    Drawer.Hide()
                    OpenEditor(info, module)
                end)
                editBtn:SetSize(width, 24)
                layout:Add(editBtn, 24, COMPONENT_GAP)
            end
            if special.build then
                special.build(surface, info)
            end
            Drawer.AddSeparator(surface)
        end

        AddShowRow(surface, info)
        AddWhereRow(surface, key)
        AddSoundRow(surface, MakeBuffSoundModel(key))
        AddGroupRow(surface, info.entry)
    end)
end

---Open a sound-only drawer for an entry that has no other setting.
---@param info { title: string, icon: number?, model: SoundModel }
---@param anchor? Frame The drawer opens beside it (the row's glyph)
local function ShowSound(info, anchor)
    Drawer.Open(info.title, info.icon, anchor, function(surface)
        AddSoundRow(surface, info.model)
    end)
end

BR.Options.Dialogs.BuffPanel = {
    Show = Show,
    ShowSound = ShowSound,
    AddSoundRow = AddSoundRow,
    ---Whether a buff has its own options (a special section), and whether that
    ---option still needs setup. Drives the All Buffs row trailing link: a gold
    ---"Extras" (orange when isWarning) against the plain gray "Settings".
    ---@return boolean isSpecial, boolean? isWarning
    GetSpecialState = function(key)
        local special = SPECIAL_SECTIONS[key]
        if not special then
            return false
        end
        return true, special.warn ~= nil and special.warn()
    end,
}
