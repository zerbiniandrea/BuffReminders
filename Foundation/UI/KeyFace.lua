local _, ns = ...
---@class BR
local BR = ns

-- The pictures of a key: its art or name, the bar of a hold, and the prompt that names what it does.

local Components = BR.Components
local Theme = BR.Theme
local CLEAR = BR.THEME_CLEAR
local CreateSurface = BR.CreateSurface
local PaintSurface = BR.PaintSurface
local SetTextColor = BR.SetThemeTextColor
local SetColorTexture = BR.SetThemeColorTexture
local ceil, max, min = math.ceil, math.max, math.min

---The text of a key chord. The client gives a controller key as an inline icon of a fixed size.
---@param key string
---@param iconSize integer
---@param tint? RGBA An icon ignores the text color
---@return string text
---@return boolean isArt The text holds icons only
function Components.KeyLabel(key, iconSize, tint)
    local size = string.format(":%d:%d", iconSize, iconSize)
    if tint then
        size = size .. string.format(":0:0:%d:%d:%d", tint[1] * 255, tint[2] * 255, tint[3] * 255)
    end
    local text = GetBindingText(key):gsub("(|A:[^:|]+):%d+:%d+", "%1" .. size)
    local isArt = text:find("|A:", 1, true) ~= nil and not text:gsub("|A:.-|a", ""):find("%w")
    return text, isArt
end

---@class HoldBar : Frame
---@field Fill fun(self: HoldBar, seconds: number)
---@field Drain fun(self: HoldBar) Runs back to empty from the current fill
---@field Empty fun(self: HoldBar)
---@field SetFull fun(self: HoldBar)
---@field SetQuiet fun(self: HoldBar, quiet: boolean) Quiet: an empty bar does not show

---A bar that shows how long a key is down. It is a timer readout, so its motion is linear.
---@param parent Frame
---@return HoldBar
function Components.HoldBar(parent)
    local WIDTH, HEIGHT, DRAIN_SECONDS = 24, 5, 0.25
    local tokens = Theme.holdBar
    local bar = CreateFrame("Frame", nil, parent) --[[@as HoldBar]]
    bar:SetSize(WIDTH, HEIGHT)
    local edge = bar:CreateTexture(nil, "BACKGROUND", nil, 0)
    edge:SetAllPoints()
    SetColorTexture(edge, tokens.edge)
    local track = bar:CreateTexture(nil, "BACKGROUND", nil, 1)
    track:SetPoint("TOPLEFT", 1, -1)
    track:SetPoint("BOTTOMRIGHT", -1, 1)
    SetColorTexture(track, tokens.track)
    local fill = bar:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", 1, 1)
    SetColorTexture(fill, tokens.fill)

    local progress, isQuiet = 0, false
    local function Paint()
        fill:SetShown(progress > 0)
        fill:SetWidth(max(progress * (WIDTH - 2), 0.1))
        bar:SetAlpha(isQuiet and progress == 0 and 0 or 1)
    end

    ---@param goal 0|1
    ---@param seconds number The time of a full run
    local function Run(goal, seconds)
        local step = goal == 1 and 1 or -1
        bar:SetScript("OnUpdate", function(_, dt)
            progress = max(0, min(1, progress + step * dt / seconds))
            Paint()
            if progress == goal then
                bar:SetScript("OnUpdate", nil)
            end
        end)
    end

    ---@param value 0|1
    local function Set(value)
        bar:SetScript("OnUpdate", nil)
        progress = value
        Paint()
    end

    function bar:Fill(seconds)
        Set(0)
        Run(1, seconds)
    end
    function bar:Drain()
        Run(0, DRAIN_SECONDS)
    end
    function bar:Empty()
        Set(0)
    end
    function bar:SetFull()
        Set(1)
    end
    function bar:SetQuiet(quiet)
        isQuiet = quiet
        Paint()
    end
    Paint()
    return bar
end

---@type SurfaceStyle
local NO_TAB_STYLE = { top = CLEAR, bottom = CLEAR, edge = CLEAR, line = CLEAR }

---@class KeyFaceConfig
---@field artSize integer The size of the art of a controller button
---@field tab SurfaceStyle The tab under the name of a keyboard key
---@field textColor RGBA
---@field applyFont? fun(text: FontString) nil: the font of the panel

---@class KeyFace : Frame
---@field isArt boolean The face shows button art and no tab
---@field SetKeys fun(self: KeyFace, keys: string[]) An empty list shows an empty tab
---@field SetWord fun(self: KeyFace, word: string) A tab with a word in place of a key

---The picture of a key: the art of a controller button, or a tab with the name of a keyboard key.
---@param parent Frame
---@param config KeyFaceConfig
---@return KeyFace
function Components.KeyFace(parent, config)
    local TAB_HEIGHT, TAB_PAD = 18, 10
    local face = CreateFrame("Frame", nil, parent) --[[@as KeyFace]]
    local surface = CreateSurface(face)
    local text = face:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER")

    ---@param label string
    ---@param isArt boolean
    local function Show(label, isArt)
        face.isArt = isArt
        if config.applyFont then
            config.applyFont(text)
        end
        -- A new font object can bring its own color.
        SetTextColor(text, config.textColor)
        text:SetText(label)
        PaintSurface(surface, isArt and NO_TAB_STYLE or config.tab)
        local height = isArt and config.artSize or TAB_HEIGHT
        -- An even width keeps the centered text on whole units.
        local width = ceil((text:GetStringWidth() + (isArt and 0 or TAB_PAD)) / 2) * 2
        face:SetSize(max(height, width), height)
    end

    function face:SetKeys(keys)
        local art, names, isArt = {}, {}, #keys > 0
        for i, key in ipairs(keys) do
            -- A chord can mix art with the name of a modifier, and a name needs the tab.
            local label, keyIsArt = Components.KeyLabel(key, config.artSize)
            art[i], names[i] = label, GetBindingText(key, "KEY_", true)
            isArt = isArt and keyIsArt
        end
        Show(table.concat(isArt and art or names, isArt and "" or " "), isArt)
    end
    function face:SetWord(word)
        Show(word, false)
    end
    return face
end

---@class KeyPromptConfig : KeyFaceConfig
---@field press? string The kind of press, before the key
---@field name string What the key does
---@field hold? boolean A full hold bar sits under the key

---@class KeyPrompt : Frame
---@field SetKeys fun(self: KeyPrompt, keys: string[])
---@field SetWord fun(self: KeyPrompt, word: string)
---@field SetName fun(self: KeyPrompt, name: string, dimmed: boolean)

---A key with the name of what it does.
---@param parent Frame
---@param config KeyPromptConfig
---@return KeyPrompt
function Components.KeyPrompt(parent, config)
    local GAP, HEIGHT = 5, 22
    local prompt = CreateFrame("Frame", nil, parent) --[[@as KeyPrompt]]
    prompt:SetHeight(HEIGHT)

    ---@return FontString
    local function CreateWord()
        local text = prompt:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetWordWrap(false)
        return text
    end
    local press = config.press and CreateWord()
    local face = Components.KeyFace(prompt, config)
    local name = CreateWord()
    if press then
        press:SetPoint("LEFT")
        face:SetPoint("LEFT", press, "RIGHT", GAP, 0)
    else
        face:SetPoint("LEFT")
    end
    name:SetPoint("LEFT", face, "RIGHT", GAP, 0)
    local bar = config.hold and Components.HoldBar(prompt)
    if bar then
        bar:SetFull()
    end
    local isDimmed = false

    local function Layout()
        if config.applyFont then
            if press then
                config.applyFont(press)
            end
            config.applyFont(name)
        end
        SetTextColor(name, isDimmed and Theme.textDisabled or config.textColor)
        local width = face:GetWidth() + GAP + name:GetStringWidth()
        if press then
            SetTextColor(press, config.textColor)
            press:SetText(config.press)
            width = width + press:GetStringWidth() + GAP
        end
        if bar then
            Components.PlaceHoldBar(bar, face)
        end
        prompt:SetWidth(ceil(width))
    end
    function prompt:SetKeys(keys)
        face:SetKeys(keys)
        Layout()
    end
    function prompt:SetWord(word)
        face:SetWord(word)
        Layout()
    end
    function prompt:SetName(text, dimmed)
        name:SetText(text)
        isDimmed = dimmed
        Layout()
    end
    name:SetText(config.name)
    return prompt
end

---Put a hold bar under a key. The art of a controller button has an empty margin.
---@param bar HoldBar
---@param face KeyFace
function Components.PlaceHoldBar(bar, face)
    bar:ClearAllPoints()
    bar:SetPoint("TOP", face, "BOTTOM", 0, face.isArt and 3 or -2)
end
