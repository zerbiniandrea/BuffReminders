local _, ns = ...
---@class BR
local BR = ns

-- The summon spell of the last pet that the player had out, per spec.

local GameContext = BR.GameContext

-- Whether the memory has seen the current pet.
local petSeen = false

---@return number?
local function CurrentKey()
    return GameContext.GetMemoryKey(GameContext.GetPlayerSpecId())
end

---Whether the memory still waits to see the current pet.
---@return boolean
local function WantsPet()
    return not petSeen
end

---Mark the current pet seen, and remember its summon spell. nil marks it seen with no record.
---@param spellID number?
local function SeePet(spellID)
    local key = CurrentKey()
    if not key then
        return
    end
    petSeen = true
    if not spellID then
        return
    end
    local mem = BR.profile.rememberedPets
    if not mem then
        mem = {}
        BR.profile.rememberedPets = mem
    end
    mem[key] = spellID
end

---@return number? spellID
local function GetRemembered()
    local key = CurrentKey()
    local mem = BR.profile.rememberedPets
    return key and mem and mem[key]
end

local function Reset()
    petSeen = false
end

GameContext.RegisterCache("petMemory", Reset)
BR.CallbackRegistry:RegisterCallback("ProfileChanged", Reset)

BR.PetMemory = {
    WantsPet = WantsPet,
    SeePet = SeePet,
    GetRemembered = GetRemembered,
}
