local _, ns = ...
---@class BR
local BR = ns

-- Target and copies rules of a group buff: who receives each cast and how many copies count.

local IsAlone = BR.GameContext.Roster.IsAlone
local GROUP_DEFAULTS = BR.GROUP_DEFAULTS

local BuffTargets = {}

---@param buff BuffDef
---@param category GroupBuffCategory
---@return BuffTarget
function BuffTargets.Resolve(buff, category)
    local target = buff.target
    if type(target) == "function" then
        target = target()
    end
    return target or GROUP_DEFAULTS[category].target
end

---@param buff BuffDef
---@param category GroupBuffCategory
---@return BuffCopies
function BuffTargets.Copies(buff, category)
    return buff.copies or GROUP_DEFAULTS[category].copies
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
