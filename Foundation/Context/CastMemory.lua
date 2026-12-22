local _, ns = ...
---@class BR
local BR = ns

-- The state of a buff on the player while auras are secret: the last plain aura read, then the casts
-- of the player, the death of the player and the expiry. Covers the buffs of the player's class that
-- set castMemory.

local Plain = BR.Secret.Plain
local AuraField = BR.Secret.AuraField
local GameContext = BR.GameContext
local AsSpellList = GameContext.Spells.AsList
local CountClass = GameContext.Roster.CountClass
local CastReachesPlayer = GameContext.Roster.CastReachesPlayer
local FindPlayer = BR.Auras.FindPlayer
local playerClass = GameContext.PLAYER_CLASS
local GetTime = GetTime
local ipairs = ipairs

-- The aura lands after the cast event, so a read this soon after the cast can miss it.
local AURA_LAND_SECONDS = 1

---@alias RecordedPresence "unknown"|"absent"|"present"

---@class CastMemoryRecord
---@field spellID SpellID
---@field trust CastMemoryTrust
---@field takesTarget boolean The cast can land on another member
---@field castBlocked? fun(unit: string): boolean
---@field renewBlocked? fun(unit: string): boolean
---@field presence RecordedPresence
---@field expiresAt? number GetTime()-based end of a present buff. nil: the buff never ends
---@field duration? number Duration that a cast gives. nil: the buff never ends
---@field castAt? number GetTime() of the last cast since the last death that can have reached the player

---@type CastMemoryRecord[]
local records = {}
---@type table<BuffDef, CastMemoryRecord>
local recordByBuff = {}
---@type table<number, CastMemoryRecord>
local recordBySpell = {}
---@type table<number, true>
local isGroupRank = {}

---@param list (RaidBuff|SelfBuff)[]
local function AddRecords(list)
    for _, buff in ipairs(list) do
        local trust, spellID = buff.castMemory, buff.spellID
        if trust and spellID and buff.class == playerClass then
            ---@type CastMemoryRecord
            local record = {
                spellID = spellID,
                trust = trust,
                takesTarget = buff.castOnMissing == true,
                castBlocked = buff.castBlocked,
                renewBlocked = buff.renewBlocked,
                presence = "unknown",
                duration = buff.assumedDuration,
            }
            records[#records + 1] = record
            recordByBuff[buff] = record
            for _, id in ipairs(AsSpellList(spellID)) do
                recordBySpell[id] = record
            end
            for _, rank in ipairs(buff.groupCast or {}) do
                isGroupRank[rank.spellID] = true
            end
        end
    end
end

AddRecords(BR.BuffData.buffTables.raid)
AddRecords(BR.BuffData.buffTables.self)

local CastMemory = {}

---Record the live auras of the player. Call it only while auras are readable.
function CastMemory.Seed()
    for _, record in ipairs(records) do
        local aura = FindPlayer(record.spellID)
        if aura then
            record.expiresAt = nil
            local duration = AuraField(aura, "duration")
            if duration then
                record.duration = duration > 0 and duration or nil
            end
            local expiresAt = AuraField(aura, "expirationTime")
            -- A present record warns before its end, and the player cannot renew a stronger copy.
            local blocked = record.renewBlocked and record.renewBlocked("player")
            record.presence = expiresAt and not blocked and "present" or "unknown"
            if expiresAt and expiresAt > 0 then
                record.expiresAt = expiresAt
            end
        elseif not record.castAt or GetTime() - record.castAt > AURA_LAND_SECONDS then
            -- The end of the blocking aura is unseen while auras are secret.
            local blocked = record.castBlocked and record.castBlocked("player")
            record.presence, record.expiresAt = blocked and "unknown" or "absent", nil
        end
    end
end

---Forget each record that the cast of another group member can refresh unseen. Call it after each roster
---snapshot while auras are secret. The record stays unknown after that member dies or leaves.
function CastMemory.DropUntrusted()
    for _, record in ipairs(records) do
        if record.trust == "soleCaster" and CountClass(playerClass) > 1 then
            record.presence, record.expiresAt = "unknown", nil
        end
    end
end

---The recorded state of a buff on the player.
---@param buff BuffDef
---@return RecordedPresence presence
---@return number? remaining Seconds left on a present buff. nil: the buff never ends
---@return number? duration Full duration of the buff that remaining reads
function CastMemory.Read(buff)
    local record = recordByBuff[buff]
    if not record then
        return "unknown"
    end
    local expiresAt = record.expiresAt
    if record.presence ~= "present" or not expiresAt then
        return record.presence
    end
    local remaining = expiresAt - GetTime()
    if remaining <= 0 then
        return "absent"
    end
    return "present", remaining, record.duration
end

-- UNIT_SPELLCAST_SUCCEEDED names no target, so the cast GUID links it to the target of UNIT_SPELLCAST_SENT.
---@type string?
local sentGUID
---@type string?
local sentTarget

---@param castGUID string
---@param spellID number
---@return CastReach
local function SentCastReach(castGUID, spellID)
    local guid = Plain(castGUID)
    if not guid or guid ~= sentGUID or not sentTarget then
        return "unknown"
    end
    return CastReachesPlayer(sentTarget, isGroupRank[spellID] == true)
end

local eventHandlers = {
    UNIT_SPELLCAST_SENT = function(_, targetName, castGUID, spellID)
        local id = Plain(spellID)
        local record = id and recordBySpell[id]
        if record and record.takesTarget then
            sentGUID, sentTarget = Plain(castGUID), Plain(targetName)
        end
    end,
    UNIT_SPELLCAST_SUCCEEDED = function(_, castGUID, spellID)
        local id = Plain(spellID)
        local record = id and recordBySpell[id]
        if id and record then
            local reach = record.takesTarget and SentCastReach(castGUID, id) or "reached"
            if reach == "missed" then
                return
            end
            local now = GetTime()
            record.castAt = now
            if reach == "reached" then
                record.presence, record.expiresAt = "present", record.duration and now + record.duration
            else
                record.presence, record.expiresAt = "unknown", nil
            end
            BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
        end
    end,
    PLAYER_DEAD = function()
        for _, record in ipairs(records) do
            record.presence, record.expiresAt, record.castAt = "absent", nil, nil
        end
    end,
}

if #records > 0 then
    local frame = CreateFrame("Frame")
    BR.Client.RegisterEvent(frame, "UNIT_SPELLCAST_SENT", "player")
    BR.Client.RegisterEvent(frame, "UNIT_SPELLCAST_SUCCEEDED", "player")
    BR.Client.RegisterEvent(frame, "PLAYER_DEAD")
    frame:SetScript("OnEvent", function(_, event, ...)
        eventHandlers[event](...)
    end)
end

BR.CastMemory = CastMemory
