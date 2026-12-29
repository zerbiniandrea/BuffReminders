local _, ns = ...
---@class BR
local BR = ns

-- The saved settings of the aura tracker scopes: the appearance reads, the tracked entries
-- with the player's own entries, and the sounds of the externals.

---True while the player tracks at least one entry of the scope. The entry set is the
---switch: nothing ticked means nothing to draw and nothing to play.
---@param scope AuraTrackerScope
---@return boolean
function BR.IsTrackerEnabled(scope)
    return next(BR.profile[scope].entries) ~= nil
end

-- The text sizes are absent on purpose: `defaults` has no text of a tracked aura.
local INHERITED_KEYS = {
    iconSize = true,
    squareIcon = true,
    iconWidth = true,
    iconZoom = true,
    borderSize = true,
    iconAlpha = true,
}

---True when the options cascade treats the key as inherited from the global defaults.
---@param key string
---@return boolean
function BR.IsTrackerInheritedKey(key)
    return INHERITED_KEYS[key] == true
end

---Effective value for one setting of a scope: its own value, else the global default.
---The tracker counterpart of BR.Config.GetCategorySetting.
---@param scope AuraTrackerScope
---@param key string
---@return any
function BR.GetTrackerSetting(scope, key)
    local value = BR.profile[scope][key]
    if value ~= nil then
        return value
    end
    return BR.Config.GetScopeSetting(nil, key)
end

---Sound value for one entry: its own override, or the page sound while it inherits.
---`defaultSound = false` marks an entry that re-applies too often for the shared
---sound, so it stays silent until the player overrides it.
---@param entry TrackerEntry
---@return string
function BR.GetExternalEntrySound(entry)
    local settings = BR.profile.externals
    local value = settings.sounds[entry.key]
    if value ~= nil then
        return value
    end
    if entry.defaultSound == false then
        return BR.Sounds.NO_SOUND
    end
    return settings.sound
end

---True while an entry carries its own sound instead of inheriting the shared one.
---@param key string
---@return boolean
function BR.IsExternalSoundOverridden(key)
    return BR.profile.externals.sounds[key] ~= nil
end

-- ============================================================================
-- THE PLAYER'S OWN ENTRIES
-- ============================================================================
-- Stored under externals.custom. These entries share the `entries` and `sounds`
-- tables with the curated set, so a key must never collide with a curated one.

local tsort = table.sort
local type = type

BR.TRACKER_MAX_STACKS = 20

---The stack count from which the icon of a custom entry shows.
---@param def TrackerCustomEntry
---@return number? minStacks nil while the icon shows at any count
function BR.GetTrackerMinStacks(def)
    local minStacks = def.minStacks
    -- An imported profile can hold any value, and the engine throws on a bad one.
    if type(minStacks) ~= "number" or not (minStacks >= 2 and minStacks <= BR.TRACKER_MAX_STACKS) then
        return nil
    end
    return math.floor(minStacks)
end

---Every entry of the scope: the curated list first, then the player's own, sorted by label.
---Consumers walk this list, never BR.EXTERNALS, which lacks the player's own entries.
---@param scope AuraTrackerScope
---@return TrackerEntry[]
function BR.GetTrackerEntries(scope)
    local curated = BR.AURA_TRACKER_SCOPES[scope].curated
    local custom = BR.profile[scope].custom
    if next(custom) == nil then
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
                minStacks = BR.GetTrackerMinStacks(def),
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
    local tracked = BR.profile.externals.entries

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
    if not BR.profile.externals.entries[entry.key] then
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
