local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

---@type ExternalEntry[]
BR.EXTERNALS = {
    { key = "blessingOfProtection", section = "personal", spellIDs = { 1022, 5599, 10278 } }, -- Paladin
    { key = "blessingOfSacrifice", section = "personal", spellIDs = { 6940, 20729 } }, -- Paladin
    { key = "divineIntervention", section = "personal", spellIDs = { 19753 } }, -- Paladin
    { key = "fearWard", section = "personal", spellIDs = { 6346 } }, -- Priest

    { key = "innervate", section = "boosts", spellIDs = { 29166 } }, -- Druid
    -- The totem pulses a party aura that re-lands each time the player re-enters its range.
    { key = "manaTide", section = "boosts", spellIDs = { 16191, 17355, 17360, 1325257 }, soundThrottle = 5 }, -- Shaman
    { key = "powerInfusion", section = "boosts", spellIDs = { 10060 } }, -- Priest

    { key = "blessingOfFreedom", section = "movement", spellIDs = { 1044 } }, -- Paladin
}
