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
local SOUL_LINK = 19028
local SOUL_LINK_AURA = 25228
local SETUP = {
    sacrifice = DEMONIC_SACRIFICE,
    soulLink = SOUL_LINK,
    soulLinkAura = SOUL_LINK_AURA,
    -- Soul Link needs a live demon, so without Demonic Pact it excludes the sacrifice.
    -- Demonic Pact keeps the sacrifice buff through the summon of a different demon.
    demonicPact = 425464,
    -- Sacrifice buff -> summon spells of the demons that give it.
    ---@type table<number, table<number, true>>
    sacrificedDemon = {
        [18789] = { [688] = true },
        [18790] = { [691] = true },
        [18791] = { [712] = true, [713] = true },
        [18792] = { [697] = true },
    },
    -- Summon spells of the demons that Soul Link accepts: Imp, Voidwalker, Felhunter, Succubus, Incubus.
    soulLinkDemons = { 688, 697, 691, 712, 713 },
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
    local families = BR.PetHelpers.WARLOCK_DEMON_FAMILIES
    for _, summonID in ipairs(SETUP.soulLinkDemons) do
        if families[summonID][familyID] then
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

---@return boolean
local function KnowsDemonicPact()
    local IsKnown = BR.GameContext.Spells.IsKnown
    return IsKnown(SETUP.soulLink) and IsKnown(SETUP.demonicPact)
end

---@alias DemonSetupStep "sacrifice"|"summon"|"link"

---Next step of the sacrifice and Soul Link setup, nil when the setup is complete or does not apply.
---@return DemonSetupStep?
local function DemonSetupStep()
    local link = BR.GameContext.Spells.IsKnown(SETUP.soulLink)
    local pact = link and KnowsDemonicPact()
    local sacrificed = SacrificedDemon()
    if not sacrificed and (pact or not link) then
        return "sacrifice"
    end
    if not link then
        return nil
    end
    local familyID = BR.GameContext.Pets.GetPetFamily()
    if familyID == nil then
        return nil
    end
    if familyID == false or UnitIsDead("pet") then
        -- Without Demonic Pact, the missing-demon reminder covers this state.
        return pact and "summon" or nil
    end
    if IsSoulLinkFamily(familyID) and not BR.Auras.FindPlayer(SETUP.soulLinkAura) then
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

---Known demon of the first choice that a grid allows in a row.
---@param setting string Key of the grid in profile.defaults
---@param row string
---@param skip table<number, true>? Summon spells to pass over
---@return PetAction?
local function GridDemonAction(setting, row, skip)
    local actions = BR.PetHelpers.GetPetActions("WARLOCK")
    if not actions then
        return nil
    end
    for _, demon in ipairs(BR.PetHelpers.WARLOCK_DEMON_CHOICES) do
        if not (skip and skip[demon.spellID]) and BR.Visibility.IsContentChoiceAllowed(setting, row, demon.key) then
            for _, action in ipairs(actions) do
                if action.spellID == demon.spellID then
                    return action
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
    for _, action in ipairs(BR.PetHelpers.GetPetActions("WARLOCK") or {}) do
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
    local desired = BR.PetHelpers.GetDesiredWarlockDemon()
    if desired and not (sacrificed and sacrificed[desired.spellID]) then
        return desired
    end
    return GridDemonAction("warlockDemons", BR.Visibility.GetContentRow(), sacrificed)
        or OtherDemonAction(sacrificed or {})
end

---Demon that the sacrifice click summons when no demon is out and the talent group picks none.
---@return PetAction?
local function FallbackSacrificeDemon()
    local actions = BR.PetHelpers.GetPetActions("WARLOCK")
    local desired = BR.PetHelpers.GetDesiredWarlockDemon() or (actions and actions[1])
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
    local sacrifice = BR.GetSpellName(spellID or SETUP.sacrifice.spellID) or ""
    local picked = GridDemonAction("warlockSacrificeDemons", BR.Visibility.GetTalentGroupRow())
    if picked then
        local familyID = BR.GameContext.Pets.GetPetFamily()
        if familyID == nil then
            return "/cast [nopet] " .. picked.spellName .. "; " .. sacrifice
        end
        local families = BR.PetHelpers.WARLOCK_DEMON_FAMILIES[picked.spellID]
        if familyID and families[familyID] and not UnitIsDead("pet") then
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
        return "/cast " .. (BR.GetSpellName(SETUP.soulLink) or "")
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
