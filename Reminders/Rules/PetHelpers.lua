local _, ns = ...
---@class BR
local BR = ns
local L = BR.L
local Spec = BR.Spec

local IsKnown = BR.GameContext.Spells.IsKnown
local UnitExists = UnitExists
local UnitIsDead = UnitIsDead
local UnitName = UnitName

-- ============================================================================
-- PET HELPERS MODULE
-- ============================================================================
-- Builds per-class lists of pet summon actions, with the main action and the choices beside it.

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@class PetAction
---@field key string
---@field spellID number
---@field spellName string Localized spell name for the SecureActionButton cast
---@field icon number
---@field label string
---@field sortOrder number
---@field petFamily? string Hunter only: the pet specialization, for example "Ferocity"
---@field petSpecIcon? number Hunter only: the icon of the spec ability
---@field petSpiritBeast? boolean

---@class PetActionList : PetAction[]
---@field genericIndex? number Index of the main action, the pet that one icon summons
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
local SUMMON_FELHUNTER = 691
local SUMMON_FELGUARD = PET_SPELLS.felguard
local UNBREAKABLE_BOND = PET_SPELLS.unbreakableBond

---@class WarlockDemonChoice
---@field spellID number
---@field key string Saved-variable key in the warlockDemons rows
---@field label string

---@type table<string, WarlockDemonChoice>
local WARLOCK_DEMONS = {
    imp = { spellID = 688, key = "imp", label = L["Label.Imp"] },
    voidwalker = { spellID = 697, key = "voidwalker", label = L["Label.Voidwalker"] },
    felhunter = { spellID = 691, key = "felhunter", label = L["Label.Felhunter"] },
    succubus = { spellID = 712, key = "succubus", label = L["Label.Succubus"] },
    incubus = { spellID = 713, key = "incubus", label = L["Label.Incubus"] },
    sayaad = { spellID = 366222, key = "sayaad", label = L["Label.Sayaad"] },
}

-- Warlock summon spell ID -> short pet name (fallback: full spell name)
local WARLOCK_PET_NAMES = { [30146] = L["Label.Felguard"] }
for _, demon in pairs(WARLOCK_DEMONS) do
    WARLOCK_PET_NAMES[demon.spellID] = demon.label
end

-- Warlock summon spell ID -> creature family IDs that UnitCreatureFamily reports for
-- the pet. A cosmetic reskin, for example Wrathguard or Incubus, reports its own family.
local WARLOCK_DEMON_FAMILIES = {
    [688] = { [23] = true, [100] = true }, -- Imp
    [697] = { [16] = true, [101] = true }, -- Voidwalker
    [691] = { [15] = true, [103] = true }, -- Felhunter
    [712] = { [17] = true }, -- Succubus
    [713] = { [302] = true }, -- Incubus
    [366222] = { [17] = true, [102] = true, [302] = true }, -- Sayaad
    [30146] = { [29] = true, [104] = true }, -- Felguard
}

-- Resolve Spirit Beast family name from Blizzard's creature family data (localized)
local GetCreatureFamilyInfo = C_CreatureInfo and C_CreatureInfo.GetCreatureFamilyInfo
local SPIRIT_BEAST_FAMILY = (GetCreatureFamilyInfo and GetCreatureFamilyInfo(46) or {}).name or "Spirit Beast"

local GetStablePetInfo = C_StableInfo and C_StableInfo.GetStablePetInfo

---Build hunter pet actions. With stable slots, each Call Pet spell shows the pet in its
---slot. Without them, each Call Pet spell shows its own name and icon.
---@return PetAction[]?
local function BuildHunterActions()
    -- Marksmanship hunters have no pet without Unbreakable Bond.
    if
        UNBREAKABLE_BOND
        and BR.GameContext.GetPlayerSpecId() == Spec.HunterMarksmanship
        and not IsKnown(UNBREAKABLE_BOND)
    then
        return nil
    end

    local canUseExotic = IsKnown(53270) -- Exotic Beasts (BM passive)
    local actions = {}
    local order = 0

    for slotIndex, spellID in ipairs(CALL_PET_SPELLS) do
        local known = IsKnown(spellID)
        if known and not PET_SPELLS.stableSlots then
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
        elseif known and GetStablePetInfo then
            local info = GetStablePetInfo(slotIndex)
            if info and info.name and info.icon and (not info.isExotic or canUseExotic) then
                order = order + 1
                actions[#actions + 1] = {
                    key = "pet_action_" .. spellID,
                    spellID = spellID,
                    spellName = BR.GetSpellName(spellID),
                    icon = info.icon,
                    label = info.name,
                    sortOrder = order,
                    petFamily = info.specialization,
                    petSpecIcon = PET_SPEC_ICONS[info.specialization],
                    petSpiritBeast = info.familyName == SPIRIT_BEAST_FAMILY or nil,
                }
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
                label = L["Label.RevivePet"],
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
        actions[#actions + 1] = {
            key = "pet_action_" .. spellID,
            spellID = spellID,
            spellName = info.name,
            icon = info.iconID,
            label = WARLOCK_PET_NAMES[spellID] or info.name,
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
        local ok, _, _, numSlots, isKnown = pcall(GetFlyoutInfo, SUMMON_DEMON_FLYOUT)
        if not ok or not isKnown or not numSlots then
            return nil
        end
        for i = 1, numSlots do
            local slotOk, spellID, _, slotIsKnown = pcall(GetFlyoutSlotInfo, SUMMON_DEMON_FLYOUT, i)
            if slotOk and spellID and slotIsKnown then
                AddDemonAction(actions, spellID)
            end
        end
    else
        for _, spellID in ipairs(PET_SPELLS.demonSummons or {}) do
            if IsKnown(spellID) then
                AddDemonAction(actions, spellID)
            end
        end
    end

    return #actions > 0 and actions or nil
end

---@param actions PetActionList
---@param spellID number
---@return number?
local function IndexOfSpell(actions, spellID)
    for idx, action in ipairs(actions) do
        if action.spellID == spellID then
            return idx
        end
    end
    return nil
end

---@param keys string[]
---@return WarlockDemonChoice[]
local function DemonList(keys)
    local list = {}
    for _, key in ipairs(keys) do
        list[#list + 1] = WARLOCK_DEMONS[key]
    end
    return list
end

-- Demons that the content rows can allow, in grid order.
local WARLOCK_DEMON_CHOICES = DemonList(PET_SPELLS.demonChoices)
-- The click summons the first demon in this order that the row allows and the player knows.
local WARLOCK_DEMON_PREFERENCE = DemonList(PET_SPELLS.demonPreference)

---@return string
local function GetWarlockDemonRow()
    return BR.Visibility.GetContentRow()
end

---@param row string
---@param key string
---@return boolean
local function IsWarlockDemonAllowed(row, key)
    return BR.Visibility.IsContentChoiceAllowed("warlockDemons", row, key)
end

---@type table<number, string>
local DEMON_KEY_BY_SPELL = {}
for key, demon in pairs(WARLOCK_DEMONS) do
    DEMON_KEY_BY_SPELL[demon.spellID] = key
end

---Summon spell ID for the current content row: the remembered demon if the row allows
---it, else the first demon in preference order that the row allows, else Felhunter.
---@param actions PetActionList
---@return number
local function GetPreferredDemonSpell(actions)
    local row = GetWarlockDemonRow()
    local remembered = BR.PetMemory.GetRemembered()
    if remembered then
        local key = DEMON_KEY_BY_SPELL[remembered]
        if key and IsWarlockDemonAllowed(row, key) and IndexOfSpell(actions, remembered) then
            return remembered
        end
    end
    for _, demon in ipairs(WARLOCK_DEMON_PREFERENCE) do
        if IsWarlockDemonAllowed(row, demon.key) and IndexOfSpell(actions, demon.spellID) then
            return demon.spellID
        end
    end
    return SUMMON_FELHUNTER
end

---Felguard on Demonology overrides the preferred demon. The result is nil when the
---player knows neither the preferred demon nor Felhunter.
---@param actions PetActionList
---@param preferred number
---@return number?
local function ResolveWarlockGenericIndex(actions, preferred)
    if SUMMON_FELGUARD and BR.GameContext.GetPlayerSpecId() == Spec.WarlockDemonology then
        local idx = IndexOfSpell(actions, SUMMON_FELGUARD)
        if idx then
            return idx
        end
    end
    return IndexOfSpell(actions, preferred) or IndexOfSpell(actions, SUMMON_FELHUNTER)
end

-- These classes summon one pet with one spell. The name is the short name a
-- player uses. The full spell name is the fallback.
local SINGLE_PET = {
    DEATHKNIGHT = { spellID = 46584, name = L["Label.Ghoul"] }, -- Raise Dead
    MAGE = { spellID = 31687, name = L["Label.WaterElemental"] }, -- Summon Water Elemental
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

---@param row string
---@return boolean
local function RowAllowsAnyDemon(row)
    for _, demon in ipairs(WARLOCK_DEMON_CHOICES) do
        if IsWarlockDemonAllowed(row, demon.key) then
            return true
        end
    end
    return false
end

---Fill the choices of a list: the actions beside the main one, without Revive Pet. A
---warlock gets only the demons that the content row allows, and a row that allows none
---allows all. The grid can change at any time, so each call fills the choices again.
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
    local main = actions.genericIndex or 1
    local row = class == "WARLOCK" and GetWarlockDemonRow()
    if row and not RowAllowsAnyDemon(row) then
        row = false
    end
    for i, action in ipairs(actions) do
        if i ~= main and action.spellID ~= REVIVE_PET then
            local key = row and DEMON_KEY_BY_SPELL[action.spellID]
            if not row or (key and IsWarlockDemonAllowed(row, key)) then
                choices[#choices + 1] = action
            end
        end
    end
end

---The pet summon actions of a class, cached until InvalidatePetActions.
---@param class ClassName?
---@return PetActionList?
local function GetPetActions(class)
    if not cacheValid then
        local builder = CLASS_PET_BUILDERS[class]
        cachedActions = builder and builder() or nil
        resolvedPreferredPet = nil
        cachedDesiredDemonList = nil
        cacheValid = true
    end

    -- Keyed on the preferred spell, so a content change, a profile switch or an
    -- import also re-resolves.
    if cachedActions and class == "WARLOCK" then
        local preferred = GetPreferredDemonSpell(cachedActions)
        if preferred ~= resolvedPreferredPet then
            local gi = ResolveWarlockGenericIndex(cachedActions, preferred)
            cachedActions.genericIndex = gi
            cachedDesiredDemonList = gi and { cachedActions[gi], genericIndex = 1 } or nil
            resolvedPreferredPet = preferred
        end
    elseif cachedActions and class == "HUNTER" then
        local remembered = BR.PetMemory.GetRemembered()
        if remembered ~= resolvedPreferredPet then
            cachedActions.genericIndex = remembered and IndexOfSpell(cachedActions, remembered)
            resolvedPreferredPet = remembered
        end
    end
    if cachedActions then
        FillChoices(class, cachedActions)
    end
    return cachedActions
end

---Summon spell of the current pet. A warlock demon matches by creature family, the
---hunter pet of a stable slot by name. Two slots with the same name match no action.
---@param class ClassName?
---@param actions PetActionList
---@return boolean found false while the identity of the pet does not read
---@return number? spellID nil when no action matches the pet
local function CurrentPetSpell(class, actions)
    if class == "WARLOCK" then
        local familyID = BR.GameContext.Pets.GetPetFamily()
        if not familyID then
            return false
        end
        for _, action in ipairs(actions) do
            local families = WARLOCK_DEMON_FAMILIES[action.spellID]
            if families and families[familyID] then
                return true, action.spellID
            end
        end
        return true
    end
    local name = BR.Secret.Plain(UnitName("pet"))
    if not name then
        return false
    end
    local match
    for _, action in ipairs(actions) do
        if action.spellID ~= REVIVE_PET and action.label == name then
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
    if not OBSERVED_CLASSES[class] or not BR.PetMemory.WantsPet() or not UnitExists("pet") or UnitIsDead("pet") then
        return
    end
    local actions = GetPetActions(class)
    if not actions then
        return
    end
    local found, spellID = CurrentPetSpell(class, actions)
    if found then
        BR.PetMemory.SeePet(spellID)
    end
end

---The warlock demon that the player wants out now, or nil if none can be summoned.
---@return PetAction?
local function GetDesiredWarlockDemon()
    local actions = GetPetActions("WARLOCK")
    return actions and actions.genericIndex and actions[actions.genericIndex] or nil
end

---Whether a pet of this creature family is allowed for the current content row. Felguard
---on Demonology allows only Felguard. A row with no allowed demon allows all demons.
---@param familyID number
---@return boolean
local function IsAllowedWarlockFamily(familyID)
    local desired = GetDesiredWarlockDemon()
    local desiredFamilies = desired and WARLOCK_DEMON_FAMILIES[desired.spellID]
    if not desired or not desiredFamilies or desiredFamilies[familyID] then
        return true
    end
    if desired.spellID == SUMMON_FELGUARD then
        return false
    end
    local row = GetWarlockDemonRow()
    local anyAllowed = false
    for _, demon in ipairs(WARLOCK_DEMON_CHOICES) do
        if IsWarlockDemonAllowed(row, demon.key) then
            if WARLOCK_DEMON_FAMILIES[demon.spellID][familyID] then
                return true
            end
            anyAllowed = true
        end
    end
    return not anyAllowed
end

---Check whether the player's current pet is not an allowed demon. Returns false
---when there is no pet, no desired demon, or an unresolved family.
---@return boolean
local function IsWrongDemonPet()
    if not GetDesiredWarlockDemon() then
        return false
    end
    local familyID = BR.GameContext.Pets.GetPetFamily()
    return familyID ~= nil and familyID ~= false and not IsAllowedWarlockFamily(familyID)
end

---@return PetActionList?
local function GetDesiredWarlockDemonList()
    GetPetActions("WARLOCK")
    return cachedDesiredDemonList
end

---@return boolean? true if the pet exists and is on passive, nil otherwise
local function IsPetOnPassive()
    if not UnitExists("pet") then
        return nil
    end
    for i = 1, NUM_PET_ACTION_SLOTS do
        local name, _, _, isActive = GetPetActionInfo(i)
        if name == "PET_MODE_PASSIVE" and isActive then
            return true
        end
    end
    return nil
end

local function InvalidatePetActions()
    cacheValid = false
    cachedActions = nil
    cachedDesiredDemonList = nil
end

-- Export
BR.PetHelpers = {
    REVIVE_PET_ID = REVIVE_PET,
    FELGUARD_SPELL_ID = SUMMON_FELGUARD,
    GetPetActions = GetPetActions,
    ObservePet = ObservePet,
    IsPetOnPassive = IsPetOnPassive,
    WARLOCK_DEMON_FAMILIES = WARLOCK_DEMON_FAMILIES,
    WARLOCK_DEMON_CHOICES = WARLOCK_DEMON_CHOICES,
    IsAllowedWarlockFamily = IsAllowedWarlockFamily,
    GetDesiredWarlockDemon = GetDesiredWarlockDemon,
    IsWrongDemonPet = IsWrongDemonPet,
    GetDesiredWarlockDemonList = GetDesiredWarlockDemonList,
    InvalidatePetActions = InvalidatePetActions,
}

BR.GameContext.RegisterCache("petActions", InvalidatePetActions)
