local _, ns = ...
---@class BR
local BR = ns

-- Owns the main event frame and decides when Reminders.Compute runs.
-- Each event runs GameContext.HandleEvent, then the listener handler, then the handler of this module.
-- Events set the dirty flag, and a throttled OnUpdate computes it. An urgent request computes now.
-- No compute runs before the first PLAYER_ENTERING_WORLD or while test mode is on.

local GameContext = BR.GameContext
local Reminders = BR.Reminders
local CallbackRegistry = BR.CallbackRegistry
local HandleEvent = GameContext.HandleEvent
local GetTime = GetTime

local eventFrame = CreateFrame("Frame")

local dirty = false
local dirtyMode = "full"
local lastUpdateTime = 0
local MIN_UPDATE_INTERVAL = 0.5 -- Seconds
local updateTicker
local worldEntered = false
local testModeOn = false

---@type table<string, fun(...)>?
local listener

---@param mode? RefreshMode
local function SetDirty(mode)
    dirty = true
    if mode == "full" or dirtyMode ~= "full" then
        dirtyMode = mode or "full"
    end
end

-- Buff state depends only on the player, the pet, and group-member units. Pet-heavy
-- specs cause much raidpet, partypet and nameplate aura traffic.
---@param unit string?
---@return boolean
local function IsTrackedUnit(unit)
    if not unit then
        return false
    end
    return unit == "player" or unit == "pet" or unit:match("^party%d+$") ~= nil or unit:match("^raid%d+$") ~= nil
end

-- Narrow UNIT_AURA to the player and pet when group payloads cannot matter: in combat they
-- read secret and the ticker owns group refresh, and alone there are no group units.
-- The game filters a narrow registration, so group and nameplate aura churn never reaches Lua.
local auraEventsNarrow -- nil forces the first call to register

---@return boolean
local function GroupStateIgnored()
    return GameContext.IsInCombat() or GameContext.IsAlone()
end

local function UpdateAuraEventRegistration()
    local narrow = GroupStateIgnored()
    if narrow == auraEventsNarrow then
        return
    end
    auraEventsNarrow = narrow
    if narrow then
        BR.Client.RegisterEvent(eventFrame, "UNIT_AURA", "player", "pet")
    else
        BR.Client.RegisterEvent(eventFrame, "UNIT_AURA")
        SetDirty("group") -- catch group changes missed while narrowed
    end
end

-- One armed timer for the next time-driven display change that the compute finds,
-- for example a minute tick of a text, a threshold crossing, or a weapon enchant expiry.
local nextChangeTimer, nextChangeAt
local function ArmNextChangeTimer(refreshMode)
    local delay = Reminders.GetNextTimedChange()
    local now = GetTime()
    -- A group refresh recomputes only the group categories, so its candidate set is
    -- incomplete. It keeps an earlier alarm of the last full refresh and only tightens it.
    -- An early alarm costs one extra refresh. A late alarm leaves stale text.
    if refreshMode == "group" and nextChangeAt and (not delay or now + delay >= nextChangeAt) then
        return
    end
    if nextChangeTimer then
        nextChangeTimer:Cancel()
        nextChangeTimer = nil
        nextChangeAt = nil
    end
    if not delay then
        return
    end
    if delay < 0.5 then
        delay = 0.5
    end
    nextChangeAt = now + delay
    nextChangeTimer = C_Timer.NewTimer(delay, function()
        nextChangeTimer = nil
        nextChangeAt = nil
        SetDirty("full")
    end)
end

-- A change of cast range fires no event, so a ticker re-checks the range answers of the last
-- compute and requests a compute only when one differs.
local reachTicker
local ReachTick
local function UpdateReachTicker()
    local watch = worldEntered
        and not testModeOn
        and not Reminders.hideReason
        and not GroupStateIgnored()
        and not Reminders.IsRestricted()
        and BR.Reach.Watching()
    if watch then
        if not reachTicker then
            reachTicker = C_Timer.NewTicker(1, ReachTick)
        end
    elseif reachTicker then
        reachTicker:Cancel()
        reachTicker = nil
    end
end

ReachTick = function()
    UpdateReachTicker()
    if reachTicker and Reminders.ReachChanged() then
        SetDirty("group")
    end
end

---@param refreshMode? RefreshMode
local function ComputeNow(refreshMode)
    if not worldEntered or testModeOn then
        return
    end
    refreshMode = refreshMode or "full"
    Reminders.Compute(refreshMode)
    if not Reminders.hideReason then
        ArmNextChangeTimer(refreshMode)
    end
    UpdateReachTicker()
end

local function ComputeAll()
    dirty = false
    dirtyMode = "full"
    lastUpdateTime = GetTime()
    ComputeNow("full")
end

local function StartUpdates()
    if updateTicker then
        updateTicker:Cancel()
    end
    -- In restricted contexts, secret group payloads make the aura events unreadable, so
    -- the ticker refreshes on every tick. Elsewhere, the armed next-change timer owns the
    -- time-driven updates, and the ticker fires only a slow safety refresh.
    -- NewTicker passes the ticker to its callback, and a table argument corrupts dirtyMode.
    local safetyTicks = 0
    updateTicker = C_Timer.NewTicker(3, function()
        safetyTicks = safetyTicks + 1
        if safetyTicks >= 10 or Reminders.IsRestricted() then
            safetyTicks = 0
            SetDirty("full")
        end
    end)
    eventFrame:SetScript("OnUpdate", function()
        if not dirty or testModeOn then
            return
        end
        local now = GetTime()
        if now - lastUpdateTime < MIN_UPDATE_INTERVAL then
            return
        end
        local refreshMode = dirtyMode
        dirty = false
        dirtyMode = "full"
        lastUpdateTime = now
        ComputeNow(refreshMode)
    end)
    ComputeAll()
end

-- SetDirty cannot be a handler: it takes the first event argument as its mode.
local function MarkDirty()
    SetDirty()
end

local function OnGroupChanged()
    UpdateAuraEventRegistration()
    SetDirty("group")
end

local function OnCombatEdge()
    UpdateAuraEventRegistration()
    UpdateReachTicker()
    SetDirty()
end

local function OnUnitFlags(unit)
    if IsTrackedUnit(unit) then
        if unit == "player" or unit == "pet" then
            SetDirty("full")
        else
            SetDirty("group")
        end
    end
end

local function OnPlayerUnitEvent(unit)
    if unit == "player" then
        SetDirty("full")
    end
end

local function OnPlayerUrgentEvent(unit)
    if unit == "player" then
        ComputeNow()
    end
end

---@type table<string, fun(...)>
local handlers = {
    PLAYER_ENTERING_WORLD = function()
        worldEntered = true
        -- A snooze ends at a loading screen, before the first compute of the new zone.
        Reminders.EndSnoozes("all")
        UpdateAuraEventRegistration()
        if not GameContext.IsInCombat() then
            StartUpdates()
        end
        -- Glow events can fire after a reload.
        C_Timer.After(0.5, MarkDirty)
    end,
    GROUP_ROSTER_UPDATE = OnGroupChanged,
    GROUP_FORMED = OnGroupChanged,
    -- A role can change without a roster change, and the roles decide whether the
    -- refreshment-table reminder shows.
    PLAYER_ROLES_ASSIGNED = function()
        SetDirty("group")
    end,
    PLAYER_REGEN_ENABLED = function()
        UpdateAuraEventRegistration()
        StartUpdates()
    end,
    PLAYER_REGEN_DISABLED = OnCombatEdge,
    ENCOUNTER_START = OnCombatEdge,
    ENCOUNTER_END = OnCombatEdge,
    PLAYER_UNGHOST = function()
        SetDirty("full")
    end,
    UNIT_AURA = function(unit, updateInfo)
        if not IsTrackedUnit(unit) then
            return
        end
        if unit == "player" or unit == "pet" then
            SetDirty("full")
        elseif Reminders.GroupAuraUpdateMatters(unit, updateInfo) then
            -- Most group payloads, for example HoTs, procs and debuffs, cannot affect the display
            -- and skip the rescan. The fallback ticker bounds what the filter cannot see: secret
            -- values and unrecordable instance IDs.
            SetDirty("group")
        end
    end,
    UNIT_FLAGS = OnUnitFlags,
    UNIT_CONNECTION = OnUnitFlags,
    UNIT_PHASE = OnUnitFlags,
    UNIT_PET = OnPlayerUnitEvent,
    PET_BAR_UPDATE = MarkDirty,
    UPDATE_SHAPESHIFT_FORM = MarkDirty,
    UPDATE_SHAPESHIFT_FORMS = MarkDirty,
    PET_STABLE_UPDATE = MarkDirty,
    PLAYER_DIFFICULTY_CHANGED = MarkDirty,
    -- A keystone changes the challenge map ID and the difficulty without a loading screen,
    -- so the cached instance context must refill. PLAYER_DIFFICULTY_CHANGED does not fire
    -- for every member.
    CHALLENGE_MODE_START = MarkDirty,
    CHALLENGE_MODE_COMPLETED = MarkDirty,
    CHALLENGE_MODE_RESET = MarkDirty,
    PVP_MATCH_STATE_CHANGED = MarkDirty,
    PLAYER_UPDATE_RESTING = MarkDirty,
    PLAYER_LEVEL_UP = MarkDirty,
    UPDATE_EXPANSION_LEVEL = MarkDirty,
    PLAYER_MOUNT_DISPLAY_CHANGED = MarkDirty,
    SPELL_ACTIVATION_OVERLAY_GLOW_SHOW = MarkDirty,
    SPELL_ACTIVATION_OVERLAY_GLOW_HIDE = MarkDirty,
    ACTIVE_TALENT_GROUP_CHANGED = MarkDirty,
    PLAYER_SPECIALIZATION_CHANGED = OnPlayerUrgentEvent,
    TRAIT_CONFIG_UPDATED = MarkDirty,
    SPELLS_CHANGED = MarkDirty,
    PLAYER_EQUIPMENT_CHANGED = MarkDirty,
    UPDATE_INVENTORY_DURABILITY = MarkDirty,
    -- The loadout cache clear requests no render.
    EQUIPMENT_SETS_CHANGED = MarkDirty,
    BAG_UPDATE_DELAYED = MarkDirty,
    UNIT_ENTERED_VEHICLE = OnPlayerUrgentEvent,
    UNIT_EXITED_VEHICLE = OnPlayerUrgentEvent,
}

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
    HandleEvent(event, arg1, arg2, arg3)
    local listenerHandler = listener and listener[event]
    if listenerHandler then
        -- Unlike Lua 5.1, the xpcall of WoW passes the extra arguments to the function.
        xpcall(listenerHandler, geterrorhandler(), arg1, arg2, arg3)
    end
    local handler = handlers[event]
    if handler then
        handler(arg1, arg2, arg3)
    end
end)

local SELF_REGISTERED_EVENTS = { UNIT_AURA = true }
local function RegisterIfValid(event)
    if not SELF_REGISTERED_EVENTS[event] then
        BR.Client.RegisterEvent(eventFrame, event)
    end
end

UpdateAuraEventRegistration()
for event in pairs(handlers) do
    RegisterIfValid(event)
end
for event in GameContext.EachEvent() do
    RegisterIfValid(event)
end

CallbackRegistry:RegisterCallback("RenderRequested", function(_, urgent, reason)
    if urgent then
        ComputeNow()
    else
        SetDirty()
    end
    -- Instance-group state can flip on a zone change without GROUP_ROSTER_UPDATE
    -- (delves and follower dungeons have no loading screen).
    if reason == "zoneSettled" then
        UpdateAuraEventRegistration()
    end
end)

CallbackRegistry:RegisterCallback("TestModeChanged", function(_, enabled)
    testModeOn = enabled
    if enabled then
        UpdateReachTicker()
    else
        ComputeAll()
    end
end)

local Scheduler = {}

---Set the display handlers. Call it once.
---@param eventHandlers table<string, fun(...)>
function Scheduler.SetEventListener(eventHandlers)
    assert(not listener, "Scheduler: the event listener is already set")
    listener = eventHandlers
    for event in pairs(eventHandlers) do
        RegisterIfValid(event)
    end
end

BR.Scheduler = Scheduler
