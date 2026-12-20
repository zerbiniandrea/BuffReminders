local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- CHAT REQUEST MESSAGES DIALOG
-- ============================================================================
-- One message per requestable buff. A message field shows the localized default
-- until the player saves a custom message.

local L = BR.L
local Components = BR.Components
local Theme = BR.Theme
local ChatRequest = BR.ChatRequest
local DialogShell = BR.Options.DialogShell
local SectionLayout = BR.Options.SectionLayout
local C = BR.Options.Constants

local DIALOG_W = 480
local MARGIN = C.DIALOG_MARGIN
local BODY_TOP = 40
local SECTION_GAP = C.SECTION_GAP
local BEFORE_HEADER_GAP = C.BEFORE_HEADER_GAP
local ICON_SIZE = 20
local ICON_GAP = 6
local ROW_H = 24
local MIN_NAME_W = 140
local DOT_SIZE = 5
local DOT_GAP = 4
local LABEL_GAP = Components.LABEL_GAP
local GLYPH_SIZE = 16
local GLYPH_GAP = 4
local MAX_LETTERS = 120

local Dialog = DialogShell.Create({
    name = "BuffRemindersChatRequestMessagesDialog",
    width = DIALOG_W,
    bodyInset = { x = MARGIN, y = BODY_TOP },
})

---The settings of the dialog that differ from their defaults, one per line, or nil for none.
---@return string?
local function Changes()
    local lines = {}
    if BR.profile.chatRequestCooldown ~= BR.defaults.chatRequestCooldown then
        lines[#lines + 1] = L["Options.TunedValue"]:format(L["Options.ChatRequest.Wait"], L["Common.Off"])
    end
    local names = ChatRequest.CustomizedNames()
    if names then
        lines[#lines + 1] = L["ChatRequests.Messages.Custom"]:format(table.concat(names, ", "))
    end
    if #lines == 0 then
        return nil
    end
    return table.concat(lines, "\n")
end

local function Show()
    local body, dialog = Dialog:Open(L["ChatRequests.DialogTitle"])
    local rowsWidth = DIALOG_W - MARGIN * 2
    local layout = Components.VerticalLayout(body, { x = 0, y = 0 })

    local names = {}
    for _, cat in ipairs(ChatRequest.Categories()) do
        for _, def in ipairs(ChatRequest.BuffsIn(cat)) do
            names[#names + 1] = def.name
        end
    end
    local nameWidth = Components.MeasureSharedLabelWidth(names, "GameFontHighlightSmall", MIN_NAME_W)
        + DOT_GAP
        + DOT_SIZE
    local fieldWidth = rowsWidth - ICON_SIZE - ICON_GAP - nameWidth - LABEL_GAP - GLYPH_GAP - GLYPH_SIZE

    local rows = {}

    local function PaintRow(row, isCustom)
        row.input:SetTextColor(not isCustom and Theme.editBox.defaultText or nil)
        row.dot:SetShown(isCustom)
        row.reset:SetShown(isCustom)
    end

    local function Save(row, text)
        BR.Config.Set("chatRequestMessages." .. row.key, ChatRequest.CleanMessage(text, row.default))
        Components.RefreshAll()
    end

    local function AnyCustom()
        return ChatRequest.CustomizedNames() ~= nil
    end

    -- A client bug drops the chat dispatch for some players. For those players, the cooldown off is the fix.
    local cooldownHolder = Dialog:Track(Components.Checkbox(body, {
        label = L["Options.ChatRequest.Wait"],
        get = function()
            return BR.profile.chatRequestCooldown
        end,
        tooltip = { title = L["Options.ChatRequest.Wait"], desc = L["Options.ChatRequest.Wait.Desc"] },
        enabled = function()
            return BR.profile.requestBuffInChat
        end,
        disabledReason = L["DisabledReason.ChatRequestsOff"],
        onChange = function(checked)
            BR.Config.Set("chatRequestCooldown", checked)
            Components.RefreshAll()
        end,
    }))
    layout:Add(cooldownHolder, nil, 0)

    for _, cat in ipairs(ChatRequest.Categories()) do
        -- Rows of one shape give no group cue, so the gap before each header carries the grouping.
        layout:Space(BEFORE_HEADER_GAP - SECTION_GAP)
        SectionLayout.SubsectionHeader(layout, body, BR.CATEGORIES[cat].title)
        for _, def in ipairs(ChatRequest.BuffsIn(cat)) do
            local row = { key = def.key, name = def.name, default = ChatRequest.DefaultMessage(def.key, def.name) }
            local frame = CreateFrame("Frame", nil, body)
            frame:SetSize(rowsWidth, ROW_H)

            local icon = BR.CreateBuffIcon(frame, ICON_SIZE, BR.Icons.GetBuffIcons(def)[1])
            icon:SetPoint("LEFT", 0, 0)

            row.input = Dialog:Track(Components.TextInput(frame, {
                label = def.name,
                labelWidth = nameWidth,
                width = fieldWidth,
                get = function()
                    -- The default text and the icon can name a spell that a setting picks.
                    row.default = ChatRequest.DefaultMessage(def.key, def.name)
                    local requested = def.chatRequestSpell and def.chatRequestSpell()
                    icon:SetTexture(requested and BR.Icons.GetBuffTexture(requested) or BR.Icons.GetBuffIcons(def)[1])
                    return ChatRequest.CustomMessage(row.key, row.name) or row.default
                end,
                onChange = function(text)
                    Save(row, text)
                end,
            }))
            row.input:SetPoint("LEFT", ICON_SIZE + ICON_GAP, 0)
            local editBox = row.input.editBox
            editBox:SetMaxLetters(MAX_LETTERS)
            editBox:HookScript("OnTextChanged", function(_, userInput)
                if userInput then
                    PaintRow(row, ChatRequest.CleanMessage(editBox:GetText(), row.default) ~= nil)
                end
            end)

            local nameLabel = row.input.label
            row.dot = Components.Dot(frame, DOT_SIZE, Theme.cell.changed)
            row.dot:SetPoint("LEFT", nameLabel, "LEFT", nameLabel:GetStringWidth() + DOT_GAP, 0)

            local reset = Components.ResetButton(
                frame,
                GLYPH_SIZE,
                L["ChatRequests.Restore"]:format(row.default),
                nil,
                function()
                    editBox:ClearFocus()
                    Save(row, "")
                end
            )
            reset:SetPoint("RIGHT", 0, 0)
            row.reset = reset

            PaintRow(row, ChatRequest.CustomMessage(row.key, row.name) ~= nil)
            rows[#rows + 1] = row
            layout:Add(frame, ROW_H, 0)
        end
    end

    local rowsRefresher = Dialog:Track(CreateFrame("Frame", nil, body) --[[@as ComponentHolder]])
    function rowsRefresher:Refresh()
        for _, row in ipairs(rows) do
            -- The OnTextChanged hook paints a focused row from its typed text.
            if not row.input.editBox:HasFocus() then
                PaintRow(row, ChatRequest.CustomMessage(row.key, row.name) ~= nil)
            end
        end
    end
    tinsert(BR.RefreshableComponents, rowsRefresher)

    local resetMessages = Dialog:Track(BR.CreateButton(body, L["Options.ChatRequest.ResetMessages"], function()
        -- A focused field saves its text on focus loss, so the reset writes after that save.
        for _, row in ipairs(rows) do
            row.input.editBox:ClearFocus()
        end
        BR.Config.Set("chatRequestMessages", {})
        Components.RefreshAll()
    end))
    resetMessages:SetPoint("BOTTOMLEFT", dialog, "BOTTOMLEFT", MARGIN, C.DIALOG_FOOTER_INSET)
    resetMessages:SetDisabledReason(L["DisabledReason.NoCustomMessages"])
    resetMessages:BindEnabled(AnyCustom)

    dialog:SetHeight(BODY_TOP + math.abs(layout:GetY()) + SECTION_GAP + C.DIALOG_FOOTER_H)
    BR.ApplyPanelScale(dialog)
    dialog:Show()
end

BR.Options.Dialogs.ChatRequestMessages = {
    Changes = Changes,
    Show = Show,
}
