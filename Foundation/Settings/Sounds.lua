local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- SOUND VALUES
-- ============================================================================
-- One stored string per sound setting, resolved to a value that PlaySoundFile
-- and C_UnitAuras.AddAuraSound both accept. Two namespaces:
--
--   * "blizz:<key>" - a row in Foundation/Data/AlertSounds.lua, resolved to its file id.
--   * anything else - a LibSharedMedia name. Older saved values have this format and
--     need no migration.

local LSM = LibStub("LibSharedMedia-3.0")
local L = BR.L

local ALERT_PREFIX = "blizz:"
local ALERT_PATTERN = "^blizz:(.+)$"
-- Shared media's silent placeholder. Its value is the number 1, not a file.
local NONE = "None"
-- "No sound". A real sound name can never collide with it.
local NO_SOUND = "__none"

local LABEL_PREFIX = "CDMSND_"
local CATEGORY_PREFIX = "COOLDOWN_VIEWER_SETTINGS_SOUND_ALERT_CATEGORY_"

local alertFiles = {}
for _, group in ipairs(BR.ALERT_SOUNDS) do
    for _, sound in ipairs(group.sounds) do
        alertFiles[sound.key] = sound.file
    end
end

---Global string that names one alert sound ("ImpactsLowThud" -> CDMSND_IMPACTS_LOW_THUD).
---scripts/generate-alert-sounds.py fails if a key ever stops following this pattern.
---@param key string
---@return string
local function LabelGlobal(key)
    local spaced = key:gsub("(%d)", "%1_"):gsub("(%l)(%u)", "%1_%2")
    return LABEL_PREFIX .. spaced:upper()
end

local Sounds = {
    NO_SOUND = NO_SOUND,
}

---Playable value for a stored setting.
---@param value string
---@return string|number|nil sound A file path or a file id
function Sounds.Resolve(value)
    if value == NO_SOUND then
        return nil
    end
    local key = value:match(ALERT_PATTERN)
    if key then
        return alertFiles[key]
    end
    -- Silent fetch: a sound from an addon the player removed resolves to nil
    -- instead of to the shared media default.
    return LSM:Fetch("sound", value, true)
end

---Display name for a stored setting. The name of a sound that cannot play says so.
---@param value string
---@return string? label nil for "no sound"
function Sounds.Label(value)
    if value == NO_SOUND then
        return nil
    end
    local key = value:match(ALERT_PATTERN)
    local name = key and (_G[LabelGlobal(key)] or key) or value
    if not Sounds.Resolve(value) then
        return L["Sound.NotAvailable"]:format(name)
    end
    return name
end

---Dropdown options: no sound, then the shared media names, then the client's own
---alert library by category. The list omits a row this client cannot name, so a
---sound that a patch removes disappears from the list.
---@return DropdownOption[]
function Sounds.BuildOptions()
    local options = { { label = L["Common.None"], value = NO_SOUND } }

    for _, name in ipairs(LSM:List("sound")) do
        if name ~= NONE then
            options[#options + 1] = { label = name, value = name }
        end
    end

    for _, group in ipairs(BR.ALERT_SOUNDS) do
        local categoryText = _G[CATEGORY_PREFIX .. group.category:upper()] or group.category
        for _, sound in ipairs(group.sounds) do
            local text = _G[LabelGlobal(sound.key)]
            if text then
                options[#options + 1] = {
                    label = string.format("%s: %s", categoryText, text),
                    value = ALERT_PREFIX .. sound.key,
                }
            end
        end
    end

    return options
end

BR.Sounds = Sounds
