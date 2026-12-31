local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- DROP WINDOW
-- ============================================================================
-- Where a stock reminder can show: in rested areas, and for a short time elsewhere after
-- an item in the bags drops below its count.

local GameContext = BR.GameContext
local CallbackRegistry = BR.CallbackRegistry

BR.DropWindow = {}

---@class DropWindow<T>
---@field Shows fun(place: StockReminderPlace): boolean Whether the reminder can show where the player is now
---@field Subject fun(): T? The subject whose drop opened the window. nil while the window is closed

---@generic T
---@param subjects T[] When several drop at once, the first in the list opens the window
---@param isLow fun(subject: T): boolean? Must read the bags live, because the item cache can still hold the
---count from before the bag event. nil: the player does not need the subject, or its
---reminder is off
---@return DropWindow<T>
function BR.DropWindow.New(subjects, isLow)
    local timer, openSubject
    -- A drop in combat opens the window when combat ends, where the reminder can show.
    local pendingSubject
    -- Subject -> whether it is low, at this scan and at the scan before it.
    local lowNow, lowBefore = {}, {}

    local function Open(subject)
        if timer then
            timer:Cancel()
        end
        openSubject = subject
        timer = C_Timer.NewTimer(BR.DROP_WARNING_SECONDS, function()
            timer = nil
            openSubject = nil
            CallbackRegistry:TriggerEvent("RenderRequested", true)
        end)
        CallbackRegistry:TriggerEvent("RenderRequested", true)
    end

    ---Record which subjects are low.
    ---@return any dropped The first subject that became low since the last scan
    local function Scan()
        lowBefore, lowNow = lowNow, lowBefore
        wipe(lowNow)
        local dropped
        for _, subject in ipairs(subjects) do
            local low = isLow(subject)
            lowNow[subject] = low
            if low and not dropped and lowBefore[subject] == false then
                dropped = subject
            end
        end
        return dropped
    end

    local window = {
        Shows = function(place)
            return place == "always" or GameContext.IsResting() or (place == "restedOrDrop" and openSubject ~= nil)
        end,
        Subject = function()
            return openSubject
        end,
    }
    if #subjects == 0 then
        return window
    end

    local eventFrame = CreateFrame("Frame")
    BR.Client.RegisterEvent(eventFrame, "BAG_UPDATE_DELAYED")
    BR.Client.RegisterEvent(eventFrame, "PLAYER_REGEN_ENABLED")
    eventFrame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" then
            if pendingSubject then
                Open(pendingSubject)
                pendingSubject = nil
            end
            return
        end
        if not BR.aceDB then
            return
        end
        local dropped = Scan()
        if not dropped or GameContext.IsResting() then
            return
        end
        if GameContext.IsInCombat() then
            pendingSubject = dropped
        else
            Open(dropped)
        end
    end)

    -- A threshold edit or a profile change must not read as a drop at the next bag event.
    CallbackRegistry:RegisterCallback("DisplayRefresh", function()
        if BR.aceDB then
            Scan()
        end
    end)

    return window
end
