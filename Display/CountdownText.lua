local _, ns = ...
---@class BR
local BR = ns

-- The number that a Cooldown widget draws for a countdown: its format and its style.
-- The engine formats each tick, so no Lua runs while a countdown shows.
--
-- The engine picks a band by the raw value. If the rounding of a band carries
-- the value up to the threshold of the next band, the next band formats the
-- raw value. The thresholds below keep each carried value on the right text.

local L = BR.L

---@alias CountdownStyle "minutes"|"seconds"

local FMT_MINUTES = L["Overlay.MinutesFormat"]
local FMT_SECONDS = L["Overlay.SecondsFormat"]
local FMT_LESS_THAN_ONE = L["Overlay.LessThanOneMinute"]

---@type table<string, NumericRuleFormatter|false>
local formatters = {}

---@param style CountdownStyle
---@param roundUp boolean
---@return table[]
local function Breakpoints(style, roundUp)
    local rounding = Enum.NumericRuleFormatRounding
    local minutes = {
        format = FMT_MINUTES,
        rounding = roundUp and rounding.Up or rounding.Down,
        step = 60,
        components = { { div = 60 } },
        -- Up: 60 seconds still reads as seconds, and 61 reads "2m". Down: 60 seconds reads "1m".
        threshold = roundUp and 60.0001 or 60,
    }
    if style == "minutes" then
        return { { threshold = 0, format = FMT_LESS_THAN_ONE }, minutes }
    end
    local seconds = { threshold = 0, format = FMT_SECONDS, rounding = rounding.Up, step = 1 }
    if roundUp then
        return { seconds, minutes }
    end
    -- Down: the seconds band rounds 59.5 up to 60. Without this band the carry reaches
    -- the minutes band, which rounds it down to "0m".
    return { seconds, { threshold = 59.0001, format = FMT_SECONDS:format(60) }, minutes }
end

---The shared formatter of a style, built at first use. nil when the client rejects it.
---@param style CountdownStyle
---@param roundUp boolean
---@return NumericRuleFormatter?
local function Get(style, roundUp)
    local key = style .. (roundUp and "|up" or "|down")
    local formatter = formatters[key]
    if formatter == nil then
        formatter = C_StringUtil.CreateNumericRuleFormatter() --[[@as NumericRuleFormatter]]
        if not pcall(formatter.SetBreakpoints, formatter, Breakpoints(style, roundUp)) then
            formatter = false
        end
        formatters[key] = formatter
    end
    return formatter or nil
end

---Apply the countdown format of the profile, and the timer style of a category, to the number
---that a countdown widget draws.
---@param widget Cooldown
---@param settings table The effective settings of the style category of the frame
local function Style(widget, settings)
    local defs = BR.profile.defaults
    widget:SetCountdownFormatter(Get(defs.countdownStyle, defs.roundMinutesUp))
    local p = settings.labels.timer
    -- Overrides the cooldown-number setting of the client.
    widget:SetHideCountdownNumbers(not p.shown)
    local text = widget:GetCountdownFontString()
    BR.DisplayFonts.ApplyPixels(text, p.size)
    local color = settings.textColor
    text:SetTextColor(color[1], color[2], color[3], settings.textAlpha)
end

BR.CountdownText = {
    Style = Style,
}
