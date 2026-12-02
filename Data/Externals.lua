local _, ns = ...
---@class BR
local BR = ns

-- The scopes of the aura trackers, the curated externals, and the accessors of each
-- scope: settings, entries, labels and sounds. Loads before Display and Options, so both
-- can alias the accessors at file scope. Consumers walk BR.GetTrackerEntries, never
-- BR.EXTERNALS, because only the accessor adds the player's own entries.
--
-- Every entry is a helpful aura on the player, because the client permits a spell ID
-- filter only for helpful buffs on assistable units. A harmful aura cannot be tracked.
--
-- An entry is named after its first spell, so the label is the client's own.

---@class ExternalEntry
---@field key string
---@field spellIDs number[]
---@field section? string Options heading. A player's own entry has none
---@field labelSpellID? number Names the entry after the granting ability, when the aura's own name misleads
---@field labelSpellIDs? number[] Joins several names, for an effect the game names once per faction
---@field name? string The player's own label
---@field defaultSound? false
---@field soundThrottle? number Seconds before the same spell ID plays again. AddAuraSound refuses a value above 5
---@field custom? true

---Display groupings, in the order the options page renders them.
BR.EXTERNAL_SECTIONS = {
    { key = "personal", titleKey = "Externals.PersonalDefensives" },
    { key = "groupDefensives", titleKey = "Externals.GroupDefensives" },
    { key = "minorGroupDefensives", titleKey = "Externals.MinorGroupDefensives" },
    { key = "boosts", titleKey = "Externals.Boosts" },
    { key = "movement", titleKey = "Externals.Movement" },
    { key = "aggro", titleKey = "Externals.Aggro" },
    { key = "augmentation", titleKey = "Externals.Augmentation" },
}

-- Within a section, entries are ordered by their English name: the options page
-- renders them in this order, so the list reads alphabetically with no sort.
---@type ExternalEntry[]
BR.EXTERNALS = {
    { key = "blessingOfProtection", section = "personal", spellIDs = { 1022 } }, -- Paladin
    { key = "blessingOfSacrifice", section = "personal", spellIDs = { 6940 } }, -- Paladin
    { key = "blessingOfSpellwarding", section = "personal", spellIDs = { 204018 } }, -- Paladin
    { key = "guardianSpirit", section = "personal", spellIDs = { 47788 } }, -- Priest
    { key = "intervene", section = "personal", spellIDs = { 147833 } }, -- Warrior
    { key = "ironbark", section = "personal", spellIDs = { 102342 } }, -- Druid
    { key = "lifeCocoon", section = "personal", spellIDs = { 116849 } }, -- Monk
    { key = "painSuppression", section = "personal", spellIDs = { 33206 } }, -- Priest
    { key = "timeDilation", section = "personal", spellIDs = { 357170 } }, -- Evoker

    -- A zone aura re-lands each time the player re-enters the zone, hence the throttle.
    { key = "antiMagicZone", section = "groupDefensives", spellIDs = { 145629 }, soundThrottle = 5 }, -- Death Knight
    { key = "darkness", section = "groupDefensives", spellIDs = { 209426 }, soundThrottle = 5 }, -- Demon Hunter
    { key = "powerWordBarrier", section = "groupDefensives", spellIDs = { 81782 }, soundThrottle = 5 }, -- Priest
    { key = "rallyingCry", section = "groupDefensives", spellIDs = { 97463 } }, -- Warrior
    { key = "spiritLinkTotem", section = "groupDefensives", spellIDs = { 325174 }, soundThrottle = 5 }, -- Shaman

    {
        key = "massBarrier", -- Mage
        section = "minorGroupDefensives",
        labelSpellID = 414660,
        spellIDs = {
            414661, -- Ice Barrier
            414662, -- Blazing Barrier
            414663, -- Prismatic Barrier
        },
    },
    { key = "zephyr", section = "minorGroupDefensives", spellIDs = { 374227 } }, -- Evoker

    {
        key = "blessingOfSeasons", -- Paladin
        defaultSound = false,
        section = "boosts",
        labelSpellID = 395355,
        spellIDs = {
            388007, -- Blessing of Summer
            388010, -- Blessing of Autumn
            388011, -- Blessing of Winter
            388013, -- Blessing of Spring
        },
    },
    {
        key = "bloodlust", -- Shaman + the cross-class variants
        section = "boosts",
        soundThrottle = 5,
        labelSpellIDs = { 2825, 32182 },
        spellIDs = {
            2825, -- Bloodlust
            32182, -- Heroism
            80353, -- Time Warp
            90355, -- Ancient Hysteria
            264667, -- Primal Rage
            390386, -- Fury of the Aspects
            466904, -- Harrier's Cry
        },
    },
    { key = "innervate", section = "boosts", spellIDs = { 29166 } }, -- Druid
    { key = "powerInfusion", section = "boosts", spellIDs = { 10060 } }, -- Priest

    { key = "blessingOfFreedom", section = "movement", spellIDs = { 1044 } }, -- Paladin
    { key = "piercingHowl", section = "movement", spellIDs = { 1244157 } }, -- Warrior
    { key = "spatialParadox", section = "movement", spellIDs = { 406789 } }, -- Evoker
    { key = "stampedingRoar", section = "movement", spellIDs = { 106898, 77761, 77764 } }, -- Druid
    { key = "tigersLust", section = "movement", spellIDs = { 116841 } }, -- Monk
    {
        key = "timeSpiral", -- Evoker
        section = "movement",
        spellIDs = {
            375234, -- Time Spiral itself. The rest are its movement buffs for each class.
            375226,
            375229,
            375230,
            375238,
            375240,
            375252,
            375253,
            375254,
            375255,
            375256,
            375257,
            375258,
        },
    },
    { key = "windRushTotem", section = "movement", spellIDs = { 192082 }, defaultSound = false }, -- Shaman

    { key = "misdirection", section = "aggro", spellIDs = { 34477 }, defaultSound = false }, -- Hunter
    { key = "tricksOfTheTrade", section = "aggro", spellIDs = { 57934 }, defaultSound = false }, -- Rogue

    { key = "blisteringScales", section = "augmentation", spellIDs = { 360827 }, defaultSound = false }, -- Evoker
    { key = "ebonMight", section = "augmentation", spellIDs = { 395152, 395296 }, defaultSound = false }, -- Evoker
    { key = "prescience", section = "augmentation", spellIDs = { 410089 }, defaultSound = false }, -- Evoker
}

---A tracker display and the profile table that holds its settings.
---@alias AuraTrackerScope "externals"|"combatBuffs"

---@class AuraTrackerScopeInfo
---@field curated ExternalEntry[] The entries the addon ships for the scope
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

-- Appearance keys that follow the global `defaults` table while the
-- useCustomAppearance of the scope is off. durationSize and growDirection are
-- absent on purpose: `defaults` has no countdown text, and its growDirection
-- allows CENTER, which the flow layout has no value for.
local INHERITED_KEYS = {
    iconSize = true,
    iconWidth = true,
    iconZoom = true,
    borderSize = true,
    iconAlpha = true,
    spacing = true,
}

---Effective value for one setting of a scope, with inheritance from the global
---defaults. The tracker counterpart of BR.Config.GetCategorySetting.
---@param scope AuraTrackerScope
---@param key string
---@return any
function BR.GetTrackerSetting(scope, key)
    local settings = BR.GetTrackerSettings(scope)
    if not INHERITED_KEYS[key] or settings.useCustomAppearance then
        return settings[key]
    end
    local defaults = BR.profile and BR.profile.defaults or BR.defaults.defaults
    if key == "spacing" then
        -- A negative gap overlaps reminder icons. A tracker container gets no overlap.
        return math.max(0, defaults.spacing or 0)
    end
    return defaults[key]
end

---Sound value for one entry: its own override, or the page sound while it inherits.
---`defaultSound = false` marks an entry that re-applies too often for the shared
---sound, so it stays silent until the player overrides it.
---@param entry ExternalEntry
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

---@param entry ExternalEntry|ExternalCustomEntry
---@return string
function BR.GetExternalLabel(entry)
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

---@class ExternalCustomEntry
---@field spellIDs number[]
---@field name? string
---@field labelSpellID? number

local tsort = table.sort
local type = type

---Every entry of the scope: the curated list first, then the player's own,
---sorted by label.
---@param scope AuraTrackerScope
---@return ExternalEntry[]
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
        return BR.GetExternalLabel(a) < BR.GetExternalLabel(b)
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
function BR.NewExternalKey(spellID)
    return "ext_" .. spellID .. "_" .. time()
end

---The first entry of the scope other than `exceptKey` that already lists this spell ID.
---@param scope AuraTrackerScope
---@param spellID number
---@param exceptKey string?
---@return ExternalEntry?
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

---The entry that takes this entry's sound, or nil while this entry keeps its own.
---Mirrors the first-wins rule in Display/AuraSounds.lua: an earlier tracked entry
---with a sound claims every spell ID it lists, and an entry loses its alert only
---when every one of its IDs is claimed.
---@param entry ExternalEntry
---@return ExternalEntry?
function BR.FindExternalSoundOwner(entry)
    local tracked = BR.GetExternalSettings().entries
    if not tracked or not tracked[entry.key] then
        return nil
    end

    local all = BR.GetTrackerEntries("externals")
    local owner
    for _, id in ipairs(entry.spellIDs) do
        local claimant
        for _, other in ipairs(all) do
            if other.key == entry.key then
                break
            end
            if tracked[other.key] and BR.GetExternalEntrySound(other) then
                for _, otherID in ipairs(other.spellIDs) do
                    if otherID == id then
                        claimant = other
                        break
                    end
                end
            end
            if claimant then
                break
            end
        end
        if not claimant then
            return nil
        end
        owner = owner or claimant
    end
    return owner
end
