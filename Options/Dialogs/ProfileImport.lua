local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- PROFILE IMPORT DIALOG
-- ============================================================================
-- Picks the target of a profile string that the caller already validated: the
-- active profile, or a new profile.
--
-- The game never destroys a frame, so the module builds the dialog one time.

local L = BR.L
local Components = BR.Components
local CreateButton = BR.CreateButton

local DIALOG_W = 360
local MARGIN = BR.Options.Constants.DIALOG_MARGIN
local CONTENT_W = DIALOG_W - MARGIN * 2
local LAYOUT_TOP = -42
local INDENT = BR.Options.Constants.DEPENDENT_INDENT
local FOOTER_H = BR.Options.Constants.DIALOG_FOOTER_H
local FOOTER_INSET = BR.Options.Constants.DIALOG_FOOTER_INSET
local NAME_W = 200
local ERROR_GAP = 8
local BUTTON_W = 90
local BUTTON_H = 22

---@alias ProfileImportTarget "replace"|"new"

---@class ProfileImportDialog : BRPanel
---@field replaceOption CheckboxHolder
---@field nameInput TextInputHolder
---@field holders (CheckboxHolder|TextInputHolder)[]
---@field baseHeight number
---@field errorText FontString
---@field commitBtn PanelButton

---@type ProfileImportDialog
local dialog
---@type ProfileImportTarget
local target = "new"
local importString = ""
local importErr

local function TrimmedName()
    return strtrim(dialog.nameInput:GetValue())
end

local function CanCommit()
    if target == "replace" then
        return true
    end
    local name = TrimmedName()
    return name ~= "" and not BR.Profiles.Exists(name)
end

local function Refresh()
    for _, holder in ipairs(dialog.holders) do
        holder:Refresh()
    end
    dialog.commitBtn:Refresh()

    local message = importErr
    if not message and target == "new" and BR.Profiles.Exists(TrimmedName()) then
        message = L["Options.ProfileImport.NameExists"]
    end
    dialog.errorText:SetText(message or "")
    dialog.errorText:SetShown(message ~= nil)

    local errorHeight = message and (math.ceil(dialog.errorText:GetStringHeight()) + ERROR_GAP) or 0
    dialog:SetHeight(dialog.baseHeight + errorHeight)
    BR.ApplyPanelScale(dialog)
end

---@param value ProfileImportTarget
local function SetTarget(value)
    target = value
    importErr = nil
    Refresh()
end

local function EnsureDialog()
    if dialog then
        return dialog
    end

    dialog = BR.CreatePanel("BuffRemindersProfileImport", DIALOG_W, 100, {
        level = BR.Options.Constants.DIALOG_LEVEL,
        dialog = true,
    }) --[[@as ProfileImportDialog]]
    -- CreateFrame returns a shown frame, and the body is built after this.
    dialog:Hide()

    local title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    BR.ApplyTitleColor(title)
    title:SetPoint("TOP", 0, -12)
    title:SetText(L["Options.ProfileImport.Title"])

    BR.AddCloseButton(dialog)

    local layout = Components.VerticalLayout(dialog, { x = MARGIN, y = LAYOUT_TOP })
    local labelWidth = CONTENT_W - Components.CHECKBOX_LABEL_X

    local replaceOption = Components.Checkbox(dialog, {
        label = "",
        holderWidth = CONTENT_W,
        labelWidth = labelWidth,
        get = function()
            return target == "replace"
        end,
        onChange = function()
            SetTarget("replace")
        end,
    })
    layout:Add(replaceOption, 20, 4)
    dialog.replaceOption = replaceOption

    local newOption = Components.Checkbox(dialog, {
        label = L["Options.ProfileImport.New"],
        holderWidth = CONTENT_W,
        labelWidth = labelWidth,
        get = function()
            return target == "new"
        end,
        onChange = function()
            SetTarget("new")
        end,
    })
    layout:Add(newOption, 20, 4)

    local nameInput = Components.TextInput(dialog, {
        label = L["Common.Name"],
        labelWidth = Components.MeasureSharedLabelWidth({ L["Common.Name"] }, "GameFontHighlightSmall", 0),
        width = NAME_W,
        enabled = function()
            return target == "new"
        end,
        disabledReason = L["Options.ProfileImport.NameDisabled"],
    })
    layout:SetX(MARGIN + INDENT)
    layout:Add(nameInput, 20, 8)
    layout:SetX(MARGIN)
    nameInput.editBox:SetMaxLetters(BR.Profiles.MAX_NAME_LENGTH)
    nameInput.editBox:HookScript("OnTextChanged", function(_, userInput)
        if userInput then
            importErr = nil
            Refresh()
        end
    end)
    dialog.nameInput = nameInput

    dialog.holders = { replaceOption, newOption, nameInput }

    local slotY = layout:GetY()
    dialog.baseHeight = -slotY + FOOTER_H

    local errorText = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    errorText:SetPoint("TOPLEFT", dialog, "TOPLEFT", MARGIN, slotY)
    errorText:SetPoint("RIGHT", dialog, "RIGHT", -MARGIN, 0)
    errorText:SetJustifyH("LEFT")
    errorText:SetTextColor(0.9, 0.4, 0.4)
    errorText:Hide()
    dialog.errorText = errorText

    local commitBtn = CreateButton(dialog, L["Options.ProfileImport.Commit"], function()
        local profileKey = target == "new" and TrimmedName() or nil
        local ok, err = BuffReminders:Import(importString, profileKey)
        if ok then
            ReloadUI()
            return
        end
        importErr = L["CustomBuff.Error"] .. " " .. (err or L["Options.UnknownError"])
        Refresh()
    end)
    commitBtn:SetSize(math.max(BUTTON_W, Components.ButtonWidth(L["Options.ProfileImport.Commit"])), BUTTON_H)
    commitBtn:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -MARGIN, FOOTER_INSET)
    commitBtn:SetDisabledReason(function()
        if TrimmedName() == "" then
            return L["Options.ProfileImport.NameRequired"]
        end
        return L["Options.ProfileImport.NameExists"]
    end)
    commitBtn:BindEnabled(CanCommit)
    dialog.commitBtn = commitBtn

    local cancelBtn = CreateButton(dialog, L["Dialog.Cancel"], function()
        dialog:Hide()
    end)
    cancelBtn:SetSize(BUTTON_W, BUTTON_H)
    cancelBtn:SetPoint("RIGHT", commitBtn, "LEFT", -8, 0)

    dialog:SetScript("OnHide", function()
        -- A focused edit box on a hidden frame keeps swallowing keystrokes.
        nameInput.editBox:ClearFocus()
    end)

    return dialog
end

---@param str string A profile string that passed ImportExport.DecodeProfile
local function Show(str)
    EnsureDialog()
    importString = str
    importErr = nil
    target = "new"
    dialog.replaceOption.label:SetText(L["Options.ProfileImport.Replace"]:format(BR.Profiles.GetActiveProfileName()))
    dialog.nameInput:SetValue("")
    Refresh()
    dialog:Show()
    -- An edit box in a hidden frame takes no focus, so this must follow Show.
    dialog.nameInput.editBox:SetFocus()
end

BR.Options.Dialogs.ProfileImport = {
    Show = Show,
}
