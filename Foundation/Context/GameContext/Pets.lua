local _, ns = ...
---@class BR
local BR = ns

-- Facts of the current pet and the stable.

local Plain = BR.Secret.Plain
local IsSpellKnown = C_SpellBook.IsSpellKnown
local PET_BANK = Enum.SpellBookSpellBank.Pet

local Pets = {}

local SPIRIT_BEAST_FAMILY = 46

---@class StablePet
---@field name string
---@field icon number
---@field isExotic boolean
---@field specialization string The pet specialization, for example "Ferocity"
---@field isSpiritBeast boolean

---@type boolean?
local cachedPetExists = nil
---@type string?
local cachedPetName = nil
---@type number?
local cachedPetFamily = nil
---@type boolean?
local cachedPetPassive = nil
---@type number?
local cachedPetHappiness = nil
---@type table<number, boolean>
local cachedPetSpellKnowledge = {}

---@return boolean
function Pets.Exists()
    if cachedPetExists == nil then
        cachedPetExists = UnitExists("pet")
    end
    return cachedPetExists
end
local Exists = Pets.Exists

-- Reads live, because no event that a cache sees marks the death of the pet.
---@return boolean
function Pets.IsAlive()
    return Exists() and UnitIsDead("pet") ~= true
end

---@return string? name nil without a pet or while the name is secret
function Pets.Name()
    if cachedPetName == nil and Exists() then
        cachedPetName = Plain(UnitName("pet"))
    end
    return cachedPetName
end

---@return number? familyID nil without a pet or while the family is secret
function Pets.GetPetFamily()
    if cachedPetFamily == nil and Exists() then
        local _, familyID = UnitCreatureFamily("pet")
        familyID = Plain(familyID)
        if type(familyID) == "number" then
            cachedPetFamily = familyID
        end
    end
    return cachedPetFamily
end

---@return boolean
function Pets.IsPassive()
    if cachedPetPassive == nil then
        cachedPetPassive = false
        if Exists() then
            for i = 1, NUM_PET_ACTION_SLOTS do
                local name, _, _, isActive = GetPetActionInfo(i)
                if name == "PET_MODE_PASSIVE" and isActive then
                    cachedPetPassive = true
                    break
                end
            end
        end
    end
    return cachedPetPassive
end

---The first spell of the list in the spellbook of the current pet. A rank list starts with the highest rank.
---@param spellIDs number[]
---@return number?
function Pets.FirstKnownSpell(spellIDs)
    for _, id in ipairs(spellIDs) do
        local known = cachedPetSpellKnowledge[id]
        if known == nil then
            known = IsSpellKnown(id, PET_BANK)
            cachedPetSpellKnowledge[id] = known
        end
        if known then
            return id
        end
    end
    return nil
end

---Happiness of the current pet: 1 unhappy, 2 content, 3 happy.
---@return number? happiness nil without a pet, while the value is secret, or on a client without pet happiness
function Pets.GetPetHappiness()
    if cachedPetHappiness == nil and Exists() and BR.Client.HasPetHappiness() then
        local happiness = Plain(C_PetInfo.GetPetHappiness())
        if type(happiness) == "number" then
            cachedPetHappiness = happiness
        end
    end
    return cachedPetHappiness
end

---The pet in a stable slot. Reads live.
---@param slot number
---@return StablePet? nil for an empty slot
function Pets.StablePet(slot)
    local info = C_StableInfo.GetStablePetInfo(slot)
    if not info or not info.name or not info.icon then
        return nil
    end
    local spiritBeast = C_CreatureInfo.GetCreatureFamilyInfo(SPIRIT_BEAST_FAMILY)
    return {
        name = info.name,
        icon = info.icon,
        isExotic = info.isExotic,
        specialization = info.specialization,
        isSpiritBeast = spiritBeast ~= nil and info.familyName == spiritBeast.name,
    }
end

BR.GameContext.Pets = Pets

BR.GameContext.RegisterCache("pet", function()
    cachedPetExists = nil
    cachedPetName = nil
    cachedPetFamily = nil
end)
BR.GameContext.RegisterCache("petBar", function()
    cachedPetPassive = nil
end)
BR.GameContext.RegisterCache("petSpell", function()
    wipe(cachedPetSpellKnowledge)
end)
BR.GameContext.RegisterCache("petHappiness", function()
    cachedPetHappiness = nil
end)
