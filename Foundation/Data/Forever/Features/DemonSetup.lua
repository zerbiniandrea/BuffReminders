local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Warlock demon setup reminder: the next step of the Demonic Sacrifice and Soul Link
-- setup, and the click that performs it.

local L = BR.L
local Lib = BR.ForeverLib
local DEMONIC_SACRIFICE = Lib.DEMONIC_SACRIFICE
local Define = BR.BuffCatalog.Define
local DEMONS = BR.WarlockDemons
local SOUL_LINK = Lib.SOUL_LINK
local KnowsDemonicPact = Lib.KnowsDemonicPact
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

BR.DemonSetup = { IsSacrificeFodderOut = IsSacrificeFodderOut }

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

---Known demon of the first choice that a grid allows in a row.
---@param setting string Key of the grid in profile.defaults
---@param row string
---@param skip table<number, true>? Summon spells to pass over
---@return PetAction?
---@return WarlockDemon?
local function GridDemonAction(setting, row, skip)
    local actions = BR.PetSummons.GetPetActions("WARLOCK")
    if not actions then
        return nil
    end
    for _, demon in ipairs(BR.WarlockDemonChoices) do
        if not (skip and skip[demon.spellID]) and BR.ContentGrids.IsChoiceAllowed(setting, row, demon.key) then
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
    return GridDemonAction("warlockDemons", BR.ContentGrids.ContentRow(), sacrificed)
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
---@param spellID number?
---@return string
local function DemonicSacrificeMacro(spellID)
    local sacrifice = BR.GetSpellName(spellID or DEMONIC_SACRIFICE.spellID) or ""
    local picked, pickedDemon = GridDemonAction(SACRIFICE_GRID.setting, BR.ContentGrids.TalentGroupRow())
    if picked and pickedDemon then
        local pets = BR.GameContext.Pets
        local familyID = pets.GetPetFamily()
        if pets.Exists() and familyID == nil then
            return "/cast [nopet] " .. picked.spellName .. "; " .. sacrifice
        end
        if familyID and pickedDemon.families[familyID] and pets.IsAlive() then
            return "/cast " .. sacrifice
        end
        return "/cast " .. picked.spellName
    end
    local demon = FallbackSacrificeDemon()
    if not demon then
        return "/cast " .. sacrifice
    end
    return "/cast [nopet] " .. demon.spellName .. "; " .. sacrifice
end

---@param spellID number?
---@return string
local function DemonSetupMacro(spellID)
    local step = DemonSetupStep()
    if step == "link" then
        return "/cast " .. (BR.GetSpellName(SOUL_LINK) or "")
    end
    if step == "summon" then
        local demon = PactSummonAction()
        return demon and ("/cast " .. demon.spellName) or ""
    end
    return DemonicSacrificeMacro(spellID)
end

---@return string
local function DemonSetupOverlayText()
    return DEMON_SETUP_TEXT[DemonSetupStep() or "sacrifice"]
end

-- One reminder for the whole setup, because the order of the steps matters: a
-- sacrifice kills the linked demon. The link ends with its demon, so each summon needs a new cast.
---@type SelfBuff
local DEMONIC_SACRIFICE_SETUP = {
    spellID = DEMONIC_SACRIFICE.spellID,
    buffIdOverride = SETUP.auras,
    pickGrid = SACRIFICE_GRID,
    key = "demonicSacrifice",
    name = L["Buff.DemonicSacrificeSoulLink"],
    class = "WARLOCK",
    overlayText = L["Overlay.NoSacrifice"],
    overlayTextFn = DemonSetupOverlayText,
    icons = {
        spells = { DEMONIC_SACRIFICE.spellID, SOUL_LINK },
        dynamic = function()
            local step = DemonSetupStep()
            if step == "summon" then
                local demon = PactSummonAction()
                return demon and demon.icon
            end
            return BR.Icons.GetBuffTexture(step == "link" and SOUL_LINK or DEMONIC_SACRIFICE.spellID)
        end,
    },
    requiresSpellID = DEMONIC_SACRIFICE.spellID,
    customCheck = function()
        return DemonSetupStep() ~= nil
    end,
    clickMacro = DemonSetupMacro,
    infoTooltip = { title = L["Tooltip.DemonSetup"], desc = L["Tooltip.DemonSetup.Desc"] },
}
Define(DEMONIC_SACRIFICE_SETUP)
