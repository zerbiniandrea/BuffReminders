local _, ns = ...
---@class BR
local BR = ns

-- /br debug: while on, prints the values behind a cast of the player that the game bounces
-- ("A more powerful spell is already active"), and the members that a group buff cast misses.
-- The output names the auras on the target with their points, so that a bug report shows the
-- blocker. It also prints which cast payloads are secret, and the auras and the cast memory
-- around a death. The toggle lasts for the session. The output is not localized, like the other
-- diagnostics.

local PREFIX = "|cff00ccffBuffReminders debug:|r "
-- The group cast lands on the members after the cast event.
local GROUP_CHECK_DELAY = 1
-- A bounce error that comes later than this after the last cast is not from that cast.
local CAST_MATCH_WINDOW = 2
local ALIVE_CHECK_DELAY = 1
local UNREADABLE = "  auras are unreadable in combat. Cast again out of combat."

---@class CastDebugBuff
---@field auraIDs number[] Every aura that counts as the buff
---@field castBlocked? fun(unit: string): boolean
---@field classWide boolean The group cast reaches the class of its target, not the subgroup

---@class CastDebugCast
---@field spellID? number nil: the event carried a secret ID
---@field targetName string
---@field time number

local frame = CreateFrame("Frame")
local active = false
---@type CastDebugCast?
local lastCast
-- The auras of the living player at the last plain read.
---@type string?
local lastAuras
local lastAurasAt = 0
local deathPending = false

---@param ... any
local function Line(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    print(PREFIX .. table.concat(parts, " "))
end

---@param spellID number?
---@return string
local function SpellLabel(spellID)
    if not spellID then
        return "unknown spell"
    end
    return (BR.GetSpellName(spellID) or "?") .. " " .. spellID
end

---Single-target and group spells of the raid buffs, read at call time because features add ranks at load.
---@return table<number, CastDebugBuff> single
---@return table<number, CastDebugBuff> group
local function BuffSpells()
    local single, group = {}, {}
    ---@param spellIDs number|number[]
    ---@param buff CastDebugBuff
    local function AddSingle(spellIDs, buff)
        for _, id in ipairs(type(spellIDs) == "table" and spellIDs or { spellIDs }) do
            single[id] = buff
        end
    end
    ---@param ranks GroupCastRank[]?
    ---@param buff CastDebugBuff
    local function AddGroup(ranks, buff)
        for _, rank in ipairs(ranks or {}) do
            group[rank.spellID] = buff
        end
    end
    for _, buff in ipairs(BR.BuffData.buffTables.raid) do
        local grid = buff.classChoices
        if grid then
            for _, choice in ipairs(grid.choices) do
                local entry = {
                    auraIDs = choice.auraIDs or choice.spellIDs,
                    castBlocked = choice.castBlocked,
                    classWide = true,
                }
                AddSingle(choice.spellIDs, entry)
                AddGroup(choice.groupCast, entry)
            end
        else
            local spellIDs = buff.spellID
            local entry = {
                auraIDs = type(spellIDs) == "table" and spellIDs or { spellIDs },
                castBlocked = buff.castBlocked,
                classWide = false,
            }
            AddSingle(spellIDs, entry)
            if buff.castSpellID then
                AddSingle(buff.castSpellID, entry)
            end
            AddGroup(buff.groupCast, entry)
        end
    end
    return single, group
end

---The group unit with this name, or the current target when no member has it.
---@param name string
---@return string?
local function UnitByName(name)
    local short = Ambiguate(name, "short")
    if BR.Secret.Plain(UnitName("player")) == short then
        return "player"
    end
    for _, data in ipairs(BR.GameContext.Roster.GetValidUnits()) do
        if data.name and Ambiguate(data.name, "short") == short then
            return data.unit
        end
    end
    if BR.Secret.Plain(UnitName("target")) == short then
        return "target"
    end
    return nil
end

---@param unit string
local function PrintAuras(unit)
    local AuraField = BR.Secret.AuraField
    local parts = {}
    local index = 1
    local aura = BR.Secret.AuraByIndex(unit, index, "HELPFUL")
    while aura do
        local id = AuraField(aura, "spellId")
        local points = AuraField(aura, "points")
        local values = {}
        for _, value in ipairs(type(points) == "table" and points or {}) do
            values[#values + 1] = tostring(BR.Secret.Plain(value))
        end
        parts[#parts + 1] = tostring(id)
            .. " "
            .. tostring(AuraField(aura, "name"))
            .. " ["
            .. table.concat(values, ",")
            .. "]"
        index = index + 1
        aura = BR.Secret.AuraByIndex(unit, index, "HELPFUL")
    end
    Line("  auras:", #parts > 0 and table.concat(parts, ", ") or "none")
end

---@param unit string
---@return string
local function UnitLabel(unit)
    local name = BR.Secret.Plain(UnitName(unit))
    return tostring(name) .. ", level " .. tostring(BR.Secret.Plain(UnitLevel(unit)))
end

---@param message string
local function OnBounce(message)
    local cast = lastCast
    if not cast or GetTime() - cast.time > CAST_MATCH_WINDOW then
        Line(SpellLabel(nil), "->", message)
        return
    end
    local unit = UnitByName(cast.targetName)
    local single, group = BuffSpells()
    local castID = cast.spellID
    local buff = castID and (single[castID] or group[castID])
    Line(SpellLabel(cast.spellID), "on", unit and UnitLabel(unit) or cast.targetName, "->", message)
    if not unit then
        Line("  the target is not in the group")
        return
    end
    if BR.Restrictions.AurasRestricted() then
        Line(UNREADABLE)
        return
    end
    if buff then
        local castBlocked = buff.castBlocked
        local blocked = "no check"
        if castBlocked then
            blocked = tostring(castBlocked(unit))
        end
        Line("  addon: has buff =", BR.Auras.Has(unit, buff.auraIDs), "| cast blocked =", blocked)
    end
    PrintAuras(unit)
end

---Prints the members that the group cast reaches and that still lack the buff.
---@param spellID number
---@param buff CastDebugBuff
---@param targetUnit string
local function CheckGroupCast(spellID, buff, targetUnit)
    if BR.Restrictions.AurasRestricted() then
        Line(SpellLabel(spellID), "group cast:", UNREADABLE)
        return
    end
    local Roster = BR.GameContext.Roster
    local targetClass = BR.Secret.Plain(select(2, UnitClass(targetUnit)))
    local targetGroup = Roster.GroupRankSubgroup(targetUnit)
    if not targetGroup and not buff.classWide then
        Line(SpellLabel(spellID), "group cast: the target is not in the group")
        return
    end
    local missed = 0
    for _, data in ipairs(Roster.GetValidUnits()) do
        local reached
        if buff.classWide then
            reached = data.class ~= nil and data.class == targetClass
        else
            reached = Roster.GroupRankSubgroup(data.unit) == targetGroup
        end
        if
            reached
            and data.isPlayer
            and not data.isPhased
            and Roster.CastRange(data.unit, spellID) == true
            and not BR.Auras.Has(data.unit, buff.auraIDs)
        then
            missed = missed + 1
            Line("  missed", UnitLabel(data.unit))
            PrintAuras(data.unit)
        end
    end
    Line(
        SpellLabel(spellID),
        "group cast:",
        missed == 0 and "every member in range has the buff" or (missed .. " missed")
    )
end

---@param spellID number?
local function OnCastSucceeded(spellID)
    local cast = lastCast
    if not spellID or not cast or cast.spellID ~= spellID then
        return
    end
    local _, group = BuffSpells()
    local buff = group[spellID]
    local unit = buff and UnitByName(cast.targetName)
    if buff and unit then
        C_Timer.After(GROUP_CHECK_DELAY, function()
            if active then
                CheckGroupCast(spellID, buff, unit)
            end
        end)
    end
end

---@param value any
---@return string
local function Secrecy(value)
    if issecretvalue(value) then
        return "SECRET"
    end
    return "plain " .. tostring(value)
end

---@return string
local function ContextLabel()
    local _, instanceType = IsInInstance()
    return ("| auras restricted = %s, in combat = %s, instance = %s"):format(
        tostring(BR.Restrictions.AurasRestricted()),
        tostring(BR.GameContext.IsInCombat()),
        tostring(instanceType)
    )
end

---@return string? auras nil while auras are unreadable
local function PlayerAuraNames()
    if BR.Restrictions.AurasRestricted() then
        return nil
    end
    local AuraField = BR.Secret.AuraField
    local parts = {}
    for _, aura in BR.Auras.Each("player", "HELPFUL") do
        parts[#parts + 1] = tostring(AuraField(aura, "name")) .. " " .. tostring(AuraField(aura, "spellId"))
    end
    return #parts > 0 and table.concat(parts, ", ") or "none"
end

local function RememberAuras()
    if BR.GameContext.IsDeadOrGhost() then
        return
    end
    local auras = PlayerAuraNames()
    if auras then
        lastAuras, lastAurasAt = auras, GetTime()
    end
end

---@param moment string
local function PrintDeathState(moment)
    Line(moment, ContextLabel())
    Line("  auras now:", PlayerAuraNames() or "unreadable")
    local tables = BR.BuffData.buffTables
    for _, list in ipairs({ tables.raid, tables.self }) do
        for _, buff in ipairs(list) do
            if buff.castMemory and buff.class == BR.GameContext.PLAYER_CLASS then
                local recorded, remaining = BR.CastMemory.Read(buff)
                Line("  cast memory:", buff.name, recorded, remaining or "")
            end
        end
    end
end

local function OnAlive()
    C_Timer.After(ALIVE_CHECK_DELAY, function()
        -- A release of the spirit fires PLAYER_ALIVE for a ghost.
        if active and deathPending and not BR.GameContext.IsDeadOrGhost() then
            deathPending = false
            PrintDeathState("alive again")
            RememberAuras()
        end
    end)
end

frame:SetScript("OnEvent", function(_, event, ...)
    if event == "UNIT_SPELLCAST_SENT" then
        local _, targetName, _, spellID = ...
        Line("sent: target", Secrecy(targetName), "| spell", Secrecy(spellID), ContextLabel())
        lastCast =
            { spellID = BR.Secret.Plain(spellID), targetName = BR.Secret.Plain(targetName) or "", time = GetTime() }
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local _, _, spellID = ...
        local plainID = BR.Secret.Plain(spellID)
        Line("succeeded:", plainID and "plain " .. SpellLabel(plainID) or Secrecy(spellID), ContextLabel())
        OnCastSucceeded(plainID)
    elseif event == "UNIT_AURA" then
        RememberAuras()
    elseif event == "PLAYER_DEAD" then
        deathPending = true
        if lastAuras then
            Line(("last readable auras, read %d s before death:"):format(GetTime() - lastAurasAt), lastAuras)
        else
            Line("no readable auras before death")
        end
        PrintDeathState("dead")
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        OnAlive()
    elseif event == "UI_ERROR_MESSAGE" then
        local _, message = ...
        if message == SPELL_FAILED_AURA_BOUNCED then
            OnBounce(message)
        end
    end
end)

local function Toggle()
    active = not active
    if active then
        BR.Client.RegisterEvent(frame, "UNIT_SPELLCAST_SENT", "player")
        BR.Client.RegisterEvent(frame, "UNIT_SPELLCAST_SUCCEEDED", "player")
        BR.Client.RegisterEvent(frame, "UI_ERROR_MESSAGE")
        BR.Client.RegisterEvent(frame, "UNIT_AURA", "player")
        BR.Client.RegisterEvent(frame, "PLAYER_DEAD")
        BR.Client.RegisterEvent(frame, "PLAYER_ALIVE")
        BR.Client.RegisterEvent(frame, "PLAYER_UNGHOST")
        RememberAuras()
        Line("on until the next /reload. Cast the buff again to print what blocks it. /br debug turns it off.")
    else
        frame:UnregisterAllEvents()
        lastCast, lastAuras, deathPending = nil, nil, false
        Line("off")
    end
end

BR.CastDebug = { Toggle = Toggle }
