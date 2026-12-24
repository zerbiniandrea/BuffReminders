local _, ns = ...
---@class BR
local BR = ns

-- The first options window of a player with a controller: the button that casts, and the way to the full
-- panel. It shows only out of combat.

local L = BR.L
local Components = BR.Components
local CastNextKey = BR.CastNextKey
local Theme = BR.Theme

local WIDTH = 460
local HEADER_HEIGHT = 38
local BODY_PADDING = 8
local CAST_ROW_HEIGHT = 60
local OPEN_ROW_HEIGHT = 48
local ROW_GAP = 10
local FOOTER_HEIGHT = 32
local HEIGHT = HEADER_HEIGHT + BODY_PADDING * 2 + CAST_ROW_HEIGHT + ROW_GAP + OPEN_ROW_HEIGHT + FOOTER_HEIGHT

local INSET = 18
local LINE_GAP = 6
local PROMPT_GAP = 20
local NOTE_FONT = "GameFontHighlight"

-- The button that the Gamepad UI uses for a click.
local SELECT_KEY = "PAD1"

local LISTEN_SECONDS = 5

---@param text FontString
local function ApplyNoteFont(text)
    text:SetFontObject(NOTE_FONT)
end

---@param parent Frame
---@param name string
---@return KeyPrompt
local function CreatePrompt(parent, name)
    return Components.KeyPrompt(parent, {
        name = name,
        artSize = 20,
        tab = Theme.editBox.normal,
        textColor = Theme.note,
        applyFont = ApplyNoteFont,
    })
end

---A row as wide as the window: a name with a line under it.
---@param window BRPanel
---@param y number
---@param height number
---@param onClick fun()
---@return MenuItem row
---@return FontString note The line under the name
local function CreateRow(window, y, height, onClick)
    local row = BR.CreateMenuItem(window)
    row:SetHeight(height)
    row:SetPoint("TOPLEFT", window.shellInset, y)
    row:SetPoint("TOPRIGHT", -window.shellInset, y)
    row.check:Hide()
    row:SetScript("OnClick", onClick)
    -- A row can hide under the cursor, and then OnLeave does not fire.
    row:HookScript("OnShow", row.PaintIdle)

    local note = row:CreateFontString(nil, "OVERLAY", NOTE_FONT)
    BR.ApplyNoteColor(note)
    note:SetWordWrap(false)
    note:SetJustifyH("LEFT")

    local name = row.label
    name:SetFontObject("GameFontHighlightLarge")
    name:ClearAllPoints()
    name:SetPoint("BOTTOMLEFT", row, "LEFT", INSET, LINE_GAP / 2)
    note:SetPoint("TOPLEFT", row, "LEFT", INSET, -LINE_GAP / 2)
    row:PaintIdle()
    return row, note
end

---@param window BRPanel
---@param y number
---@param footer Frame
---@param selectPrompt KeyPrompt
---@return MenuItem
local function CreateCastRow(window, y, footer, selectPrompt)
    local result ---@type string? What the last answer did
    local secondsLeft = 0
    local ticker ---@type FunctionContainer? Runs while the row listens for a button
    local catcher ---@type Button
    local releaseWait = CreateFrame("Frame", nil, window)
    releaseWait:Hide()

    local row, note = CreateRow(window, y, CAST_ROW_HEIGHT, function()
        releaseWait:Show()
    end)
    row.tooltip = { title = L["Binding.CastNext"], desc = L["Binding.CastNext.Desc.Gamepad"] }

    local face = Components.KeyFace(row, {
        artSize = 28,
        tab = Theme.editBox.normal,
        textColor = Theme.text,
    })
    face:SetPoint("RIGHT", -INSET, 0)
    local notSet = row:CreateFontString(nil, "OVERLAY", NOTE_FONT)
    BR.ApplyNoteColor(notSet)
    notSet:SetPoint("RIGHT", -INSET, 0)
    notSet:SetText(L["ControllerMenu.NotSet"])

    local chooseText = L["ControllerMenu.ChooseButton"]:format((Components.KeyLabel(SELECT_KEY, 18)))

    local hasCursor = false

    local function Paint()
        local key = CastNextKey.KeyOf("gamepad")
        local isListening = ticker ~= nil
        row.label:SetText(isListening and L["ControllerMenu.Listening"] or L["Binding.CastNext"])
        face:SetShown(key ~= nil)
        if key then
            face:SetKeys({ key })
        end
        notSet:SetShown(not key and not isListening)

        local text = result or L["ControllerMenu.TapHold"]
        if isListening then
            local countdown = L["ControllerMenu.CancelsIn"]:format(secondsLeft)
            local info = result or (key and L["ControllerMenu.PressAgain"]:format((Components.KeyLabel(key, 18))))
            text = info and info .. " " .. countdown or countdown
        elseif not key then
            text = chooseText
        end
        note:SetText(text)
        footer:SetShown(not isListening)
        selectPrompt:SetName(hasCursor and key and L["ControllerMenu.Change"] or L["KeyPrompt.Select"], false)
    end

    catcher = Components.KeyCatcher({
        onStart = function()
            secondsLeft = LISTEN_SECONDS
            ticker = C_Timer.NewTicker(1, function()
                secondsLeft = secondsLeft - 1
                if secondsLeft == 0 then
                    catcher:Hide()
                else
                    Paint()
                end
            end)
            Paint()
        end,
        onStop = function()
            if ticker then
                ticker:Cancel()
                ticker = nil
            end
            result = nil
            Paint()
        end,
        onCapture = function(key)
            if not CastNextKey.IsGamepadKey(key) then
                catcher:Show()
                return
            end
            if key == CastNextKey.KeyOf("gamepad") then
                CastNextKey.Clear("gamepad")
                Paint()
                return
            end
            local ok
            ok, result = CastNextKey.Set(key)
            if ok then
                Paint()
            else
                catcher:Show()
            end
        end,
    })

    -- The press that starts the listening must not become its answer.
    releaseWait:SetScript("OnUpdate", function(self)
        if not IsKeyDown(SELECT_KEY) then
            self:Hide()
            result = nil
            catcher:Show()
        end
    end)

    local function ClearResult()
        if not ticker then
            result = nil
            Paint()
        end
    end
    row:HookScript("OnEnter", function()
        hasCursor = true
        Paint()
    end)
    row:HookScript("OnLeave", function()
        hasCursor = false
        ClearResult()
    end)
    window:HookScript("OnShow", ClearResult)
    window:HookScript("OnHide", function()
        releaseWait:Hide()
        catcher:Hide()
    end)
    BR.Client.RegisterEvent(row, "UPDATE_BINDINGS")
    row:SetScript("OnEvent", function()
        if row:IsVisible() then
            Paint()
        end
    end)
    return row
end

---@param window BRPanel
---@param y number
local function CreateOpenRow(window, y)
    local row, note = CreateRow(window, y, OPEN_ROW_HEIGHT, function()
        BR.Options.Show()
    end)
    row.label:SetText(L["ControllerMenu.OpenAll"])
    note:SetText(L["ControllerMenu.OpenAll.Note"])
    local chevron = Components.Chevron(row, Components.CHEVRON_FIELD, "right")
    chevron:SetPoint("RIGHT", -INSET, 0)
    BR.SetThemeVertexColor(chevron, Theme.disclosure.idle)
end

---@param window BRPanel
---@return Frame footer
---@return KeyPrompt select
local function CreateFooter(window)
    local footer = CreateFrame("Frame", nil, window)
    footer:SetHeight(FOOTER_HEIGHT)
    footer:SetPoint("BOTTOMLEFT", window.shellInset, window.shellInset)
    footer:SetPoint("BOTTOMRIGHT", -window.shellInset, window.shellInset)
    BR.AddSpanRule(footer, Theme.footerRule, 0)
    local select = CreatePrompt(footer, L["KeyPrompt.Select"])
    select:SetKeys({ SELECT_KEY })
    select:SetPoint("LEFT", INSET, 0)
    local close = CreatePrompt(footer, L["Dialog.Close"])
    close:SetKeys({ BR.Gamepad.BACK_KEY })
    close:SetPoint("LEFT", select, "RIGHT", PROMPT_GAP, 0)
    return footer, select
end

---@return BRPanel
local function CreateMenu()
    local window = BR.CreatePanel("BuffRemindersControllerMenu", WIDTH, HEIGHT, {
        escClose = true,
        header = HEADER_HEIGHT,
        brackets = true,
    })
    window:Hide()

    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", window, "TOPLEFT", INSET, -HEADER_HEIGHT / 2)
    title:SetText("BuffReminders")
    BR.ApplyTitleColor(title)
    local closeButton = BR.AddCloseButton(window)

    local footer, selectPrompt = CreateFooter(window)
    local castY = -HEADER_HEIGHT - BODY_PADDING
    local castRow = CreateCastRow(window, castY, footer, selectPrompt)
    CreateOpenRow(window, castY - CAST_ROW_HEIGHT - ROW_GAP)

    BR.RegisterScaledFrame(window)
    BR.Gamepad.Follow(window, castRow, closeButton)
    return window
end

local menu ---@type BRPanel?

local ControllerMenu = {}

---@return boolean
function ControllerMenu.IsShown()
    return menu ~= nil and menu:IsShown()
end

function ControllerMenu.Show()
    if InCombatLockdown() then
        print("|cff00ccffBuffReminders:|r " .. L["ControllerMenu.Combat"])
        return
    end
    menu = menu or CreateMenu()
    menu:Show()
end

function ControllerMenu.Hide()
    if menu then
        menu:Hide()
    end
end

BR.Options.ControllerMenu = ControllerMenu
