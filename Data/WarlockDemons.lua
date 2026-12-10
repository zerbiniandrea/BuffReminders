local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

---@alias WarlockDemonKey "imp"|"voidwalker"|"felhunter"|"succubus"|"incubus"|"sayaad"|"felguard"

---@class WarlockDemon: PetLabel
---@field key WarlockDemonKey
---@field spellID number
---@field families table<number, true> UnitCreatureFamily IDs of the pet. A cosmetic reskin reports its own family.

-- The demons that a warlock summons, by the key that the warlockDemons rows save. Each client
-- offers its own subset of them. No row offers Felguard.
---@type table<WarlockDemonKey, WarlockDemon>
BR.WarlockDemons = {
    imp = { spellID = 688, key = "imp", label = L["Label.Imp"], families = { [23] = true, [100] = true } },
    voidwalker = {
        spellID = 697,
        key = "voidwalker",
        label = L["Label.Voidwalker"],
        families = { [16] = true, [101] = true },
    },
    felhunter = {
        spellID = 691,
        key = "felhunter",
        label = L["Label.Felhunter"],
        families = { [15] = true, [103] = true },
    },
    succubus = { spellID = 712, key = "succubus", label = L["Label.Succubus"], families = { [17] = true } },
    incubus = { spellID = 713, key = "incubus", label = L["Label.Incubus"], families = { [302] = true } },
    sayaad = {
        spellID = 366222,
        key = "sayaad",
        label = L["Label.Sayaad"],
        families = { [17] = true, [102] = true, [302] = true },
    },
    felguard = {
        spellID = 30146,
        key = "felguard",
        label = L["Label.Felguard"],
        families = { [29] = true, [104] = true },
    },
}
