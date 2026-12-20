local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- GROUPS PAGE
-- ============================================================================
-- One block for each group, in page order, and the custom anchor list on a second tab. A block keeps
-- its frames while its group exists, because the client never frees a frame. A block of a removed
-- group leaves the parent chain, so its components drop out of the refresh.

local L = BR.L
local Components = BR.Components
local GroupChoices = BR.Options.GroupChoices
local SectionLayout = BR.Options.SectionLayout
local Cascade = BR.Options.Cascade
local Groups = BR.Groups

local COL_PADDING = BR.Options.Constants.COL_PADDING
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local CONTENT_INDENT = BR.Options.Constants.CONTENT_INDENT
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT
local BEFORE_HEADER_GAP = BR.Options.Constants.BEFORE_HEADER_GAP
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING
local SCROLLBAR_WIDTH = BR.Options.Constants.SCROLLBAR_WIDTH

local TAB_STRIP_H = 26
-- Distance of the tab strip below the content top. PAGE_TOP_PADDING is negative.
local STRIP_TOP = -PAGE_TOP_PADDING
local TAB_BOTTOM_PADDING = 16
local BUTTON_GAP = 4

local ROW_H = 24
local TEXT_GAP = 6

local DIRECTION_FIELD_W = 110
local ICONS_PER_ROW_MAX = 20
local LINE_SPACING_MAX = 64
local SPACING_MIN = -8
local SPACING_MAX = 64

-- The dropdown value of a screen placement. The setting stores nil.
local SCREEN = ""

local DIRECTION_OPTIONS = Components.DirectionOptions(true)

---@type DropdownOption[]
local SORT_OPTIONS = {
    { value = "fixed", label = L["Groups.Sort.Fixed"] },
    { value = "missingFirst", label = L["Groups.Sort.Missing"], desc = L["Groups.Sort.Ties"] },
    { value = "expiringFirst", label = L["Groups.Sort.Expiring"], desc = L["Groups.Sort.Ties"] },
}

---@type table<string, boolean> The groups whose Layout disclosure is open, for the session
local layoutOpen = {}

---@class GroupsPageApi
---@field Open fun(groupId: string)

local pageApi ---@type GroupsPageApi?

-- ============================================================================
-- DIALOGS
-- ============================================================================

---@param id string
---@param name string
local function RenameGroup(id, name)
    if name ~= "" and BR.profile.groups[id] then
        BR.Config.Set("groups." .. id .. ".name", name)
    end
end

StaticPopupDialogs["BUFFREMINDERS_RENAME_GROUP"] = {
    text = L["Dialog.RenameGroup"],
    button1 = L["Groups.Rename"],
    button2 = L["Dialog.Cancel"],
    hasEditBox = true,
    editBoxWidth = 200,
    OnShow = function(self, data)
        self.EditBox:SetText(Groups.Name(data.id))
        self.EditBox:HighlightText()
    end,
    OnAccept = function(self, data)
        RenameGroup(data.id, self.EditBox:GetText():trim())
    end,
    EditBoxOnEnterPressed = function(self, data)
        RenameGroup(data.id, self:GetText():trim())
        self:GetParent():Hide()
    end,
    EditBoxOnEscapePressed = function(self)
        self:GetParent():Hide()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["BUFFREMINDERS_DELETE_GROUP"] = {
    text = L["Dialog.DeleteGroup"],
    button1 = L["Options.Delete"],
    button2 = L["Dialog.Cancel"],
    OnAccept = function(_, data)
        layoutOpen[data.id] = nil
        BR.Config.Set("groups." .. data.id, nil)
        Components.RefreshAll()
    end,
    showAlert = true,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- ============================================================================
-- MEMBER ROWS
-- ============================================================================

---@class MemberRowData
---@field index integer The index of the member in Groups.Members
---@field subject GroupSubject
---@field name string
---@field note string
---@field noteTip? string

---The entries of the buffs of a category, one for each row on All Buffs.
---@param category CategoryName
---@return BuffIndexEntry[]
local function RowEntriesOf(category)
    local entries, seen = {}, {}
    for _, entry in ipairs(BR.BuffIndex.EntriesOf(category)) do
        local key = entry.settingKey
        if not seen[key] then
            seen[key] = true
            entries[#entries + 1] = entry
        end
    end
    return entries
end

---The note of a category row: where its buffs with an own group show.
---@param category CategoryName
---@param groupId string
---@return string note
---@return string? tooltip
local function ElsewhereNote(category, groupId)
    local lines, count, several = {}, 0, false
    local where ---@type string?
    for _, entry in ipairs(RowEntriesOf(category)) do
        local own = Groups.OwnGroup(entry.settingKey)
        if own and own ~= groupId then
            count = count + 1
            lines[#lines + 1] = L["Groups.BuffInGroup"]:format(entry.name, Groups.Name(own))
            if where and where ~= own then
                several = true
            end
            where = own
        end
    end
    if not where then
        return "", nil
    end
    local tip = table.concat(lines, "\n")
    if several then
        return L["Groups.BuffsElsewhereMany"]:format(count), tip
    elseif count == 1 then
        return L["Groups.BuffElsewhere"]:format(Groups.Name(where)), tip
    end
    return L["Groups.BuffsElsewhere"]:format(count, Groups.Name(where)), tip
end

---The rows of a group. A buff that the client lacks has no row.
---@param groupId string
---@return MemberRowData[]
local function MemberRows(groupId)
    local rows = {}
    for index, member in ipairs(Groups.Members(groupId)) do
        if member.kind == "category" then
            local category = member.key
            local note, tip = ElsewhereNote(category, groupId)
            rows[#rows + 1] = {
                index = index,
                subject = { kind = "category", category = category },
                name = BR.CATEGORIES[category].label,
                note = note,
                noteTip = tip,
            }
        else
            local buff = BR.BuffIndex.BySettingKey(member.key)
            if buff then
                local label = BR.CATEGORIES[buff.category].label
                local off = not BR.Config.IsBuffEnabled(member.key)
                rows[#rows + 1] = {
                    index = index,
                    subject = { kind = "buff", entry = buff },
                    name = buff.name,
                    note = (off and L["Groups.BuffOfOff"] or L["Groups.BuffOf"]):format(label),
                    noteTip = GroupChoices.CategoryShowsIn(buff),
                }
            end
        end
    end
    return rows
end

---Swap a member with the member of a neighbor row, and write the whole list.
---@param groupId string
---@param index integer
---@param otherIndex integer
local function SwapMembers(groupId, index, otherIndex)
    local members = {}
    for i, member in ipairs(Groups.Members(groupId)) do
        members[i] = member
    end
    members[index], members[otherIndex] = members[otherIndex], members[index]
    Groups.SetMembers(groupId, members)
    Components.RefreshAll()
end

---@class MemberRow : Frame
---@field Fill fun(self: MemberRow, groupId: string, data: MemberRowData, prev?: MemberRowData, next?: MemberRowData)

---One persistent row of the member list, at a fixed place in the list.
---@param parent Frame
---@param columns ColumnGrid
---@param position integer The number that the row shows
---@return MemberRow
local function CreateMemberRow(parent, columns, position)
    local row = CreateFrame("Frame", nil, parent) --[[@as MemberRow]]
    row:SetSize(columns:X(3) + columns:Room(3), ROW_H)
    local groupId, data, prev, nextData ---@type string, MemberRowData, MemberRowData?, MemberRowData?

    Components.OrderNumber(row):SetText(tostring(position))

    local name = Components.TruncatingText(row, "GameFontHighlightSmall")
    name:SetPoint("LEFT", Components.ORDER_GUTTER, 0)
    name:SetWidth(columns:LabelWidth() - Components.ORDER_GUTTER)
    BR.SetThemeTextColor(name, BR.Theme.text)

    local up = Components.ArrowButton(row, {
        label = L["Groups.MoveUp"],
        direction = "up",
        disabledReason = L["Common.AlreadyFirst"],
        onClick = function()
            if prev then
                SwapMembers(groupId, data.index, prev.index)
            end
        end,
    })
    up:SetPoint("LEFT", row, "LEFT", columns:X(1), 0)
    local down = Components.ArrowButton(row, {
        label = L["Groups.MoveDown"],
        direction = "down",
        disabledReason = L["Common.AlreadyLast"],
        onClick = function()
            if nextData then
                SwapMembers(groupId, data.index, nextData.index)
            end
        end,
    })
    down:SetPoint("LEFT", up, "RIGHT", BUTTON_GAP, 0)

    local note, setNoteTip = Components.TruncatingText(row, "GameFontDisableSmall")
    BR.ApplyNoteColor(note)
    note:SetPoint("LEFT", down, "RIGHT", TEXT_GAP * 2, 0)
    note:SetPoint("RIGHT", row, "LEFT", columns:X(3) - TEXT_GAP * 2, 0)

    local link = Components.TextLink(row, {
        text = function()
            return L["Groups.MoveTo"]
        end,
        onClick = function(btn)
            Components.OpenContextMenu(btn, GroupChoices.Of(data.subject))
        end,
    })
    link:SetPoint("LEFT", row, "LEFT", columns:X(3), 0)

    function row:Fill(id, rowData, prevData, nextRow)
        groupId, data, prev, nextData = id, rowData, prevData, nextRow
        name:SetText(rowData.name)
        note:SetText(rowData.note)
        setNoteTip(rowData.noteTip)
        up:SetEnabled(prevData ~= nil)
        down:SetEnabled(nextRow ~= nil)
    end

    Components.RowHover(row)
    return row
end

-- ============================================================================
-- LAYOUT ROWS
-- ============================================================================

---@param value IconsPerRow
---@return string
local function FormatIconsPerRow(value)
    return value == "off" and L["Common.Off"] or tostring(value)
end

---The wrap directions of a frame, as dropdown options named along its growth axis.
---@param direction LayoutDirection
---@return DropdownOption[]
local function WrapDirectionOptions(direction)
    if BR.Groups.IsVerticalDirection(direction) then
        return {
            { label = L["Direction.Right"], value = "forward" },
            { label = L["Direction.Left"], value = "backward" },
        }
    end
    return {
        { label = L["Direction.Down"], value = "forward" },
        { label = L["Direction.Up"], value = "backward" },
    }
end

---The anchor choices: the screen, then the frames of the anchor list. A saved frame that the list
---lacks now comes last, with its reason.
---@param current? string
---@return DropdownEntry[]
local function AnchorOptions(current)
    local options = { { label = L["Mover.Screen"], value = SCREEN }, "divider" } ---@type DropdownEntry[]
    local listed = false
    for _, entry in ipairs(BR.Display.AnchorChoices()) do
        options[#options + 1] = { label = entry.label, value = entry.name }
        listed = listed or entry.name == current
    end
    local label = not listed and BR.Display.AnchorFrameLabel(current)
    if label then
        local missing = not BR.ResolveAnchorFrame(current)
        options[#options + 1] = {
            label = label,
            value = current,
            desc = missing and L["Layout.FrameNotFound"] or nil,
        }
    end
    return options
end

---The one-line summary of a closed Layout disclosure.
---@param group GroupSettings
---@return string
local function LayoutSummary(group)
    local perRow = group.iconsPerRow
    return Cascade.JoinParts({
        Components.OptionLabel(DIRECTION_OPTIONS, group.layoutDirection) or group.layoutDirection,
        perRow == "off" and L["Groups.OneRow"] or L["Groups.PerRow"]:format(perRow),
        BR.Display.AnchorFrameLabel(group.anchorFrame) or L["Mover.Screen"],
    })
end

---The Anchor frame row, and the Anchor point row indented under it.
---@param parent Frame
---@param layout VerticalLayout
---@param groupId string
---@param columns ColumnGrid
local function AddAnchorRows(parent, layout, groupId, columns)
    local function read(key)
        return Groups.Get(groupId)[key]
    end
    local anchorHolder = Components.Dropdown(parent, {
        label = L["Mover.AnchorFrame"],
        labelWidth = columns:LabelWidth(),
        width = columns:FieldWidth(),
        options = AnchorOptions(read("anchorFrame")),
        get = function()
            return read("anchorFrame") or SCREEN
        end,
        onChange = function(value)
            if value == (read("anchorFrame") or SCREEN) then
                return
            end
            Groups.SetAnchor(groupId, value ~= SCREEN and value or nil)
            Components.RefreshAll()
        end,
    })
    local refreshAnchor = anchorHolder.Refresh
    function anchorHolder:Refresh()
        self.dropdown:SetOptions(AnchorOptions(read("anchorFrame")))
        refreshAnchor(self)
    end
    layout:Add(anchorHolder, nil, COMPONENT_GAP)

    local x = layout:GetX()
    layout:SetX(x + DEPENDENT_INDENT)
    layout:Add(
        Components.Dropdown(parent, {
            label = L["Mover.AnchorPoint"],
            labelWidth = columns:LabelWidth(DEPENDENT_INDENT),
            width = columns:FieldWidth(),
            options = Components.ANCHOR_POINT_OPTIONS,
            get = function()
                return read("anchorPoint") or "CENTER"
            end,
            onChange = function(value)
                BR.Config.Set("groups." .. groupId .. ".anchorPoint", value)
            end,
            enabled = function()
                return read("anchorFrame") ~= nil
            end,
            disabledReason = L["Groups.NoAnchorFrame"],
        }),
        nil,
        COMPONENT_GAP
    )
    layout:SetX(x)
end

---The layout rows of a group, from Anchor frame to Spacing.
---@param parent Frame
---@param layout VerticalLayout
---@param groupId string
---@param columns ColumnGrid
local function AddLayoutRows(parent, layout, groupId, columns)
    local fieldWidth = columns:FieldWidth()
    local function read(key)
        return Groups.Get(groupId)[key]
    end
    local function set(key, value)
        BR.Config.Set("groups." .. groupId .. "." .. key, value)
    end
    local function write(key, value)
        set(key, value)
        Components.RefreshAll()
    end
    local function add(holder)
        layout:Add(holder, nil, COMPONENT_GAP)
    end
    local function rowsOn()
        return read("iconsPerRow") ~= "off"
    end

    AddAnchorRows(parent, layout, groupId, columns)

    local x = layout:GetX()
    add(Components.Dropdown(parent, {
        label = L["Direction.Label"],
        labelWidth = columns:LabelWidth(),
        width = fieldWidth,
        options = DIRECTION_OPTIONS,
        tooltip = { title = L["Direction.Label"], desc = L["Options.Direction.Desc"] },
        get = function()
            return read("layoutDirection")
        end,
        onChange = function(dir)
            write("layoutDirection", dir)
        end,
    }))

    add(Components.Slider(parent, {
        label = L["Options.IconsPerRow"],
        tooltip = { title = L["Options.IconsPerRow"], desc = L["Options.IconsPerRow.Desc"] },
        labelWidth = columns:LabelWidth(),
        width = columns:RowWidth(),
        sliderWidth = fieldWidth,
        min = 0,
        max = ICONS_PER_ROW_MAX,
        formatValue = function(position)
            return FormatIconsPerRow(position == 0 and "off" or position)
        end,
        get = function()
            local value = read("iconsPerRow")
            return value == "off" and 0 or value
        end,
        onChange = function(position)
            write("iconsPerRow", position == 0 and "off" or position)
        end,
    }))

    layout:SetX(x + DEPENDENT_INDENT)
    local wrapHolder = Components.Dropdown(parent, {
        label = L["Options.WrapDirection"],
        tooltip = { title = L["Options.WrapDirection"], desc = L["Options.WrapDirection.Desc"] },
        labelWidth = columns:LabelWidth(DEPENDENT_INDENT),
        width = fieldWidth,
        options = WrapDirectionOptions(read("layoutDirection")),
        get = function()
            return read("wrapDirection")
        end,
        onChange = function(value)
            write("wrapDirection", value)
        end,
        enabled = rowsOn,
        disabledReason = L["DisabledReason.IconsPerRowOff"],
    })
    local refreshWrap = wrapHolder.Refresh
    function wrapHolder:Refresh()
        self.dropdown:SetOptions(WrapDirectionOptions(read("layoutDirection")))
        refreshWrap(self)
    end
    add(wrapHolder)

    add(Components.Slider(parent, {
        label = L["Options.LineSpacing"],
        tooltip = { title = L["Options.LineSpacing"], desc = L["Options.LineSpacing.Desc"] },
        labelWidth = columns:LabelWidth(DEPENDENT_INDENT),
        width = columns:RowWidth(DEPENDENT_INDENT),
        sliderWidth = fieldWidth,
        min = 0,
        max = LINE_SPACING_MAX,
        unit = "px",
        get = function()
            return read("lineSpacing")
        end,
        onChange = function(val)
            set("lineSpacing", val)
        end,
        enabled = rowsOn,
        disabledReason = L["DisabledReason.IconsPerRowOff"],
    }))
    layout:SetX(x)

    add(Components.Slider(parent, {
        label = L["Appearance.Spacing"],
        labelWidth = columns:LabelWidth(),
        width = columns:RowWidth(),
        sliderWidth = fieldWidth,
        min = SPACING_MIN,
        max = SPACING_MAX,
        unit = "px",
        get = function()
            return read("spacing")
        end,
        onChange = function(val)
            set("spacing", val)
        end,
    }))
end

---@param contentWidth number
---@return ColumnGrid
local function PageColumns(contentWidth)
    local fieldLabels = { L["Mover.Screen"] }
    for _, direction in ipairs({ "LEFT", "UP" }) do
        for _, option in ipairs(WrapDirectionOptions(direction)) do
            fieldLabels[#fieldLabels + 1] = option.label
        end
    end
    for _, options in ipairs({ DIRECTION_OPTIONS, SORT_OPTIONS, Components.ANCHOR_POINT_OPTIONS }) do
        for _, option in ipairs(options) do
            fieldLabels[#fieldLabels + 1] = option.label
        end
    end
    local categoryLabels = {}
    for _, category in ipairs(BR.CATEGORY_ORDER) do
        categoryLabels[#categoryLabels + 1] = BR.CATEGORIES[category].label
    end
    local field = Components.DropdownWidth(fieldLabels, DIRECTION_FIELD_W)
    return SectionLayout.PageColumns(contentWidth, {
        name = math.max(
            Components.MeasureSharedLabelWidth({
                L["Mover.AnchorFrame"],
                L["Direction.Label"],
                L["Options.IconsPerRow"],
                L["Appearance.Spacing"],
                L["Groups.Sort"],
            }),
            Components.MeasureSharedLabelWidth({
                L["Mover.AnchorPoint"],
                L["Options.WrapDirection"],
                L["Options.LineSpacing"],
            }) + DEPENDENT_INDENT,
            Components.CHECKBOX_LABEL_X
                + Components.MeasureSharedLabelWidth({ L["Groups.Show"] }, "GameFontHighlightSmall", 0),
            Components.ORDER_GUTTER + Components.MeasureSharedLabelWidth(categoryLabels, "GameFontHighlightSmall", 0)
        ),
        field = field,
        mid1 = field,
        tail = Components.TextLinkWidth(L["Groups.MoveTo"]),
    })
end

-- ============================================================================
-- GROUP BLOCK
-- ============================================================================

---The first name "Group N" that no group has.
---@return string
local function FreeGroupName()
    local taken = {}
    for _, id in ipairs(Groups.Ids()) do
        taken[Groups.Name(id)] = true
    end
    local n = 1
    while taken[L["Groups.DefaultName"]:format(n)] do
        n = n + 1
    end
    return L["Groups.DefaultName"]:format(n)
end

---The Manage link of a block header, with the actions on the group.
---@param parent Frame
---@param groupId string
---@param onCreate fun(id: string) Shows a new group
---@return TextLink
local function ManageLink(parent, groupId, onCreate)
    return Components.TextLink(parent, {
        text = function()
            return L["Groups.Manage"]
        end,
        onClick = function(link)
            local entries = { ---@type ContextMenuEntry[]
                {
                    label = L["Groups.RenameEntry"],
                    onClick = function()
                        StaticPopup_Show("BUFFREMINDERS_RENAME_GROUP", Groups.Name(groupId), nil, { id = groupId })
                    end,
                },
                {
                    label = L["Groups.DuplicateLayout"],
                    onClick = function()
                        onCreate(Groups.Create(groupId, L["Groups.CopyName"]:format(Groups.Name(groupId))))
                    end,
                },
                {
                    label = L["Options.ResetPosition"],
                    onClick = function()
                        Groups.ResetPosition(groupId)
                    end,
                },
            }
            if groupId ~= Groups.MAIN then
                entries[#entries + 1] = "divider"
                entries[#entries + 1] = {
                    label = L["Groups.DeleteEntry"],
                    onClick = function()
                        StaticPopup_Show("BUFFREMINDERS_DELETE_GROUP", Groups.Name(groupId), nil, { id = groupId })
                    end,
                }
            end
            Components.OpenContextMenu(link, entries)
        end,
    })
end

---@class GroupBlock : Frame
---@field Update fun(self: GroupBlock)

---The block of one group.
---@param parent Frame
---@param groupId string
---@param width number
---@param columns ColumnGrid
---@param onCreate fun(id: string)
---@param relayout fun()
---@return GroupBlock
local function CreateBlock(parent, groupId, width, columns, onCreate, relayout)
    local block = CreateFrame("Frame", nil, parent) --[[@as GroupBlock]]
    block:SetWidth(width)
    local layout = Components.VerticalLayout(block, { x = COL_PADDING, y = 0 })
    local header = SectionLayout.Header(layout, block, Groups.Name(groupId), ManageLink(block, groupId, onCreate))
    local rowX = COL_PADDING + CONTENT_INDENT
    local rowWidth = width - rowX - COL_PADDING
    local function enabled()
        return Groups.Get(groupId).enabled
    end

    layout:Add(
        Components.Checkbox(block, {
            label = L["Groups.Show"],
            tooltip = { title = L["Groups.Show"], desc = L["Groups.Show.Desc"] },
            get = enabled,
            onChange = function(checked)
                BR.Config.Set("groups." .. groupId .. ".enabled", checked)
                Components.RefreshAll()
            end,
        }),
        nil,
        COMPONENT_GAP
    )

    local hiddenFrame = CreateFrame("Frame", nil, block)
    hiddenFrame:SetSize(rowWidth, ROW_H)
    local hiddenText, setHiddenTip = Components.TruncatingText(hiddenFrame, "GameFontDisableSmall")
    BR.ApplyNoteColor(hiddenText)
    hiddenText:SetPoint("LEFT", 0, 0)
    hiddenText:SetPoint("RIGHT", 0, 0)
    layout:AddDynamic(hiddenFrame, function()
        return enabled() and 0 or ROW_H + COMPONENT_GAP
    end)

    local sortDropdown = Components.Dropdown(block, {
        label = L["Groups.Sort"],
        labelWidth = columns:LabelWidth(),
        width = columns:FieldWidth(),
        options = SORT_OPTIONS,
        shown = enabled,
        get = function()
            return Groups.Get(groupId).sortMode
        end,
        onChange = function(mode)
            BR.Config.Set("groups." .. groupId .. ".sortMode", mode)
        end,
    })
    layout:AddDynamic(sortDropdown, function()
        return enabled() and sortDropdown:GetHeight() + COMPONENT_GAP or 0
    end)

    local list = CreateFrame("Frame", nil, block)
    list:SetSize(rowWidth, ROW_H)
    local emptyText = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(emptyText)
    emptyText:SetPoint("LEFT", list, "TOPLEFT", 0, -ROW_H / 2)
    emptyText:SetText(L["Groups.Empty"])
    local rows = {} ---@type MemberRow[]
    local rowCount = 0
    layout:AddDynamic(list, function()
        return enabled() and math.max(rowCount, 1) * ROW_H + COMPONENT_GAP or 0
    end)

    local disclosureRow = CreateFrame("Frame", nil, block)
    disclosureRow:SetSize(rowWidth, 22)
    local disclosure = Components.Disclosure(disclosureRow, {
        label = L["Options.Layout"],
        get = function()
            return layoutOpen[groupId] == true
        end,
        onToggle = function(open)
            layoutOpen[groupId] = open
            block:Update()
            relayout()
        end,
    })
    disclosure:SetPoint("LEFT", 0, 0)
    local summary = disclosureRow:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(summary)
    summary:SetPoint("LEFT", disclosure, "RIGHT", TEXT_GAP * 2, 0)
    summary:SetPoint("RIGHT", 0, 0)
    summary:SetJustifyH("LEFT")
    summary:SetWordWrap(false)
    layout:AddDynamic(disclosureRow, function()
        return enabled() and 22 + COMPONENT_GAP or 0
    end)

    local rowsFrame = CreateFrame("Frame", nil, block)
    rowsFrame:SetSize(rowWidth, 1)
    local rowsLayout = Components.VerticalLayout(rowsFrame, { x = 0, y = 0 })
    AddLayoutRows(rowsFrame, rowsLayout, groupId, columns)
    local rowsHeight = -rowsLayout:GetY()
    rowsFrame:SetHeight(rowsHeight)
    layout:AddDynamic(rowsFrame, function()
        return enabled() and layoutOpen[groupId] and rowsHeight or 0
    end)

    function block:Update()
        local group = Groups.Get(groupId)
        local name = Groups.Name(groupId)
        header:SetText(BR.TITLE_COLOR_CODE .. name .. "|r")
        local data = MemberRows(groupId)
        rowCount = #data
        local names = {}
        for i, rowData in ipairs(data) do
            local row = rows[i]
            if not row then
                row = CreateMemberRow(list, columns, i)
                row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
                rows[i] = row
            end
            row:Fill(groupId, rowData, data[i - 1], data[i + 1])
            row:Show()
            names[i] = rowData.name
        end
        for i = rowCount + 1, #rows do
            rows[i]:Hide()
        end
        emptyText:SetShown(rowCount == 0)

        local on = group.enabled
        hiddenText:SetText(
            #names > 0 and L["Groups.HiddenSummary"]:format(table.concat(names, ", ")) or L["Groups.Hidden"]
        )
        setHiddenTip(#names > 0 and table.concat(names, "\n") or nil)
        summary:SetText(LayoutSummary(group))
        summary:SetShown(not layoutOpen[groupId])
        hiddenFrame:SetShown(not on)
        list:SetShown(on)
        disclosureRow:SetShown(on)
        rowsFrame:SetShown(on and layoutOpen[groupId] == true)
        layout:Reflow()
        block:SetHeight(-layout:GetY())
    end

    return block
end

-- ============================================================================
-- GROUPS TAB
-- ============================================================================

-- The group keys that a block shows only in its Layout rows, which refresh themselves.
local LAYOUT_ROW_KEYS = {
    position = true,
    anchorPoint = true,
    wrapDirection = true,
    lineSpacing = true,
    spacing = true,
}

---The Groups tab body. The returned functions scroll one block into view and create a group.
---@param frame Frame
---@param contentWidth number
---@param scrollFrame ScrollableContainerFrame
---@param onResize fun()
---@return fun(groupId: string) reveal
---@return fun() create
local function BuildGroupsTab(frame, contentWidth, scrollFrame, onResize)
    local columns = PageColumns(contentWidth)
    local blocks = {} ---@type table<string, GroupBlock>
    local refresh, reveal

    local function onCreate(id)
        refresh()
        reveal(id)
    end

    local top = -PAGE_TOP_PADDING

    ---Drop each block whose group the profile no longer has.
    local function retire()
        for id, block in pairs(blocks) do
            if not BR.profile.groups[id] then
                block:Hide()
                block:SetParent(nil)
                blocks[id] = nil
            end
        end
    end

    local function place()
        local y = top
        for _, id in ipairs(Groups.Ids()) do
            local block = blocks[id]
            block:ClearAllPoints()
            block:SetPoint("TOPLEFT", 0, -y)
            y = y + block:GetHeight() + BEFORE_HEADER_GAP
        end
        frame:SetHeight(y + TAB_BOTTOM_PADDING)
        onResize()
    end

    function refresh()
        retire()
        for _, id in ipairs(Groups.Ids()) do
            local block = blocks[id]
            if not block then
                block = CreateBlock(frame, id, contentWidth, columns, onCreate, place)
                blocks[id] = block
            end
            block:Update()
        end
        place()
    end

    function reveal(groupId)
        local block = blocks[groupId]
        if not block then
            return
        end
        scrollFrame:UpdateScrollChildRect()
        local _, _, _, _, blockY = block:GetPoint(1)
        local target = math.max(0, math.min(scrollFrame:GetVerticalScrollRange(), -blockY))
        local from = scrollFrame:GetVerticalScroll()
        Components.Tween(frame, function(e)
            scrollFrame:SetVerticalScroll(from + (target - from) * e)
        end)
    end

    local holder = CreateFrame("Frame", nil, frame)
    function holder:Refresh()
        refresh()
    end
    table.insert(BR.RefreshableComponents, holder)

    BR.CallbackRegistry:RegisterCallback("GroupsChanged", function(_, _, key)
        if not (key and LAYOUT_ROW_KEYS[key]) then
            refresh()
        end
    end)
    BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
        if path:match("^enabledBuffs") then
            refresh()
        end
    end)

    refresh()
    return reveal, function()
        onCreate(Groups.Create(Groups.MAIN, FreeGroupName()))
    end
end

-- ============================================================================
-- PAGE
-- ============================================================================

local TAB_IDS = { "groups", "anchors" }

local function Build(content, scrollFrame)
    local contentWidth = scrollFrame:GetContentWidth()

    local tabLabels = {
        groups = L["Page.Groups"],
        anchors = L["Page.CustomAnchors"],
    }

    local tabs = {}
    local tabFrames = {}
    local activeId
    local reveal ---@type fun(groupId: string)?
    local createGroup ---@type fun()?
    local newBtn ---@type Button

    local function UpdatePageHeight()
        local frame = activeId and tabFrames[activeId]
        if frame then
            content:SetHeight(STRIP_TOP + TAB_STRIP_H + frame:GetHeight())
        end
    end

    local function BuildTabContent(id)
        local frame = CreateFrame("Frame", nil, content)
        frame:SetPoint("TOPLEFT", 0, -(STRIP_TOP + TAB_STRIP_H))
        frame:SetSize(contentWidth, 400)
        if id == "groups" then
            reveal, createGroup = BuildGroupsTab(frame, contentWidth, scrollFrame, UpdatePageHeight)
        else
            BR.Options.CustomAnchors.BuildTab(frame, contentWidth, UpdatePageHeight)
        end
        return frame
    end

    local function Activate(id)
        if activeId == id then
            return
        end
        activeId = id
        for tabId, tab in pairs(tabs) do
            tab:SetActive(tabId == id)
        end
        newBtn:SetShown(id == "groups")
        for _, frame in pairs(tabFrames) do
            frame:Hide()
        end
        if not tabFrames[id] then
            tabFrames[id] = BuildTabContent(id)
        end
        tabFrames[id]:Show()
        Components.RefreshAll()
        UpdatePageHeight()
    end

    -- The strip parents to the scroll viewport, so it stays pinned while the tab body scrolls under it.
    local strip = CreateFrame("Frame", nil, scrollFrame)
    strip:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    strip:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", -SCROLLBAR_WIDTH, 0)
    strip:SetHeight(STRIP_TOP + TAB_STRIP_H)
    strip:SetFrameLevel(scrollFrame:GetPinnedLevel())

    local mask = strip:CreateTexture(nil, "BACKGROUND")
    mask:SetAllPoints(strip)
    -- An opaque mask in the panel body color hides the content under the strip.
    BR.SetThemeColorTexture(mask, BR.Theme.stripMask)

    local prev, firstTab
    for _, id in ipairs(TAB_IDS) do
        local tab = Components.Tab(strip, {
            name = id,
            label = tabLabels[id],
            width = 40,
        })
        tab:SetScript("OnClick", function()
            Activate(id)
        end)
        if prev then
            tab:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        else
            tab:SetPoint("TOPLEFT", strip, "TOPLEFT", COL_PADDING, -STRIP_TOP)
            firstTab = tab
        end
        tabs[id] = tab
        prev = tab
    end

    Components.TabBaseline(strip, firstTab, contentWidth - COL_PADDING * 2)

    newBtn = BR.CreateButton(strip, L["Groups.New"], function()
        if createGroup then
            createGroup()
        end
    end)
    newBtn:SetPoint("RIGHT", firstTab, "LEFT", contentWidth - COL_PADDING * 2, 0)

    -- The first tab opens on each panel open.
    scrollFrame:HookScript("OnShow", function()
        Activate("groups")
    end)
    Activate("groups")

    pageApi = {
        Open = function(groupId)
            Activate("groups")
            layoutOpen[groupId] = true
            Components.RefreshAll()
            if reveal then
                reveal(groupId)
            end
        end,
    }
end

BR.Options.Pages.groups = {
    title = L["Page.Groups"],
    Build = Build,
}

BR.Options.Groups = {
    ---The one-line summary of the layout of a group.
    ---@param groupId string
    ---@return string
    LayoutSummary = function(groupId)
        return LayoutSummary(Groups.Get(groupId))
    end,
    ---Open the panel on the Groups page, open the Layout disclosure of a group, and scroll to its block.
    ---@param groupId string
    Open = function(groupId)
        BR.Options.Show()
        BR.Options.ActivatePage("groups")
        if pageApi then
            pageApi.Open(groupId)
        end
    end,
}
