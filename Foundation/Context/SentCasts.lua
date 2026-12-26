local _, ns = ...
---@class BR
local BR = ns

-- Links the success of a player cast to its target. UNIT_SPELLCAST_SUCCEEDED names no target, so the
-- cast GUID links it to UNIT_SPELLCAST_SENT.

local Plain = BR.Secret.Plain

local SentCasts = {}

---@class SentCastSubscriber
---@field onSent fun(spellID: number, targetName: string?): string?
---@field onSucceeded fun(spellID: number, keptName: string?)
---@field guid? string The last cast whose target the subscriber keeps
---@field keptName? string

---@type SentCastSubscriber[]
local subscribers = {}

local eventHandlers = {
    UNIT_SPELLCAST_SENT = function(_, targetName, castGUID, spellID)
        local id, guid = Plain(spellID), Plain(castGUID)
        if not id or not guid then
            return
        end
        for _, subscriber in ipairs(subscribers) do
            local ok, name = xpcall(subscriber.onSent, geterrorhandler(), id, Plain(targetName))
            if ok and name then
                subscriber.guid, subscriber.keptName = guid, name
            end
        end
    end,
    UNIT_SPELLCAST_SUCCEEDED = function(_, castGUID, spellID)
        local id, guid = Plain(spellID), Plain(castGUID)
        if not id then
            return
        end
        for _, subscriber in ipairs(subscribers) do
            local name
            if guid and guid == subscriber.guid then
                name = subscriber.keptName
                subscriber.guid, subscriber.keptName = nil, nil
            end
            xpcall(subscriber.onSucceeded, geterrorhandler(), id, name)
        end
    end,
}

---@param onSent fun(spellID: number, targetName: string?): string? Returns the name to keep until the success, or nil to keep none
---@param onSucceeded fun(spellID: number, keptName: string?) Runs for every cast. Without a kept name, the target is unknown
function SentCasts.Subscribe(onSent, onSucceeded)
    if #subscribers == 0 then
        local frame = CreateFrame("Frame")
        BR.Client.RegisterEvent(frame, "UNIT_SPELLCAST_SENT", "player")
        BR.Client.RegisterEvent(frame, "UNIT_SPELLCAST_SUCCEEDED", "player")
        frame:SetScript("OnEvent", function(_, event, ...)
            eventHandlers[event](...)
        end)
    end
    subscribers[#subscribers + 1] = { onSent = onSent, onSucceeded = onSucceeded }
end

BR.SentCasts = SentCasts
