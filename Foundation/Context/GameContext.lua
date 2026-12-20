local _, ns = ...
---@class BR
local BR = ns

-- Maps game events to the caches that each event makes stale, and owns the cached game facts.

-- The combat flag tracks events, because InCombatLockdown() can lag behind PLAYER_REGEN_DISABLED
-- and ENCOUNTER_START. It gates fighting-dependent behavior, not restriction detection.
local inCombat = false
local inEncounter = false
local isResting = false
local inVehicle = false
local playerLevel = UnitLevel("player")
local maxExpansionLevel = GetMaxLevelForPlayerExpansion()

-- The aura API stays restricted for the whole match, prep phase included.
local inPvPPrepPhase = false

local isMounted = IsMounted()
local onTaxi = UnitOnTaxi("player")
-- A pet respawns with a delay after a dismount, so pet checks pause for a short time.
local petDismountSuppressed = false

-- Each window is open while its timer exists.
local readyCheckTimer
local dungeonEntryTimer
local delveEntryTimer

local READY_CHECK_SECONDS = 15
-- UnitOnTaxi updates only after the control events that start and end a flight.
local TAXI_SETTLE_SECONDS = 0.5
local ENTRY_WINDOW_SECONDS = 30
local DISMOUNT_SUPPRESS_SECONDS = 1.5
local SOULWELL_SPELL_IDS = { [29893] = true, [6201] = true } -- Create Soulwell, Create Healthstone

local _, playerClass = UnitClass("player")
local IsSpellOverlayed = C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed
local Plain = BR.Secret.Plain

-- Spell IDs whose action-bar overlay glow is up. The overlay events set any spell ID,
-- so this set does not depend on the registry.
---@type table<number, true>
local glowingSpells = {}
---@type table<number, BuffDef>
local glowSpellToBuff = {}

local GameContext = {}

---The class file name of the player. Constant for the session.
GameContext.PLAYER_CLASS = playerClass

-- ============================================================================
-- GROUP
-- ============================================================================

---@type boolean?
local cachedIsAlone = nil

---Whether the player has no allies in the group: open-world solo or a solo scenario.
---GetNumGroupMembers() reports 0 in open-world solo and 1 in a solo scenario.
---@return boolean
local function IsAlone()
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
local function HasHealerInGroup()
    if cachedHealerInGroup ~= nil then
        return cachedHealerInGroup
    end
    local result = false
    local num = GetNumGroupMembers()
    if num > 1 then
        local inRaid = IsInRaid()
        for i = 1, num do
            local unit = inRaid and ("raid" .. i) or (i == 1 and "player" or "party" .. (i - 1))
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

GameContext.IsAlone = IsAlone
GameContext.HasHealerInGroup = HasHealerInGroup

-- ============================================================================
-- SPECIALIZATION
-- ============================================================================

-- A nil answer stays uncached, because the spec reads nil until it loads.
---@type number?
local cachedSpecId = nil
---@type number?
local cachedSpecGroup = nil
---@type RoleType?
local cachedPlayerRole = nil

---The player's spec ID. Always nil on WoW Forever.
---@return number?
local function GetPlayerSpecId()
    if not cachedSpecId then
        cachedSpecId = BR.Client.GetSpecID()
    end
    return cachedSpecId
end

---@return number groupIndex 1 or 2
local function GetPlayerSpecGroup()
    if not cachedSpecGroup then
        cachedSpecGroup = C_SpecializationInfo.GetActiveSpecGroup()
    end
    return cachedSpecGroup
end

---The role of the player's spec. Always nil on WoW Forever.
---@return RoleType?
local function GetPlayerRole()
    if not cachedPlayerRole then
        local _, specIndex = BR.Client.GetSpecID()
        if specIndex then
            cachedPlayerRole = GetSpecializationRole(specIndex)
        end
    end
    return cachedPlayerRole
end

local KEY_BY_TALENT_GROUP = BR.ByClient({ retail = false, forever = true })

---Key of a spec in a per-spec memory: the spec ID, or the talent group on WoW Forever.
---nil while the spec is unknown.
---@param specId number?
---@return number?
local function GetMemoryKey(specId)
    if KEY_BY_TALENT_GROUP then
        return GetPlayerSpecGroup()
    end
    return specId
end

local function InvalidateSpecCache()
    cachedSpecId = nil
    cachedSpecGroup = nil
    cachedPlayerRole = nil
end

GameContext.GetPlayerSpecId = GetPlayerSpecId
GameContext.GetMemoryKey = GetMemoryKey
GameContext.GetPlayerSpecGroup = GetPlayerSpecGroup
GameContext.GetPlayerRole = GetPlayerRole

-- ============================================================================
-- INSTANCE CONTEXT
-- ============================================================================

-- Each value derived from the current zone shares one lifecycle, so one wipe clears them all.
---@class InstanceCache
---@field contentType ContentType?
---@field instanceType string?   -- raw WoW instanceType
---@field difficultyID number?   -- raw GetInstanceInfo difficultyID
---@field instanceName string?   -- GetInstanceInfo name
---@field instanceID number?     -- GetInstanceInfo instanceID
---@field activeChallenge number? -- active challenge map ID (keystone)
---@field difficultyKey string?  -- mapped difficulty key (only valid keys are cached)
---@field competitivePvP boolean? -- arena or rated battleground
---@field legacyInstance boolean? -- legacy loot mode, set with contentType
local instanceCache = {}

local CONTENT_DIFFICULTY_TABLES = BR.BuffData.instanceContent.difficultyIDs

---@return ContentType
local function GetContentType()
    if instanceCache.contentType then
        return instanceCache.contentType
    end

    -- The identity fields freeze with the content type. A transient nil name waits for
    -- the post-load invalidation events.
    local instName, _, difficultyID, _, _, _, _, instanceID = GetInstanceInfo()
    instanceCache.instanceName = instName
    instanceCache.instanceID = instanceID
    instanceCache.difficultyID = difficultyID
    instanceCache.activeChallenge = C_ChallengeMode
            and C_ChallengeMode.GetActiveChallengeMapID
            and C_ChallengeMode.GetActiveChallengeMapID()
        or nil

    -- A housing zone can report as instanced.
    if
        C_Housing
        and (
            (C_Housing.IsInsideHouseOrPlot and C_Housing.IsInsideHouseOrPlot())
            or (C_Housing.IsOnNeighborhoodMap and C_Housing.IsOnNeighborhoodMap())
        )
    then
        instanceCache.contentType = "housing"
        return "housing"
    end

    -- A delve reports inInstance=false.
    if difficultyID == BR.Difficulty.Delve then
        instanceCache.contentType = "scenario"
        return "scenario"
    end

    local inInstance, instanceType = IsInInstance()
    instanceCache.instanceType = instanceType
    -- Inside an instance, a difficultyID of 0 is a transient loading-screen read. It stays
    -- uncached, so GetDifficultyID reads it live until it resolves. The open world reports 0.
    if inInstance and difficultyID == 0 then
        instanceCache.difficultyID = nil
    end
    local contentType
    if not inInstance then
        contentType = "openWorld"
    elseif instanceType == "raid" then
        contentType = "raid"
    elseif instanceType == "scenario" then
        contentType = "scenario"
    else
        if instanceType == "arena" or instanceType == "pvp" then
            contentType = "pvp"
        else
            contentType = "dungeon"
        end
    end
    instanceCache.contentType = contentType

    -- WoW Forever has no legacy loot mode API.
    instanceCache.legacyInstance = C_Loot.IsLegacyLootModeEnabled ~= nil and C_Loot.IsLegacyLootModeEnabled() or false
    return contentType
end

---Raw difficultyID from GetInstanceInfo. A nil cache means not yet read, or a transient 0
---inside an instance.
---@return number
local function GetDifficultyID()
    local id = instanceCache.difficultyID
    if id == nil then
        GetContentType() -- populates instanceCache.difficultyID (unless transient)
        id = instanceCache.difficultyID
        if id == nil then
            -- The content type is cached, but the difficulty read was transient.
            id = select(3, GetInstanceInfo())
            if id ~= 0 then
                instanceCache.difficultyID = id
            end
        end
    end
    return id or 0
end

---Instance identity from GetInstanceInfo and the active challenge map ID, cached with the content type.
---@return string? name
---@return number? instanceID
---@return number? activeChallengeMapID
function GameContext.GetInstanceContext()
    if instanceCache.contentType == nil then
        GetContentType() -- populates the instance identity fields
    end
    return instanceCache.instanceName, instanceCache.instanceID, instanceCache.activeChallenge
end

---Only a mapped difficultyID is cached. An unmapped one, for example 0 on a loading screen,
---returns nil and reads again on the next call.
---@return string? difficultyKey nil for content without difficulty keys or for an unmapped difficulty
local function GetDifficultyKey()
    if instanceCache.difficultyKey ~= nil then
        return instanceCache.difficultyKey
    end
    local difficultyID = GetDifficultyID()
    local contentType = GetContentType()
    local diffTable = CONTENT_DIFFICULTY_TABLES[contentType]
    if diffTable then
        local key = diffTable[difficultyID]
        if key then
            instanceCache.difficultyKey = key
        end
        return key
    elseif contentType == "scenario" then
        local key = difficultyID == BR.Difficulty.Delve and "delves" or "others"
        instanceCache.difficultyKey = key
        return key
    elseif contentType == "pvp" then
        local key = instanceCache.instanceType == "arena" and "arena" or "bg"
        instanceCache.difficultyKey = key
        return key
    end
    return nil
end

---@return boolean
local function IsInCompetitivePvP()
    if instanceCache.competitivePvP ~= nil then
        return instanceCache.competitivePvP
    end
    local contentType = GetContentType()
    if contentType ~= "pvp" then
        instanceCache.competitivePvP = false
        return false
    end
    local result = instanceCache.instanceType == "arena" or C_PvP.IsRatedMap() == true
    instanceCache.competitivePvP = result
    return result
end

---@return boolean
local function ShouldTriggerDungeonEntry()
    if IsAlone() then
        return false
    end
    if GetContentType() ~= "dungeon" then
        return false
    end
    local diffKey = GetDifficultyKey()
    return diffKey ~= "mythicPlus" and diffKey ~= "follower"
end

---@return boolean
function GameContext.IsLegacyInstance()
    if instanceCache.legacyInstance == nil then
        GetContentType() -- populates instanceCache.legacyInstance
    end
    return instanceCache.legacyInstance or false
end

---WoW Forever has no delves, so it never reports the delve difficulty.
---@return boolean
function GameContext.IsInDelve()
    return GetDifficultyID() == BR.Difficulty.Delve
end

local function InvalidateInstanceCache()
    wipe(instanceCache)
end

GameContext.GetContentType = GetContentType
GameContext.GetDifficultyID = GetDifficultyID
GameContext.GetDifficultyKey = GetDifficultyKey
GameContext.IsInCompetitivePvP = IsInCompetitivePvP

---@param urgent boolean
---@param reason? "zoneSettled" Lets a subscriber run work for one transition
local function NotifyChanged(urgent, reason)
    BR.CallbackRegistry:TriggerEvent("RenderRequested", urgent, reason)
end

local spellcastFrame = CreateFrame("Frame")

local function ClearDungeonEntry()
    if dungeonEntryTimer then
        dungeonEntryTimer:Cancel()
        dungeonEntryTimer = nil
    end
    spellcastFrame:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    spellcastFrame:UnregisterEvent("UNIT_SPELLCAST_START")
end

spellcastFrame:SetScript("OnEvent", function(_, _, _, _, spellID)
    if SOULWELL_SPELL_IDS[spellID] then
        ClearDungeonEntry()
        NotifyChanged(true)
    end
end)

local function StartDungeonEntry()
    if dungeonEntryTimer then
        dungeonEntryTimer:Cancel()
    end
    BR.Client.RegisterEvent(spellcastFrame, "UNIT_SPELLCAST_SUCCEEDED", "player")
    BR.Client.RegisterEvent(spellcastFrame, "UNIT_SPELLCAST_START", "player")
    dungeonEntryTimer = C_Timer.NewTimer(ENTRY_WINDOW_SECONDS, function()
        ClearDungeonEntry()
        NotifyChanged(true)
    end)
    NotifyChanged(true)
end

local function ClearDelveEntry()
    if delveEntryTimer then
        delveEntryTimer:Cancel()
        delveEntryTimer = nil
    end
end

-- One entry can fire both PLAYER_ENTERING_WORLD and ZONE_CHANGED_NEW_AREA, so an open
-- window is never restarted.
local function UpdateDelveEntry()
    if not GameContext.IsInDelve() then
        ClearDelveEntry()
        return
    end
    if delveEntryTimer then
        return
    end
    delveEntryTimer = C_Timer.NewTimer(ENTRY_WINDOW_SECONDS, function()
        ClearDelveEntry()
        NotifyChanged(true)
    end)
    NotifyChanged(true)
end

local function ComputePvPPrep()
    local _, instanceType = IsInInstance()
    local inPvPZone = instanceType == "pvp" or instanceType == "arena"
    inPvPPrepPhase = inPvPZone and C_PvP.GetActiveMatchState() ~= Enum.PvPMatchState.Engaged
end

local function OnCombatStart()
    inCombat = true
    ClearDelveEntry()
end

local function OnEnteredWorldSettled()
    if ShouldTriggerDungeonEntry() then
        StartDungeonEntry()
    else
        ClearDungeonEntry()
    end
    UpdateDelveEntry()
end

-- A delve has no loading screen, so ZONE_CHANGED_NEW_AREA is its only entry signal.
-- GetInstanceInfo() still answers for the old zone when that event fires.
local function OnZoneSettled()
    GameContext.Invalidate("contentType")
    NotifyChanged(false, "zoneSettled")
    UpdateDelveEntry()
end

local function ExpireReadyCheck()
    readyCheckTimer = nil
    NotifyChanged(true)
end

local function ReadTaxi()
    local taxi = UnitOnTaxi("player")
    if taxi ~= onTaxi then
        onTaxi = taxi
        NotifyChanged(true)
    end
end

-- A second dismount inside the window does not restart it, so the first timer ends it.
local function EndDismountSuppression()
    petDismountSuppressed = false
    NotifyChanged(false)
end

-- Catches glows that were up before the overlay events were registered.
local function SeedGlowingSpells()
    if not IsSpellOverlayed then
        return
    end
    for spellID, buff in pairs(glowSpellToBuff) do
        if (not buff.class or buff.class == playerClass) and IsSpellOverlayed(spellID) then
            glowingSpells[spellID] = true
        end
    end
end

-- A talent swap can drop a spell while its glow is up. The matching
-- SPELL_ACTIVATION_OVERLAY_GLOW_HIDE never arrives, so the flag outlives the
-- spell and fires again when the talent returns.
local function PruneGlowingSpells()
    for spellID in pairs(glowingSpells) do
        if not C_SpellBook.IsSpellKnown(spellID) then
            glowingSpells[spellID] = nil
        end
    end
end

-- The events after which each cache is stale. The file that holds a cache registers its
-- clear function with RegisterCache.
---@enum (key) CacheId
local CACHE_EVENTS = {
    allies = { "GROUP_ROSTER_UPDATE", "GROUP_FORMED" },
    alone = { "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "GROUP_FORMED" },
    ammo = { "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED" },
    auraTrackable = { "PLAYER_ENTERING_WORLD" },
    consumables = { "PLAYER_SPECIALIZATION_CHANGED", "BAG_UPDATE_DELAYED" },
    contentType = {
        "PLAYER_ENTERING_WORLD",
        "PLAYER_DIFFICULTY_CHANGED",
        "CHALLENGE_MODE_START",
        "CHALLENGE_MODE_COMPLETED",
        "CHALLENGE_MODE_RESET",
    },
    durability = { "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_DURABILITY" },
    foreignAura = {
        "PLAYER_ENTERING_WORLD",
        "PLAYER_REGEN_ENABLED",
        "ENCOUNTER_END",
        "GROUP_ROSTER_UPDATE",
        "GROUP_FORMED",
    },
    healer = { "GROUP_ROSTER_UPDATE", "GROUP_FORMED", "PLAYER_ROLES_ASSIGNED" },
    item = { "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED" },
    -- Both cooldown events can fire on each spell cast. An item cooldown that loads after a
    -- loading screen fires no BAG_UPDATE_COOLDOWN.
    itemCooldown = { "PLAYER_ENTERING_WORLD", "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN" },
    loadout = {
        "PLAYER_ENTERING_WORLD",
        "PLAYER_SPECIALIZATION_CHANGED",
        "TRAIT_CONFIG_UPDATED",
        "SPELLS_CHANGED",
        "PLAYER_EQUIPMENT_CHANGED",
        "EQUIPMENT_SETS_CHANGED",
    },
    offHand = { "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_EQUIPMENT_CHANGED" },
    permanentEnchant = { "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED" },
    weaponEnchant = { "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED" },
    pet = {
        "PLAYER_ENTERING_WORLD",
        "UNIT_PET",
        "PET_STABLE_UPDATE",
        "PLAYER_SPECIALIZATION_CHANGED",
        "TRAIT_CONFIG_UPDATED",
        "SPELLS_CHANGED",
    },
    petActions = {
        "PLAYER_ENTERING_WORLD",
        "PET_STABLE_UPDATE",
        "PLAYER_SPECIALIZATION_CHANGED",
        "TRAIT_CONFIG_UPDATED",
        "SPELLS_CHANGED",
    },
    petBar = { "PLAYER_ENTERING_WORLD", "UNIT_PET", "PET_BAR_UPDATE" },
    petHappiness = { "PLAYER_ENTERING_WORLD", "UNIT_PET", "UNIT_HAPPINESS" },
    petMemory = { "PLAYER_ENTERING_WORLD", "UNIT_PET", "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" },
    repairSource = { "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "NEW_MOUNT_ADDED" },
    spec = {
        "PLAYER_ENTERING_WORLD",
        "PLAYER_SPECIALIZATION_CHANGED",
        "ACTIVE_TALENT_GROUP_CHANGED",
        "TRAIT_CONFIG_UPDATED",
        "SPELLS_CHANGED",
    },
    spell = { "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED", "SPELLS_CHANGED" },
    -- SPELL_UPDATE_COOLDOWN fires on each cast.
    spellCooldown = { "PLAYER_ENTERING_WORLD", "SPELL_UPDATE_COOLDOWN" },
    spellNameMisses = { "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" },
    spellTextureMisses = { "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" },
    -- SPELL_UPDATE_USABLE fires on each power change that crosses a spell cost.
    spellUsable = {
        "PLAYER_ENTERING_WORLD",
        "PLAYER_REGEN_DISABLED",
        "PLAYER_REGEN_ENABLED",
        "SPELLS_CHANGED",
        "SPELL_UPDATE_USABLE",
    },
    stance = {
        "PLAYER_ENTERING_WORLD",
        "UPDATE_SHAPESHIFT_FORM",
        "UPDATE_SHAPESHIFT_FORMS",
        "PLAYER_SPECIALIZATION_CHANGED",
        "TRAIT_CONFIG_UPDATED",
        "SPELLS_CHANGED",
    },
    subgroup = { "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "GROUP_FORMED" },
    tank = { "GROUP_ROSTER_UPDATE", "GROUP_FORMED", "PLAYER_ROLES_ASSIGNED" },
    -- Death ends the active tracking.
    tracking = { "PLAYER_ENTERING_WORLD", "MINIMAP_UPDATE_TRACKING", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" },
}

-- These events apply only when their unit argument is "player", for the caches and the handler.
---@type table<string, true>
local PLAYER_UNIT_EVENTS = {
    UNIT_PET = true,
    UNIT_INVENTORY_CHANGED = true,
    UNIT_ENTERED_VEHICLE = true,
    UNIT_EXITED_VEHICLE = true,
    PLAYER_SPECIALIZATION_CHANGED = true,
    UNIT_AURA = true,
}

local function RequestRender()
    NotifyChanged(false)
end

local function InvalidateLoadout()
    GameContext.Invalidate("loadout")
    NotifyChanged(false)
end

-- An external loadout addon rebuilds its list after a short delay, so the loadout verdicts
-- clear again.
local function OnTalentsChanged()
    PruneGlowingSpells()
    C_Timer.After(0.5, InvalidateLoadout)
end

-- Each handler runs after the caches of its event clear, with the event payload.
---@type table<string, fun(...)>
local EVENT_HANDLERS = {
    PLAYER_ENTERING_WORLD = function()
        inCombat = InCombatLockdown()
        isResting = IsResting()
        playerLevel = UnitLevel("player")
        maxExpansionLevel = GetMaxLevelForPlayerExpansion()
        inVehicle = UnitInVehicle("player") == true
        isMounted = IsMounted()
        onTaxi = UnitOnTaxi("player")
        ComputePvPPrep()
        C_Timer.After(1, OnEnteredWorldSettled)
        SeedGlowingSpells()
        GameContext.Eating.Scan()
    end,
    ZONE_CHANGED_NEW_AREA = function()
        C_Timer.After(0.5, OnZoneSettled)
    end,
    PVP_MATCH_STATE_CHANGED = ComputePvPPrep,
    READY_CHECK = function()
        if readyCheckTimer then
            readyCheckTimer:Cancel()
        end
        readyCheckTimer = C_Timer.NewTimer(READY_CHECK_SECONDS, ExpireReadyCheck)
        NotifyChanged(true)
    end,
    PLAYER_REGEN_DISABLED = OnCombatStart,
    PLAYER_REGEN_ENABLED = function()
        inCombat = inEncounter
        GameContext.Eating.Scan()
    end,
    ENCOUNTER_START = function()
        inEncounter = true
        OnCombatStart()
    end,
    ENCOUNTER_END = function()
        inEncounter = false
        inCombat = inCombat and InCombatLockdown()
    end,
    PLAYER_UPDATE_RESTING = function()
        isResting = IsResting()
    end,
    PLAYER_LEVEL_UP = function(level)
        playerLevel = level
    end,
    UPDATE_EXPANSION_LEVEL = function()
        maxExpansionLevel = GetMaxLevelForPlayerExpansion()
    end,
    UNIT_ENTERED_VEHICLE = function()
        inVehicle = true
    end,
    UNIT_EXITED_VEHICLE = function()
        inVehicle = false
    end,
    PLAYER_CONTROL_LOST = function()
        C_Timer.After(TAXI_SETTLE_SECONDS, ReadTaxi)
    end,
    PLAYER_CONTROL_GAINED = function()
        C_Timer.After(TAXI_SETTLE_SECONDS, ReadTaxi)
    end,
    UNIT_HAPPINESS = RequestRender,
    MINIMAP_UPDATE_TRACKING = RequestRender,
    -- Urgent, so that the display hides at death and not at the next throttled pass.
    PLAYER_DEAD = function()
        NotifyChanged(true)
    end,
    PLAYER_ALIVE = RequestRender,
    PLAYER_UNGHOST = RequestRender,
    PLAYER_SPECIALIZATION_CHANGED = OnTalentsChanged,
    TRAIT_CONFIG_UPDATED = OnTalentsChanged,
    SPELL_ACTIVATION_OVERLAY_GLOW_SHOW = function(spellID)
        glowingSpells[spellID] = true
    end,
    SPELL_ACTIVATION_OVERLAY_GLOW_HIDE = function(spellID)
        glowingSpells[spellID] = nil
    end,
    UNIT_AURA = function(_, updateInfo)
        GameContext.Eating.Update(updateInfo)
    end,
    -- A temporary weapon enchant starts and ends with no aura event.
    UNIT_INVENTORY_CHANGED = RequestRender,
    PLAYER_MOUNT_DISPLAY_CHANGED = function()
        local mounted = IsMounted()
        if isMounted and not mounted then
            petDismountSuppressed = true
            C_Timer.After(DISMOUNT_SUPPRESS_SECONDS, EndDismountSuppression)
        end
        isMounted = mounted
    end,
}

---@type table<string, CacheId[]>
local cachesByEvent = {}
do
    local ids = {}
    for id in pairs(CACHE_EVENTS) do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        for _, event in ipairs(CACHE_EVENTS[id]) do
            local list = cachesByEvent[event]
            if not list then
                list = {}
                cachesByEvent[event] = list
            end
            list[#list + 1] = id
        end
    end
end

---@type table<string, true>
local handledEvents = {}
for event in pairs(cachesByEvent) do
    handledEvents[event] = true
end
for event in pairs(EVENT_HANDLERS) do
    handledEvents[event] = true
end

---@type table<CacheId, fun(): boolean?>
local invalidators = {}

---Bind a cache id to the function that clears the cache. The function returns true when a
---reminder can change, and an event that clears the cache then requests a render. A cache
---of a frequent event returns false when it was empty, so the event requests no render.
---@param id CacheId
---@param fn fun(): boolean?
function GameContext.RegisterCache(id, fn)
    if invalidators[id] then
        error("GameContext: cache id '" .. id .. "' is already registered", 2)
    end
    invalidators[id] = fn
end

GameContext.RegisterCache("contentType", InvalidateInstanceCache)
GameContext.RegisterCache("alone", InvalidateAloneCache)
GameContext.RegisterCache("healer", InvalidateHealerCache)
GameContext.RegisterCache("spec", InvalidateSpecCache)

---Clear one cache. An unknown id is a programming error.
---@param id CacheId
---@return boolean? changed true: a reminder can change, so the caller requests a render
function GameContext.Invalidate(id)
    local fn = invalidators[id]
    if not fn then
        error("GameContext: unknown cache id '" .. tostring(id) .. "'", 2)
    end
    return fn()
end

---Raise an error for each cache id in CACHE_EVENTS that no module registered.
---Call it after every file loads: Invalidate reports a missing id only when its event fires.
function GameContext.AssertCachesRegistered()
    for id in pairs(CACHE_EVENTS) do
        if not invalidators[id] then
            error("GameContext: cache '" .. id .. "' has no registered clear function")
        end
    end
end

---Clear the caches of the event, run its handler, then request a render if a clear asks for one.
---Safe to call for every event.
---Call it before any other handler of the event, so that each handler reads fresh values.
---@param event string
---@param ... any The event payload
function GameContext.HandleEvent(event, ...)
    if not handledEvents[event] or (PLAYER_UNIT_EVENTS[event] and (...) ~= "player") then
        return
    end
    local changed = false
    local ids = cachesByEvent[event]
    if ids then
        for i = 1, #ids do
            if GameContext.Invalidate(ids[i]) then
                changed = true
            end
        end
    end
    local handler = EVENT_HANDLERS[event]
    if handler then
        handler(...)
    end
    if changed then
        NotifyChanged(false)
    end
end

---Each event that HandleEvent reacts to. The caller must register them.
---@return fun(table: table<string, true>, key?: string): string, true
---@return table<string, true>
function GameContext.EachEvent()
    return pairs(handledEvents)
end

---@return boolean inCombat True in combat or in a boss encounter
function GameContext.IsInCombat()
    return inCombat
end

---@return boolean isResting
function GameContext.IsResting()
    return isResting
end

-- Reads live, because releasing the spirit fires PLAYER_ALIVE while the player stays a ghost.
---@return boolean
function GameContext.IsDeadOrGhost()
    return UnitIsDeadOrGhost("player")
end

---@return boolean
function GameContext.IsMounted()
    return isMounted
end

---@return boolean
function GameContext.IsOnTaxi()
    return onTaxi
end

---@return boolean
function GameContext.IsInVehicle()
    return inVehicle
end

---@return number playerLevel
function GameContext.GetPlayerLevel()
    return playerLevel
end

---@return number maxExpansionLevel The max level of the player's expansion
function GameContext.GetMaxExpansionLevel()
    return maxExpansionLevel
end

---@return boolean inReadyCheck True for READY_CHECK_SECONDS after a ready check starts
function GameContext.IsInReadyCheck()
    return readyCheckTimer ~= nil
end

---@type table<EntryWindow, fun(): boolean>
local ENTRY_WINDOW_CHECKS = {
    dungeon = function()
        return dungeonEntryTimer ~= nil
    end,
    delve = function()
        return delveEntryTimer ~= nil
    end,
}

---@param window EntryWindow?
---@return boolean
function GameContext.IsInEntryWindow(window)
    if not window then
        return false
    end
    return ENTRY_WINDOW_CHECKS[window]()
end

---@return boolean inPvPPrepPhase True in a battleground or arena before the match starts
function GameContext.IsPvPPrepPhase()
    return inPvPPrepPhase
end

---@return boolean suppressed True for DISMOUNT_SUPPRESS_SECONDS after a dismount
function GameContext.IsPetDismountSuppressed()
    return petDismountSuppressed
end

---The refresh path calls this for each tracked spell, so it stays a plain table read.
---@param spellID number
---@return boolean
function GameContext.IsSpellGlowing(spellID)
    return glowingSpells[spellID] == true
end

---@param buff BuffDef
---@return boolean
local function IsGlowTracked(buff)
    return not (buff.enchantID or buff.customCheck or not buff.glowMode)
end

---Add the spell IDs of the buff to the glow registry, if the buff qualifies.
---@param buff BuffDef
local function RegisterGlowBuff(buff)
    if not IsGlowTracked(buff) then
        return
    end
    for _, id in ipairs(GameContext.Spells.AsList(buff.spellID)) do
        if id and id ~= 0 then
            glowSpellToBuff[id] = buff
        end
    end
end

---Wipe the glow registry and fill it from the buff tables and the active profile.
function GameContext.RebuildGlowRegistry()
    wipe(glowSpellToBuff)
    local buffTables = BR.BuffData.buffTables
    -- A loadout rule checks a talent, not an aura, so it never joins.
    for _, category in ipairs(BR.STATIC_CATEGORIES) do
        for _, buff in ipairs(buffTables[category]) do
            RegisterGlowBuff(buff)
        end
    end
    -- Custom buffs register last, so a custom buff keeps a spell ID that a built-in buff also uses.
    for _, buff in ipairs(buffTables.custom) do
        RegisterGlowBuff(buff)
    end
end

BR.GameContext = GameContext
