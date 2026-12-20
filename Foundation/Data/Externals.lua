local _, ns = ...
---@class BR
local BR = ns

-- The scopes of the aura trackers, their display sections, and the label of an entry. The
-- client data files hold the curated externals.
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

local tconcat = table.concat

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
