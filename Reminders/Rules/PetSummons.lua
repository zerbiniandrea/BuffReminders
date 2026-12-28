local _, ns = ...
---@class BR
local BR = ns
local L = BR.L
local Spec = BR.Spec

local Pets = BR.GameContext.Pets
local IsKnown = BR.GameContext.Spells.IsKnown
local IsMissingPetReminder = BR.IsMissingPetReminder

-- Which summon the pet reminder offers: the summon actions of each class, the pet that a rule
-- picks among them, and the wrong-demon rules.

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@class PetAction: PetLabel
---@field spellID number
---@field spellName string Localized spell name for the SecureActionButton cast
---@field icon number
---@field sortOrder number
---@field petSpecIcon? number Hunter only: the icon of the spec ability

---@class PetActionList
---@field [integer] PetAction
---@field main PetAction The action of the main icon
---@field pick? PetAction The pet that a rule picked. Without a pick, the main icon stays generic.
---@field revive? PetAction Revive Pet
---@field choices? PetAction[] The other pets that a sub-icon row offers beside the main icon

local PET_SPELLS = BR.BuffData.petSpells

local CALL_PET_SPELLS = PET_SPELLS.callPet

local REVIVE_PET = 982

-- Hunter pet spec -> ability icon texture
local PET_SPEC_ICONS = {
    Cunning = 348567,
    Ferocity = 136224,
    Tenacity = 571585,
}

local SUMMON_DEMON_FLYOUT = PET_SPELLS.demonFlyout
local SUMMON_FELHUNTER = BR.WarlockDemons.felhunter.spellID
local SUMMON_FELGUARD = PET_SPELLS.felguard
local UNBREAKABLE_BOND = PET_SPELLS.unbreakableBond

---@type table<number, WarlockDemon>
local DEMON_BY_SPELL = {}
for _, demon in pairs(BR.WarlockDemons) do
    DEMON_BY_SPELL[demon.spellID] = demon
end

---Whether the hunter uses no pet: Marksmanship without Unbreakable Bond.
---@return boolean
local function IsPetlessHunter()
    return UNBREAKABLE_BOND ~= nil
        and BR.GameContext.Spec.GetPlayerSpecId() == Spec.HunterMarksmanship
        and not IsKnown(UNBREAKABLE_BOND)
end

---Build hunter pet actions. With stable slots, each Call Pet spell shows the pet in its
---slot. Without them, each Call Pet spell shows its own name and icon.
---@return PetAction[]?
local function BuildHunterActions()
    if IsPetlessHunter() then
        return nil
    end

    local canUseExotic = IsKnown(53270) -- Exotic Beasts (BM passive)
    local actions = {}
    local order = 0

    for slotIndex, spellID in ipairs(CALL_PET_SPELLS) do
        if IsKnown(spellID) then
            if not PET_SPELLS.stableSlots then
                local info = C_Spell.GetSpellInfo(spellID)
                if info then
                    order = order + 1
                    actions[#actions + 1] = {
                        key = "pet_action_" .. spellID,
                        spellID = spellID,
                        spellName = info.name,
                        icon = info.iconID,
                        label = info.name,
                        sortOrder = order,
                    }
                end
            else
                local pet = Pets.StablePet(slotIndex)
                if pet and (not pet.isExotic or canUseExotic) then
                    order = order + 1
                    actions[#actions + 1] = {
                        key = "pet_action_" .. spellID,
                        spellID = spellID,
                        spellName = BR.GetSpellName(spellID),
                        icon = pet.icon,
                        label = pet.name,
                        sortOrder = order,
                        petFamily = pet.specialization,
                        petSpecIcon = PET_SPEC_ICONS[pet.specialization],
                        petSpiritBeast = pet.isSpiritBeast,
                    }
                end
            end
        end
    end

    if #actions > 0 and IsKnown(REVIVE_PET) then
        order = order + 1
        local icon = C_Spell.GetSpellTexture(REVIVE_PET)
        if icon then
            actions[#actions + 1] = {
                key = "pet_action_" .. REVIVE_PET,
                spellID = REVIVE_PET,
                spellName = BR.GetSpellName(REVIVE_PET),
                icon = icon,
                label = L["Pet.Revive"],
                sortOrder = order,
            }
        end
    end

    return #actions > 0 and actions or nil
end

---@param actions PetAction[]
---@param spellID number
local function AddDemonAction(actions, spellID)
    local info = C_Spell.GetSpellInfo(spellID)
    if info then
        local demon = DEMON_BY_SPELL[spellID]
        actions[#actions + 1] = {
            key = "pet_action_" .. spellID,
            spellID = spellID,
            spellName = info.name,
            icon = info.iconID,
            label = demon and demon.label or info.name,
            sortOrder = #actions + 1,
        }
    end
end

---Build warlock pet actions from the Summon Demon flyout, or from the summon spells
---of a client without the flyout.
---@return PetAction[]?
local function BuildWarlockActions()
    local actions = {}

    if SUMMON_DEMON_FLYOUT then
        local spellIDs = BR.GameContext.Spells.KnownFlyoutSpells(SUMMON_DEMON_FLYOUT)
        if not spellIDs then
            return nil
        end
        for _, spellID in ipairs(spellIDs) do
            AddDemonAction(actions, spellID)
        end
    else
        for _, spellID in ipairs(PET_SPELLS.demonSummons) do
            if IsKnown(spellID) then
                AddDemonAction(actions, spellID)
            end
        end
    end

    return #actions > 0 and actions or nil
end

---@param actions PetAction[]
---@param spellID number
---@return PetAction?
local function ActionOfSpell(actions, spellID)
    for _, action in ipairs(actions) do
        if action.spellID == spellID then
            return action
        end
    end
    return nil
end

---Whether the content row selects no demon, which allows every pet.
---@param row ContentGridRow
---@return boolean
local function RowAllowsAnyPet(row)
    local allowed = BR.profile.defaults.warlockDemons[row]
    for _, demon in ipairs(BR.WarlockDemonChoices) do
        if allowed[demon.key] then
            return false
        end
    end
    return true
end

---@param row ContentGridRow
---@param key WarlockDemonKey
---@return boolean
local function RowAllowsDemon(row, key)
    return BR.profile.defaults.warlockDemons[row][key] or RowAllowsAnyPet(row)
end

---Summon spell ID for the current content row: the remembered demon if the row allows
---it, else the first demon in preference order that the row allows, else Felhunter.
---@param actions PetActionList
---@return number
local function GetPreferredDemonSpell(actions)
    local row = BR.ContentGrids.ContentRow()
    local remembered = BR.PetMemory.GetRemembered()
    if remembered then
        local demon = DEMON_BY_SPELL[remembered]
        if demon and RowAllowsDemon(row, demon.key) and ActionOfSpell(actions, remembered) then
            return remembered
        end
    end
    for _, demon in ipairs(PET_SPELLS.demonPreference) do
        if RowAllowsDemon(row, demon.key) and ActionOfSpell(actions, demon.spellID) then
            return demon.spellID
        end
    end
    return SUMMON_FELHUNTER
end

---Felguard on Demonology overrides the preferred demon. The result is nil when the
---player does not know the preferred demon.
---@param actions PetActionList
---@param preferred number
---@return PetAction?
local function ResolveWarlockPick(actions, preferred)
    if SUMMON_FELGUARD and BR.GameContext.Spec.GetPlayerSpecId() == Spec.WarlockDemonology then
        local felguard = ActionOfSpell(actions, SUMMON_FELGUARD)
        if felguard then
            return felguard
        end
    end
    return ActionOfSpell(actions, preferred)
end

-- These classes summon one pet with one spell. The name is the short name a
-- player uses. The full spell name is the fallback.
local SINGLE_PET = {
    DEATHKNIGHT = { spellID = 46584, name = L["Pet.Ghoul"] }, -- Raise Dead
    MAGE = { spellID = 31687, name = L["Pet.WaterElemental"] }, -- Summon Water Elemental
}

local SINGLE_PET_NAMES = {}
for _, pet in pairs(SINGLE_PET) do
    SINGLE_PET_NAMES[pet.spellID] = pet.name
end

---Build a single-action list for a given spell
---@param spellID number
---@return PetAction[]?
local function BuildSingleAction(spellID)
    if not IsKnown(spellID) then
        return nil
    end
    local info = C_Spell.GetSpellInfo(spellID)
    if not info then
        return nil
    end
    return {
        {
            key = "pet_action_" .. spellID,
            spellID = spellID,
            spellName = info.name,
            icon = info.iconID,
            label = SINGLE_PET_NAMES[spellID] or info.name,
            sortOrder = 1,
        },
    }
end

---@type PetActionList?
local cachedActions = nil
local cacheValid = false
local resolvedPreferredPet = nil
-- Single-entry list for the wrong demon reminder: the click summons the wanted demon.
---@type PetActionList?
local cachedDesiredDemonList = nil

local CLASS_PET_BUILDERS = {
    HUNTER = BuildHunterActions,
    WARLOCK = BuildWarlockActions,
}
for class, pet in pairs(SINGLE_PET) do
    CLASS_PET_BUILDERS[class] = function()
        return BuildSingleAction(pet.spellID)
    end
end

---Fill the choices of a list: the actions beside the main one, without Revive Pet. A
---warlock gets only the demons that the content row allows. The grid can change at any
---time, so each call fills the choices again.
---@param class ClassName?
---@param actions PetActionList
local function FillChoices(class, actions)
    local choices = actions.choices
    if choices then
        wipe(choices)
    else
        choices = {}
        actions.choices = choices
    end
    local row = class == "WARLOCK" and BR.ContentGrids.ContentRow()
    for _, action in ipairs(actions) do
        if action ~= actions.main and action ~= actions.revive then
            local demon = row and DEMON_BY_SPELL[action.spellID]
            if not row or (demon and RowAllowsDemon(row, demon.key)) then
                choices[#choices + 1] = action
            end
        end
    end
end

---The pet summon actions of a class, cached until InvalidatePetActions.
---@param class ClassName?
---@return PetActionList? nil for a class other than the player's
local function GetPetActions(class)
    if class ~= BR.GameContext.PLAYER_CLASS then
        return nil
    end
    if not cacheValid then
        local builder = CLASS_PET_BUILDERS[class]
        cachedActions = builder and builder() or nil
        if cachedActions then
            cachedActions.main = cachedActions[1]
            cachedActions.revive = ActionOfSpell(cachedActions, REVIVE_PET)
        end
        resolvedPreferredPet = nil
        cachedDesiredDemonList = nil
        cacheValid = true
    end

    -- Keyed on the preferred spell, so a content change, a profile switch or an
    -- import also re-resolves.
    if cachedActions and class == "WARLOCK" then
        local preferred = GetPreferredDemonSpell(cachedActions)
        if preferred ~= resolvedPreferredPet then
            local pick = ResolveWarlockPick(cachedActions, preferred)
            cachedActions.pick = pick
            cachedActions.main = pick or cachedActions[1]
            cachedDesiredDemonList = pick and { pick, main = pick, pick = pick } or nil
            resolvedPreferredPet = preferred
        end
    elseif cachedActions and class == "HUNTER" then
        local remembered = BR.PetMemory.GetRemembered()
        if remembered ~= resolvedPreferredPet then
            local pick = remembered and ActionOfSpell(cachedActions, remembered) or nil
            cachedActions.pick = pick
            cachedActions.main = pick or cachedActions[1]
            resolvedPreferredPet = remembered
        end
    end
    if cachedActions then
        FillChoices(class, cachedActions)
    end
    return cachedActions
end

---The pet actions of a buff: its own list, else the class list for a missing pet reminder.
---@param buff BuffDef
---@param class ClassName?
---@return PetActionList? nil for a buff of another class, and in place of an empty list
local function GetBuffPetActions(buff, class)
    if buff.class and buff.class ~= class then
        return nil
    end
    local actions
    if buff.getPetActions then
        actions = buff.getPetActions()
    elseif IsMissingPetReminder(buff) then
        actions = GetPetActions(class)
    end
    if actions and #actions > 0 then
        return actions
    end
    return nil
end

---Summon spell of the current pet. A warlock demon matches by creature family, the
---hunter pet of a stable slot by name. Two slots with the same name match no action.
---@param class ClassName?
---@param actions PetActionList
---@return boolean found false while the identity of the pet does not read
---@return number? spellID nil when no action matches the pet
local function CurrentPetSpell(class, actions)
    if class == "WARLOCK" then
        local familyID = Pets.GetPetFamily()
        if not familyID then
            return false
        end
        for _, action in ipairs(actions) do
            local demon = DEMON_BY_SPELL[action.spellID]
            if demon and demon.families[familyID] then
                return true, action.spellID
            end
        end
        return true
    end
    local name = Pets.Name()
    if not name then
        return false
    end
    local match
    for _, action in ipairs(actions) do
        if action ~= actions.revive and action.label == name then
            if match then
                return true
            end
            match = action.spellID
        end
    end
    return true, match
end

-- Classes with a choice of pets that the memory can tell apart.
local OBSERVED_CLASSES = { WARLOCK = true, HUNTER = PET_SPELLS.stableSlots == true }

---Pass the summon spell of the current pet to the memory. Safe to call on every compute.
---@param class ClassName?
local function ObservePet(class)
    if not OBSERVED_CLASSES[class] or not BR.PetMemory.WantsPet() or not Pets.IsAlive() then
        return
    end
    -- The fodder check reads the sacrifice buff, so the memory waits until auras read.
    local IsFodderOut = PET_SPELLS.isSacrificeFodderOut
    if IsFodderOut and BR.Restrictions.AurasRestricted() then
        return
    end
    local actions = GetPetActions(class)
    if not actions then
        return
    end
    local found, spellID = CurrentPetSpell(class, actions)
    if not found then
        return
    end
    -- A demon out for the sacrifice is not the demon that the player keeps.
    if IsFodderOut and IsFodderOut() then
        spellID = nil
    end
    BR.PetMemory.SeePet(spellID)
end

---The warlock demon that the player wants out now, or nil if none can be summoned.
---@return PetAction?
local function GetDesiredWarlockDemon()
    local actions = GetPetActions("WARLOCK")
    return actions and actions.pick
end

---Whether a pet of this creature family is allowed for the current content row. Felguard
---on Demonology allows only Felguard.
---@param familyID number
---@return boolean
local function IsAllowedWarlockFamily(familyID)
    local desired = GetDesiredWarlockDemon()
    local desiredDemon = desired and DEMON_BY_SPELL[desired.spellID]
    if not desired or not desiredDemon or desiredDemon.families[familyID] then
        return true
    end
    if desired.spellID == SUMMON_FELGUARD then
        return false
    end
    local row = BR.ContentGrids.ContentRow()
    if RowAllowsAnyPet(row) then
        return true
    end
    local allowed = BR.profile.defaults.warlockDemons[row]
    for _, demon in ipairs(BR.WarlockDemonChoices) do
        if demon.families[familyID] and allowed[demon.key] then
            return true
        end
    end
    return false
end

---Check whether the player's current pet is not an allowed demon. Returns false
---when there is no pet, no desired demon, or an unresolved family.
---@return boolean
local function IsWrongDemonPet()
    if not GetDesiredWarlockDemon() then
        return false
    end
    local familyID = Pets.GetPetFamily()
    return familyID ~= nil and not IsAllowedWarlockFamily(familyID)
end

---@return PetActionList?
local function GetDesiredWarlockDemonList()
    GetPetActions("WARLOCK")
    return cachedDesiredDemonList
end

local function InvalidatePetActions()
    cacheValid = false
    cachedActions = nil
    cachedDesiredDemonList = nil
end

-- Export
BR.PetSummons = {
    GetPetActions = GetPetActions,
    GetBuffPetActions = GetBuffPetActions,
    IsPetlessHunter = IsPetlessHunter,
    ObservePet = ObservePet,
    GetDesiredWarlockDemon = GetDesiredWarlockDemon,
    IsWrongDemonPet = IsWrongDemonPet,
    GetDesiredWarlockDemonList = GetDesiredWarlockDemonList,
}

BR.GameContext.RegisterCache("petActions", InvalidatePetActions)
