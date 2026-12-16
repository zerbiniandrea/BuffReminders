local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

---@alias WarlockDemonKey "imp"|"voidwalker"|"felhunter"|"succubus"|"incubus"|"sayaad"|"felguard"
---@alias SacrificeDemonKey WarlockDemonKey|"none"

---@class WarlockDemon: PetLabel
---@field key WarlockDemonKey
---@field spellID number
---@field families table<number, true> UnitCreatureFamily IDs of the pet. A cosmetic reskin reports its own family.

-- The demons that a warlock summons, by the key that the warlockDemons rows save. Each client
-- offers its own subset of them. No row offers Felguard.
---@type table<WarlockDemonKey, WarlockDemon>
BR.WarlockDemons = {
    imp = { spellID = 688, key = "imp", label = L["Pet.Imp"], families = { [23] = true, [100] = true } },
    voidwalker = {
        spellID = 697,
        key = "voidwalker",
        label = L["Pet.Voidwalker"],
        families = { [16] = true, [101] = true },
    },
    felhunter = {
        spellID = 691,
        key = "felhunter",
        label = L["Pet.Felhunter"],
        families = { [15] = true, [103] = true },
    },
    succubus = { spellID = 712, key = "succubus", label = L["Pet.Succubus"], families = { [17] = true } },
    incubus = { spellID = 713, key = "incubus", label = L["Pet.Incubus"], families = { [302] = true } },
    sayaad = {
        spellID = 366222,
        key = "sayaad",
        label = L["Pet.Sayaad"],
        families = { [17] = true, [102] = true, [302] = true },
    },
    felguard = {
        spellID = 30146,
        key = "felguard",
        label = L["Pet.Felguard"],
        families = { [29] = true, [104] = true },
    },
}

-- The choice of the warlockSacrificeDemons rows that keeps the demon out. Icon: ReadyCheck-NotReady.
---@type ContentGridChoice
BR.NoSacrificeChoice = { key = "none", label = L["BuffPanel.SacrificeDemon.None"], icon = 136813 }
