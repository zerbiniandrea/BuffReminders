local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Warlock demon setup reminder: the next step of the Demonic Sacrifice and Soul Link
-- setup, and the click that performs it.

local L = BR.L
local DEMONS = BR.WarlockDemons
local SOUL_LINK = 19028
-- Demonic Pact keeps the sacrifice buff through the summon of a different demon.
local DEMONIC_PACT = 425464

---@return boolean
local function KnowsDemonicPact()
    local IsKnown = BR.GameContext.Spells.IsKnown
    return IsKnown(SOUL_LINK) and IsKnown(DEMONIC_PACT)
end

-- Demonic Sacrifice and its buffs: Burning Shadow, Fel Stamina, Touch of Fire, Fel Energy.
---@type PetSacrifice
local DEMONIC_SACRIFICE = {
    spellID = 18788,
    auraIDs = { 18789, 18790, 18791, 18792 },
    keepsPet = function()
        -- Soul Link needs a live demon, so without Demonic Pact it excludes the sacrifice.
        local IsKnown = BR.GameContext.Spells.IsKnown
        if IsKnown(SOUL_LINK) and not IsKnown(DEMONIC_PACT) then
            return true
        end
        return BR.profile.defaults.warlockSacrificeDemons[BR.ContentGrids.TalentGroupRow()].none == true
    end,
}

local SOUL_LINK_AURA = 25228
local SETUP = {
    -- Sacrifice buff -> summon spells of the demons that give it.
    ---@type table<number, table<number, true>>
    sacrificedDemon = {
        [18789] = { [688] = true },
        [18790] = { [691] = true },
        [18791] = { [712] = true, [713] = true },
        [18792] = { [697] = true },
    },
    soulLinkDemons = { DEMONS.imp, DEMONS.voidwalker, DEMONS.felhunter, DEMONS.succubus, DEMONS.incubus },
    -- The sacrifice buffs come first, so that the expiration check reads the timed buff.
    auras = {},
}
for _, id in ipairs(DEMONIC_SACRIFICE.auraIDs) do
    table.insert(SETUP.auras, id)
end
table.insert(SETUP.auras, SOUL_LINK_AURA)

---@param familyID number
---@return boolean
local function IsSoulLinkFamily(familyID)
    for _, demon in ipairs(SETUP.soulLinkDemons) do
        if demon.families[familyID] then
            return true
        end
    end
    return false
end

---Summon spells that can have given the sacrifice buff, nil without a sacrifice buff.
---@return table<number, true>?
local function SacrificedDemon()
    for auraID, summonIDs in pairs(SETUP.sacrificedDemon) do
        if BR.Auras.FindPlayer(auraID) then
            return summonIDs
        end
    end
    return nil
end

---@alias DemonSetupStep "sacrifice"|"summon"|"link"

---Next step of the sacrifice and Soul Link setup, nil when the setup is complete or does not apply.
---@return DemonSetupStep?
local function DemonSetupStep()
    local link = BR.GameContext.Spells.IsKnown(SOUL_LINK)
    local keep = DEMONIC_SACRIFICE.keepsPet()
    local pact = link and not keep
    local sacrificed = SacrificedDemon()
    if not keep and not sacrificed then
        return "sacrifice"
    end
    if not link then
        return nil
    end
    local pets = BR.GameContext.Pets
    local familyID = pets.GetPetFamily()
    if pets.Exists() and familyID == nil then
        return nil
    end
    if not familyID or not pets.IsAlive() then
        -- Without Demonic Pact, the missing-demon reminder covers this state.
        return pact and "summon" or nil
    end
    if IsSoulLinkFamily(familyID) and not BR.Auras.FindPlayer(SOUL_LINK_AURA) then
        return "link"
    end
    return nil
end

---Whether the current demon is out to be sacrificed, not to stay out.
---@return boolean
local function IsSacrificeFodderOut()
    return BR.Config.IsBuffEnabled("demonicSacrifice")
        and BR.GameContext.Spells.IsKnown(DEMONIC_SACRIFICE.spellID)
        and DemonSetupStep() == "sacrifice"
end

---@type PickGrid
local SACRIFICE_GRID = {
    setting = "warlockSacrificeDemons",
    hint = L["BuffPanel.SacrificeDemon.Hint"],
    choices = { BR.NoSacrificeChoice },
    rows = "talentGroup",
    pick = "exactlyOne",
}
for i, demon in ipairs(BR.WarlockDemonChoices) do
    table.insert(SACRIFICE_GRID.choices, i, demon)
end

---Known demon of the first choice that a grid row allows.
---@param allowed table<SacrificeDemonKey, boolean>
---@param skip table<number, true>? Summon spells to pass over
---@return PetAction?
---@return WarlockDemon?
local function GridDemonAction(allowed, skip)
    local actions = BR.PetSummons.GetPetActions("WARLOCK")
    if not actions then
        return nil
    end
    for _, demon in ipairs(BR.WarlockDemonChoices) do
        if not (skip and skip[demon.spellID]) and allowed[demon.key] then
            for _, action in ipairs(actions) do
                if action.spellID == demon.spellID then
                    return action, demon
                end
            end
        end
    end
    return nil
end

---First known demon outside the given summon spells.
---@param skip table<number, true>
---@return PetAction?
local function OtherDemonAction(skip)
    for _, action in ipairs(BR.PetSummons.GetPetActions("WARLOCK") or {}) do
        if not skip[action.spellID] then
            return action
        end
    end
    return nil
end

---Demon to summon after a Demonic Pact sacrifice. A summon of the sacrificed demon cancels the buff.
---@return PetAction?
local function PactSummonAction()
    local sacrificed = SacrificedDemon()
    local desired = BR.PetSummons.GetDesiredWarlockDemon()
    if desired and not (sacrificed and sacrificed[desired.spellID]) then
        return desired
    end
    return GridDemonAction(BR.profile.defaults.warlockDemons[BR.ContentGrids.ContentRow()], sacrificed)
        or OtherDemonAction(sacrificed or {})
end

---Demon that the sacrifice click summons when no demon is out and the talent group row is empty.
---@return PetAction?
local function FallbackSacrificeDemon()
    local actions = BR.PetSummons.GetPetActions("WARLOCK")
    local desired = BR.PetSummons.GetDesiredWarlockDemon() or (actions and actions[1])
    -- With Demonic Pact, the preferred demon is the one that stays out after the sacrifice.
    if desired and KnowsDemonicPact() then
        return OtherDemonAction({ [desired.spellID] = true }) or desired
    end
    return desired
end

local DEMON_SETUP_TEXT = {
    sacrifice = L["Overlay.NoSacrifice"],
    summon = L["Overlay.NoPet"],
    link = L["Overlay.NoLink"],
}

-- The sacrifice needs a demon out. If the talent group picks a demon and another one is out,
-- the click summons the picked demon first.
---@return string? macrotext
---@return number? spellID Spell that the macro casts now
local function SacrificeClick()
    local sacrificeID = DEMONIC_SACRIFICE.spellID
    local sacrifice = BR.GetSpellName(sacrificeID)
    if not sacrifice then
        return nil
    end
    local pets = BR.GameContext.Pets
    local demon, pickedDemon =
        GridDemonAction(BR.profile.defaults.warlockSacrificeDemons[BR.ContentGrids.TalentGroupRow()])
    if demon and pickedDemon then
        local familyID = pets.GetPetFamily()
        if familyID and pickedDemon.families[familyID] and pets.IsAlive() then
            return "/cast " .. sacrifice, sacrificeID
        end
        if familyID or not pets.Exists() then
            return "/cast " .. demon.spellName, demon.spellID
        end
    else
        demon = FallbackSacrificeDemon()
    end
    if not demon then
        return "/cast " .. sacrifice, sacrificeID
    end
    return "/cast [nopet] " .. demon.spellName .. "; " .. sacrifice, pets.Exists() and sacrificeID or demon.spellID
end

---@return string? macrotext
---@return number? spellID Spell that the macro casts now
local function DemonSetupClick()
    local step = DemonSetupStep()
    if step == "link" then
        local name = BR.GetSpellName(SOUL_LINK)
        return name and ("/cast " .. name), SOUL_LINK
    end
    if step == "summon" then
        local demon = PactSummonAction()
        if not demon then
            return nil
        end
        return "/cast " .. demon.spellName, demon.spellID
    end
    return SacrificeClick()
end

---@return string?
local function DemonSetupMacro()
    return (DemonSetupClick())
end

---@return TooltipSubjectKind? kind
---@return number? id
local function DemonSetupSubject()
    local _, spellID = DemonSetupClick()
    return spellID and "spell", spellID
end

---@return string
local function DemonSetupOverlayText()
    return DEMON_SETUP_TEXT[DemonSetupStep() or "sacrifice"]
end

---@return number?
local function DemonSetupIcon()
    local step = DemonSetupStep()
    if step == "summon" then
        local demon = PactSummonAction()
        return demon and demon.icon
    end
    return BR.Icons.GetBuffTexture(step == "link" and SOUL_LINK or DEMONIC_SACRIFICE.spellID)
end

---@class DemonSetupLogic
BR.BuffLogic.DemonSetup = {
    SETUP_AURAS = SETUP.auras,
    SACRIFICE_GRID = SACRIFICE_GRID,
    DEMONIC_SACRIFICE = DEMONIC_SACRIFICE,
    SOUL_LINK = SOUL_LINK,
    DemonSetupOverlayText = DemonSetupOverlayText,
    DemonSetupIcon = DemonSetupIcon,
    DemonSetupStep = DemonSetupStep,
    DemonSetupMacro = DemonSetupMacro,
    DemonSetupSubject = DemonSetupSubject,
    IsSacrificeFodderOut = IsSacrificeFodderOut,
}
