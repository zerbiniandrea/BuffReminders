local _, ns = ...
---@class BR
local BR = ns

-- Cached facts of the group and its members. The module keeps the last plain spec, class
-- and role of each ally.

local Plain = BR.Secret.Plain
local Difficulty = BR.Difficulty
local GetDifficultyIDCached = BR.GameContext.GetDifficultyID
local GetPlayerSpecId = BR.GameContext.Spec.GetPlayerSpecId

-- LibSpecialization: provides ally spec IDs via addon comms. Optional.
local LibSpec = LibStub and LibStub("LibSpecialization", true)

local playerName = GetUnitName("player", true)

local Roster = {}

---@class RosterUnit
---@field unit string
---@field class string? nil when the class read came back secret with nothing cached
---@field isPlayer boolean
---@field name string?
---@field isPhased boolean True when the unit is in another phase or out of broadcast range
---@field inPlayerParty boolean True when the unit is in the player's raid subgroup, or not in a raid
---@field casterLevel integer? nil for a member who cannot cast here: an NPC, a phased member, or an unknown class

-- Valid group members of the current refresh. A phased ally stays in the list with
-- `isPhased`, so a buff on it still counts as covered. A counting path skips a phased
-- member that lacks the buff. Callers hold this table: clear it in place, never reassign it.
---@type RosterUnit[]
local currentValidUnits = {}

-- Whether the player is a tank (nil = not read since the last role event).
---@type boolean?
local cachedPlayerTank = nil
-- Main Tank marks by unit token, cleared on role events.
---@type table<string, boolean>
local cachedMainTanks = {}

-- Player name -> spec ID. The player has an entry too, so one lookup serves every member.
---@type table<string, number>
local allySpecCache = {}

-- Last class / role seen as a plain value, per group member name. UnitClass and
-- UnitGroupRolesAssigned return secrets once a unit's identity is secret, so these
-- carry the value across restricted contexts.
---@type table<string, string>
local allyClassCache = {}
---@type table<string, string>
local allyRoleCache = {}

-- Every name-keyed ally cache, so roster pruning walks one list. Holds references:
-- clear any of them with wipe(), never by reassigning.
local nameKeyedAllyCaches = { allySpecCache, allyClassCache, allyRoleCache }

local includeNPCsInCounting = false

-- Names of every member in the last snapshot, the dead and the disconnected included.
---@type table<string, true>
local activeNames = {}

-- Each refresh reuses the unit entry tables of this pool.
---@type RosterUnit[]
local unitEntryPool = {}
local unitEntryPoolSize = 0

---The unit token of the group member at an index: raidN in a raid, else the player and then partyN.
---@param inRaid boolean
---@param index number
---@return string
local function GroupUnit(inRaid, index)
    if inRaid then
        return "raid" .. index
    end
    if index == 1 then
        return "player"
    end
    return "party" .. (index - 1)
end

---Get a unit entry from the pool or create a new one
---@param unit string
---@param class string?
---@param isPlayer boolean
---@param name string?
---@param isPhased boolean
---@param inPlayerParty boolean
---@return RosterUnit
local function AcquireUnitEntry(unit, class, isPlayer, name, isPhased, inPlayerParty)
    local entry
    if unitEntryPoolSize > 0 then
        entry = unitEntryPool[unitEntryPoolSize]
        unitEntryPool[unitEntryPoolSize] = nil
        unitEntryPoolSize = unitEntryPoolSize - 1
        entry.unit = unit
        entry.class = class
        entry.isPlayer = isPlayer
        entry.name = name
        entry.isPhased = isPhased
        entry.inPlayerParty = inPlayerParty
    else
        entry = {
            unit = unit,
            class = class,
            isPlayer = isPlayer,
            name = name,
            isPhased = isPhased,
            inPlayerParty = inPlayerParty,
        }
    end
    return entry
end

---Return all current unit entries to the pool for reuse
local function RecycleUnitEntries()
    for i = 1, #currentValidUnits do
        unitEntryPoolSize = unitEntryPoolSize + 1
        unitEntryPool[unitEntryPoolSize] = currentValidUnits[i]
        currentValidUnits[i] = nil
    end
end

-- Max level per class of the players in the current refresh
---@type table<ClassName, number>
local classMaxLevels = {}
-- The same, for the members in the player's raid subgroup only
---@type table<ClassName, number>
local partyClassMaxLevels = {}

---@param unit string
---@return boolean? isPlayer nil when the answer is secret
local function IsPlayerUnit(unit)
    return Plain(UnitIsUnit(unit, "player"))
end

-- Raid subgroup per raid unit token, and the player's own subgroup under "player"
---@type table<string, number>
local raidSubgroups = {}
local raidSubgroupsValid = false

-- Only a party-reach buff reads raid subgroups, so a client without one skips the roster scan
local hasPartyReachBuff = false
for _, list in ipairs({ BR.BuffData.buffTables.raid, BR.BuffData.buffTables.presence }) do
    for _, buff in ipairs(list) do
        if buff.reach == "party" then
            hasPartyReachBuff = true
        end
    end
end

---@return table<string, number>
local function GetRaidSubgroups()
    if raidSubgroupsValid then
        return raidSubgroups
    end
    wipe(raidSubgroups)
    for i = 1, GetNumGroupMembers() do
        local unit = "raid" .. i
        local _, _, subgroup = GetRaidRosterInfo(i)
        subgroup = Plain(subgroup)
        raidSubgroups[unit] = subgroup
        if IsPlayerUnit(unit) then
            raidSubgroups.player = subgroup
        end
    end
    -- A secret roster read leaves the player's subgroup unknown, so the next refresh reads again
    raidSubgroupsValid = raidSubgroups.player ~= nil
    return raidSubgroups
end

---Whether a raid marks the unit as Main Tank. A secret answer reads as false and stays uncached.
---@param unit string
---@return boolean
local function IsMainTank(unit)
    local known = cachedMainTanks[unit]
    if known ~= nil then
        return known
    end
    if not GetPartyAssignment then
        return false
    end
    local marked = Plain(GetPartyAssignment("MAINTANK", unit))
    if marked == nil then
        return false
    end
    known = marked == true or marked == 1
    cachedMainTanks[unit] = known
    return known
end

---A tank has the TANK role or a Main Tank mark. Classic groups often use only the mark.
---@return boolean
function Roster.IsPlayerTank()
    if cachedPlayerTank == nil then
        cachedPlayerTank = Plain(UnitGroupRolesAssigned("player")) == "TANK" or IsMainTank("player")
    end
    return cachedPlayerTank
end

---Whether an existing unit is a valid buff target. The caller must make sure that
---the unit exists. A phased ally passes.
---@param unit string
---@return boolean
local function IsValidBuffTarget(unit)
    return not UnitIsDeadOrGhost(unit) and UnitIsConnected(unit) and UnitCanAssist("player", unit)
end

---Whether a unit is in another phase than the player or out of broadcast range.
---@param unit string
---@return boolean
local function IsUnitPhased(unit)
    -- A secret phase reason reads as "not phased". It is non-nil, so an unguarded
    -- compare marks every member phased.
    return not UnitIsVisible(unit) or Plain(UnitPhaseReason(unit)) ~= nil
end

---Build the list of valid units for the current refresh.
function Roster.Snapshot()
    RecycleUnitEntries()
    wipe(classMaxLevels)
    wipe(partyClassMaxLevels)
    wipe(activeNames)

    allySpecCache[playerName] = GetPlayerSpecId()

    -- Only the NPC companions of follower dungeons and delves can receive player buffs.
    -- Other content, for example Legion artifact quests, has allied NPCs that cannot.
    do
        local difficultyID = GetDifficultyIDCached()
        includeNPCsInCounting = difficultyID == Difficulty.FollowerDungeon or difficultyID == Difficulty.Delve
    end

    local inRaid = IsInRaid()
    local groupSize = GetNumGroupMembers()

    -- Solo has no roster, so it reads as a group of one, and the player passes the same filters.
    local memberCount = groupSize == 0 and 1 or groupSize

    -- An unknown player subgroup counts every raid member as the player's party
    local subgroups = inRaid and hasPartyReachBuff and GetRaidSubgroups()
    local playerSubgroup = subgroups and subgroups.player

    for i = 1, memberCount do
        local unit = GroupUnit(inRaid, i)

        if UnitExists(unit) then
            local name = GetUnitName(unit, true)
            if name then
                activeNames[name] = true
            end
            if IsValidBuffTarget(unit) then
                -- The class is a table key, and a secret key throws.
                local _, class = UnitClass(unit)
                class = Plain(class)
                if name then
                    if class then
                        allyClassCache[name] = class
                    else
                        class = allyClassCache[name]
                    end
                end
                local isPlayer = UnitIsPlayer(unit)
                local isPhased = IsUnitPhased(unit)
                local inPlayerParty = not playerSubgroup or (subgroups and subgroups[unit]) == playerSubgroup
                local entry = AcquireUnitEntry(unit, class, isPlayer, name, isPhased, inPlayerParty)
                entry.casterLevel = nil
                currentValidUnits[#currentValidUnits + 1] = entry
                -- A phased ally does not count as a caster, for example a priest outside the dungeon.
                if isPlayer and class and not isPhased then
                    local level = UnitLevel(unit)
                    entry.casterLevel = level
                    if not classMaxLevels[class] or level > classMaxLevels[class] then
                        classMaxLevels[class] = level
                    end
                    if inPlayerParty and (not partyClassMaxLevels[class] or level > partyClassMaxLevels[class]) then
                        partyClassMaxLevels[class] = level
                    end
                end
            end
        end
    end
end

---Members who can receive a cast, from the last snapshot. Every call returns the same table.
---@return RosterUnit[]
function Roster.GetValidUnits()
    return currentValidUnits
end

---The group unit of a character name: a roster name, else a name that the game
---resolves, such as a pin typed without its realm.
---@param name string
---@return string?
function Roster.ValidUnitOfName(name)
    for _, data in ipairs(currentValidUnits) do
        if data.name == name then
            return data.unit
        end
    end
    if Plain(UnitExists(name)) ~= true then
        return nil
    end
    for _, data in ipairs(currentValidUnits) do
        if Plain(UnitIsUnit(data.unit, name)) == true then
            return data.unit
        end
    end
    return nil
end

---Number of valid units of a class, the player included.
---@param class string
---@return integer
function Roster.CountClass(class)
    local count = 0
    for _, data in ipairs(currentValidUnits) do
        if data.class == class then
            count = count + 1
        end
    end
    return count
end

---Spec ID per member name. Every call returns the same table.
---@return table<string, number>
function Roster.GetAllySpecs()
    return allySpecCache
end

---Names of every member in the last snapshot. Every call returns the same table.
---@return table<string, true>
function Roster.GetActiveNames()
    return activeNames
end

---Whether NPCs count toward buff coverage, from the last snapshot.
---@return boolean
function Roster.IncludesNPCs()
    return includeNPCsInCounting
end

---Check if any group member of the given class meets the level requirement
---@param requiredClass ClassName
---@param levelRequired? number
---@param reach? BuffReach "party" looks only in the player's raid subgroup
---@return boolean
function Roster.HasCasterForBuff(requiredClass, levelRequired, reach)
    local maxLevel = (reach == "party" and partyClassMaxLevels or classMaxLevels)[requiredClass]
    if not maxLevel then
        return false
    end
    return not levelRequired or maxLevel >= levelRequired
end

---Assigned role of a group member, or nil when it does not resolve. A secret role falls
---back to the last plain role of the name.
---@param data {unit: string, name: string?}
---@return string?
function Roster.GetUnitRole(data)
    local role = Plain(UnitGroupRolesAssigned(data.unit))
    if not data.name then
        return role
    end
    if role then
        allyRoleCache[data.name] = role
    else
        role = allyRoleCache[data.name]
    end
    return role
end

---@param data {unit: string, name: string?}
---@return boolean
function Roster.IsUnitTank(data)
    return Roster.GetUnitRole(data) == "TANK" or IsMainTank(data.unit)
end

---Whether a cast reaches the unit. The spell gives its own range. Without a spell, or
---when the game cannot check it, the standard range of a helpful spell applies.
---nil: unmeasured, because the game did not check the range or the answer is secret.
---@param unit string
---@param spellID? number Any known rank. The ranks of a spell share one range
---@return boolean?
function Roster.CastRange(unit, spellID)
    if unit == "player" then
        return true
    end
    if spellID then
        local inSpellRange = Plain(C_Spell.IsSpellInRange(spellID, unit))
        if inSpellRange ~= nil then
            return inSpellRange
        end
    end
    local inRange, checked = UnitInRange(unit)
    if Plain(inRange) == true then
        return true
    end
    if Plain(checked) == true then
        return false
    end
    return nil
end

---The subgroup that a group rank reaches the unit through. A party is subgroup 0.
---@param unit string A group unit token, or "player"
---@return number? nil when the raid roster read leaves the subgroup unknown
function Roster.GroupRankSubgroup(unit)
    if not IsInRaid() then
        return 0
    end
    return GetRaidSubgroups()[unit]
end

---@alias CastReach "reached"|"missed"|"unknown"

---Whether a cast of the player on the named target lands on the player too.
---@param targetName string
---@param isGroupRank boolean The cast covers the subgroup of its target
---@return CastReach
function Roster.CastReachesPlayer(targetName, isGroupRank)
    local unit = Roster.ValidUnitOfName(targetName)
    if not unit then
        return "unknown"
    end
    local reached
    if isGroupRank then
        local group, playerGroup = Roster.GroupRankSubgroup(unit), Roster.GroupRankSubgroup("player")
        if group and playerGroup then
            reached = group == playerGroup
        end
    else
        reached = IsPlayerUnit(unit)
    end
    if reached == nil then
        return "unknown"
    end
    return reached and "reached" or "missed"
end

---@type table<number, string>
local groupRankTargets = {}

---The target of a group rank for each subgroup that the rank reaches. The rank lands on
---the party of its target, so a cast on the player reaches the player's subgroup at any
---distance. Another subgroup needs a member in the cast range.
---@param spellID number The group rank
---@return table<number, string> targets Every call returns the same table. Empty when the player's subgroup is unknown
function Roster.GroupRankTargets(spellID)
    wipe(groupRankTargets)
    local playerGroup = Roster.GroupRankSubgroup("player")
    if not playerGroup then
        return groupRankTargets
    end
    groupRankTargets[playerGroup] = "player"
    if not IsInRaid() then
        return groupRankTargets
    end
    for _, data in ipairs(currentValidUnits) do
        local group = Roster.GroupRankSubgroup(data.unit)
        if
            group
            and not groupRankTargets[group]
            and not data.isPhased
            and Roster.CastRange(data.unit, spellID) == true
        then
            groupRankTargets[group] = data.unit
        end
    end
    return groupRankTargets
end

---@type boolean?
local cachedIsAlone = nil

---Whether the player has no allies in the group: open-world solo or a solo scenario.
---GetNumGroupMembers() reports 0 in open-world solo and 1 in a solo scenario.
---@return boolean
function Roster.IsAlone()
    if cachedIsAlone == nil then
        cachedIsAlone = GetNumGroupMembers() <= 1
    end
    return cachedIsAlone
end

local function InvalidateAloneCache()
    cachedIsAlone = nil
end

---@type boolean?
local cachedHealerInGroup = nil

---Whether any group member has the HEALER role. Roles read as plain values outside restricted
---contexts only, so a secret role reads as no healer.
---@return boolean
function Roster.HasHealerInGroup()
    if cachedHealerInGroup ~= nil then
        return cachedHealerInGroup
    end
    local result = false
    local num = GetNumGroupMembers()
    if num > 1 then
        local inRaid = IsInRaid()
        for i = 1, num do
            local unit = GroupUnit(inRaid, i)
            if UnitExists(unit) and Plain(UnitGroupRolesAssigned(unit)) == "HEALER" then
                result = true
                break
            end
        end
    end
    cachedHealerInGroup = result
    return result
end

local function InvalidateHealerCache()
    cachedHealerInGroup = nil
end

---@return boolean changed Whether the player's tank state changed
local function InvalidateTankCache()
    wipe(cachedMainTanks)
    local wasTank = cachedPlayerTank
    cachedPlayerTank = nil
    return wasTank ~= nil and Roster.IsPlayerTank() ~= wasTank
end

local function InvalidateSubgroupCache()
    raidSubgroupsValid = false
end

-- A name can read unresolved for a moment, and a prune then evicts a member whose class
-- and role the restricted fallback still needs. So the prune runs on roster events only.

---Drop the spec, class and role of players who left the group. Keeps the entries of current members.
local function PruneAllyCaches()
    local currentNames = {}
    currentNames[playerName] = true
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local name = GetUnitName("raid" .. i, true)
            if name then
                currentNames[name] = true
            end
        end
    else
        for i = 1, GetNumGroupMembers() - 1 do
            local name = GetUnitName("party" .. i, true)
            if name then
                currentNames[name] = true
            end
        end
    end
    for _, cache in ipairs(nameKeyedAllyCaches) do
        for name in pairs(cache) do
            if not currentNames[name] then
                cache[name] = nil
            end
        end
    end
end

-- An ally without LibSpecialization reports no spec, so the beneficiary check falls back to the class.
if LibSpec then
    local callbackTable = {}
    LibSpec.RegisterGroup(callbackTable, function(specId, _role, _position, sender, _talentString)
        if not sender then
            return
        end
        local oldSpec = allySpecCache[sender]
        if oldSpec == specId then
            return
        end
        allySpecCache[sender] = specId
        -- A known ally's spec change alters beneficiary counts, so ask for a render.
        if oldSpec then
            BR.CallbackRegistry:TriggerEvent("RenderRequested", false)
        end
    end)
end

BR.GameContext.Roster = Roster

BR.GameContext.RegisterCache("tank", InvalidateTankCache)
BR.GameContext.RegisterCache("subgroup", InvalidateSubgroupCache)
BR.GameContext.RegisterCache("allies", PruneAllyCaches)
BR.GameContext.RegisterCache("alone", InvalidateAloneCache)
BR.GameContext.RegisterCache("healer", InvalidateHealerCache)
