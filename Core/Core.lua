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
---@field openWorld? boolean
---@field dungeon? boolean
---@field scenario? boolean
---@field raid? boolean
---@field housing? boolean
---@field pvp? boolean
---@field hideInPvPMatch? boolean
---@field pvpType? PvPType
---@field scenarioDifficulty? ScenarioDifficulty
---@field dungeonDifficulty? DungeonDifficulty
---@field raidDifficulty? RaidDifficulty

---@alias ContentVisibilityLeaf ContentType|"hideInPvPMatch"
---@alias DifficultyTableKey "pvpType"|"scenarioDifficulty"|"dungeonDifficulty"|"raidDifficulty"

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

---The specializations of the player class, in spec index order. On WoW Forever, the two talent groups.
---@return { index: number, name: string }[]
function BR.Client.ListPlayerSpecs()
    if BR.CLIENT == BR.ClientType.Forever then
        return {
            { index = 1, name = BR.L["Core.TalentGroup.Primary"] },
            { index = 2, name = BR.L["Core.TalentGroup.Secondary"] },
        }
    end
    local specs = {}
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
local function ListClassSpecs(classID)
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

-- Options panel zoom in percent. Below 100%, 1-unit lines of the panel round away.
BR.PANEL_ZOOM = { MIN = 100, MAX = 250, STEP = 10 }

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
    "BuffListsChanged", -- A user buff list was rebuilt: (list, key?)
    "DisplayRefresh", -- A setting that the compute reads changed: compute, then render
    "VisualsRefresh", -- A style setting changed: render the published state again, with no compute
    "LayoutRefresh", -- A layout setting changed: render the published state again, with no compute
    "FramesReparent", -- A split category changed
    "VisibilityRefresh", -- A visibility toggle changed
    "AuraTrackersRefresh", -- An aura tracker display needs a new setup
    "CustomAnchorsChanged", -- The anchor-target list of the user gained or lost a name
    "ActiveConsumableChanged", -- The running consumable aura changed: (category, spellID)
    "RenderRequested", -- A change needs a compute, then a render: (urgent, reason?)
    "StateChanged", -- The reminder state or the hide reason was recomputed: (refreshMode)
    "TestModeChanged", -- Test mode turned on or off: (enabled)
    "FrameLockChanged", -- The global frame lock changed: (locked)
    "ClickPickChanged", -- The click pick of a hovered buff changed: (key)
    "PixelGridChanged", -- The UI scale or the resolution changed, so one screen pixel has a new size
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

---@alias RefreshEvent "DisplayRefresh"|"VisualsRefresh"|"LayoutRefresh"|"FramesReparent"|"VisibilityRefresh"|"AuraTrackersRefresh"|"CustomBuffsChanged"|"LoadoutRulesChanged"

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
    hideOnTaxi = "VisibilityRefresh",
    hideWhileResting = "VisibilityRefresh",
    hideInLegacyInstances = "VisibilityRefresh",
    hideWhileLeveling = "VisibilityRefresh",
    petPassiveOnlyInCombat = "VisibilityRefresh",
    bronzeHideInCombat = "VisibilityRefresh",
    druidIgnoreTravelForm = "DisplayRefresh", -- recompute wrong-form state, then render
    requestBuffInChat = "DisplayRefresh", -- A request reminder shows only while requests are on
    chatRequestCooldown = false, -- Read live
    showLoginMessages = false,
}

-- Per-category settings (path = categorySettings.{category}.{key})
---@type table<string, RefreshEvent|false>
local CategorySettingKeys = {
    -- Appearance (visual properties)
    iconSize = "VisualsRefresh",
    squareIcon = "VisualsRefresh",
    iconWidth = "VisualsRefresh",
    iconZoom = "VisualsRefresh",
    borderSize = "VisualsRefresh",
    countTextSize = "VisualsRefresh",
    iconAlpha = "VisualsRefresh",
    textAlpha = "VisualsRefresh",
    textColor = "VisualsRefresh",
    showExpirationGlow = "VisualsRefresh",
    expirationThreshold = "DisplayRefresh",
    spacing = "LayoutRefresh",
    layoutDirection = "LayoutRefresh",
    iconsPerRow = "LayoutRefresh",
    wrapDirection = "LayoutRefresh",
    lineSpacing = "LayoutRefresh",
    anchorFrame = "LayoutRefresh",
    anchorPoint = "LayoutRefresh",
    -- Layout
    priority = "LayoutRefresh",
    -- Icon labels
    showCount = "VisualsRefresh",
    countZone = "VisualsRefresh",
    countX = "VisualsRefresh",
    countY = "VisualsRefresh",
    showTimer = "VisualsRefresh",
    timerTextSize = "VisualsRefresh",
    timerZone = "VisualsRefresh",
    timerX = "VisualsRefresh",
    timerY = "VisualsRefresh",
    showStatusWord = "VisualsRefresh",
    statusWordTextSize = "VisualsRefresh",
    statusWordZone = "VisualsRefresh",
    statusWordX = "VisualsRefresh",
    statusWordY = "VisualsRefresh",
    showCaption = "VisualsRefresh",
    captionContent = "VisualsRefresh",
    captionTextSize = "VisualsRefresh",
    captionZone = "VisualsRefresh",
    captionX = "VisualsRefresh",
    captionY = "VisualsRefresh",
    showStackCount = "VisualsRefresh",
    stackCountTextSize = "VisualsRefresh",
    stackCountZone = "VisualsRefresh",
    stackCountX = "VisualsRefresh",
    stackCountY = "VisualsRefresh",
    showItemDetails = "VisualsRefresh",
    itemDetailsTextSize = "VisualsRefresh",
    itemDetailsZone = "VisualsRefresh",
    itemDetailsX = "VisualsRefresh",
    itemDetailsY = "VisualsRefresh",
    showBadge = "VisualsRefresh",
    badgeTextSize = "VisualsRefresh",
    badgeZone = "VisualsRefresh",
    badgeX = "VisualsRefresh",
    badgeY = "VisualsRefresh",
    showQualityIcon = "VisualsRefresh",
    -- Behavior
    showDescriptionTooltips = "VisualsRefresh", -- Toggles hover capture vs click-through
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
    showMissingGlow = "VisualsRefresh",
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
    clickable = "VisualsRefresh",
    clickableHighlight = false,
    showOnlyOnReadyCheck = "DisplayRefresh",
    subIconSide = "LayoutRefresh",
}

-- Defaults settings (path = defaults.{key})
---@type table<string, RefreshEvent|false>
local DefaultSettingKeys = {
    -- Appearance
    iconSize = "VisualsRefresh",
    squareIcon = "VisualsRefresh",
    iconWidth = "VisualsRefresh",
    iconZoom = "VisualsRefresh",
    borderSize = "VisualsRefresh",
    iconStyle = "VisualsRefresh",
    iconAlpha = "VisualsRefresh",
    textAlpha = "VisualsRefresh",
    textColor = "VisualsRefresh",
    spacing = "LayoutRefresh",
    -- Icon labels
    showTimer = "VisualsRefresh",
    timerTextSize = "VisualsRefresh",
    timerZone = "VisualsRefresh",
    timerX = "VisualsRefresh",
    timerY = "VisualsRefresh",
    showStatusWord = "VisualsRefresh",
    statusWordTextSize = "VisualsRefresh",
    statusWordZone = "VisualsRefresh",
    statusWordX = "VisualsRefresh",
    statusWordY = "VisualsRefresh",
    showCaption = "VisualsRefresh",
    captionTextSize = "VisualsRefresh",
    captionZone = "VisualsRefresh",
    captionX = "VisualsRefresh",
    captionY = "VisualsRefresh",
    -- Behavior
    showExpirationGlow = "VisualsRefresh",
    expirationThreshold = "DisplayRefresh",
    expirationShare = "DisplayRefresh",
    countdownStyle = "VisualsRefresh",
    roundMinutesUp = "VisualsRefresh",
    showDescriptionTooltips = "VisualsRefresh", -- Toggles hover capture vs click-through
    clickable = "VisualsRefresh",
    clickableHighlight = false,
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
    showMissingGlow = "VisualsRefresh",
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
    missingItems = "DisplayRefresh",
    showOnlyOnReadyCheck = "DisplayRefresh",
    delveFoodOnly = "DisplayRefresh",
    delveFoodTimer = "DisplayRefresh",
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
    groupCastMode = "DisplayRefresh",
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
    tooltipModifier = false, -- Read at hover time
    rightClickMenu = "DisplayRefresh", -- Re-wires the type2 attribute of the click overlays
    subIconReveal = "DisplayRefresh",
    hideLegacyConsumables = "DisplayRefresh",
    preferReusableRunes = "DisplayRefresh",
    ignoredConsumableItems = "DisplayRefresh",
    placeAtPlayer = "DisplayRefresh",
    foodMacroBefore = "DisplayRefresh",
    foodMacroAfter = "DisplayRefresh",
    -- Pet display mode
    petDisplayMode = "DisplayRefresh",
    petSpecIconOnHover = "DisplayRefresh",
    useFelDomination = "DisplayRefresh",
    warlockWrongDemon = "DisplayRefresh",
    paladinBlessingScope = "DisplayRefresh",
    paladinBlessingsByClass = "DisplayRefresh",
    paladinAuraOrder = "DisplayRefresh",
    thornsRequest = "DisplayRefresh",
    battleShoutWithoutRage = "DisplayRefresh",
    battleShoutSeconds = "DisplayRefresh",
    sleepingBagSeconds = "DisplayRefresh",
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
    readyCheckOnlyOverrides = "DisplayRefresh",
    consumableContent = "DisplayRefresh",
    detachedIcons = "FramesReparent",
    loadoutReminders = "LoadoutRulesChanged",
    customBuffs = "CustomBuffsChanged",
    chatRequestMessages = false,
    -- One event for the whole subtree: AuraButton styling is creation-window-only,
    -- so every tracker change takes the same reconfigure-or-defer path.
    externals = "AuraTrackersRefresh",
    combatBuffs = "AuraTrackersRefresh",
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
        -- defaults.<visibility>.<leaf>[.<difficulty>]
        if (segments[2] == "contentVisibility" or segments[2] == "freeConsumableVisibility") and #segments <= 4 then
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
        -- categorySettings.<category>.contentVisibility.<leaf>[.<difficulty>]
        if segments[3] == "contentVisibility" and #segments <= 5 then
            return true, "DisplayRefresh"
        end
        return false, nil
    end

    if DynamicRoots[root] ~= nil then
        return true, DynamicRoots[root]
    end

    return false, nil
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

---The value at a dotted key under t, or nil where a step is not a table.
---@param t any
---@param key string For example "iconSize" or "contentVisibility.raidDifficulty.lfr"
---@return any
function BR.Config.ValueAt(t, key)
    for segment in key:gmatch("[^.]+") do
        if type(t) ~= "table" then
            return nil
        end
        t = t[segment]
    end
    return t
end

---Remove each empty table on the path of a dotted key under t, from the deepest up. t stays.
---@param t table
---@param key string For example "contentVisibility.raidDifficulty.lfr"
function BR.Config.PruneEmptyTables(t, key)
    local tables, segments = { t }, {}
    for segment in key:gmatch("[^.]+") do
        segments[#segments + 1] = segment
    end
    for i = 1, #segments - 1 do
        local child = tables[i][segments[i]]
        if type(child) ~= "table" then
            break
        end
        tables[i + 1] = child
    end
    for i = #tables, 2, -1 do
        if next(tables[i]) ~= nil then
            return
        end
        tables[i - 1][segments[i - 1]] = nil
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

    local value = BR.Config.ValueAt(db, path)
    if value == nil then
        return default
    end
    return value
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

local CONTENT_VISIBILITY_LEAVES = {
    openWorld = true,
    dungeon = true,
    scenario = true,
    raid = true,
    housing = true,
    pvp = true,
    hideInPvPMatch = true,
}
local DIFFICULTY_TABLE_KEYS =
    { pvpType = true, scenarioDifficulty = true, dungeonDifficulty = true, raidDifficulty = true }

---The key of a content visibility leaf under a scope table, for the cascade helpers of the options.
---@param key ContentVisibilityLeaf|DifficultyTableKey
---@param diffKey? string A difficulty of the difficulty table `key`
---@return string
function BR.Config.VisibilityKey(key, diffKey)
    if diffKey then
        return "contentVisibility." .. key .. "." .. diffKey
    end
    return "contentVisibility." .. key
end

---The parts of a key from BR.Config.VisibilityKey, or nil for any other key.
---@param key string
---@return (ContentVisibilityLeaf|DifficultyTableKey)? key
---@return string? diffKey
function BR.Config.ParseVisibilityKey(key)
    local leaf, diffKey = key:match("^contentVisibility%.([^.]+)%.?([^.]*)$")
    if not leaf then
        return nil
    end
    if diffKey == "" then
        if CONTENT_VISIBILITY_LEAVES[leaf] then
            return leaf
        end
    elseif DIFFICULTY_TABLE_KEYS[leaf] then
        return leaf, diffKey
    end
    return nil
end

---@alias FrameLayoutKey "layoutDirection"|"iconsPerRow"|"wrapDirection"|"lineSpacing"

---@type table<FrameLayoutKey, true>
local FRAME_LAYOUT_KEYS = { layoutDirection = true, iconsPerRow = true, wrapDirection = true, lineSpacing = true }

---True for a key that All categories stores on the main frame, not in defaults.
---@param key string
---@return boolean
function BR.Config.IsFrameLayoutKey(key)
    return FRAME_LAYOUT_KEYS[key] ~= nil
end

---The saved path of the value of All categories for a key.
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@return string
function BR.Config.AllSettingPath(key)
    if FRAME_LAYOUT_KEYS[key] then
        return "categorySettings.main." .. key
    end
    return "defaults." .. key
end

---The key whose value of All categories the path stores, or nil for another path.
---@param path string
---@return string?
function BR.Config.AllSettingKey(path)
    local key = path:match("^defaults%.(.+)$") or path:match("^categorySettings%.main%.(.+)$")
    if key and BR.Config.AllSettingPath(key) == path then
        return key
    end
    return nil
end

---True when a category value of the key falls back to a shared value: the global default,
---or the main frame value for a frame layout key. The custom and loadout categories have no
---content visibility and no ready check choice. A category inherits no key of a label that
---its icons never draw.
---@param category CategoryName
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@return boolean
function BR.Config.IsInheritedKey(category, key)
    if key == "showOnlyOnReadyCheck" or BR.Config.ParseVisibilityKey(key) then
        return not BR.VIRTUAL_CATEGORIES[category]
    end
    if not BR.TextPositions.UsesKey(category, key) then
        return false
    end
    return FRAME_LAYOUT_KEYS[key] ~= nil or (CategorySettingKeys[key] ~= nil and DefaultSettingKeys[key] ~= nil)
end

---The value of a category, or the global default where the category stores none.
---@param category string
---@param key string
---@return any
function BR.Config.GetCategorySetting(category, key)
    local db = BR.profile
    if not db then
        return nil
    end
    local catSettings = db.categorySettings[category]
    local value = catSettings and catSettings[key]
    if value ~= nil then
        return value
    end
    return db.defaults[key]
end

-- The display mode setting of each category whose icons hold an item row.
---@type table<CategoryName, string>
BR.ITEM_ROW_MODE_KEYS = { consumable = "consumableDisplayMode", pet = "petDisplayMode" }

---@alias ContentGridRow "world"|"dungeon"|"raid"|"pvp"

-- Content type -> row of a per-content grid setting. Other content uses the world row.
---@type table<ContentType, ContentGridRow>
BR.CONTENT_GRID_ROWS = { dungeon = "dungeon", scenario = "dungeon", raid = "raid", pvp = "pvp" }

-- The grid rows that a narrowed consumable shows in, in the order of the content bar.
---@type table<ConsumableContent, ContentGridRow[]>
BR.CONSUMABLE_CONTENT_ROWS = { instance = { "dungeon", "raid" }, dungeon = { "dungeon" }, raid = { "raid" } }

---Whether the display mode of a category shows its items as a row of sub-icons.
---@param category string
---@return boolean
function BR.Config.ItemRowOpens(category)
    local modeKey = BR.ITEM_ROW_MODE_KEYS[category]
    return modeKey ~= nil and BR.profile.defaults[modeKey] == "sub_icons"
end

---Whether the settings let the icons of a category open a row of sub-icons. A choice row only
---casts, so it needs click-to-cast.
---@param category string
---@return boolean
function BR.Config.CanOpenRow(category)
    if BR.Config.ItemRowOpens(category) then
        return true
    end
    return BR.CHOICE_ROW_CATEGORIES[category] == true and BR.Config.GetCategorySetting(category, "clickable") == true
end

---@param visibility any A stored content visibility table
---@param key ContentVisibilityLeaf|DifficultyTableKey
---@param diffKey? string
---@return any
local function VisibilityLeaf(visibility, key, diffKey)
    if type(visibility) ~= "table" then
        return nil
    end
    local value = visibility[key]
    if diffKey then
        -- An imported string can hold a value that is not a table.
        if type(value) ~= "table" then
            return nil
        end
        return value[diffKey]
    end
    return value
end

---Only a stored false hides content, so an absent leaf shows it.
---@param stored any
---@return boolean
local function ShowsContent(stored)
    return stored ~= false
end

---A content visibility leaf of a category: its own value, else the value of All categories.
---@param category? CategoryName nil reads All categories
---@param key ContentVisibilityLeaf|DifficultyTableKey
---@param diffKey? string A difficulty of the difficulty table `key`
---@return boolean
function BR.Config.GetCategoryVisibility(category, key, diffKey)
    local db = BR.profile
    local value = nil
    if category then
        local own = db.categorySettings[category]
        value = VisibilityLeaf(own and own.contentVisibility, key, diffKey)
    end
    if value == nil then
        value = VisibilityLeaf(db.defaults.contentVisibility, key, diffKey)
    end
    return ShowsContent(value)
end

---The value that a scope uses for a key: its own value, else the value of All categories.
---@param category? CategoryName nil reads All categories
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@return any
function BR.Config.GetScopeSetting(category, key)
    local leaf, diffKey = BR.Config.ParseVisibilityKey(key)
    if leaf then
        return BR.Config.GetCategoryVisibility(category, leaf, diffKey)
    end
    if FRAME_LAYOUT_KEYS[key] then
        return BR.Config.GetFrameLayoutSetting(category or "main", key)
    end
    if category then
        return BR.Config.GetCategorySetting(category, key)
    end
    return BR.profile.defaults[key]
end

---The value that All categories uses for a key, from the value that it stores at its path.
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@param stored any
---@return any
function BR.Config.AllSettingFromStored(key, stored)
    if BR.Config.ParseVisibilityKey(key) then
        return ShowsContent(stored)
    end
    return stored
end

---A frame layout value of a category frame. An own frame follows the main frame until it stores its own.
---@param category string
---@param key FrameLayoutKey
---@return any
function BR.Config.GetFrameLayoutSetting(category, key)
    local categorySettings = BR.profile.categorySettings
    local stored = categorySettings[category]
    local own = stored and stored[key]
    if own ~= nil then
        return own
    end
    return categorySettings.main[key]
end

---True for a direction that grows the icons along the vertical axis.
---@param direction LayoutDirection
---@return boolean
function BR.Config.IsVerticalDirection(direction)
    return direction == "UP" or direction == "DOWN"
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
    for _, spec in ipairs(ListClassSpecs(classID)) do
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
