local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

---@alias WarlockDemonKey "imp"|"voidwalker"|"felhunter"|"succubus"|"incubus"|"sayaad"|"felguard"
---@alias SacrificeDemonKey WarlockDemonKey|"none"

---@class WarlockDemon: PetLabel, PickChoice
---@field key WarlockDemonKey
---@field spellID number
---@field families table<number, true> UnitCreatureFamily IDs of the pet. A cosmetic reskin reports its own family.

-- The demons that a warlock summons, by the key that the grid rows save.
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

for _, demon in pairs(BR.WarlockDemons) do
    demon.iconSpellID = demon.spellID
end

-- The demons that the grids offer, in grid order.
---@type WarlockDemon[]
BR.WarlockDemonChoices = BR.ByClient({
    retail = {
        BR.WarlockDemons.imp,
        BR.WarlockDemons.voidwalker,
        BR.WarlockDemons.felhunter,
        BR.WarlockDemons.sayaad,
    },
    forever = {
        BR.WarlockDemons.imp,
        BR.WarlockDemons.voidwalker,
        BR.WarlockDemons.succubus,
        BR.WarlockDemons.incubus,
        BR.WarlockDemons.felhunter,
    },
})

-- The choice of the warlockSacrificeDemons rows that keeps the demon out. Icon: ReadyCheck-NotReady.
---@type PickChoice
BR.NoSacrificeChoice = { key = "none", label = L["BuffPanel.SacrificeDemon.None"], icon = 136813 }
