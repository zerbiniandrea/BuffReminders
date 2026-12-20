local _, ns = ...
---@class BR
local BR = ns

-- The body of a page that lists entries. The Add button sits above the list, so it stays
-- reachable when the list grows.

local Components = BR.Components
local SectionLayout = BR.Options.SectionLayout
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local COL_PADDING = BR.Options.Constants.COL_PADDING
local SECTION_GAP = BR.Options.Constants.SECTION_GAP
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING

---@class OptionsListEditor
local ListEditor = {}

local LIST_ADD_BUTTON_HEIGHT = 22

---A pooled row of the list.
---@class ListEditorRow : Frame
---@field body? Frame The widgets that fillRow builds on each render

-- A page that needs persistent child widgets passes its own config.createRow.
---@param parent Frame
---@return ListEditorRow
local function DefaultListRow(parent)
    return Components.RowHover(CreateFrame("Frame", nil, parent) --[[@as ListEditorRow]])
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
---@field createRow? fun(parent: Frame): ListEditorRow For rows with persistent child widgets
---@field getItems fun(): table[] Sorted, opaque to the editor
---@field fillRow fun(row: ListEditorRow, item: table, render: fun()) Fills a pooled row

---Builds a list-editor page body. The returned render has run one time and reruns when the page shows.
---@param content table Page content frame (scroll child)
---@param scrollFrame table Page ScrollableContainer (for GetContentWidth)
---@param config ListEditorConfig
---@return function render
function ListEditor.Build(content, scrollFrame, config)
    local contentWidth = scrollFrame:GetContentWidth()
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING })

    if config.header then
        SectionLayout.Header(layout, content, config.header)
    end
    if config.note then
        SectionLayout.Note(layout, content, config.note)
    end
    if config.warning then
        SectionLayout.Note(layout, content, "|cffe0b34d" .. config.warning .. "|r")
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

    local rowPool = {} ---@type ListEditorRow[]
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

BR.Options.ListEditor = ListEditor
