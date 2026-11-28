local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- IMPORT/EXPORT FUNCTIONS
-- ============================================================================

local LibDeflate = LibStub:GetLibrary("LibDeflate")

-- Prefix scheme: !BR_<TAG>_<payload>, with a tag of one or more letters. A legacy
-- string (!BR_<base64>) has no tag. Neither base64 nor the print encoding contains
-- '_', so the greedy tag match cannot eat into the payload.
local LEGACY_PREFIX = "!BR_"
local COMPRESSED_PREFIX = "!BR_C_"
local CUSTOM_BUFF_PREFIX = "!BR_CB_"
local TAG_PATTERN = "^!BR_(%a+)_(.*)$"
local DEFLATE_CONFIG = { level = 9 }

-- Shareable profile keys with no entry in BR.defaults. An import replaces them too.
-- rememberedConsumables is runtime memory and stays local.
local EXTRA_PROFILE_KEYS = {
    "customBuffs",
    "detachedIcons",
    "buffSounds",
    "readyCheckOnlyOverrides",
    "groupCast",
    "customAnchorFrames",
    "textScalePending",
}

-- A tag names both the payload encoding and the kind of data it carries, so an
-- import entry point can refuse a string meant for a different one.
local TAGS = {
    [""] = { encoding = "base64", kind = "profile" },
    C = { encoding = "deflate", kind = "profile" },
    CB = { encoding = "deflate", kind = "custombuff" },
}

local function DeepCopy(orig)
    local copy
    if type(orig) == "table" then
        copy = {}
        for k, v in pairs(orig) do
            copy[k] = DeepCopy(v)
        end
    else
        copy = orig
    end
    return copy
end

-- Returns (payload, tag), or nil if the prefix is missing. The tag "" is the legacy untagged form.
local function StripPrefix(str)
    local tag, payload = str:match(TAG_PATTERN)
    if tag then
        return payload, tag
    end
    if str:sub(1, #LEGACY_PREFIX) == LEGACY_PREFIX then
        return str:sub(#LEGACY_PREFIX + 1), ""
    end
    return nil, nil
end

-- Returns a deflate-compressed, print-encoded payload without a prefix, or nil and the error text.
local function SerializeTable(tbl)
    local success, cbor = pcall(C_EncodingUtil.SerializeCBOR, tbl)
    if not success then
        return nil, tostring(cbor)
    end
    local compressed = LibDeflate:CompressDeflate(cbor, DEFLATE_CONFIG)
    if not compressed then
        return nil, "compression failed"
    end
    return LibDeflate:EncodeForPrint(compressed)
end

-- expectedKind rejects a valid string that carries the wrong kind of data.
local function DeserializeTable(str, expectedKind)
    if not str or str:trim() == "" then
        return nil, "Empty input"
    end

    local payload, tag = StripPrefix(str)
    if not payload then
        return nil, "Invalid import string (missing prefix)"
    end

    local spec = TAGS[tag]
    if not spec then
        return nil, "Invalid format: unknown tag '" .. tag .. "'"
    end
    if expectedKind and spec.kind ~= expectedKind then
        return nil, "Wrong string type: expected " .. expectedKind .. ", got " .. spec.kind
    end

    local cbor
    if spec.encoding == "base64" then
        local ok, decoded = pcall(C_EncodingUtil.DecodeBase64, payload)
        if not ok or not decoded then
            return nil, "Invalid format: not valid base64"
        end
        cbor = decoded
    else
        local decoded = LibDeflate:DecodeForPrint(payload)
        if not decoded then
            return nil, "Invalid format: not valid print encoding"
        end
        local decompressed = LibDeflate:DecompressDeflate(decoded)
        if not decompressed then
            return nil, "Invalid format: failed to decompress"
        end
        cbor = decompressed
    end

    local ok, data = pcall(C_EncodingUtil.DeserializeCBOR, cbor)
    if not ok or type(data) ~= "table" then
        return nil, "Invalid data: failed to deserialize"
    end

    return data
end

-- sourceProfile defaults to the active profile.
local function ExportSettings(sourceProfile)
    local defaults = BR.defaults
    local prof = sourceProfile or BR.profile
    local export = {}

    for key in pairs(defaults) do
        if prof[key] ~= nil then
            export[key] = DeepCopy(prof[key])
        end
    end

    for _, key in ipairs(EXTRA_PROFILE_KEYS) do
        if prof[key] ~= nil then
            export[key] = DeepCopy(prof[key])
        end
    end
    -- The stamp of the profile, not DB_VERSION: a profile from a newer build, or one whose
    -- migration failed at login, holds data of another version.
    export.exportVersion = tonumber(prof.dbVersion) or BR.Migrations.DB_VERSION

    local result, err = SerializeTable(export)
    if not result then
        return nil, "Failed to serialize settings: " .. tostring(err)
    end
    return COMPRESSED_PREFIX .. result
end

local function ImportSettings(prefixedStr)
    local defaults = BR.defaults
    local data, err = DeserializeTable(prefixedStr, "profile")
    if not data then
        return false, err
    end

    -- Strings from before the stamp carry no version.
    local exportVersion = tonumber(data.exportVersion) or 0
    data.exportVersion = nil

    local ok, migrateErr = pcall(BR.Migrations.RunImport, data, exportVersion)
    if not ok then
        return false, "Invalid data: migration failed (" .. tostring(migrateErr) .. ")"
    end

    -- An import is a full replacement, so a key that the string leaves out is cleared.
    for key in pairs(defaults) do
        if key ~= "minimap" then
            BR.profile[key] = nil
        end
    end
    for _, key in ipairs(EXTRA_PROFILE_KEYS) do
        BR.profile[key] = nil
    end

    for k, v in pairs(data) do
        BR.profile[k] = DeepCopy(v)
    end

    return true
end

-- ============================================================================
-- SINGLE CUSTOM BUFF
-- ============================================================================
-- One custom buff travels on its own. The stored key stays behind: an import
-- assigns a new key, so the entry stays separate from the entries of the profile.
--
-- An import string is untrusted input. Only the fields listed here reach the
-- profile, each one checked against the values that its editor writes. A click
-- action runs castMacro as the string gives it.

local floor = math.floor
local strtrim = strtrim

local NAME_LIMIT = 100
local OVERLAY_LIMIT = 100
local MACRO_LIMIT = 1024
local MAX_EXPIRATION = 600
-- Each listed ID costs a lookup on every refresh.
local ID_LIST_LIMIT = 64

-- The editor stores its default choice as nil, so these sets leave the default
-- out. An imported default then reads back as nil, the same as a locally saved
-- one.
local GLOW_MODES = { whenGlowing = true, whenNotGlowing = true }
local ITEM_GATES = { always = true, equipped = true, bags = true }
local CLICK_ACTIONS = { spell = true, item = true, macro = true }
local ITEM_COOLDOWNS = { offCooldown = true, onCooldown = true }
local LEVEL_FILTERS = { maxLevel = true, belowMaxLevel = true }

-- Content and difficulty keys of both clients. A string exported on the other
-- client keeps its keys, so a later export from this client returns them intact.
local CONTENT_KEYS, DIFFICULTY_KEYS = {}, {}
do
    local catalog = BR.Components.ContentToggleCatalog
    for key, def in pairs(catalog.content) do
        CONTENT_KEYS[key] = true
        local diffDefs = catalog.difficulties[key]
        if diffDefs then
            local allowed = {}
            for diffKey in pairs(diffDefs) do
                allowed[diffKey] = true
            end
            DIFFICULTY_KEYS[def.diffDbKey] = allowed
        end
    end
end

local function PositiveInt(value)
    if type(value) ~= "number" or value ~= value or value < 1 or value == math.huge then
        return nil
    end
    return floor(value)
end

local function BoundedString(value, limit)
    if type(value) ~= "string" then
        return nil
    end
    local text = strtrim(value)
    if text == "" then
        return nil
    end
    return text:sub(1, limit)
end

---@return number|number[]?
local function SanitizeIDList(value)
    local single = PositiveInt(value)
    if single then
        return single
    end
    if type(value) ~= "table" then
        return nil
    end
    local ids = {}
    for _, entry in ipairs(value) do
        local id = PositiveInt(entry)
        if id then
            ids[#ids + 1] = id
            if #ids == ID_LIST_LIMIT then
                break
            end
        end
    end
    if #ids == 0 then
        return nil
    end
    return #ids == 1 and ids[1] or ids
end

-- A visibility table stores only the turned-off keys, so an entry that is not
-- false carries no meaning and is dropped.
local function SanitizeLoadConditions(source)
    if type(source) ~= "table" then
        return nil
    end
    local conditions, any = {}, false
    for key, value in pairs(source) do
        if CONTENT_KEYS[key] then
            if value == false then
                conditions[key] = false
                any = true
            end
        elseif DIFFICULTY_KEYS[key] then
            if type(value) == "table" then
                local allowed, difficulties, anyDifficulty = DIFFICULTY_KEYS[key], {}, false
                for diffKey, diffValue in pairs(value) do
                    if allowed[diffKey] and diffValue == false then
                        difficulties[diffKey] = false
                        anyDifficulty = true
                    end
                end
                if anyDifficulty then
                    conditions[key] = difficulties
                    any = true
                end
            end
        elseif key == "levelFilter" then
            if LEVEL_FILTERS[value] then
                conditions.levelFilter = value
                any = true
            end
        elseif key == "readyCheckOnly" then
            if value == true then
                conditions.readyCheckOnly = true
                any = true
            end
        end
    end
    return any and conditions or nil
end

---Copy the known fields of a decoded custom buff.
---@param data table
---@return CustomBuff?
local function SanitizeCustomBuff(data)
    if type(data) ~= "table" then
        return nil
    end
    local spellID = SanitizeIDList(data.spellID)
    if not spellID then
        return nil
    end

    local showWhenPresent = data.showWhenPresent == true or nil
    local expiration = tonumber(data.expirationThreshold) or 0
    if showWhenPresent or expiration < 0 or expiration > MAX_EXPIRATION then
        expiration = 0
    end

    -- The ID lists are checked before the conversion, which can write one into a macro.
    data.castItemID = SanitizeIDList(data.castItemID)
    data.requireItemID = SanitizeIDList(data.requireItemID)
    BR.Migrations.ConvertCustomBuffItems(data)

    local clickAction = CLICK_ACTIONS[data.clickAction] and data.clickAction or nil
    local itemIDs = SanitizeIDList(data.itemIDs)
    local castSpellID = clickAction == "spell" and PositiveInt(data.castSpellID) or nil
    local castMacro = clickAction == "macro" and BoundedString(data.castMacro, MACRO_LIMIT) or nil
    -- An action with an empty input saves as no action, as the editor does.
    if
        (clickAction == "spell" and not castSpellID)
        or (clickAction == "macro" and not castMacro)
        or (clickAction == "item" and not itemIDs)
    then
        clickAction = nil
    end

    return {
        spellID = spellID,
        name = BoundedString(data.name, NAME_LIMIT),
        overlayText = BoundedString(data.overlayText, OVERLAY_LIMIT),
        class = BR.CLASS_SPEC_OPTIONS[data.class] and data.class or nil,
        requireSpecId = PositiveInt(data.requireSpecId),
        showWhenPresent = showWhenPresent,
        requireSpellKnown = data.requireSpellKnown == true or nil,
        glowMode = GLOW_MODES[data.glowMode] and data.glowMode or nil,
        expirationThreshold = expiration,
        clickAction = clickAction,
        castSpellID = castSpellID,
        castMacro = castMacro,
        itemIDs = itemIDs,
        itemGate = itemIDs and ITEM_GATES[data.itemGate] and data.itemGate or nil,
        itemCooldownCondition = itemIDs and ITEM_COOLDOWNS[data.itemCooldownCondition] and data.itemCooldownCondition
            or nil,
        loadConditions = SanitizeLoadConditions(data.loadConditions),
    }
end

---Serialize one custom buff to a shareable string.
---@param key string
---@return string|nil
---@return string|nil error
local function ExportCustomBuff(key)
    local buffs = BR.profile.customBuffs
    local buff = buffs and buffs[key]
    if not buff then
        return nil, "Unknown custom buff"
    end

    local payload = DeepCopy(buff)
    payload.key = nil

    local result, err = SerializeTable(payload)
    if not result then
        return nil, "Failed to serialize custom buff: " .. tostring(err)
    end
    return CUSTOM_BUFF_PREFIX .. result
end

---Decode a custom-buff string without applying it.
---@param str string
---@return CustomBuff|nil
---@return string|nil error
local function DecodeCustomBuff(str)
    if type(str) ~= "string" then
        return nil, "Invalid import string"
    end
    local data, err = DeserializeTable(str, "custombuff")
    if not data then
        return nil, err
    end
    local buff = SanitizeCustomBuff(data)
    if not buff then
        return nil, "Invalid custom buff data"
    end
    return buff
end

---Add a custom-buff string to the active profile as a new entry.
---@param str string
---@return string|nil key of the created entry
---@return string|nil error
local function ImportCustomBuff(str)
    local buff, err = DecodeCustomBuff(str)
    if not buff then
        return nil, err
    end

    local db = BR.profile
    if not db.customBuffs then
        db.customBuffs = {}
    end

    local key = BR.Helpers.GenerateCustomBuffKey(buff.spellID)
    buff.key = key
    db.customBuffs[key] = buff
    db.enabledBuffs[key] = true

    BR.CustomBuffs.CreateRuntime(buff)
    return key
end

-- ============================================================================
-- PUBLIC API (for external addon integration)
-- ============================================================================

--- PUBLIC API for Wago UI and other external addons. Do not remove or rename.
--- A profileKey other than the active profile exports the raw saved profile.
--- @param profileKey string|nil Profile name to export
--- @return string|nil Settings string with the !BR_C_ prefix, or nil on error
--- @return string|nil Error message
function BuffReminders:Export(profileKey)
    local sourceProfile
    if profileKey and BR.aceDB and profileKey ~= BR.aceDB:GetCurrentProfile() then
        local rawProfile = BR.aceDB.sv and BR.aceDB.sv.profiles and BR.aceDB.sv.profiles[profileKey]
        if rawProfile then
            -- The defaults fill the unset keys, as AceDB does for the active profile.
            local profileDefaults = BR.aceDB.defaults and BR.aceDB.defaults.profile
            if profileDefaults then
                sourceProfile = setmetatable({}, {
                    __index = function(_, k)
                        local v = rawProfile[k]
                        if v ~= nil then
                            return v
                        end
                        return profileDefaults[k]
                    end,
                })
            else
                sourceProfile = rawProfile
            end
        end
        -- An unknown profileKey exports the active profile.
    end

    return ExportSettings(sourceProfile)
end

--- PUBLIC API for Wago UI and other external addons. Do not remove or rename.
--- Accepts the legacy (!BR_) and the compressed (!BR_C_) formats.
--- A profileKey creates or switches to that profile before the import.
--- @param importString string The encoded settings string
--- @param profileKey string|nil Profile name to import into
--- @return boolean success
--- @return string|nil error Error message
function BuffReminders:Import(importString, profileKey)
    if not importString or type(importString) ~= "string" then
        return false, "Invalid import string"
    end

    -- The prefix check runs first, so a malformed or custom-buff string cannot create or switch a profile.
    local _, tag = StripPrefix(importString)
    local spec = tag and TAGS[tag]
    if not spec then
        return false, "Invalid import string (missing prefix)"
    end
    if spec.kind ~= "profile" then
        return false, "Wrong string type: expected profile, got " .. spec.kind
    end

    -- BatchOperation suppresses the refresh of SetProfile, so one refresh runs after the import.
    local importSuccess, importErr
    BR.Profiles.BatchOperation(function()
        -- AceDB:SetProfile creates the profile if it does not exist.
        if profileKey and type(profileKey) == "string" and BR.aceDB then
            BR.aceDB:SetProfile(profileKey)
        end
        importSuccess, importErr = ImportSettings(importString)
    end)

    if not importSuccess then
        return false, importErr
    end
    return true
end

--- PUBLIC API - Decode a profile string without applying it.
--- @param importString string The encoded settings string
--- @return table|nil data Decoded settings, or nil on error
--- @return string|nil error Error message
function BuffReminders:DecodeProfileString(importString)
    if not importString or type(importString) ~= "string" then
        return nil, "Invalid import string"
    end
    return DeserializeTable(importString, "profile")
end

--- PUBLIC API - Export one custom buff of the active profile to a string with
--- the !BR_CB_ prefix.
--- @param key string Custom buff key
--- @return string|nil
--- @return string|nil error
function BuffReminders:ExportCustomBuff(key)
    if type(key) ~= "string" then
        return nil, "Invalid custom buff key"
    end
    return ExportCustomBuff(key)
end

--- PUBLIC API - Add a custom-buff string to the active profile as a new entry.
--- @param importString string
--- @return string|nil key of the created entry
--- @return string|nil error
function BuffReminders:ImportCustomBuff(importString)
    if type(importString) ~= "string" then
        return nil, "Invalid import string"
    end
    return ImportCustomBuff(importString)
end

--- PUBLIC API - Return all existing profile keys in { [key] = true } format.
--- @return table<string, boolean>
function BuffReminders:GetProfileKeys()
    local result = {}
    for _, name in ipairs(BR.Profiles.ListProfiles()) do
        result[name] = true
    end
    return result
end

--- PUBLIC API - Return the key of the active profile.
--- @return string
function BuffReminders:GetCurrentProfileKey()
    return BR.Profiles.GetActiveProfileName()
end

--- PUBLIC API - Switch to an existing or new profile by key.
--- @param profileKey string
function BuffReminders:SetProfile(profileKey)
    if type(profileKey) ~= "string" then
        return
    end
    BR.Profiles.SwitchProfile(profileKey)
end

-- ============================================================================
-- WagoUI Pack API: the method names that the pack expects
-- ============================================================================

function BuffReminders:ExportProfile(profileKey)
    return self:Export(profileKey)
end

function BuffReminders:ImportProfile(profileString, profileKey)
    return self:Import(profileString, profileKey)
end

function BuffReminders:OpenConfig()
    BR.Options.Show()
end

function BuffReminders:CloseConfig()
    BR.Options.Hide()
end

BuffRemindersAPI = BuffReminders

BR.ImportExport = {
    DeepCopy = DeepCopy,
    Export = ExportSettings,
    ExportCustomBuff = ExportCustomBuff,
    ImportCustomBuff = ImportCustomBuff,
    DecodeCustomBuff = DecodeCustomBuff,
}
