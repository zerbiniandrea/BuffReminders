local _, ns = ...
---@class BR
local BR = ns

-- Target and copies rules of a group buff: who receives each cast and how many copies count.

local IsAlone = BR.GameContext.IsAlone

local BuffTargets = {
    ---@type table<string, BuffTarget>
    DEFAULT_TARGET = { raid = "group", presence = "anyone", targeted = "ally" },
    ---@type table<string, BuffCopies>
    DEFAULT_COPIES = { raid = "any", presence = "any", targeted = "own" },
}

---@param buff BuffDef
---@param category GroupBuffCategory
---@return BuffTarget
function BuffTargets.Resolve(buff, category)
    local target = buff.target
    if type(target) == "function" then
        target = target()
    end
    return target or BuffTargets.DEFAULT_TARGET[category]
end

---@param buff BuffDef
---@param category GroupBuffCategory
---@return BuffCopies
function BuffTargets.Copies(buff, category)
    return buff.copies or BuffTargets.DEFAULT_COPIES[category]
end

---Whether each cast goes on one unit that the caster picks, so target memory applies.
---@param target BuffTarget
---@return boolean
function BuffTargets.PicksUnit(target)
    return target == "ally" or target == "allyOrSelf" or target == "tankOrSelf"
end

---Whether the player is a valid receiver of the buff. "Just on me" modes show only these buffs.
---@param target BuffTarget
---@return boolean
function BuffTargets.IncludesPlayer(target)
    if target == "ally" then
        return false
    end
    if target == "allyOrSelf" then
        return IsAlone()
    end
    return true
end

BR.BuffTargets = BuffTargets
