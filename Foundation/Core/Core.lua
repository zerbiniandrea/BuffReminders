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
---@field pvpType? PvPType
---@field scenarioDifficulty? ScenarioDifficulty
---@field dungeonDifficulty? DungeonDifficulty
---@field raidDifficulty? RaidDifficulty

---@alias ContentVisibilityLeaf ContentType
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

-- Each function reads a user setting into the value of a gate field of a buff definition.
BR.BuffGateSettings = {}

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
    "GroupsChanged", -- The groups cache dropped after a groups write or a profile change: (groupId?, key?)
    "CustomBuffsChanged", -- A custom buff entry was added, edited or deleted: (path)
    "LoadoutRulesChanged", -- A loadout rule entry was added, edited or deleted: (path)
    "BuffListsChanged", -- A user buff list was rebuilt: (list, key?)
    "DisplayRefresh", -- A setting that the compute reads changed: compute, then render
    "VisualsRefresh", -- A style setting changed: render the published state again, with no compute
    "LayoutRefresh", -- A layout setting changed: render the published state again, with no compute
    "FramesReparent", -- The member lists or the shown state of the groups changed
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
