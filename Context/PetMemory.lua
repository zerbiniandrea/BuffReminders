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

---Remember the summon spell of the current pet. nil means that no summon matches the pet.
---@param spellID number?
local function SeePet(spellID)
    local key = CurrentKey()
    if not key then
        return
    end
    -- The Demonic Sacrifice setup of WoW Forever exists only on that client. Its step reads
    -- the sacrifice buff, so the memory waits until auras read.
    local demonSetup = BR.DemonSetup
    if demonSetup and BR.Restrictions.AurasRestricted() then
        return
    end
    petSeen = true
    if not spellID or (demonSetup and demonSetup.IsSacrificeFodderOut()) then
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
