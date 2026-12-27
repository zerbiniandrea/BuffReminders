local _, ns = ...
---@class BR
local BR = ns

-- Owns the main event frame and decides when the state is computed.
-- Each event runs GameContext.HandleEvent, then the listener handlers, then the handler of this module.
-- Events set the dirty flag, and a throttled OnUpdate computes it. An urgent request computes now.
-- No compute runs before the first PLAYER_ENTERING_WORLD. In test mode, TestMode.Compute
-- publishes the sample state in place of Reminders.Compute.

local GameContext = BR.GameContext
local Reminders = BR.Reminders
local TestMode = BR.TestMode
local CallbackRegistry = BR.CallbackRegistry
local HandleEvent = GameContext.HandleEvent
local GetTime = GetTime

local eventFrame = CreateFrame("Frame")

local dirty = false
local lastUpdateTime = 0
local MIN_UPDATE_INTERVAL = 0.5 -- Seconds
local updateTicker
local worldEntered = false

---@type table<string, fun(...)>[]
local listeners = {}

local function SetDirty()
    dirty = true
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
    return GameContext.IsInCombat() or GameContext.Roster.IsAlone()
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
        SetDirty() -- catch group changes missed while narrowed
    end
end

-- One armed timer for the next time-driven display change that the compute finds,
-- for example a minute tick of a text, a threshold crossing, or a weapon enchant expiry.
local nextChangeTimer
local function ArmNextChangeTimer()
    local delay = Reminders.GetNextTimedChange()
    if nextChangeTimer then
        nextChangeTimer:Cancel()
        nextChangeTimer = nil
    end
    if not delay then
        return
    end
    if delay < 0.5 then
        delay = 0.5
    end
    nextChangeTimer = C_Timer.NewTimer(delay, function()
        nextChangeTimer = nil
        SetDirty()
    end)
end

-- A change of cast range fires no event, so a ticker re-checks the range answers of the last
-- compute and requests a compute only when one differs.
local reachTicker
local ReachTick
local function UpdateReachTicker()
    local watch = worldEntered
        and not TestMode.IsOn()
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
        SetDirty()
    end
end

local function ComputeNow()
    if not worldEntered then
        return
    end
    -- Before the compute, so that a request from inside it stays.
    dirty = false
    if TestMode.IsOn() then
        TestMode.Compute()
        UpdateReachTicker()
        return
    end
    Reminders.Compute()
    if not Reminders.hideReason then
        ArmNextChangeTimer()
    end
    UpdateReachTicker()
end

local function StartUpdates()
    if updateTicker then
        updateTicker:Cancel()
    end
    -- In restricted contexts, secret group payloads make the aura events unreadable, so
    -- the ticker refreshes on every tick. Elsewhere, the armed next-change timer owns the
    -- time-driven updates, and the ticker fires only a slow safety refresh.
    local safetyTicks = 0
    updateTicker = C_Timer.NewTicker(3, function()
        safetyTicks = safetyTicks + 1
        if safetyTicks >= 10 or Reminders.IsRestricted() then
            safetyTicks = 0
            SetDirty()
        end
    end)
    eventFrame:SetScript("OnUpdate", function()
        if not dirty then
            return
        end
        local now = GetTime()
        if now - lastUpdateTime < MIN_UPDATE_INTERVAL then
            return
        end
        lastUpdateTime = now
        ComputeNow()
    end)
    lastUpdateTime = GetTime()
    ComputeNow()
end

local function OnGroupChanged()
    UpdateAuraEventRegistration()
    SetDirty()
end

local function OnCombatEdge()
    UpdateAuraEventRegistration()
    UpdateReachTicker()
    SetDirty()
end

local function OnUnitFlags(unit)
    if IsTrackedUnit(unit) then
        SetDirty()
    end
end

local function OnPlayerUnitEvent(unit)
    if unit == "player" then
        SetDirty()
    end
end

local function OnPlayerUrgentEvent(unit)
    if unit == "player" then
        ComputeNow()
    end
end

local spellsChangedPending = false
local function ComputeChangedSpells()
    spellsChangedPending = false
    -- After a reload in combat, no update loop runs until combat ends, so a render would freeze.
    if GameContext.IsInCombat() then
        SetDirty()
    else
        ComputeNow()
    end
end

-- A stored click action keeps its spell ID, so a talent or a newly learned rank needs a prompt
-- render. The events come in bursts, so one compute covers the burst.
local function OnSpellsChanged()
    if not spellsChangedPending then
        spellsChangedPending = true
        C_Timer.After(0.2, ComputeChangedSpells)
    end
end

---@type table<string, fun(...)>
local handlers = {
    PLAYER_ENTERING_WORLD = function()
        worldEntered = true
        -- A snooze ends at a loading screen, before the first compute of the new zone.
        BR.Snoozes.EndAll()
        UpdateAuraEventRegistration()
        if not GameContext.IsInCombat() then
            StartUpdates()
        end
        -- Glow events can fire after a reload.
        C_Timer.After(0.5, SetDirty)
    end,
    GROUP_ROSTER_UPDATE = OnGroupChanged,
    GROUP_FORMED = OnGroupChanged,
    -- A role can change without a roster change, and the roles decide whether the
    -- refreshment-table reminder shows.
    PLAYER_ROLES_ASSIGNED = SetDirty,
    PLAYER_REGEN_ENABLED = function()
        UpdateAuraEventRegistration()
        StartUpdates()
    end,
    PLAYER_REGEN_DISABLED = OnCombatEdge,
    ENCOUNTER_START = OnCombatEdge,
    ENCOUNTER_END = OnCombatEdge,
    PLAYER_UNGHOST = SetDirty,
    UNIT_AURA = function(unit, updateInfo)
        if not IsTrackedUnit(unit) then
            return
        end
        if unit == "player" or unit == "pet" or Reminders.GroupAuraUpdateMatters(unit, updateInfo) then
            SetDirty()
        end
    end,
    UNIT_FLAGS = OnUnitFlags,
    UNIT_CONNECTION = OnUnitFlags,
    UNIT_PHASE = OnUnitFlags,
    UNIT_LEVEL = OnUnitFlags,
    UNIT_PET = OnPlayerUnitEvent,
    PET_BAR_UPDATE = SetDirty,
    UPDATE_SHAPESHIFT_FORM = SetDirty,
    UPDATE_SHAPESHIFT_FORMS = SetDirty,
    PET_STABLE_UPDATE = SetDirty,
    PLAYER_DIFFICULTY_CHANGED = SetDirty,
    -- A keystone changes the challenge map ID and the difficulty without a loading screen,
    -- so the cached instance context must refill. PLAYER_DIFFICULTY_CHANGED does not fire
    -- for every member.
    CHALLENGE_MODE_START = SetDirty,
    CHALLENGE_MODE_COMPLETED = SetDirty,
    CHALLENGE_MODE_RESET = SetDirty,
    PVP_MATCH_STATE_CHANGED = SetDirty,
    PLAYER_UPDATE_RESTING = SetDirty,
    PLAYER_LEVEL_UP = SetDirty,
    UPDATE_EXPANSION_LEVEL = SetDirty,
    PLAYER_MOUNT_DISPLAY_CHANGED = SetDirty,
    SPELL_ACTIVATION_OVERLAY_GLOW_SHOW = SetDirty,
    SPELL_ACTIVATION_OVERLAY_GLOW_HIDE = SetDirty,
    ACTIVE_TALENT_GROUP_CHANGED = SetDirty,
    PLAYER_SPECIALIZATION_CHANGED = OnPlayerUrgentEvent,
    TRAIT_CONFIG_UPDATED = OnSpellsChanged,
    SPELLS_CHANGED = OnSpellsChanged,
    PLAYER_EQUIPMENT_CHANGED = SetDirty,
    UPDATE_INVENTORY_DURABILITY = SetDirty,
    -- The loadout cache clear requests no render.
    EQUIPMENT_SETS_CHANGED = SetDirty,
    BAG_UPDATE_DELAYED = SetDirty,
    UNIT_ENTERED_VEHICLE = OnPlayerUrgentEvent,
    UNIT_EXITED_VEHICLE = OnPlayerUrgentEvent,
}

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
    HandleEvent(event, arg1, arg2, arg3)
    for i = 1, #listeners do
        local listenerHandler = listeners[i][event]
        if listenerHandler then
            -- Unlike Lua 5.1, the xpcall of WoW passes the extra arguments to the function.
            xpcall(listenerHandler, geterrorhandler(), arg1, arg2, arg3)
        end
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

local Scheduler = {}

---Add the handlers of a display module. The modules run in the order that they add them.
---@param eventHandlers table<string, fun(...)>
function Scheduler.AddEventListener(eventHandlers)
    listeners[#listeners + 1] = eventHandlers
    for event in pairs(eventHandlers) do
        RegisterIfValid(event)
    end
end

BR.Scheduler = Scheduler
