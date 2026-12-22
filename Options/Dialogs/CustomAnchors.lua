local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- CUSTOM ANCHORS DRAWER
-- ============================================================================
-- The editor of the custom anchor list. A frame named here is a choice in every Anchor frame menu.

local L = BR.L
local Components = BR.Components
local SectionLayout = BR.Options.SectionLayout

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

local DRAWER_W = 380
local ROW_H = 22
local REMOVE_SIZE = 16
local TEXT_GAP = 4

---@return string[]
local function Names()
    return BR.profile.customAnchorFrames or {}
end

---@param index integer
local function RemoveName(index)
    local names = Names()
    table.remove(names, index)
    if #names == 0 then
        BR.profile.customAnchorFrames = nil
    end
    BR.CallbackRegistry:TriggerEvent("CustomAnchorsChanged")
end

---@param parent Frame
---@param index integer
---@param name string
---@param width number
---@return Frame
local function CreateNameRow(parent, index, name, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, ROW_H)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)

    local bullet = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    bullet:SetPoint("LEFT", TEXT_GAP, 0)
    bullet:SetText("-")

    local mark = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    local text, setTip = Components.TruncatingText(row, "GameFontHighlightSmall")
    text:SetPoint("LEFT", bullet, "RIGHT", TEXT_GAP, 0)
    text:SetText(name)
    mark:SetPoint("LEFT", text, "RIGHT", TEXT_GAP, 0)

    if not BR.ResolveAnchorFrame(name) then
        -- The anchor menus leave out an unresolvable name, unless it is the saved anchor.
        mark:SetText("|cffe0b34d!|r")
        setTip(L["Layout.FrameNotFound"])
    end

    local room = width - bullet:GetStringWidth() - mark:GetStringWidth() - REMOVE_SIZE - TEXT_GAP * 4
    text:SetWidth(math.min(math.ceil(text:GetStringWidth()) + 1, room))

    local removeBtn = CreateFrame("Button", nil, row)
    removeBtn:SetSize(REMOVE_SIZE, REMOVE_SIZE)
    removeBtn:SetPoint("LEFT", mark, "RIGHT", TEXT_GAP, 0)
    removeBtn:SetNormalFontObject("GameFontRedSmall")
    removeBtn:SetText("x")
    removeBtn:SetScript("OnClick", function()
        RemoveName(index)
    end)
    return row
end

---@param layout VerticalLayout
---@param body Frame
---@param width number
---@param relayout fun()
local function AddNameList(layout, body, width, relayout)
    local list = CreateFrame("Frame", nil, body)
    list:SetSize(width, ROW_H)
    local emptyLine = list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    emptyLine:SetPoint("LEFT", list, "TOPLEFT", TEXT_GAP, -ROW_H / 2)
    emptyLine:SetText(L["Options.CustomAnchorFrames.Empty"])
    BR.ApplyNoteColor(emptyLine)

    local rows = {} ---@type Frame[]
    layout:AddDynamic(list, function()
        return math.max(#rows, 1) * ROW_H
    end)

    function list:Refresh()
        for _, row in ipairs(rows) do
            row:Hide()
            row:SetParent(nil)
        end
        wipe(rows)
        for i, name in ipairs(Names()) do
            rows[i] = CreateNameRow(list, i, name, width)
        end
        emptyLine:SetShown(#rows == 0)
        relayout()
    end
    table.insert(BR.RefreshableComponents, list)
    BR.Options.Dialogs.Drawer.Track(list)
end

---Open the list in the drawer.
---@param anchor Frame The drawer opens beside it
local function Show(anchor)
    local Drawer = BR.Options.Dialogs.Drawer
    Drawer.Open(L["Groups.CustomAnchors"], nil, anchor, function(layout, body, width, relayout)
        Drawer.Track(SectionLayout.DynamicNote(layout, body, 0, width, function()
            return L["Options.CustomAnchorFrames.Desc"]
        end))

        local addRow = CreateFrame("Frame", nil, body)
        addRow:SetSize(width, ROW_H)

        local pickBtn = BR.CreateButton(addRow, L["Mover.PickFrame"], function()
            -- XXX: The drawer closes first. Its full-screen catcher takes the click of the pick.
            Drawer.Hide()
            BR.Options.Hide()
            BR.Movers.PickFrame(function(name)
                BR.Options.Show()
                BR.Movers.RememberAnchorFrame(name)
                Show(anchor)
            end)
        end)
        pickBtn:SetPoint("RIGHT", 0, 0)

        local input ---@type TextInputHolder
        local addBtn = BR.CreateButton(addRow, L["Common.Add"], function()
            local name = strtrim(input:GetValue())
            if name ~= "" then
                input:SetValue("")
                BR.Movers.RememberAnchorFrame(name)
            end
        end)
        addBtn:SetPoint("RIGHT", pickBtn, "LEFT", -COMPONENT_GAP, 0)

        input = Components.TextInput(addRow, {
            label = "",
            width = width - addBtn:GetWidth() - pickBtn:GetWidth() - COMPONENT_GAP * 2,
            labelWidth = 0,
        })
        input:SetPoint("LEFT", 0, 0)
        input.editBox:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            addBtn:Click()
        end)
        layout:Add(addRow, nil, COMPONENT_GAP)

        AddNameList(layout, body, width, relayout)
    end, DRAWER_W)
end

-- The list also changes outside this drawer, through a pick for a group box.
BR.CallbackRegistry:RegisterCallback("CustomAnchorsChanged", Components.RefreshAll)

BR.Options.Dialogs.CustomAnchors = {
    Show = Show,
    Names = Names,
}
