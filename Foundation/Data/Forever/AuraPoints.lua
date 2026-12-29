local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Aura points: the strength of the auras that share a stat, and the rule for which one blocks another.
-- The spell ID of an aura gives its points, not a read of the aura.

local ipairs = ipairs

---@class BlockableBuff
---@field blockers number[] Auras of the same stat from other features. Each one blocks the buff with at most its points

---@type table<number, number> Aura ID -> base points of its stat effect. The file that defines an aura adds its points
local POINTS = {}

---Call it at load, before a file that reads the blockers at load.
---@param buff BlockableBuff
---@param auraID number An aura with an entry in POINTS
local function AddBlocker(buff, auraID)
    buff.blockers[#buff.blockers + 1] = auraID
end

---The auras of the list with at least the points.
---@param auraIDs number[]
---@param points number
---@return number[]
local function AtLeast(auraIDs, points)
    local ids = {}
    for _, id in ipairs(auraIDs) do
        if POINTS[id] >= points then
            ids[#ids + 1] = id
        end
    end
    return ids
end

---True when a blocker with at least the points is on the unit. The game then refuses the weaker or equal aura.
---@param unit string
---@param buff BlockableBuff
---@param points number
---@return boolean
local function IsBlocked(unit, buff, points)
    for _, id in ipairs(buff.blockers) do
        if POINTS[id] >= points and BR.Auras.Has(unit, id) then
            return true
        end
    end
    return false
end

BR.AuraPoints = {
    POINTS = POINTS,
    AddBlocker = AddBlocker,
    AtLeast = AtLeast,
    IsBlocked = IsBlocked,
}
