local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- SHARED NAMESPACE
-- ============================================================================
-- Creates the BR namespace. Every other file reads and extends it.

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@alias CategoryName "raid"|"presence"|"targeted"|"self"|"pet"|"consumable"|"utility"|"custom"|"loadout"
---@alias GroupBuffCategory "raid"|"presence"|"targeted"

---@class CategoryPosition
---@field point string
---@field x number
---@field y number

---@class DungeonDifficulty
---@field normal? boolean
---@field heroic? boolean
---@field mythic? boolean
---@field mythicPlus? boolean
---@field timewalking? boolean
---@field follower? boolean

---@class RaidDifficulty
---@field lfr? boolean
---@field normal? boolean
---@field heroic? boolean
---@field mythic? boolean
---@field raid40? boolean
---@field raid20? boolean

---@class ScenarioDifficulty
---@field delves? boolean
---@field others? boolean

---@class PvPType
---@field arena? boolean
---@field bg? boolean

---@class ContentVisibility
---@field openWorld boolean
---@field dungeon boolean
---@field scenario boolean
---@field raid boolean
---@field housing boolean
---@field pvp boolean
---@field hideInPvPMatch? boolean
---@field pvpType? PvPType
---@field scenarioDifficulty? ScenarioDifficulty
---@field dungeonDifficulty? DungeonDifficulty
---@field raidDifficulty? RaidDifficulty

---@alias CategoryVisibility table<CategoryName, ContentVisibility>

---@class BuffRemindersDB
---@field dbVersion? integer

BR.Components = {}

-- A component built with a get or enabled callback registers here.
BR.RefreshableComponents = {}

-- ============================================================================
-- CLIENT
-- ============================================================================

---@enum ClientType
BR.ClientType = {
    Retail = "retail",
    Forever = "forever",
}

---@type ClientType
BR.CLIENT = WOW_PROJECT_ID == WOW_PROJECT_CAMELOT and BR.ClientType.Forever or BR.ClientType.Retail

---Marks "no value" in BR.ByClient. A nil field drops out of the table, so the type check cannot see it.
BR.NONE = {}

-- Fields must not accept nil: LuaLS treats a nil-able field as optional and skips the missing-field check.
---@class ClientValues
---@field retail boolean|number|string|table|function
---@field forever boolean|number|string|table|function

---The value of the running client, or nil for BR.NONE.
---Each call builds a table, so resolve at load time, not in the refresh path.
---@param values ClientValues
---@return any
function BR.ByClient(values)
    local value = values[BR.CLIENT]
    if value == BR.NONE then
        return nil
    end
    return value
end

-- Stance key for "no stance" (stance bar form 0) in the allowed-stances sets of BR.BuffData.stanceRules.
BR.NO_STANCE = 0

BR.SHADOWFORM_SPELL_ID = BR.ByClient({ retail = 232698, forever = 15473 })

-- Icon of the eating channel aura, the same for all food types.
BR.EATING_AURA_ICON = BR.ByClient({ retail = 133950, forever = 134062 })

---@type ReadyCheckMode
BR.SOULSTONE_DEFAULT_VISIBILITY = BR.ByClient({ retail = "readyCheck", forever = "readyCheckSolo" })

-- Each function reads a user setting into the value of a gate field of a buff definition.
BR.BuffGateSettings = {}

---@return ReadyCheckMode
function BR.BuffGateSettings.SoulstoneReadyCheck()
    local defaults = BR.profile.defaults
    return defaults and defaults.soulstoneVisibility or BR.SOULSTONE_DEFAULT_VISIBILITY
end

---@return ReadyCheckMode
function BR.BuffGateSettings.HealthstoneReadyCheck()
    local defaults = BR.profile.defaults
    local mode = defaults and defaults.healthstoneVisibility or "readyCheck"
    return (mode == "readyCheck" or mode == "casterOnly") and mode or "always"
end

---@return CombatVisibility?
function BR.BuffGateSettings.RepairCombat()
    local defaults = BR.profile.defaults
    return defaults and defaults.repairHideInCombat ~= false and "hideInCombat" or nil
end

---@return CombatVisibility?
function BR.BuffGateSettings.PetPassiveCombat()
    return BR.profile.petPassiveOnlyInCombat and "onlyInCombat" or nil
end

BR.Client = {}

---The player's specialization, or nil on WoW Forever and before the spec loads.
---@return number? specID
---@return number? specIndex
function BR.Client.GetSpecID()
    if BR.CLIENT == BR.ClientType.Forever then
        return nil
    end
    local specIndex = GetSpecialization()
    if not specIndex then
        return nil
    end
    return GetSpecializationInfo(specIndex), specIndex
end

---The specializations of the player class, in spec index order. Empty on WoW Forever.
---@return { index: number, name: string }[]
function BR.Client.ListPlayerSpecs()
    local specs = {}
    if BR.CLIENT == BR.ClientType.Forever then
        return specs
    end
    for i = 1, GetNumSpecializations() do
        local _, name = GetSpecializationInfo(i)
        if name then
            specs[#specs + 1] = { index = i, name = name }
        end
    end
    return specs
end

---The specializations of a class, in spec index order. Empty on WoW Forever.
---@param classID number
---@return { specID: number, name: string }[]
function BR.Client.ListClassSpecs(classID)
    local specs = {}
    if BR.CLIENT == BR.ClientType.Forever then
        return specs
    end
    for i = 1, 4 do
        local specID, name = GetSpecializationInfoForClassID(classID, i)
        if specID then
            specs[#specs + 1] = { specID = specID, name = name }
        end
    end
    return specs
end

local IsEventValid = C_EventUtils and C_EventUtils.IsEventValid

---Register the event on the frame if the client defines it. RegisterEvent throws on an event
---that the client lacks. With units, the registration is a unit event.
---@param frame table
---@param event string
---@param ... string Units
---@return boolean registered
function BR.Client.RegisterEvent(frame, event, ...)
    if IsEventValid and not IsEventValid(event) then
        return false
    end
    if select("#", ...) > 0 then
        frame:RegisterUnitEvent(event, ...)
    else
        frame:RegisterEvent(event)
    end
    return true
end

-- ============================================================================
-- SHARED CONSTANTS
-- ============================================================================

BR.TEXCOORD_INSET = 0.08
BR.DEFAULT_BORDER_SIZE = 2
BR.DEFAULT_ICON_ZOOM = 0 -- percent, applied on top of the TEXCOORD_INSET crop

-- Screen pixels per authored unit at 100% zoom. The options panel renders larger than its constants.
BR.PANEL_DENSITY = 1.2
BR.PANEL_ZOOM = { MIN = 80, MAX = 150, STEP = 10, DEFAULT = 100 }

BR.DISCORD_URL = "https://discord.gg/qezQ2hXJJ7"

BR.Colors = {
    Border = { 0.27, 0.27, 0.32, 1 },
    Accent = { 1, 0.82, 0, 1 },
    AccentMuted = { 0.9, 0.75, 0.2, 1 },
}

-- ============================================================================
-- SECRET-SAFE READS
-- ============================================================================
-- WoW tags combat data (auras, unit identity, stats) as secret values. A secret is
-- truthy, but a compare, arithmetic, ipairs, # or a table index with it throws.
-- These helpers fail closed: a secret reads as absent. A caller that must fail
-- open calls issecretvalue itself.

local issecretvalue = issecretvalue
local EMPTY_LIST = {}

---Return v when it is not secret, else nil. Call it before a compare, arithmetic or
---table index on combat data: aura fields, unit identity returns and stat returns.
---@param v any
---@return any
local function Plain(v)
    if issecretvalue(v) then
        return nil
    end
    return v
end

---Return a UNIT_AURA list field as an iterable list, or a shared empty list when the
---container itself is secret. Callers must not change the result.
---@param container any
---@return table
local function AuraList(container)
    if container == nil or issecretvalue(container) then
        return EMPTY_LIST
    end
    return container
end

---Read a field of an aura entry, or nil when the entry or the field is secret.
---A plain entry can hold a secret field.
---@param aura any
---@param key string
---@return any
local function AuraField(aura, key)
    if aura == nil or issecretvalue(aura) then
        return nil
    end
    return Plain(aura[key])
end

-- In a restricted context, the aura enumeration APIs throw instead of returning a
-- secret, so pcall is the only guard. Callers treat nil as the end of the scan.

---Nil when the call throws or the index is past the last aura.
---@param unit string
---@param index integer
---@param filter string
---@return any
local function AuraByIndex(unit, index, filter)
    local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, filter)
    if not ok then
        return nil
    end
    return data
end

---Nil when the call throws or the aura instance is gone.
---@param unit string
---@param instanceID number
---@return any
local function AuraByInstanceID(unit, instanceID)
    local ok, data = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, unit, instanceID)
    if not ok then
        return nil
    end
    return data
end

BR.Secret = {
    Plain = Plain,
    AuraList = AuraList,
    AuraField = AuraField,
    AuraByIndex = AuraByIndex,
    AuraByInstanceID = AuraByInstanceID,
}

---The frame a stored anchor name points at, or nil when it cannot hold an anchor.
---The name is free user input, and a forbidden frame throws on every method call.
---@param name string? Global frame name
---@return table? frame
function BR.ResolveAnchorFrame(name)
    if not name or name == "" then
        return nil
    end
    local frame = _G[name]
    if type(frame) ~= "table" or frame.GetCenter == nil then
        return nil
    end
    if frame.IsForbidden ~= nil and Plain(frame:IsForbidden()) ~= false then
        return nil
    end
    return frame
end

-- ============================================================================
-- CALLBACK REGISTRY
-- ============================================================================

local CallbackRegistry = CreateFromMixins(CallbackRegistryMixin)
CallbackRegistry:OnLoad()
CallbackRegistry:GenerateCallbackEvents({
    "SettingChanged", -- Any setting changed: (settingName, newValue, oldValue)
    "ProfileChanged", -- The profile data was switched, copied, reset or imported
    "CustomBuffsChanged", -- A custom buff entry was added, edited or deleted: (path)
    "LoadoutRulesChanged", -- A loadout rule entry was added, edited or deleted: (path)
    "DisplayRefresh", -- The display needs a full refresh
    "VisualsRefresh", -- Size, zoom or border changed
    "LayoutRefresh", -- Spacing or direction changed
    "FramesReparent", -- A split category changed
    "VisibilityRefresh", -- A visibility toggle changed
    "ExternalsRefresh", -- The externals display needs a new setup
    "CustomAnchorsChanged", -- The anchor-target list of the user gained or lost a name
    "ActiveConsumableChanged", -- The running consumable aura changed: (category, spellID)
    "RenderRequested", -- A change needs a render of every category: (urgent, reason?)
    "TestModeChanged", -- Test mode turned on or off: (enabled)
    "FrameLockChanged", -- The global frame lock changed: (locked)
})
BR.CallbackRegistry = CallbackRegistry

-- ============================================================================
-- CONFIG SYSTEM
-- ============================================================================
-- Config.Set stores a value and fires the refresh event of its path. In debug
-- mode, a path that the registry below does not know prints a warning.

BR.Config = {}

BR.Config.DebugMode = false

-- ============================================================================
-- SETTINGS REGISTRY (Single Source of Truth)
-- ============================================================================
-- Each valid setting maps to its refresh event, or to false for no automatic refresh.

---@alias RefreshEvent "DisplayRefresh"|"VisualsRefresh"|"LayoutRefresh"|"FramesReparent"|"VisibilityRefresh"|"ExternalsRefresh"|"CustomBuffsChanged"|"LoadoutRulesChanged"

-- Root-level settings (path = key directly)
---@type table<string, RefreshEvent|false>
local RootSettings = {
    position = false, -- Table with x, y
    buffTrackingMode = "VisibilityRefresh",
    outsideInstancesMode = "DisplayRefresh",
    combatMode = "DisplayRefresh",
    levelingMode = "DisplayRefresh",
    showMissingCountOnly = "DisplayRefresh",
    -- Visibility toggles
    hideInCombat = "VisibilityRefresh",
    hideExpiringInCombat = "VisibilityRefresh",
    showOnlyInGroup = "VisibilityRefresh",
    hideAllInVehicle = "VisibilityRefresh",
    hideWhileMounted = "VisibilityRefresh",
    hideWhileResting = "VisibilityRefresh",
    hideInLegacyInstances = "VisibilityRefresh",
    hideWhileLeveling = "VisibilityRefresh",
    petPassiveOnlyInCombat = "VisibilityRefresh",
    bronzeHideInCombat = "VisibilityRefresh",
    druidIgnoreTravelForm = "DisplayRefresh", -- recompute wrong-form state, then render
    requestBuffInChat = "DisplayRefresh", -- A request reminder shows only while requests are on
    chatRequestCooldown = false, -- Read live
}

-- Per-category settings (path = categorySettings.{category}.{key})
---@type table<string, RefreshEvent|false>
local CategorySettingKeys = {
    -- Appearance (visual properties)
    iconSize = "VisualsRefresh",
    iconWidth = "VisualsRefresh",
    iconZoom = "VisualsRefresh",
    borderSize = "VisualsRefresh",
    countTextSize = "VisualsRefresh",
    missingTextSize = "VisualsRefresh",
    iconAlpha = "VisualsRefresh",
    textAlpha = "VisualsRefresh",
    textColor = "VisualsRefresh",
    showExpirationGlow = "DisplayRefresh",
    expirationThreshold = "DisplayRefresh",
    spacing = "LayoutRefresh",
    layoutDirection = "LayoutRefresh",
    anchorFrame = "LayoutRefresh",
    anchorPoint = "LayoutRefresh",
    -- Layout
    priority = "LayoutRefresh",
    -- Behavior
    showBuffReminder = "VisualsRefresh",
    showText = "VisualsRefresh",
    showDescriptionTooltips = "VisualsRefresh", -- Toggles hover capture vs click-through
    -- Toggles
    useCustomAppearance = "VisualsRefresh",
    useCustomGlow = "VisualsRefresh",
    useCustomInteraction = "VisualsRefresh", -- The options call UpdateActionButtons for the click overlays
    -- Per-category glow style overrides (expiring)
    glowType = "VisualsRefresh",
    glowColor = "VisualsRefresh",
    glowSize = "VisualsRefresh",
    glowPixelLines = "VisualsRefresh",
    glowPixelFrequency = "VisualsRefresh",
    glowPixelLength = "VisualsRefresh",
    glowAutocastParticles = "VisualsRefresh",
    glowAutocastFrequency = "VisualsRefresh",
    glowAutocastScale = "VisualsRefresh",
    glowBorderFrequency = "VisualsRefresh",
    glowProcDuration = "VisualsRefresh",
    glowProcStartAnim = "VisualsRefresh",
    glowProcUseCustomColor = "VisualsRefresh",
    glowXOffset = "VisualsRefresh",
    glowYOffset = "VisualsRefresh",
    -- Per-category missing glow
    showMissingGlow = "DisplayRefresh",
    missingGlowType = "VisualsRefresh",
    missingGlowColor = "VisualsRefresh",
    missingGlowSize = "VisualsRefresh",
    missingGlowPixelLines = "VisualsRefresh",
    missingGlowPixelFrequency = "VisualsRefresh",
    missingGlowPixelLength = "VisualsRefresh",
    missingGlowAutocastParticles = "VisualsRefresh",
    missingGlowAutocastFrequency = "VisualsRefresh",
    missingGlowAutocastScale = "VisualsRefresh",
    missingGlowBorderFrequency = "VisualsRefresh",
    missingGlowProcDuration = "VisualsRefresh",
    missingGlowProcStartAnim = "VisualsRefresh",
    missingGlowProcUseCustomColor = "VisualsRefresh",
    missingGlowXOffset = "VisualsRefresh",
    missingGlowYOffset = "VisualsRefresh",
    split = "FramesReparent",
    position = false, -- No auto-refresh, saved directly by movers
    clickable = false, -- No auto-refresh, handled manually via UpdateClickOverlays
    clickableHighlight = false, -- No auto-refresh, handled manually via UpdateClickOverlays
    showOnlyOnReadyCheck = "DisplayRefresh",
}

-- Defaults settings (path = defaults.{key})
---@type table<string, RefreshEvent|false>
local DefaultSettingKeys = {
    -- Appearance
    iconSize = "VisualsRefresh",
    iconWidth = "VisualsRefresh",
    iconZoom = "VisualsRefresh",
    borderSize = "VisualsRefresh",
    iconStyle = "VisualsRefresh",
    countTextSize = "VisualsRefresh",
    missingTextSize = "VisualsRefresh",
    captionTextSize = "VisualsRefresh",
    iconAlpha = "VisualsRefresh",
    textAlpha = "VisualsRefresh",
    textColor = "VisualsRefresh",
    spacing = "LayoutRefresh",
    growDirection = "LayoutRefresh",
    -- Behavior
    showExpirationGlow = "DisplayRefresh",
    expirationThreshold = "DisplayRefresh",
    expirationShare = "DisplayRefresh",
    showDescriptionTooltips = "VisualsRefresh", -- Toggles hover capture vs click-through
    clickable = false, -- The options call UpdateActionButtons for the click overlays
    clickableHighlight = false, -- The options call UpdateActionButtons for the click overlays
    preKeyThreshold = "DisplayRefresh",
    glowType = "VisualsRefresh",
    glowColor = "VisualsRefresh",
    glowSize = "VisualsRefresh",
    -- Expiring glow
    glowPixelLines = "VisualsRefresh",
    glowPixelFrequency = "VisualsRefresh",
    glowPixelLength = "VisualsRefresh",
    glowAutocastParticles = "VisualsRefresh",
    glowAutocastFrequency = "VisualsRefresh",
    glowAutocastScale = "VisualsRefresh",
    glowBorderFrequency = "VisualsRefresh",
    glowProcDuration = "VisualsRefresh",
    glowProcStartAnim = "VisualsRefresh",
    glowProcUseCustomColor = "VisualsRefresh",
    glowXOffset = "VisualsRefresh",
    glowYOffset = "VisualsRefresh",
    -- Missing glow
    showMissingGlow = "DisplayRefresh",
    missingGlowType = "VisualsRefresh",
    missingGlowColor = "VisualsRefresh",
    missingGlowSize = "VisualsRefresh",
    missingGlowPixelLines = "VisualsRefresh",
    missingGlowPixelFrequency = "VisualsRefresh",
    missingGlowPixelLength = "VisualsRefresh",
    missingGlowAutocastParticles = "VisualsRefresh",
    missingGlowAutocastFrequency = "VisualsRefresh",
    missingGlowAutocastScale = "VisualsRefresh",
    missingGlowBorderFrequency = "VisualsRefresh",
    missingGlowProcDuration = "VisualsRefresh",
    missingGlowProcStartAnim = "VisualsRefresh",
    missingGlowProcUseCustomColor = "VisualsRefresh",
    missingGlowXOffset = "VisualsRefresh",
    missingGlowYOffset = "VisualsRefresh",
    showConsumablesWithoutItems = "DisplayRefresh",
    showWithoutItemsOnlyOnReadyCheck = "DisplayRefresh",
    delveFoodOnly = "DisplayRefresh",
    delveFoodTimer = "DisplayRefresh",
    mageFoodContent = "DisplayRefresh",
    freeConsumableMode = "DisplayRefresh",
    freeConsumableVisibility = "DisplayRefresh",
    healthstoneVisibility = "DisplayRefresh",
    healthstoneLowStock = "DisplayRefresh",
    healthstoneThreshold = "DisplayRefresh",
    repairThreshold = "DisplayRefresh",
    repairHideInCombat = "VisibilityRefresh",
    reagentRestedOnly = "DisplayRefresh",
    reagentDropWarning = "DisplayRefresh",
    campLightFire = "DisplayRefresh",
    ammoThresholdStacks = "DisplayRefresh",
    ammoThresholdShots = "DisplayRefresh",
    groupCastMin = false, -- read at click time
    driveByAllowPvP = "DisplayRefresh",
    driveByGreeting = false, -- read when a drive-by cast succeeds
    driveByWhisper = false,
    driveByEmote = false,
    driveByEmoteText = false,
    soulstoneVisibility = "DisplayRefresh",
    soulstoneHideCooldown = "DisplayRefresh",
    soulstonePinnedTarget = "DisplayRefresh", -- nil when unset (no Defaults entry)

    -- Consumable display mode
    consumableDisplayMode = "DisplayRefresh",
    consumableBadgeOnSubIcons = "DisplayRefresh",
    itemTextSize = "VisualsRefresh",
    hideConsumableLabels = "VisualsRefresh",
    tooltipModifier = false, -- Read at hover time
    rightClickMenu = "DisplayRefresh", -- Re-wires the type2 attribute of the click overlays
    subIconReveal = "DisplayRefresh",
    subIconSide = "LayoutRefresh",
    hideLegacyConsumables = "DisplayRefresh",
    preferReusableRunes = "DisplayRefresh",
    placeAtPlayer = "DisplayRefresh",
    -- Pet display mode
    petDisplayMode = "DisplayRefresh",
    petLabels = "DisplayRefresh",
    petLabelSize = "DisplayRefresh",
    petSpecIconOnHover = "DisplayRefresh",
    useFelDomination = "DisplayRefresh",
    warlockWrongDemon = "DisplayRefresh",
    paladinBlessingScope = "DisplayRefresh",
    paladinBlessingsByClass = "DisplayRefresh",
    paladinAuraOrder = "DisplayRefresh",
    thornsRequest = "DisplayRefresh",
    battleShoutWithoutRage = "DisplayRefresh",
    battleShoutSeconds = "DisplayRefresh",
    righteousFuryShow = "DisplayRefresh",
    -- Font, global only
    fontFace = "VisualsRefresh",
    textOutline = "VisualsRefresh",
    slugOutline = "VisualsRefresh",
    position = false, -- No auto-refresh, saved directly by movers
}

-- Choice grids (path = defaults.{grid}.{row}.{choice})
local ContentGridKeys = {
    warlockDemons = true,
    warlockSacrificeDemons = true,
    warlockStones = true,
    mageArmors = true,
    warriorStances = true,
    druidForms = true,
    shamanImbues = true,
    trackingSpells = true,
}

-- Canonical buff category list. The order is the display stacking order.
-- Every other category list derives from this one, so a new category needs
-- only this edit.
BR.CATEGORY_ORDER = { "raid", "presence", "targeted", "self", "pet", "consumable", "utility", "custom", "loadout" }

-- A virtual category holds user entries from db.customBuffs or db.loadoutReminders,
-- not from BR.BuffData.buffTables.
BR.VIRTUAL_CATEGORIES = { custom = true, loadout = true }

-- The categories with entries in BR.BuffData.buffTables, in display order.
BR.STATIC_CATEGORIES = {}
for _, cat in ipairs(BR.CATEGORY_ORDER) do
    if not BR.VIRTUAL_CATEGORIES[cat] then
        BR.STATIC_CATEGORIES[#BR.STATIC_CATEGORIES + 1] = cat
    end
end

---A category with nothing to show on this client stays out of the options UI and the movers.
---Loadout reads as unavailable until the loadout module loads.
---@param category string
---@return boolean
function BR.IsCategoryAvailable(category)
    if category == "custom" then
        return true
    end
    if category == "loadout" then
        return BR.Loadouts ~= nil
    end
    local buffs = BR.BuffData and BR.BuffData.buffTables[category]
    return buffs ~= nil and buffs[1] ~= nil
end

-- "main" is the shared frame. It has categorySettings but is not a buff category.
local ValidCategories = { main = true }
for _, cat in ipairs(BR.CATEGORY_ORDER) do
    ValidCategories[cat] = true
end

-- Roots that accept any second-level key: path = {root}.{anyKey}
---@type table<string, RefreshEvent|false>
local DynamicRoots = {
    enabledBuffs = "DisplayRefresh",
    categoryVisibility = "DisplayRefresh",
    readyCheckOnlyOverrides = "DisplayRefresh",
    detachedIcons = "FramesReparent",
    loadoutReminders = "LoadoutRulesChanged",
    customBuffs = "CustomBuffsChanged",
    groupCast = false,
    -- One event for the whole subtree: AuraButton styling is creation-window-only,
    -- so every externals change takes the same reconfigure-or-defer path.
    externals = "ExternalsRefresh",
}

---@param segments string[] Path segments
---@return boolean isValid
---@return RefreshEvent|false|nil refreshType
local function ValidatePath(segments)
    if #segments == 0 then
        return false, nil
    end

    local root = segments[1]

    if RootSettings[root] ~= nil then
        if #segments == 1 then
            return true, RootSettings[root]
        end
        if root == "position" and #segments == 2 then
            return true, nil
        end
        return false, nil
    end

    if root == "defaults" then
        if #segments == 1 then
            return true, nil
        end
        if #segments == 2 then
            local setting = segments[2]
            if DefaultSettingKeys[setting] ~= nil then
                return true, DefaultSettingKeys[setting]
            end
            return false, nil
        end
        -- defaults.textPositions.<item>.<field> (zone | offsetX | offsetY)
        if segments[2] == "textPositions" and #segments == 4 then
            return true, "VisualsRefresh"
        end
        -- defaults.textSizes.<item>. A nil value clears the override.
        if segments[2] == "textSizes" and #segments == 3 then
            return true, "VisualsRefresh"
        end
        -- defaults.reagentThresholds.<reagent>. A nil value restores the reagent default.
        if segments[2] == "reagentThresholds" and #segments == 3 then
            return true, "DisplayRefresh"
        end
        -- defaults.petLabelClasses.<class>. A nil value shows the label.
        if segments[2] == "petLabelClasses" and #segments == 3 then
            return true, "DisplayRefresh"
        end
        -- defaults.<grid>.<row>.<choice>
        if ContentGridKeys[segments[2]] and #segments == 4 then
            return true, "DisplayRefresh"
        end
        return false, nil
    end

    if root == "categorySettings" then
        if #segments < 2 then
            return true, nil
        end
        local category = segments[2]
        if not ValidCategories[category] then
            return false, nil
        end
        if #segments == 2 then
            return true, nil
        end
        if #segments == 3 then
            local setting = segments[3]
            if CategorySettingKeys[setting] ~= nil then
                return true, CategorySettingKeys[setting]
            end
            return false, nil
        end
        return false, nil
    end

    if DynamicRoots[root] ~= nil then
        return true, DynamicRoots[root]
    end

    return false, nil
end

---@param path string Dot-separated path
---@return boolean isValid
---@return RefreshEvent|false|nil refreshType
function BR.Config.IsValidPath(path)
    local segments = {}
    for segment in path:gmatch("[^.]+") do
        table.insert(segments, segment)
    end
    return ValidatePath(segments)
end

---@param path string Dot-separated path like "categorySettings.main.iconSize" or "enabledBuffs.intellect"
---@param value any The new value
function BR.Config.Set(path, value)
    local db = BR.profile
    if not db then
        return
    end

    local segments = {}
    for segment in path:gmatch("[^.]+") do
        table.insert(segments, segment)
    end

    if #segments == 0 then
        return
    end

    -- Debug mode only warns; an invalid path still writes.
    local isValid, validatedRefreshType = ValidatePath(segments)
    if not isValid and BR.Config.DebugMode then
        print("|cff00ccffBuffReminders:|r Invalid config path: " .. path)
    end

    -- Level 1 must index the BR.profile proxy: the proxy is an empty table, so
    -- rawget always misses and __newindex then overwrites real data.
    local parent = db
    for i = 1, #segments - 1 do
        local key = segments[i]
        local child = (i == 1) and parent[key] or rawget(parent, key)
        if child == nil then
            child = {}
            parent[key] = child
        end
        parent = child
    end

    local finalKey = segments[#segments]
    local oldValue = parent[finalKey]

    if oldValue == value then
        return
    end

    parent[finalKey] = value

    CallbackRegistry:TriggerEvent("SettingChanged", path, value, oldValue)

    if validatedRefreshType then
        CallbackRegistry:TriggerEvent(validatedRefreshType, path)
    end
end

---@param path string Dot-separated path like "main.iconSize"
---@param default? any Default value if not found
---@return any
function BR.Config.Get(path, default)
    local db = BR.profile
    if not db then
        return default
    end

    local current = db
    for segment in path:gmatch("[^.]+") do
        if type(current) ~= "table" then
            return default
        end
        current = current[segment]
        if current == nil then
            return default
        end
    end

    return current
end

---Each refresh event fires once for the whole batch.
---@param changes table<string, any> Map of path -> value
function BR.Config.SetMulti(changes)
    local db = BR.profile
    if not db then
        return
    end

    local refreshTypes = {}

    for path, value in pairs(changes) do
        local segments = {}
        for segment in path:gmatch("[^.]+") do
            table.insert(segments, segment)
        end

        if #segments > 0 then
            local isValid, validatedRefreshType = ValidatePath(segments)
            if not isValid and BR.Config.DebugMode then
                print("|cff00ccffBuffReminders:|r Invalid config path: " .. path)
            end

            -- See BR.Config.Set for why level 1 indexes the proxy.
            local parent = db
            for i = 1, #segments - 1 do
                local key = segments[i]
                local child = (i == 1) and parent[key] or rawget(parent, key)
                if child == nil then
                    child = {}
                    parent[key] = child
                end
                parent = child
            end

            local finalKey = segments[#segments]
            local oldValue = parent[finalKey]

            if oldValue ~= value then
                parent[finalKey] = value
                CallbackRegistry:TriggerEvent("SettingChanged", path, value, oldValue)

                if validatedRefreshType then
                    refreshTypes[validatedRefreshType] = true
                end
            end
        end
    end

    for refreshType in pairs(refreshTypes) do
        CallbackRegistry:TriggerEvent(refreshType)
    end
end

---@param buff BuffDef
---@return string
function BR.Config.GetBuffSettingKey(buff)
    return buff.groupId or buff.key
end

-- Opt-in buffs by setting key. Built on first read, because Core loads before the buff data.
---@type table<string, boolean>|nil
local defaultEnabledByKey = nil
local function GetDefaultEnabledLookup()
    local lookup = defaultEnabledByKey
    if not lookup then
        lookup = {}
        for _, category in pairs(BR.BuffData.buffTables) do
            for _, buff in ipairs(category) do
                if buff.defaultEnabled == false then
                    lookup[buff.groupId or buff.key] = false
                end
            end
        end
        defaultEnabledByKey = lookup
    end
    return lookup
end

---Whether a buff is enabled.
---@param key string setting key (groupId or individual key)
---@return boolean
function BR.Config.IsBuffEnabled(key)
    local stored = BR.profile.enabledBuffs[key]
    if stored ~= nil then
        return stored
    end
    return GetDefaultEnabledLookup()[key] ~= false
end

-- ============================================================================
-- CATEGORY SETTING INHERITANCE
-- ============================================================================
-- Each key group reads from defaults until the category turns on the override of the group.

-- Read from defaults while useCustomAppearance is false.
local AppearanceKeys = {
    iconSize = true,
    iconWidth = true,
    countTextSize = true,
    missingTextSize = true,
    iconAlpha = true,
    textAlpha = true,
    textColor = true,
    spacing = true,
    iconZoom = true,
    borderSize = true,
}
-- expirationThreshold is not an appearance key: it falls back per key, whatever the override says.

-- Read from defaults while useCustomGlow is false. The override owns the enable flags too.
local GlowKeys = {
    showExpirationGlow = true,
    showMissingGlow = true,
    glowType = true,
    glowColor = true,
    glowSize = true,
    glowPixelLines = true,
    glowPixelFrequency = true,
    glowPixelLength = true,
    glowAutocastParticles = true,
    glowAutocastFrequency = true,
    glowAutocastScale = true,
    glowBorderFrequency = true,
    glowProcDuration = true,
    glowProcStartAnim = true,
    glowProcUseCustomColor = true,
    glowXOffset = true,
    glowYOffset = true,
    missingGlowType = true,
    missingGlowColor = true,
    missingGlowSize = true,
    missingGlowPixelLines = true,
    missingGlowPixelFrequency = true,
    missingGlowPixelLength = true,
    missingGlowAutocastParticles = true,
    missingGlowAutocastFrequency = true,
    missingGlowAutocastScale = true,
    missingGlowBorderFrequency = true,
    missingGlowProcDuration = true,
    missingGlowProcStartAnim = true,
    missingGlowProcUseCustomColor = true,
    missingGlowXOffset = true,
    missingGlowYOffset = true,
}

-- Read from defaults while useCustomInteraction is false.
local InteractionKeys = {
    clickable = true,
    clickableHighlight = true,
    showDescriptionTooltips = true,
}

---@param category string
---@param key string
---@return any value The effective value, after inheritance from defaults
function BR.Config.GetCategorySetting(category, key)
    local db = BR.profile
    if not db then
        return nil
    end

    local catSettings = db.categorySettings and db.categorySettings[category]
    if not catSettings then
        return db.defaults and db.defaults[key]
    end

    if AppearanceKeys[key] then
        if not catSettings.useCustomAppearance then
            return db.defaults and db.defaults[key]
        end
        -- Under the override, a nil value does not inherit. Callers supply their own default.
        return catSettings[key]
    end

    if GlowKeys[key] then
        if not catSettings.useCustomGlow then
            return db.defaults and db.defaults[key]
        end
        return catSettings[key]
    end

    if InteractionKeys[key] then
        if not catSettings.useCustomInteraction then
            return db.defaults and db.defaults[key]
        end
        return catSettings[key]
    end

    local value = catSettings[key]
    if value ~= nil then
        return value
    end
    return db.defaults and db.defaults[key]
end

---@param category string
---@return boolean
function BR.Config.HasCustomAppearance(category)
    local db = BR.profile
    if not db or not db.categorySettings or not db.categorySettings[category] then
        return false
    end
    return db.categorySettings[category].useCustomAppearance == true
end

---@param category string
---@return boolean
function BR.Config.HasCustomGlow(category)
    local db = BR.profile
    if not db or not db.categorySettings or not db.categorySettings[category] then
        return false
    end
    return db.categorySettings[category].useCustomGlow == true
end

-- ============================================================================
-- PANEL SCALE
-- ============================================================================
-- Dialogs parent to UIParent, so they do not inherit the options panel scale.
-- They mirror it instead.

local floor, min, max = math.floor, math.min, math.max
-- Weak keys: a dialog that rebuilds its panel per open drops out of the set
-- with the panel it replaced.
local scaledDialogs = setmetatable({}, { __mode = "k" })
local SCREEN_MARGIN = 40
local MIN_DIALOG_SCALE = 0.5

---Zoom the user picked, in percent.
---@return number
function BR.GetPanelZoom()
    return (BR.profile and BR.profile.optionsPanelZoom) or BR.PANEL_ZOOM.DEFAULT
end

---Frame scale for one member of the options panel family.
---@param density? number Screen pixels per authored unit at 100% zoom
---@return number
function BR.PanelScale(density)
    return (density or BR.PANEL_DENSITY) * BR.GetPanelZoom() / 100
end

---Zoom percent of a raw frame scale, the form older SavedVariables hold. The
---result snaps to a step, because the stepper cannot leave a value it cannot
---reach.
---@param scale number
---@return number
function BR.ZoomFromLegacyScale(scale)
    local zoom = BR.PANEL_ZOOM
    local percent = floor(scale / BR.PANEL_DENSITY * 100 / zoom.STEP + 0.5) * zoom.STEP
    return min(zoom.MAX, max(zoom.MIN, percent))
end

---Match one dialog to the options panel scale. Safe to call on every open.
---@param frame table
function BR.ApplyDialogScale(frame)
    local scale = BR.PanelScale(scaledDialogs[frame])
    local w, h = frame:GetWidth(), frame:GetHeight()
    if h and h > 0 then
        scale = min(scale, (UIParent:GetHeight() - SCREEN_MARGIN) / h)
    end
    if w and w > 0 then
        scale = min(scale, (UIParent:GetWidth() - SCREEN_MARGIN) / w)
    end
    frame:SetScale(max(scale, MIN_DIALOG_SCALE))
end

---Register a frame that must follow the options panel scale.
---@param frame table
---@param density? number Screen pixels per authored unit at 100% zoom
function BR.RegisterScaledDialog(frame, density)
    scaledDialogs[frame] = density or BR.PANEL_DENSITY
    frame:HookScript("OnShow", BR.ApplyDialogScale)
    -- CreateFrame returns a shown frame, so the first Show() is a no-op and
    -- fires no OnShow. Scale it here instead.
    BR.ApplyDialogScale(frame)
end

---Re-apply the scale to every open dialog. The scale stepper stays clickable
---while a dialog is open.
function BR.RefreshDialogScales()
    for frame in pairs(scaledDialogs) do
        if frame:IsShown() then
            BR.ApplyDialogScale(frame)
        end
    end
end

-- ============================================================================
-- SHARED UI FACTORIES
-- ============================================================================

-- Dialogs place their content relative to this title line. Restyle the line, but do not move it.
local DIALOG_TITLE_LINE = 32

---Create a draggable panel with the shell of the theme
---@param name string? Frame name (nil for anonymous)
---@param width number
---@param height number
---@param options? {strata?: string, level?: number, escClose?: boolean, dialog?: boolean, header?: number, brackets?: boolean}
---header: bottom of the header band. brackets: corner brackets.
---@return table
function BR.CreatePanel(name, width, height, options)
    options = options or {}
    local isDialog = options.dialog
    local shell = BR.Theme.shell

    local panel = CreateFrame("Frame", name, UIParent)
    panel._br_optionsSurface = true
    panel:SetSize(width, height)
    panel:SetPoint("CENTER")
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    -- A dialog sits on FULLSCREEN_DIALOG, above the options panel on DIALOG.
    panel:SetFrameStrata(options.strata or (isDialog and "FULLSCREEN_DIALOG" or "DIALOG"))
    if options.level then
        panel:SetFrameLevel(options.level)
    end
    if isDialog then
        -- Drop shadow: concentric rings, each darker than the last. The sublevels
        -- stay below the shell, so the shell paints over the inner overlap.
        local SHADOW_STEPS = 6
        for i = 1, SHADOW_STEPS do
            local outset = SHADOW_STEPS - i + 1
            local alpha = 0.04 + (i - 1) * 0.045
            local layer = panel:CreateTexture(nil, "BACKGROUND", nil, -9 + i)
            layer:SetPoint("TOPLEFT", -outset, outset)
            layer:SetPoint("BOTTOMRIGHT", outset, -outset)
            layer:SetColorTexture(0, 0, 0, alpha)
        end

        local inset = BR.AddShell(panel, shell.dialog, DIALOG_TITLE_LINE)
        local titleSep = panel:CreateTexture(nil, "BORDER", nil, 1)
        titleSep:SetPoint("TOPLEFT", inset, -DIALOG_TITLE_LINE)
        titleSep:SetPoint("TOPRIGHT", -inset, -DIALOG_TITLE_LINE)
        titleSep:SetHeight(1)
        BR.AddGroove(titleSep, BR.Theme.groove.dialog)

        -- ESC is handled through keyboard input, not UISpecialFrames: a registered
        -- frame closes together with the parent options panel.
        panel:EnableKeyboard(true)
        panel:SetScript("OnKeyDown", function(self, key)
            if InCombatLockdown() then
                return
            end
            if key == "ESCAPE" then
                self:SetPropagateKeyboardInput(false)
                self:Hide()
            else
                self:SetPropagateKeyboardInput(true)
            end
        end)

        panel:HookScript("OnShow", function(self)
            UIFrameFadeIn(self, 0.12, 0, 1)
        end)

        BR.RegisterScaledDialog(panel)
    else
        if options.escClose and name then
            tinsert(UISpecialFrames, name)
        end
        BR.AddShell(panel, shell.panel, options.header)
    end
    if options.brackets then
        BR.AddCornerBrackets(panel)
    end
    return panel
end

---@param parent table
---@param text string
---@param x number
---@param y number
---@return table header
---@return number newY
function BR.CreateSectionHeader(parent, text, x, y)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", x, y)
    header:SetText(BR.TITLE_COLOR_CODE .. text .. "|r")
    return header, y - 18
end

-- ============================================================================
-- CLASS SPEC OPTIONS
-- ============================================================================
-- Keyed by class token. Each value is a list of { value, label } dropdown options.

local CLASS_IDS = {
    WARRIOR = 1,
    PALADIN = 2,
    HUNTER = 3,
    ROGUE = 4,
    PRIEST = 5,
    DEATHKNIGHT = 6,
    SHAMAN = 7,
    MAGE = 8,
    WARLOCK = 9,
    MONK = 10,
    DRUID = 11,
    DEMONHUNTER = 12,
    EVOKER = 13,
}

BR.CLASS_SPEC_OPTIONS = {}
for token, classID in pairs(CLASS_IDS) do
    local specs = {}
    for _, spec in ipairs(BR.Client.ListClassSpecs(classID)) do
        table.insert(specs, { value = spec.specID, label = spec.name })
    end
    table.sort(specs, function(a, b)
        return a.label < b.label
    end)
    local opts = { { value = nil, label = BR.L["Core.Any"] } }
    for _, spec in ipairs(specs) do
        table.insert(opts, spec)
    end
    BR.CLASS_SPEC_OPTIONS[token] = opts
end

-- ============================================================================
-- SPELL NAME CACHE
-- ============================================================================
-- A spell name is immutable for a given spellID within a session. A miss stays
-- cached until a spell data event clears the misses.

local spellNameCache = {}

---@param spellID number
---@return string?
function BR.GetSpellName(spellID)
    local name = spellNameCache[spellID]
    if name == nil then
        name = C_Spell.GetSpellName(spellID) or false
        spellNameCache[spellID] = name
    end
    return name or nil
end

---Drop the cached misses, so the next BR.GetSpellName reads the API again.
function BR.ClearSpellNameMisses()
    for spellID, name in pairs(spellNameCache) do
        if name == false then
            spellNameCache[spellID] = nil
        end
    end
end

---A square icon texture with the TEXCOORD_INSET crop.
---@param parent table
---@param size number
---@param textureID? number|string
---@return table
function BR.CreateBuffIcon(parent, size, textureID)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetTexCoord(BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET, BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET)
    if textureID then
        icon:SetTexture(textureID)
    end
    return icon
end

---Texcoord insets that crop the longer axis more, so a non-square icon shows a centered
---slice of the texture and does not stretch it.
---@param inset number Base symmetric inset (edge crop + zoom)
---@param width number
---@param height number
---@return number xInset
---@return number yInset
function BR.GetAspectCropInsets(inset, width, height)
    local aspectRatio = width / height
    if aspectRatio > 1 then
        -- Wider than tall: crop the top and the bottom more.
        return inset, inset + (1 - 1 / aspectRatio) * (0.5 - inset)
    elseif aspectRatio < 1 then
        -- Taller than wide: crop the left and the right side more.
        return inset + (1 - aspectRatio) * (0.5 - inset), inset
    end
    return inset, inset
end
