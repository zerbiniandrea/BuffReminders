local _, ns = ...
---@class BR
local BR = ns

-- The unit that a click casts a buff on, from the target rule of the buff. The click,
-- the hover highlight and the target tooltip read this one answer. Out of combat only:
-- the name compares read unit identity.

---@class Reminders
local Reminders = BR.Reminders
local StateHelpers = BR.StateHelpers
local RaidCategory = BR.RaidCategory
local BuffTargets = BR.BuffTargets
local TargetMemory = BR.TargetMemory
local Roster = BR.GameContext.Roster
local Plain = BR.Secret.Plain

---The group unit of a character name: a roster name, else a name that the game
---resolves, such as a pin typed without its realm.
---@param name string
---@return string?
local function ValidUnitOfName(name)
    local units = Roster.GetValidUnits()
    for _, data in ipairs(units) do
        if data.name == name then
            return data.unit
        end
    end
    if Plain(UnitExists(name)) ~= true then
        return nil
    end
    for _, data in ipairs(units) do
        if Plain(UnitIsUnit(data.unit, name)) == true then
            return data.unit
        end
    end
    return nil
end

---The first player in the group with the role, who can receive a cast.
---@param role RoleType
---@return string?
local function ValidUnitOfRole(role)
    for _, data in ipairs(Roster.GetValidUnits()) do
        if data.isPlayer and not data.isPhased and Roster.GetUnitRole(data) == role then
            return data.unit
        end
    end
    return nil
end

---The first rank of the buff that the player knows. The ranks share one range.
---@param buff GroupBuff
---@return number?
local function KnownRank(buff)
    for _, id in ipairs(StateHelpers.AsSpellList(buff.spellID)) do
        if StateHelpers.IsPlayerSpellCached(id) then
            return id
        end
    end
    return nil
end

---The player if listed, else the first missing member in range, else the renewal in
---range that ends first, else the first missing member whose range is unmeasured.
---@param buff GroupBuff
---@return string? unit nil: no member who lacks the buff or needs a renewal is in range
local function MissingUnit(buff)
    local units = RaidCategory.GetMissingUnits(buff.key)
    local renew = RaidCategory.GetRenewTargets(buff.key)
    local renewUnits = renew and renew.units
    if not units or not (units[1] or (renewUnits and renewUnits[1])) then
        return "player"
    end
    for i = 1, #units do
        if units[i] == "player" then
            return "player"
        end
    end
    local spellID = KnownRank(buff)
    local unmeasured
    for i = 1, #units do
        local reach = Roster.CastRange(units[i], spellID)
        if reach then
            return units[i]
        elseif reach == nil and not unmeasured then
            unmeasured = units[i]
        end
    end
    local soonest
    if renew and renewUnits then
        local remaining = renew.remaining
        for i = 1, #renewUnits do
            local unit = renewUnits[i]
            if (not soonest or remaining[unit] < remaining[soonest]) and Roster.CastRange(unit, spellID) == true then
                soonest = unit
            end
        end
    end
    return soonest or unmeasured
end

---@param buff GroupBuff
---@param category GroupBuffCategory
---@return string? unit nil: default targeting
---@return boolean? blocked No valid target: the pin is not in the group, or no member who needs the buff is in range
function Reminders.GetCastUnit(buff, category)
    local target = BuffTargets.Resolve(buff, category)
    if target == "group" then
        if not buff.castOnMissing then
            return "player"
        end
        local unit = MissingUnit(buff)
        if unit then
            return unit
        end
        return nil, true
    end
    if target == "self" then
        return "player"
    end
    if target == "anyone" then
        return nil
    end
    local pinned = buff.pinnedTarget and buff.pinnedTarget()
    if pinned then
        local unit = ValidUnitOfName(pinned)
        if unit then
            return unit
        end
        -- A dead or offline member is still in the group. The cast fails, but on the pin only.
        if Plain(UnitExists(pinned)) == true then
            return pinned
        end
        return nil, true
    end
    local name = TargetMemory.Get(buff.key)
    local unit = name and ValidUnitOfName(name)
    if unit then
        return unit
    end
    -- The memory of a tankOrSelf buff holds the tank that lacks it. With none, the player.
    if target == "tankOrSelf" then
        return "player"
    end
    unit = buff.fallbackRole and ValidUnitOfRole(buff.fallbackRole)
    if unit then
        return unit
    end
    if target == "allyOrSelf" and BR.GameContext.IsAlone() then
        return "player"
    end
    return nil
end
