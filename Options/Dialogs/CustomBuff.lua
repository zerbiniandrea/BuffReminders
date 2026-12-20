local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- CUSTOM BUFF DIALOG
-- ============================================================================
-- The shell never changes size. A pinned header and footer sandwich a scrolling
-- body, so no control can reach the footer and no spell row can grow the window.
--
-- Every control that owns a value writes it to ctx.draft and reads it back
-- through `get`. Components.RefreshAll re-reads `get`, so a control that read
-- the saved buff directly would revert the user's edit on every refresh.

local L = BR.L
local Components = BR.Components
local CreateButton = BR.CreateButton
local CreateBuffIcon = BR.CreateBuffIcon
local StyleEditBox = BR.StyleEditBox
local SectionLayout = BR.Options.SectionLayout

local ValidateSpell = BR.GameContext.Spells.Validate
local ValidateItem = BR.GameContext.Items.Validate

local ceil = math.ceil

-- The request only warms the item cache. On failure, the row keeps its "not found" text.
local function RequestItemData(itemID)
    pcall(C_Item.RequestLoadItemDataByID, itemID)
end

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local AFTER_HEADER_GAP = BR.Options.Constants.AFTER_HEADER_GAP

-- Shell metrics. CreatePanel draws its title separator at -32, so the body
-- starts one pixel below that.
local DIALOG_W = 432
local DIALOG_H = 408
local TITLE_H = 33
local HEADER_H = 58
local TAB_STRIP_H = 26
local FOOTER_H = BR.Options.Constants.DIALOG_FOOTER_H
local FOOTER_INSET = BR.Options.Constants.DIALOG_FOOTER_INSET
local MARGIN = BR.Options.Constants.DIALOG_MARGIN
local SCROLLBAR_W = 24
local BODY_W = DIALOG_W - MARGIN * 2
local CONTENT_W = BODY_W - SCROLLBAR_W
local BODY_H = DIALOG_H - TITLE_H - HEADER_H - TAB_STRIP_H - FOOTER_H

-- The row grid. Every label starts at x 0 and every field at FIELD_X, because
-- Slider, Dropdown and TextInput all place their field at `label RIGHT + 5`.
-- Their holders disagree on height (Dropdown 26, the rest 20), so AddControl
-- centers each one in a ROW_H slot instead of stacking raw holder heights.
local LABEL_W = 82
local FIELD_GAP = 5
local FIELD_X = LABEL_W + FIELD_GAP
local FIELD_W = 136
local FIELD_H = 18
local ID_FIELD_W = 70
local SPEC_LABEL_W = 34
local LABEL_H = 12
local ICON_SIZE = 18
local ICON_GAP = 8
local NAME_GAP = ICON_GAP + ICON_SIZE + 6
local REMOVE_W = 20
local ROW_H = 26
local MACRO_H = 60
local ROW_GAP = 4
local ROW_PITCH = ROW_H + ROW_GAP
local PREVIEW_SIZE = 42
local TAB_BOTTOM_PAD = 12

local SEPARATOR = "  |cff5a5a68-|r  "
local LOOKUP_DELAY = 0.3

-- The class dropdown and the header summary both resolve a token through this
-- map, so a raw token never reaches the UI.
local CLASS_TOKENS = {
    "DEATHKNIGHT",
    "DEMONHUNTER",
    "DRUID",
    "EVOKER",
    "HUNTER",
    "MAGE",
    "MONK",
    "PALADIN",
    "PRIEST",
    "ROGUE",
    "SHAMAN",
    "WARLOCK",
    "WARRIOR",
}
local CLASS_LABEL_KEYS = {
    DEATHKNIGHT = "Class.DeathKnight",
    DEMONHUNTER = "Class.DemonHunter",
    DRUID = "Class.Druid",
    EVOKER = "Class.Evoker",
    HUNTER = "Class.Hunter",
    MAGE = "Class.Mage",
    MONK = "Class.Monk",
    PALADIN = "Class.Paladin",
    PRIEST = "Class.Priest",
    ROGUE = "Class.Rogue",
    SHAMAN = "Class.Shaman",
    WARLOCK = "Class.Warlock",
    WARRIOR = "Class.Warrior",
}

---The values of the controls that the dialog saves on Save.
---@class CustomBuffDraft
---@field trigger "active"|"missing"
---@field expiration number
---@field glowMode GlowMode|"disabled"
---@field class? ClassName
---@field specId? number
---@field requireSpellKnown boolean
---@field itemGate "owned"|"always"|"equipped"|"bags"
---@field itemCooldown? ItemCooldownCondition
---@field action ClickAction|"none"

local activeCtx = nil ---@type CustomBuffContext?

local Dialog = BR.Options.DialogShell.Create({
    name = "BuffRemindersCustomBuffDialog",
    width = DIALOG_W,
    height = DIALOG_H,
    titleY = -11,
    onTearDown = function()
        if not activeCtx then
            return
        end
        for _, editBox in ipairs(activeCtx.editBoxes) do
            editBox:ClearFocus()
        end
        activeCtx = nil
    end,
})

-- ============================================================================
-- LAYOUT HELPERS
-- ============================================================================

---Place a control centered in one ROW_H slot and advance a full row pitch, so
---the gap between two rows never depends on which widgets they hold.
---@param layout VerticalLayout
---@param holder Frame
---@param x? number Left offset, default 0. Pass FIELD_X for a label-less control.
local function AddControl(layout, holder, x)
    local height = holder:GetHeight()
    local pad = math.max(0, math.floor((ROW_H - height) / 2))
    layout:Space(pad)
    if x and x ~= 0 then
        layout:AddRow({ { holder, x } }, 0)
    else
        layout:Add(holder, height, 0)
    end
    layout:Space(ROW_H - height - pad + ROW_GAP)
    return holder
end

---@param layout VerticalLayout
---@param parent Frame
---@param text string
---@param continues? boolean The layout continues the section of another layout
local function SectionHeader(layout, parent, text, continues)
    SectionLayout.HeaderGap(layout, continues)

    local container = CreateFrame("Frame", nil, parent)
    -- The Small variant renders gold caps at 10px, where the font's drop shadow reads as grain.
    local header = container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetWordWrap(false)
    header:SetText(BR.TITLE_COLOR_CODE .. text .. "|r")

    local headerH = ceil(header:GetStringHeight())
    if headerH < 14 then
        headerH = 14
    end

    local sep = container:CreateTexture(nil, "ARTWORK")
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", 0, -(headerH + 4))
    sep:SetPoint("TOPRIGHT", 0, -(headerH + 4))
    BR.SetThemeColorTexture(sep, BR.Theme.sectionSeparator)

    container:SetSize(CONTENT_W, headerH + 5)
    layout:Add(container, headerH + 5, AFTER_HEADER_GAP)
    return header
end

---@param layout VerticalLayout
local function SectionNote(layout, parent, text, x)
    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetWidth(CONTENT_W - (x or 0))
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetText(text)
    local h = ceil(note:GetStringHeight())
    local prevX = layout:GetX()
    layout:SetX(x or prevX)
    layout:AddRegion(note, h, COMPONENT_GAP)
    layout:SetX(prevX)
    return note
end

---Bare ID entry box. The spell and item fields need the icon and the resolved
---name anchored beside them, which Components.TextInput does not offer.
---@param ctx CustomBuffContext
local function IdField(ctx, parent, width, initial)
    local editBox = CreateFrame("EditBox", nil, parent)
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetAutoFocus(false)
    editBox:SetNumeric(true)
    local container = StyleEditBox(editBox)
    container:SetSize(width, 18)
    if initial then
        editBox:SetText(tostring(initial))
    end
    editBox:SetScript("OnEnterPressed", editBox.ClearFocus)
    tinsert(ctx.editBoxes, editBox)
    return container, editBox
end

---Run fn once the field stops changing. Validating on every keystroke reports
---"Not found" for each prefix of an ID the user is still typing.
local function Debounce(owner, fn)
    owner._lookupToken = (owner._lookupToken or 0) + 1
    local token = owner._lookupToken
    C_Timer.After(LOOKUP_DELAY, function()
        if owner._lookupToken == token then
            fn()
        end
    end)
end

---@class CustomBuffIdRow
---@field frame Frame
---@field editBox EditBox
---@field removeBtn PanelButton
---@field validated boolean
---@field id number?
---@field name string?
---@field iconID number?
---@field Validate fun()

---@class CustomBuffIdListOpts
---@field label string
---@field addLabel string
---@field notFoundText string
---@field validate fun(id: number): boolean, string?, number?
---@field onResize fun()

---A labeled list of ID rows with a "-" on each row and an add button below.
---The block height changes with the row count. opts.onResize runs after each change.
---@param ctx CustomBuffContext
---@param block Frame
---@param opts CustomBuffIdListOpts
---@return { rows: CustomBuffIdRow[], addBtn: PanelButton, Add: fun(initialID: number?): CustomBuffIdRow }
local function CreateIdList(ctx, block, opts)
    local list = { rows = {} }
    local rows = list.rows

    local label = block:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", 0, -(ROW_H - LABEL_H) / 2)
    label:SetWidth(LABEL_W)
    label:SetJustifyH("LEFT")
    label:SetText(opts.label)

    local addBtn
    local function Relayout()
        local count = #rows
        for i, row in ipairs(rows) do
            row.frame:ClearAllPoints()
            row.frame:SetPoint("TOPLEFT", block, "TOPLEFT", 0, -((i - 1) * ROW_PITCH))
            row.removeBtn:SetShown(count > 1)
        end
        addBtn:ClearAllPoints()
        addBtn:SetPoint("TOPLEFT", block, "TOPLEFT", FIELD_X, -(count * ROW_PITCH))
        block:SetHeight(count * ROW_PITCH + ROW_H)
        opts.onResize()
    end

    function list.Add(initialID)
        local rowFrame = CreateFrame("Frame", nil, block)
        rowFrame:SetSize(CONTENT_W, ROW_H)

        local container, editBox = IdField(ctx, rowFrame, ID_FIELD_W, initialID)
        container:SetPoint("LEFT", FIELD_X, 0)

        local icon = CreateBuffIcon(rowFrame, ICON_SIZE)
        icon:SetPoint("LEFT", container, "RIGHT", ICON_GAP, 0)
        icon:Hide()

        local nameText = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        nameText:SetPoint("LEFT", container, "RIGHT", NAME_GAP, 0)
        nameText:SetPoint("RIGHT", rowFrame, "RIGHT", -(REMOVE_W + ICON_GAP), 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetWordWrap(false)

        local removeBtn = CreateButton(rowFrame, "-", nil)
        removeBtn:SetSize(REMOVE_W, FIELD_H)
        removeBtn:SetPoint("RIGHT", 0, 0)

        local row ---@type CustomBuffIdRow

        local function Validate()
            local id = tonumber(editBox:GetText())
            local valid, name, iconID = false, nil, nil
            if id then
                valid, name, iconID = opts.validate(id)
            end
            if valid then
                icon:SetTexture(iconID)
                icon:Show()
                nameText:SetText(name or "")
                row.validated, row.id, row.name, row.iconID = true, id, name, iconID
            else
                icon:Hide()
                if editBox:GetText() == "" then
                    nameText:SetText("")
                else
                    nameText:SetText("|cffff4d4d" .. opts.notFoundText .. "|r")
                end
                row.validated, row.id, row.name, row.iconID = false, nil, nil, nil
            end
            ctx.Sync()
        end

        row = { frame = rowFrame, editBox = editBox, removeBtn = removeBtn, validated = false, Validate = Validate }

        editBox:SetScript("OnTextChanged", function()
            Debounce(row, Validate)
        end)

        removeBtn:SetScript("OnClick", function()
            for i, other in ipairs(rows) do
                if other == row then
                    rowFrame:Hide()
                    table.remove(rows, i)
                    break
                end
            end
            Relayout()
            ctx.Sync()
        end)

        tinsert(rows, row)
        if initialID then
            row.Validate()
        end
        Relayout()
        return row
    end

    addBtn = CreateButton(block, opts.addLabel, function()
        list.Add(nil)
    end)
    addBtn:SetSize(110, FIELD_H)
    list.addBtn = addBtn

    return list
end

---Item IDs count before the client caches the item data.
---@param rows CustomBuffIdRow[]?
---@return number[]
local function CollectIDs(rows)
    local ids = {}
    for _, row in ipairs(rows or {}) do
        local id = tonumber(strtrim(row.editBox:GetText()))
        if id then
            tinsert(ids, id)
        end
    end
    return ids
end

-- ============================================================================
-- DELETE CONFIRMATION
-- ============================================================================

StaticPopupDialogs["BUFFREMINDERS_DELETE_CUSTOM"] = {
    text = L["Dialog.DeleteCustomBuff"],
    button1 = L["Options.Delete"],
    button2 = L["Dialog.Cancel"],
    OnAccept = function(_, data)
        if data and data.key then
            BR.profile.enabledBuffs[data.key] = nil
            BR.Config.Set("customBuffs." .. data.key, nil)
            if data.refreshPanel then
                data.refreshPanel()
            end
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- ============================================================================
-- BUFF TAB
-- ============================================================================

---@param ctx CustomBuffContext
local function BuildBuffTab(ctx, frame)
    local draft = ctx.draft
    local layout = Components.VerticalLayout(frame, { x = 0, y = -6 })

    SectionHeader(layout, frame, L["CustomBuff.Section.Track"])

    -- The rows live in a block whose height changes, and everything after the
    -- block is anchored to its bottom edge, so adding a row pushes the rest
    -- down without a relayout.
    local trackTop = -layout:GetY()
    local trackBlock = CreateFrame("Frame", nil, frame)
    trackBlock:SetSize(CONTENT_W, ROW_PITCH + ROW_H)
    trackBlock:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -trackTop)

    local spellList = CreateIdList(ctx, trackBlock, {
        label = L["Common.SpellIDs"],
        addLabel = L["CustomBuff.AddSpellID"],
        notFoundText = L["CustomBuff.NotFound"],
        validate = ValidateSpell,
        onResize = function()
            ctx.UpdateBuffTabHeight()
        end,
    })
    ctx.spellRows = spellList.rows
    ctx.AddSpellRow = spellList.Add
    local addBtn = spellList.addBtn

    local pickBtn = CreateButton(trackBlock, L["CustomBuff.PickFromAuras"], function()
        BR.Options.Dialogs.AuraPicker.Show("player", function(spellID)
            for _, row in ipairs(ctx.spellRows) do
                if row.editBox:GetText() == "" then
                    row.editBox:SetText(tostring(spellID))
                    return
                end
            end
            ctx.AddSpellRow(spellID)
        end)
    end)
    pickBtn:SetSize(130, FIELD_H)
    pickBtn:SetPoint("LEFT", addBtn, "RIGHT", 6, 0)

    local rest = CreateFrame("Frame", nil, frame)
    rest:SetSize(CONTENT_W, 10)
    rest:SetPoint("TOPLEFT", trackBlock, "BOTTOMLEFT", 0, -ROW_GAP)

    -- Bar glow closes the Spells section, because it also tells how the addon
    -- detects the buff, through the action bar.
    local restLayout = Components.VerticalLayout(rest, { x = 0, y = 0 })

    AddControl(
        restLayout,
        Dialog:Track(Components.Dropdown(rest, {
            label = L["CustomBuff.BarGlow"],
            labelWidth = LABEL_W,
            width = FIELD_W,
            options = {
                { value = "whenGlowing", label = L["CustomBuff.BarGlow.WhenGlowing"] },
                { value = "whenNotGlowing", label = L["CustomBuff.BarGlow.WhenNotGlowing"] },
                { value = "disabled", label = L["CustomBuff.BarGlow.Disabled"] },
            },
            get = function()
                return draft.glowMode
            end,
            tooltip = { title = L["CustomBuff.BarGlow"], desc = L["CustomBuff.BarGlow.Desc"] },
            onChange = function(value)
                draft.glowMode = value
            end,
        }))
    )

    SectionHeader(restLayout, rest, L["CustomBuff.Section.ShowIcon"], true)

    AddControl(
        restLayout,
        Dialog:Track(Components.Dropdown(rest, {
            label = L["CustomBuff.ShowWhen"],
            labelWidth = LABEL_W,
            width = FIELD_W,
            options = {
                { value = "missing", label = L["CustomBuff.WhenMissing"] },
                { value = "active", label = L["CustomBuff.WhenActive"] },
            },
            get = function()
                return draft.trigger
            end,
            onChange = function(value)
                draft.trigger = value
                Components.RefreshAll()
                ctx.Sync()
            end,
        }))
    )

    AddControl(
        restLayout,
        Dialog:Track(Components.Slider(rest, {
            label = L["Options.Expiration"],
            labelWidth = LABEL_W,
            sliderWidth = FIELD_W - 52,
            min = 0,
            max = 45,
            step = 5,
            get = function()
                return draft.expiration
            end,
            formatValue = function(val)
                return val == 0 and L["Common.Off"] or (val .. " " .. L["Options.Min"])
            end,
            enabled = function()
                return draft.trigger == "missing"
            end,
            disabledReason = L["CustomBuff.Expiration.Disabled"],
            onChange = function(val)
                draft.expiration = val
            end,
        }))
    )

    local overlay = Components.TextInput(rest, {
        label = L["CustomBuff.Text"],
        labelWidth = LABEL_W,
        width = CONTENT_W - FIELD_X,
        value = ctx.editing and ctx.editing.overlayText and ctx.editing.overlayText:gsub("\n", "\\n") or "",
    })
    AddControl(restLayout, overlay)
    ctx.w.overlay = overlay
    tinsert(ctx.editBoxes, overlay.editBox)

    SectionNote(restLayout, rest, L["CustomBuff.LineBreakHint"], FIELD_X)

    local restHeight = -restLayout:GetY()
    rest:SetHeight(restHeight)

    function ctx.UpdateBuffTabHeight()
        frame:SetHeight(trackTop + trackBlock:GetHeight() + ROW_GAP + restHeight + TAB_BOTTOM_PAD)
        if ctx.activeTab == "buff" then
            ctx.scrollFrame:SetContentHeight(frame:GetHeight())
        end
    end
end

-- ============================================================================
-- WHEN TAB
-- ============================================================================

---@param ctx CustomBuffContext
local function BuildWhenTab(ctx, frame)
    local draft = ctx.draft
    local lc = ctx.loadConditions
    local layout = Components.VerticalLayout(frame, { x = 0, y = -6 })

    SectionHeader(layout, frame, L["CustomBuff.Section.Who"])

    local classOptions = { { value = nil, label = L["Class.Any"] } }
    for _, token in ipairs(CLASS_TOKENS) do
        classOptions[#classOptions + 1] = { value = token, label = L[CLASS_LABEL_KEYS[token]] }
    end

    local classRow = CreateFrame("Frame", nil, frame)
    classRow:SetSize(CONTENT_W, ROW_H)

    local classDropdown = Dialog:Track(Components.Dropdown(classRow, {
        label = L["Common.Class"],
        labelWidth = LABEL_W,
        width = FIELD_W,
        maxItems = 10,
        options = classOptions,
        get = function()
            return draft.class
        end,
        onChange = function(value)
            draft.class = value
            draft.specId = nil
            ctx.RebuildSpecDropdown()
            ctx.Sync()
        end,
    }))
    classDropdown:SetPoint("LEFT", 0, 0)

    -- The spec list depends on the class, so the dropdown is rebuilt on every
    -- class change rather than repopulated.
    local specHolder
    function ctx.RebuildSpecDropdown()
        if specHolder then
            Components.Unregister(specHolder)
            specHolder:Hide()
            specHolder = nil
        end
        local specOptions = draft.class and BR.CLASS_SPEC_OPTIONS[draft.class]
        if not specOptions then
            return
        end
        specHolder = Dialog:Track(Components.Dropdown(classRow, {
            label = L["CustomBuff.Spec"],
            labelWidth = SPEC_LABEL_W,
            width = CONTENT_W - FIELD_X - FIELD_W - SPEC_LABEL_W - 8,
            options = specOptions,
            get = function()
                return draft.specId
            end,
            onChange = function(value)
                draft.specId = value
                ctx.Sync()
            end,
        }))
        specHolder:SetPoint("LEFT", classDropdown, "RIGHT", 10, 0)
    end

    ctx.RebuildSpecDropdown()
    AddControl(layout, classRow)

    AddControl(
        layout,
        Dialog:Track(Components.Toggle(frame, {
            label = L["CustomBuff.OnlyIfSpellKnown"],
            holderWidth = CONTENT_W - FIELD_X,
            get = function()
                return draft.requireSpellKnown
            end,
            onChange = function(checked)
                draft.requireSpellKnown = checked
                ctx.Sync()
            end,
        })),
        FIELD_X
    )

    SectionHeader(layout, frame, L["CustomBuff.Section.Where"])

    local contentRow = CreateFrame("Frame", nil, frame)
    contentRow:SetSize(CONTENT_W, ROW_H)

    local contentLabel = contentRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    contentLabel:SetPoint("LEFT", 0, 0)
    contentLabel:SetWidth(LABEL_W)
    contentLabel:SetJustifyH("LEFT")
    contentLabel:SetText(L["CustomBuff.Content"])

    local visToggles = Dialog:Track(Components.VisibilityToggles(contentRow, {
        label = L["Content.ShowIn"],
        store = {
            getContent = function(key)
                return lc[key] ~= false
            end,
            setContent = function(key)
                if lc[key] ~= false then
                    lc[key] = false
                else
                    lc[key] = nil
                end
                ctx.Sync()
            end,
            getDifficulty = function(dbKey, key)
                local difficulties = lc[dbKey]
                return not difficulties or difficulties[key] ~= false
            end,
            setDifficulty = function(dbKey, key, on)
                if not lc[dbKey] then
                    lc[dbKey] = {}
                end
                lc[dbKey][key] = on
            end,
        },
        noAutoRefresh = true,
        onChange = function()
            ctx.Sync()
        end,
    }))
    visToggles:SetPoint("LEFT", FIELD_X, 0)
    AddControl(layout, contentRow)

    AddControl(
        layout,
        Dialog:Track(Components.Dropdown(frame, {
            label = L["CustomBuff.Level"],
            labelWidth = LABEL_W,
            width = FIELD_W,
            options = {
                { value = "any", label = L["CustomBuff.Level.Any"] },
                { value = "maxLevel", label = L["CustomBuff.Level.Max"] },
                { value = "belowMaxLevel", label = L["CustomBuff.Level.BelowMax"] },
            },
            get = function()
                return lc.levelFilter or "any"
            end,
            onChange = function(value)
                lc.levelFilter = (value ~= "any") and value or nil
                ctx.Sync()
            end,
        }))
    )

    AddControl(
        layout,
        Dialog:Track(Components.Toggle(frame, {
            label = L["CustomBuff.ReadyCheckOnly"],
            holderWidth = CONTENT_W - FIELD_X,
            get = function()
                return lc.readyCheckOnly or false
            end,
            onChange = function(checked)
                lc.readyCheckOnly = checked or nil
                ctx.Sync()
            end,
        })),
        FIELD_X
    )

    frame:SetHeight(-layout:GetY() + TAB_BOTTOM_PAD)
end

-- ============================================================================
-- USE TAB
-- ============================================================================
-- The click action and the item list answer one question: how the player gets
-- the buff. The spell and macro inputs share one slot. The item list changes
-- height, so each part below it anchors to the bottom edge of the part above.

---@param ctx CustomBuffContext
local function BuildUseTab(ctx, frame)
    local draft = ctx.draft
    local layout = Components.VerticalLayout(frame, { x = 0, y = -6 })

    SectionHeader(layout, frame, L["CustomBuff.Section.OnClick"])

    AddControl(
        layout,
        Dialog:Track(Components.Dropdown(frame, {
            label = L["CustomBuff.Action.OnClick"],
            labelWidth = LABEL_W,
            width = FIELD_W,
            options = {
                { value = "none", label = L["CustomBuff.Action.TrackedSpell"] },
                { value = "spell", label = L["CustomBuff.Action.Spell"] },
                { value = "item", label = L["CustomBuff.Action.Item"] },
                { value = "macro", label = L["CustomBuff.Action.Macro"] },
            },
            get = function()
                return draft.action
            end,
            onChange = function(value)
                draft.action = value
                ctx.UpdateActionInputs()
                ctx.Sync()
            end,
        }))
    )

    local clickTop = -layout:GetY()
    local clickBlock = CreateFrame("Frame", nil, frame)
    clickBlock:SetSize(CONTENT_W, ROW_H)
    clickBlock:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -clickTop)

    local inputHost = CreateFrame("Frame", nil, clickBlock)
    inputHost:SetSize(CONTENT_W, ROW_H)
    inputHost:SetPoint("TOPLEFT", 0, 0)

    local spellRow = CreateFrame("Frame", nil, inputHost)
    spellRow:SetSize(CONTENT_W, ROW_H)
    spellRow:SetPoint("TOPLEFT", 0, 0)

    local spellLabel = spellRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    spellLabel:SetPoint("LEFT", 0, 0)
    spellLabel:SetWidth(LABEL_W)
    spellLabel:SetJustifyH("LEFT")
    spellLabel:SetText(L["Common.SpellID"])

    local spellContainer, spellEditBox = IdField(ctx, spellRow, ID_FIELD_W, ctx.editing and ctx.editing.castSpellID)
    spellContainer:SetPoint("LEFT", FIELD_X, 0)

    local spellIcon = CreateBuffIcon(spellRow, ICON_SIZE)
    spellIcon:SetPoint("LEFT", spellContainer, "RIGHT", ICON_GAP, 0)
    spellIcon:Hide()

    local spellName = spellRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    spellName:SetPoint("LEFT", spellContainer, "RIGHT", NAME_GAP, 0)
    spellName:SetPoint("RIGHT", spellRow, "RIGHT", 0, 0)
    spellName:SetJustifyH("LEFT")
    spellName:SetWordWrap(false)

    local function ValidateCastSpell()
        local id = tonumber(spellEditBox:GetText())
        local valid, name, iconID = false, nil, nil
        if id then
            valid, name, iconID = ValidateSpell(id)
        end
        spellIcon:SetShown(valid)
        if valid then
            spellIcon:SetTexture(iconID)
            spellName:SetText(name or "")
        elseif id then
            spellName:SetText("|cffff4d4d" .. L["CustomBuff.NotFound"] .. "|r")
        else
            spellName:SetText("")
        end
    end

    spellEditBox:SetScript("OnTextChanged", function()
        Debounce(spellRow, ValidateCastSpell)
    end)

    local macroInput = CreateFrame("Frame", nil, inputHost)
    macroInput:SetSize(CONTENT_W, MACRO_H)
    macroInput:SetPoint("TOPLEFT", 0, 0)
    local macroLabel = macroInput:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    macroLabel:SetPoint("TOPLEFT", 0, -6)
    macroLabel:SetWidth(LABEL_W)
    macroLabel:SetJustifyH("LEFT")
    macroLabel:SetText(L["CustomBuff.Action.MacroText"])
    local macroArea = Components.TextArea(macroInput, { width = CONTENT_W - FIELD_X, height = MACRO_H })
    macroArea:SetPoint("TOPLEFT", FIELD_X, 0)
    macroArea:SetText(ctx.editing and ctx.editing.castMacro or "")
    macroInput.editBox = macroArea.editBox
    tinsert(ctx.editBoxes, macroArea.editBox)

    ctx.w.castSpell = spellEditBox
    ctx.w.castMacro = macroInput.editBox

    local function Hint(text)
        local hint = clickBlock:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetWidth(CONTENT_W - FIELD_X)
        hint:SetJustifyH("LEFT")
        hint:SetWordWrap(true)
        hint:SetText(text)
        return hint
    end
    ---@type table<string, FontString>
    local hints = {
        spell = Hint(L["CustomBuff.Action.SpellHint"]),
        item = Hint(L["CustomBuff.Action.ItemHint"]),
        macro = Hint(L["CustomBuff.Action.MacroHint"]),
    }

    local itemsHead = CreateFrame("Frame", nil, frame)
    itemsHead:SetPoint("TOPLEFT", clickBlock, "BOTTOMLEFT", 0, 0)
    local headLayout = Components.VerticalLayout(itemsHead, { x = 0, y = 0 })
    SectionHeader(headLayout, itemsHead, L["CustomBuff.Section.Items"], true)
    local headHeight = -headLayout:GetY()
    itemsHead:SetSize(CONTENT_W, headHeight)

    local itemBlock = CreateFrame("Frame", nil, frame)
    itemBlock:SetSize(CONTENT_W, ROW_PITCH + ROW_H)
    itemBlock:SetPoint("TOPLEFT", itemsHead, "BOTTOMLEFT", 0, 0)

    local rest = CreateFrame("Frame", nil, frame)
    rest:SetSize(CONTENT_W, 10)
    rest:SetPoint("TOPLEFT", itemBlock, "BOTTOMLEFT", 0, -ROW_GAP)
    local restLayout = Components.VerticalLayout(rest, { x = 0, y = 0 })

    local function HasItems()
        return #CollectIDs(ctx.itemRows) > 0
    end

    AddControl(
        restLayout,
        Dialog:Track(Components.Dropdown(rest, {
            label = L["CustomBuff.ItemGate"],
            labelWidth = LABEL_W,
            width = FIELD_W,
            options = {
                { value = "owned", label = L["CustomBuff.ItemGate.Owned"] },
                { value = "equipped", label = L["CustomBuff.ItemGate.Equipped"] },
                { value = "bags", label = L["CustomBuff.ItemGate.Bags"] },
                { value = "always", label = L["CustomBuff.ItemGate.Always"] },
            },
            get = function()
                return draft.itemGate
            end,
            tooltip = { title = L["CustomBuff.ItemGate"], desc = L["CustomBuff.ItemGate.Desc"] },
            enabled = HasItems,
            disabledReason = L["CustomBuff.ItemGate.Disabled"],
            onChange = function(value)
                draft.itemGate = value
            end,
        }))
    )

    AddControl(
        restLayout,
        Dialog:Track(Components.Dropdown(rest, {
            label = L["CustomBuff.ItemCooldown"],
            labelWidth = LABEL_W,
            width = FIELD_W,
            options = {
                { value = nil, label = L["CustomBuff.ItemCooldown.Any"] },
                { value = "offCooldown", label = L["CustomBuff.ItemCooldown.OffCooldown"] },
                { value = "onCooldown", label = L["CustomBuff.ItemCooldown.OnCooldown"] },
            },
            get = function()
                return draft.itemCooldown
            end,
            enabled = HasItems,
            disabledReason = L["CustomBuff.ItemGate.Disabled"],
            onChange = function(value)
                draft.itemCooldown = value
            end,
        }))
    )

    local restHeight = -restLayout:GetY()
    rest:SetHeight(restHeight)

    local function UpdateUseTabHeight()
        local hint = hints[draft.action]
        local slotH = draft.action == "macro" and MACRO_H or draft.action == "spell" and ROW_H or 0
        local hintH = 0
        if hint then
            hintH = ceil(hint:GetStringHeight())
            hint:ClearAllPoints()
            hint:SetPoint("TOPLEFT", clickBlock, "TOPLEFT", FIELD_X, -(slotH + ROW_GAP))
        end
        clickBlock:SetHeight(slotH + ROW_GAP + hintH + COMPONENT_GAP)
        frame:SetHeight(
            clickTop
                + clickBlock:GetHeight()
                + headHeight
                + itemBlock:GetHeight()
                + ROW_GAP
                + restHeight
                + TAB_BOTTOM_PAD
        )
        if ctx.activeTab == "use" then
            ctx.scrollFrame:SetContentHeight(frame:GetHeight())
        end
    end

    local itemList = CreateIdList(ctx, itemBlock, {
        label = L["CustomBuff.ItemIDs"],
        addLabel = L["CustomBuff.AddItemID"],
        notFoundText = L["CustomBuff.NotFoundRetry"],
        validate = function(id)
            local valid, name, iconID = ValidateItem(id)
            if not valid then
                RequestItemData(id)
            end
            return valid, name, iconID
        end,
        onResize = UpdateUseTabHeight,
    })
    ctx.itemRows = itemList.rows
    local savedItems = ctx.editing and ctx.editing.itemIDs
    if type(savedItems) == "table" then
        for _, itemID in ipairs(savedItems) do
            itemList.Add(itemID)
        end
    else
        itemList.Add(savedItems)
    end

    local hadItems = HasItems()
    function ctx.SyncItems()
        local hasItems = HasItems()
        if hasItems ~= hadItems then
            hadItems = hasItems
            Components.RefreshAll()
        end
    end

    function ctx.UpdateActionInputs()
        spellRow:SetShown(draft.action == "spell")
        macroInput:SetShown(draft.action == "macro")
        for action, hint in pairs(hints) do
            hint:SetShown(action == draft.action)
        end
        if draft.action == "spell" then
            ValidateCastSpell()
        end
        UpdateUseTabHeight()
    end

    ctx.UpdateActionInputs()
end

-- ============================================================================
-- SAVE
-- ============================================================================

local function CollectLoadConditions(lc)
    -- A difficulty sub-table with nothing turned off is the default, so the save drops it.
    for _, diffKey in ipairs({ "scenarioDifficulty", "dungeonDifficulty", "raidDifficulty", "pvpType" }) do
        local diffTable = lc[diffKey]
        if diffTable then
            local anyOff = false
            for _, value in pairs(diffTable) do
                if value == false then
                    anyOff = true
                    break
                end
            end
            if not anyOff then
                lc[diffKey] = nil
            end
        end
    end

    local function HasNonDefault(t)
        for _, value in pairs(t) do
            if type(value) == "table" then
                if HasNonDefault(value) then
                    return true
                end
            else
                return true
            end
        end
        return false
    end

    return HasNonDefault(lc) and lc or nil
end

---@param ctx CustomBuffContext
local function SaveBuff(ctx)
    local ids, firstName = {}, nil
    for _, row in ipairs(ctx.spellRows) do
        if row.validated and row.id then
            tinsert(ids, row.id)
            firstName = firstName or row.name
        end
    end
    if #ids == 0 then
        return false
    end

    local draft = ctx.draft
    local spellIDValue = #ids == 1 and ids[1] or ids
    local key = ctx.existingKey or BR.UserBuffs.NewCustomKey(spellIDValue)

    local displayName = strtrim(ctx.w.nameBox:GetText())
    if displayName == "" then
        displayName = firstName or (L["CustomBuff.Action.Spell"] .. " " .. ids[1])
    end

    local overlayText = strtrim(ctx.w.overlay:GetValue()) ---@type string?
    if overlayText ~= "" then
        overlayText = overlayText:gsub("\\n", "\n")
    else
        overlayText = nil
    end

    local action = draft.action ~= "none" and draft.action or nil
    local castSpellID = action == "spell" and tonumber(strtrim(ctx.w.castSpell:GetText())) or nil
    local castMacro
    if action == "macro" then
        local text = strtrim(ctx.w.castMacro:GetText())
        castMacro = text ~= "" and text or nil
    end

    local items = CollectIDs(ctx.itemRows)
    local itemIDs = #items > 1 and items or items[1]

    -- An action with an empty input saves as no action.
    if (action == "spell" and not castSpellID) or (action == "macro" and not castMacro) then
        action = nil
    elseif action == "item" and not itemIDs then
        action = nil
    end

    local customBuff = {
        spellID = spellIDValue,
        key = key,
        name = displayName,
        overlayText = overlayText,
        class = draft.class,
        requireSpecId = draft.specId,
        showWhenPresent = draft.trigger == "active" or nil,
        requireSpellKnown = draft.requireSpellKnown or nil,
        glowMode = draft.glowMode ~= "disabled" and draft.glowMode or nil,
        expirationThreshold = draft.trigger == "missing" and draft.expiration or 0,
        clickAction = action,
        castSpellID = castSpellID,
        castMacro = castMacro,
        itemIDs = itemIDs,
        itemGate = itemIDs and draft.itemGate ~= "owned" and draft.itemGate or nil,
        itemCooldownCondition = itemIDs and draft.itemCooldown or nil,
        loadConditions = CollectLoadConditions(ctx.loadConditions),
    }

    BR.Config.Set("customBuffs." .. key, customBuff)

    return true
end

-- ============================================================================
-- DIALOG
-- ============================================================================

---@param editing? CustomBuff
---@return CustomBuffDraft
local function BuildDraft(editing)
    return {
        trigger = editing and editing.showWhenPresent and "active" or "missing",
        expiration = editing and editing.expirationThreshold or 15,
        glowMode = editing and editing.glowMode or "disabled",
        class = editing and editing.class or nil,
        specId = editing and editing.requireSpecId or nil,
        requireSpellKnown = editing and editing.requireSpellKnown or false,
        itemGate = editing and editing.itemGate or "owned",
        itemCooldown = editing and editing.itemCooldownCondition or nil,
        action = editing and editing.clickAction or "none",
    }
end

---@param editing? CustomBuff
---@return LoadConditions
local function CopyLoadConditions(editing)
    local lc = {}
    if editing and editing.loadConditions then
        for key, value in pairs(editing.loadConditions) do
            if type(value) == "table" then
                lc[key] = {}
                for subKey, subValue in pairs(value) do
                    lc[key][subKey] = subValue
                end
            else
                lc[key] = value
            end
        end
    elseif not editing then
        -- Housing is off by default, so a new buff needs an explicit false.
        lc.housing = false
    end
    return lc
end

---@class CustomBuffPreview : Frame, BackdropTemplate

local function Show(existingKey, refreshPanelCallback)
    local editing = existingKey and BR.profile.customBuffs[existingKey] or nil

    ---The fields that SaveBuff reads.
    ---@class CustomBuffFields
    ---@field nameBox EditBox
    ---@field overlay TextInputHolder
    ---@field castSpell EditBox
    ---@field castMacro EditBox
    local w = {}

    ---The state of one open of the dialog.
    ---@class CustomBuffContext
    ---@field existingKey? string Nil for a new buff
    ---@field editing? CustomBuff The saved buff that the dialog edits
    ---@field draft CustomBuffDraft
    ---@field loadConditions LoadConditions
    ---@field editBoxes EditBox[] The edit boxes that lose focus on close
    ---@field w CustomBuffFields
    ---@field scrollFrame ScrollableContainerFrame
    ---@field activeTab "buff"|"use"|"when"
    ---@field spellRows CustomBuffIdRow[]
    ---@field itemRows CustomBuffIdRow[]
    ---@field AddSpellRow fun(initialID?: number): CustomBuffIdRow
    ---@field Sync fun() Repaints the header
    ---@field SyncItems fun()
    ---@field UpdateActionInputs fun()
    ---@field UpdateBuffTabHeight fun()
    ---@field RebuildSpecDropdown fun()
    local ctx = {
        existingKey = existingKey,
        editing = editing,
        draft = BuildDraft(editing),
        loadConditions = CopyLoadConditions(editing),
        editBoxes = {},
        w = w,
    }

    local body, dialog = Dialog:Open(editing and L["CustomBuff.Edit"] or L["CustomBuff.Add"])
    activeCtx = ctx

    local header = CreateFrame("Frame", nil, body)
    header:SetPoint("TOPLEFT", 2, -TITLE_H)
    header:SetPoint("TOPRIGHT", -2, -TITLE_H)
    header:SetHeight(HEADER_H)

    local band = header:CreateTexture(nil, "BACKGROUND")
    band:SetAllPoints()
    local bandColors = BR.Theme.shell.dialog.band
    BR.PaintGradient(band, "VERTICAL", bandColors.bottom, bandColors.top)

    local ruleLeft, ruleRight = BR.CreateRule(header, "ARTWORK", BR.Theme.categoriesHeader.rule)
    ruleLeft:SetPoint("BOTTOMLEFT")
    ruleLeft:SetPoint("BOTTOMRIGHT", header, "BOTTOM")
    ruleRight:SetPoint("BOTTOMLEFT", header, "BOTTOM")
    ruleRight:SetPoint("BOTTOMRIGHT")

    local preview = CreateFrame("Frame", nil, header, "BackdropTemplate") --[[@as CustomBuffPreview]]
    preview:SetSize(PREVIEW_SIZE, PREVIEW_SIZE)
    preview:SetPoint("LEFT", MARGIN - 2, 0)
    BR.SetThemeBackdrop(preview, {
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    BR.SetThemeBackdropColors(preview, BR.Theme.cell.well, BR.Theme.cell.wellEdge)

    local previewIcon = CreateBuffIcon(preview, PREVIEW_SIZE - 2)
    previewIcon:SetPoint("CENTER")
    previewIcon:Hide()

    local previewMark = preview:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge")
    previewMark:SetPoint("CENTER")
    previewMark:SetText("?")

    local previewCount = preview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    previewCount:SetPoint("BOTTOMRIGHT", 1, 0)
    previewCount:Hide()

    local nameX = MARGIN - 2 + PREVIEW_SIZE + 12
    local nameBox = CreateFrame("EditBox", nil, header)
    nameBox:SetFontObject("GameFontNormal")
    nameBox:SetAutoFocus(false)
    local nameContainer = StyleEditBox(nameBox)
    nameContainer:SetSize(DIALOG_W - nameX - MARGIN, 22)
    nameContainer:SetPoint("TOPLEFT", nameX, -9)
    nameBox:SetText(editing and editing.name or "")
    nameBox:SetScript("OnEnterPressed", nameBox.ClearFocus)
    tinsert(ctx.editBoxes, nameBox)
    ctx.w.nameBox = nameBox

    local namePlaceholder = nameContainer:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    namePlaceholder:SetPoint("LEFT", nameContainer, "LEFT", 6, 0)
    namePlaceholder:SetText(L["CustomBuff.NamePlaceholder"])

    local subtitle = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subtitle:SetPoint("TOPLEFT", nameX + 1, -35)
    subtitle:SetPoint("TOPRIGHT", header, "TOPRIGHT", -MARGIN, -35)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetWordWrap(false)

    local scrollFrame = Components.ScrollableContainer(body, {
        width = BODY_W,
        scrollbarWidth = SCROLLBAR_W,
        contentHeight = BODY_H,
    })
    scrollFrame:SetPoint("TOPLEFT", MARGIN, -(TITLE_H + HEADER_H + TAB_STRIP_H))
    scrollFrame:SetHeight(BODY_H)
    local content = scrollFrame:GetContentFrame()
    ctx.scrollFrame = scrollFrame

    local tabFrames = {}
    for _, id in ipairs({ "buff", "use", "when" }) do
        local frame = CreateFrame("Frame", nil, content)
        frame:SetPoint("TOPLEFT", 0, 0)
        frame:SetSize(CONTENT_W, BODY_H)
        frame:Hide()
        tabFrames[id] = frame
    end

    local saveBtn = CreateButton(body, L["CustomBuff.Save"], function()
        if SaveBuff(ctx) then
            dialog:Hide()
            if refreshPanelCallback then
                refreshPanelCallback()
            end
        end
    end)
    saveBtn:SetPoint("BOTTOMRIGHT", -MARGIN, FOOTER_INSET)
    saveBtn:SetDisabledReason(L["CustomBuff.ValidateError"])

    local cancelBtn = CreateButton(body, L["Dialog.Cancel"], function()
        dialog:Hide()
    end)
    cancelBtn:SetPoint("RIGHT", saveBtn, "LEFT", -8, 0)

    if existingKey and editing then
        local buffName = editing.name or existingKey
        local deleteBtn = CreateButton(body, L["Options.Delete"], function()
            dialog:Hide()
            StaticPopup_Show("BUFFREMINDERS_DELETE_CUSTOM", buffName, nil, {
                key = existingKey,
                refreshPanel = refreshPanelCallback,
            })
        end)
        deleteBtn:SetPoint("BOTTOMLEFT", MARGIN, FOOTER_INSET)

        -- Exports what is saved, not what the open dialog holds.
        local exportBtn = CreateButton(body, L["Common.Export"], function()
            BR.Options.Dialogs.CustomBuffShare.ShowExport(existingKey)
        end)
        exportBtn:SetPoint("LEFT", deleteBtn, "RIGHT", 8, 0)
    end

    -- No badge marks a tab that holds settings: the panel's dot already means
    -- "unacknowledged new feature", and a second meaning reads as an alert.
    -- The header summary carries the rules worth seeing from any tab.
    local tabs = {}
    local TAB_IDS = { "buff", "use", "when" }
    local TAB_LABELS = {
        buff = L["CustomBuff.Tab.Buff"],
        use = L["CustomBuff.Tab.Use"],
        when = L["CustomBuff.Tab.When"],
    }

    local function Activate(id)
        ctx.activeTab = id
        for _, tabID in ipairs(TAB_IDS) do
            tabs[tabID]:SetActive(tabID == id)
            tabFrames[tabID]:SetShown(tabID == id)
        end
        scrollFrame:SetVerticalScroll(0)
        scrollFrame:SetContentHeight(tabFrames[id]:GetHeight())
    end

    local prevTab, firstTab
    for _, id in ipairs(TAB_IDS) do
        local tab = Components.Tab(body, { name = id, label = TAB_LABELS[id], width = 64 })
        tab:SetScript("OnClick", function()
            Activate(id)
        end)
        if prevTab then
            tab:SetPoint("LEFT", prevTab, "RIGHT", 4, 0)
        else
            tab:SetPoint("TOPLEFT", MARGIN, -(TITLE_H + HEADER_H + 2))
            firstTab = tab
        end

        tabs[id] = tab
        prevTab = tab
    end
    Components.TabBaseline(body, firstTab, BODY_W)

    function ctx.Sync()
        local validCount, first = 0, nil
        for _, row in ipairs(ctx.spellRows) do
            if row.validated then
                validCount = validCount + 1
                first = first or row
            end
        end

        if first then
            previewIcon:SetTexture(first.iconID)
            previewIcon:Show()
            previewMark:Hide()
        else
            previewIcon:Hide()
            previewMark:Show()
        end
        previewCount:SetShown(validCount > 1)
        if validCount > 1 then
            previewCount:SetText(tostring(validCount))
        end

        namePlaceholder:SetShown(nameBox:GetText() == "")

        -- The summary carries only what the open tab does not already show.
        -- The spell ID sits one row below on the Buff tab, so it stays out.
        if first then
            local parts = {
                ctx.draft.trigger == "active" and L["CustomBuff.WhenActive"] or L["CustomBuff.WhenMissing"],
            }
            local classKey = ctx.draft.class and CLASS_LABEL_KEYS[ctx.draft.class]
            if classKey then
                parts[#parts + 1] = L[classKey]
            end
            if ctx.loadConditions.levelFilter then
                parts[#parts + 1] = ctx.loadConditions.levelFilter == "maxLevel" and L["CustomBuff.Level.Max"]
                    or L["CustomBuff.Level.BelowMax"]
            end
            subtitle:SetText(table.concat(parts, SEPARATOR))
        else
            subtitle:SetText(L["CustomBuff.NoSpellYet"])
        end

        saveBtn:SetEnabled(validCount > 0)
        if ctx.SyncItems then
            ctx.SyncItems()
        end
    end

    nameBox:SetScript("OnTextChanged", function()
        namePlaceholder:SetShown(nameBox:GetText() == "")
    end)

    BuildBuffTab(ctx, tabFrames.buff)
    BuildUseTab(ctx, tabFrames.use)
    BuildWhenTab(ctx, tabFrames.when)

    if editing then
        local saved = editing.spellID
        if type(saved) == "table" then
            for _, spellID in ipairs(saved) do
                ctx.AddSpellRow(spellID)
            end
        else
            ctx.AddSpellRow(saved)
        end
    else
        ctx.AddSpellRow(nil)
    end

    -- Components read their enabled state through Refresh, so the item and
    -- expiration controls need one pass before the dialog is visible.
    Components.RefreshAll()
    ctx.Sync()
    Activate("buff")

    dialog:Show()
end

BR.Options.Dialogs.CustomBuff = { Show = Show }
