local _, ns = ...
---@class BR
local BR = ns

-- The spec, the talent group, and the role of the player.

local Spec = {}

-- A nil answer stays uncached, because the spec reads nil until it loads.
---@type number?
local cachedSpecId = nil
---@type number?
local cachedSpecGroup = nil
---@type RoleType?
local cachedPlayerRole = nil

---The player's spec ID. Always nil on WoW Forever.
---@return number?
function Spec.GetPlayerSpecId()
    if not cachedSpecId then
        cachedSpecId = BR.Client.GetSpecID()
    end
    return cachedSpecId
end

---@return number groupIndex 1 or 2
function Spec.GetPlayerSpecGroup()
    if not cachedSpecGroup then
        cachedSpecGroup = C_SpecializationInfo.GetActiveSpecGroup()
    end
    return cachedSpecGroup
end
local GetPlayerSpecGroup = Spec.GetPlayerSpecGroup

---The role of the player's spec. Always nil on WoW Forever.
---@return RoleType?
function Spec.GetPlayerRole()
    if not cachedPlayerRole then
        local _, specIndex = BR.Client.GetSpecID()
        if specIndex then
            cachedPlayerRole = GetSpecializationRole(specIndex)
        end
    end
    return cachedPlayerRole
end

local KEY_BY_TALENT_GROUP = BR.ByClient({ retail = false, forever = true })

---Key of the player spec in a per-spec memory: the spec ID, or the talent group on WoW Forever.
---nil while the spec is unknown.
---@return number?
function Spec.GetMemoryKey()
    if KEY_BY_TALENT_GROUP then
        return GetPlayerSpecGroup()
    end
    return Spec.GetPlayerSpecId()
end

local function InvalidateSpecCache()
    cachedSpecId = nil
    cachedSpecGroup = nil
    cachedPlayerRole = nil
end

BR.GameContext.Spec = Spec

BR.GameContext.RegisterCache("spec", InvalidateSpecCache)
