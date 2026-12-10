local _, ns = ...
---@class BR
local BR = ns

-- The scopes of the aura trackers and the accessors of each scope: settings, entries,
-- labels and sounds. The client data files hold the curated externals. Consumers walk
-- BR.GetTrackerEntries, never BR.EXTERNALS, because only the accessor adds the player's
-- own entries.
--
-- Every entry is a helpful aura on the player, because the client permits a spell ID
-- filter only for helpful buffs on assistable units. A harmful aura cannot be tracked.
--
-- An entry is named after its first spell, so the label is the client's own.

---Display groupings, in the order the options page renders them.
---@type { key: ExternalSection, titleKey: string }[]
BR.EXTERNAL_SECTIONS = {
    { key = "personal", titleKey = "Externals.PersonalDefensives" },
    { key = "groupDefensives", titleKey = "Externals.GroupDefensives" },
    { key = "minorGroupDefensives", titleKey = "Externals.MinorGroupDefensives" },
    { key = "boosts", titleKey = "Externals.Boosts" },
    { key = "movement", titleKey = "Externals.Movement" },
    { key = "aggro", titleKey = "Externals.Aggro" },
    { key = "augmentation", titleKey = "Externals.Augmentation" },
}

---A tracker display and the profile table that holds its settings.
---@alias AuraTrackerScope "externals"|"combatBuffs"

---@class AuraTrackerScopeInfo
---@field curated TrackerEntry[] The entries the addon ships for the scope
---@field sounds boolean The entries play a sound when their aura lands

---In display order.
---@type AuraTrackerScope[]
BR.AURA_TRACKER_SCOPE_ORDER = { "externals", "combatBuffs" }

---@type table<AuraTrackerScope, AuraTrackerScopeInfo>
BR.AURA_TRACKER_SCOPES = {
    externals = { curated = BR.EXTERNALS, sounds = true },
    combatBuffs = { curated = {}, sounds = false },
}

---The live settings table of a scope, or the defaults before the profile loads. Every
---consumer reads it here, so the engine and the options pages share one fallback.
---@param scope AuraTrackerScope
---@return TrackerSettings
function BR.GetTrackerSettings(scope)
    return BR.profile and BR.profile[scope] or BR.defaults[scope]
end

---The settings of the externals scope, the only scope with sounds.
---@return ExternalsSettings
function BR.GetExternalSettings()
    return BR.GetTrackerSettings("externals") --[[@as ExternalsSettings]]
end

---True while the player tracks at least one entry of the scope. The entry set is the
---switch: nothing ticked means nothing to draw and nothing to play.
---@param scope AuraTrackerScope
---@return boolean
function BR.IsTrackerEnabled(scope)
    local entries = BR.GetTrackerSettings(scope).entries
    return entries ~= nil and next(entries) ~= nil
end

local tconcat = table.concat

-- Appearance keys that follow the global `defaults` table where the scope stores no value.
-- durationSize is absent on purpose: `defaults` has no countdown text.
local INHERITED_KEYS = {
    iconSize = true,
    squareIcon = true,
    iconWidth = true,
    iconZoom = true,
    borderSize = true,
    iconAlpha = true,
    spacing = true,
}

---True when a scope value of the key falls back to the global default.
---@param key string
---@return boolean
function BR.IsTrackerInheritedKey(key)
    return INHERITED_KEYS[key] == true
end

---Effective value for one setting of a scope, with inheritance from the global
---defaults. The tracker counterpart of BR.Config.GetCategorySetting.
---@param scope AuraTrackerScope
---@param key string
---@return any
function BR.GetTrackerSetting(scope, key)
    local value = BR.GetTrackerSettings(scope)[key]
    if value ~= nil or not INHERITED_KEYS[key] then
        return value
    end
    return BR.GetTrackerInheritedSetting(key)
end

---The value of an inherited key for a scope that stores none.
---@param key string
---@return any
function BR.GetTrackerInheritedSetting(key)
    local defaults = BR.profile.defaults
    if key == "spacing" then
        -- A negative gap overlaps reminder icons. A tracker container gets no overlap.
        return math.max(0, defaults.spacing)
    end
    return defaults[key]
end

---Sound value for one entry: its own override, or the page sound while it inherits.
---`defaultSound = false` marks an entry that re-applies too often for the shared
---sound, so it stays silent until the player overrides it.
---@param entry TrackerEntry
---@return string|nil
function BR.GetExternalEntrySound(entry)
    local settings = BR.GetExternalSettings()
    local sounds = settings.sounds
    local value = sounds and sounds[entry.key]
    if value ~= nil then
        return value
    end
    if entry.defaultSound == false then
        return nil
    end
    return settings.sound
end

---True while an entry carries its own sound instead of inheriting the shared one.
---@param key string
---@return boolean
function BR.IsExternalSoundOverridden(key)
    local sounds = BR.GetExternalSettings().sounds
    return sounds ~= nil and sounds[key] ~= nil
end

---@param entry TrackerEntry|TrackerCustomEntry
---@return string
function BR.GetTrackerLabel(entry)
    if entry.name then
        return entry.name
    end
    local ids = entry.labelSpellIDs
    if ids then
        local names = {}
        for i = 1, #ids do
            names[i] = BR.GetSpellName(ids[i]) or tostring(ids[i])
        end
        return tconcat(names, "/")
    end
    local spellID = entry.labelSpellID or entry.spellIDs[1]
    return BR.GetSpellName(spellID) or tostring(spellID)
end

-- ============================================================================
-- THE PLAYER'S OWN ENTRIES
-- ============================================================================
-- Stored under externals.custom. These entries share the `entries` and `sounds`
-- tables with the curated set, so a key must never collide with a curated one.

---@class TrackerCustomEntry
---@field spellIDs number[]
---@field name? string
---@field labelSpellID? number

local tsort = table.sort
local type = type

---Every entry of the scope: the curated list first, then the player's own,
---sorted by label.
---@param scope AuraTrackerScope
---@return TrackerEntry[]
function BR.GetTrackerEntries(scope)
    local curated = BR.AURA_TRACKER_SCOPES[scope].curated
    local custom = BR.GetTrackerSettings(scope).custom
    if not custom or next(custom) == nil then
        return curated
    end

    local own = {}
    for key, def in pairs(custom) do
        -- A hand-edited SavedVariables file reaches this table too, so an entry
        -- without a usable spell ID is dropped rather than handed to the engine.
        if type(def) == "table" and type(def.spellIDs) == "table" and type(def.spellIDs[1]) == "number" then
            own[#own + 1] = {
                key = key,
                spellIDs = def.spellIDs,
                name = def.name,
                labelSpellID = def.labelSpellID,
                custom = true,
            }
        end
    end
    tsort(own, function(a, b)
        return BR.GetTrackerLabel(a) < BR.GetTrackerLabel(b)
    end)

    local merged = {}
    for _, entry in ipairs(curated) do
        merged[#merged + 1] = entry
    end
    for _, entry in ipairs(own) do
        merged[#merged + 1] = entry
    end
    return merged
end

---A key for a new custom entry. The prefix keeps it clear of every curated key,
---and the timestamp keeps it stable across an edit that changes the spell IDs, so
---the entry keeps its tracked state and its sound override.
---@param spellID number
---@return string
function BR.NewTrackerKey(spellID)
    return "ext_" .. spellID .. "_" .. time()
end

---The first entry of the scope other than `exceptKey` that already lists this spell ID.
---@param scope AuraTrackerScope
---@param spellID number
---@param exceptKey string?
---@return TrackerEntry?
function BR.FindTrackerEntryBySpellID(scope, spellID, exceptKey)
    for _, entry in ipairs(BR.GetTrackerEntries(scope)) do
        if entry.key ~= exceptKey then
            for _, id in ipairs(entry.spellIDs) do
                if id == spellID then
                    return entry
                end
            end
        end
    end
    return nil
end

---@class ExternalSoundClaim
---@field sound string|number A file path or a file ID
---@field spellIDs number[] The IDs this entry owns
---@field throttle? number

---Which tracked entry plays the sound of each spell ID. Two handles on one ID play
---the sound twice, so an entry whose sound resolves claims its IDs, and the earlier
---entry keeps a shared ID. An entry plays on the IDs that it owns.
---@return table<string, ExternalSoundClaim> claims By entry key, only for the entries that play
---@return table<number, TrackerEntry> owners By spell ID
function BR.GetExternalSoundClaims()
    local claims, owners = {}, {}
    local tracked = BR.GetExternalSettings().entries

    for _, entry in ipairs(BR.GetTrackerEntries("externals")) do
        if tracked[entry.key] then
            local sound = BR.Sounds.Resolve(BR.GetExternalEntrySound(entry))
            if sound then
                local owned = {}
                for _, spellID in ipairs(entry.spellIDs) do
                    if not owners[spellID] then
                        owners[spellID] = entry
                        owned[#owned + 1] = spellID
                    end
                end
                if owned[1] then
                    claims[entry.key] = { sound = sound, spellIDs = owned, throttle = entry.soundThrottle }
                end
            end
        end
    end

    return claims, owners
end

---The entry that takes the sound of this entry, or nil while this entry keeps its own.
---An entry loses its alert only when earlier entries own every one of its IDs.
---@param entry TrackerEntry
---@return TrackerEntry?
function BR.FindExternalSoundOwner(entry)
    if not BR.GetExternalSettings().entries[entry.key] then
        return nil
    end

    -- A later entry owns the IDs of an entry that plays nothing, but it takes no sound from it.
    local earlier = {}
    for _, other in ipairs(BR.GetTrackerEntries("externals")) do
        if other.key == entry.key then
            break
        end
        earlier[other.key] = true
    end

    local _, owners = BR.GetExternalSoundClaims()
    local owner
    for _, id in ipairs(entry.spellIDs) do
        local claimant = owners[id]
        if not claimant or not earlier[claimant.key] then
            return nil
        end
        owner = owner or claimant
    end
    return owner
end
