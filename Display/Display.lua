local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@alias IconStyle "modern"|"blizzard"
---@alias SubIconReveal "hover"|"always"

---@class DefaultSettings
---@field iconSize number
---@field iconWidth? number
---@field countTextSize number Screen pixels
---@field missingTextSize number Screen pixels
---@field captionTextSize number Screen pixels
---@field iconAlpha number
---@field textAlpha number
---@field textColor number[]
---@field spacing number
---@field iconZoom number
---@field borderSize number
---@field iconStyle IconStyle Global only. "blizzard" draws the action-button frame and mask
---@field growDirection string
---@field showExpirationGlow boolean
---@field showMissingGlow boolean
---@field expirationThreshold number
---@field expirationShare? number Percent of a buff duration
---@field preKeyThreshold number
---@field glowType number
---@field glowColor? number[]
---@field glowSize number
---@field glowPixelLines? number
---@field glowPixelFrequency? number
---@field glowPixelLength? number
---@field glowAutocastParticles? number
---@field glowAutocastFrequency? number
---@field glowAutocastScale? number
---@field glowBorderFrequency? number
---@field glowProcDuration? number
---@field glowProcStartAnim? boolean
---@field glowProcUseCustomColor? boolean
---@field glowXOffset? number
---@field glowYOffset? number
---@field missingGlowType? number
---@field missingGlowColor? number[]
---@field missingGlowSize? number
---@field missingGlowPixelLines? number
---@field missingGlowPixelFrequency? number
---@field missingGlowPixelLength? number
---@field missingGlowAutocastParticles? number
---@field missingGlowAutocastFrequency? number
---@field missingGlowAutocastScale? number
---@field missingGlowBorderFrequency? number
---@field missingGlowProcDuration? number
---@field missingGlowProcStartAnim? boolean
---@field missingGlowProcUseCustomColor? boolean
---@field missingGlowXOffset? number
---@field missingGlowYOffset? number
---@field fontFace? string
---@field textOutline? "NONE"|"OUTLINE"|"THICKOUTLINE"|"MONOCHROME"|"OUTLINE, MONOCHROME"|"THICKOUTLINE, MONOCHROME"
---@field slugOutline? boolean
---@field showConsumablesWithoutItems? boolean
---@field showWithoutItemsOnlyOnReadyCheck? boolean
---@field delveFoodOnly? boolean
---@field delveFoodTimer? boolean
---@field freeConsumableMode? "follow"|"override"
---@field freeConsumableVisibility? ContentVisibility
---@field healthstoneVisibility? "readyCheck"|"always"|"casterOnly"
---@field healthstoneThreshold? number
---@field healthstoneLowStock? boolean
---@field soulstoneVisibility? ReadyCheckMode
---@field soulstoneHideCooldown? boolean
---@field soulstonePinnedTarget? string
---@field repairThreshold? number Durability percent
---@field repairHideInCombat? boolean
---@field reagentThresholds? table<string, number> Reagent key -> count. nil = the warnBelow of the reagent
---@field reagentRestedOnly? boolean
---@field reagentDropWarning? boolean
---@field campLightFire? boolean
---@field ammoThresholdStacks? number
---@field ammoThresholdShots? number
---@field groupCastMin? number Members of one party (one class for a blessing) who lack a buff before a group cast
---@field driveByGreeting? "none"|"whisper"|"emote"
---@field driveByWhisper? string Greeting whisper. nil = the localized default
---@field driveByEmote? string Emote token for DoEmote, or "CUSTOM" for driveByEmoteText
---@field driveByEmoteText? string Custom greeting emote. nil = the localized default
---@field driveByAllowPvP? boolean Drive-by buffs also offer PvP-flagged targets
---@field mageFoodContent? "all"|"dungeon"|"raid"
---@field shamanImbues? table<string, table<string, boolean>> Talent group row -> the imbue that the click casts, at
---most one (WoW Forever)
---@field placeAtPlayer? boolean
---@field consumableDisplayMode? "icon_only"|"sub_icons"|"expanded"
---@field consumableBadgeOnSubIcons? boolean
---@field clickable? boolean
---@field clickableHighlight? boolean
---@field showDescriptionTooltips? boolean
---@field tooltipModifier? "SHIFT"|"CTRL"|"ALT" Key that hover tooltips wait for. nil: no key
---@field rightClickMenu? boolean false: the right click does the left-click action
---@field subIconReveal? SubIconReveal
---@field subIconSide? IconSide
---@field itemTextSize? number Screen pixels
---@field hideConsumableLabels? boolean
---@field hideLegacyConsumables? boolean
---@field preferReusableRunes? boolean
---@field petDisplayMode? "generic"|"expanded"
---@field petLabels? boolean
---@field petLabelSize? number Screen pixels
---@field petSpecIconOnHover? boolean
---@field petLabelClasses? table<ClassName, boolean>
---@field useFelDomination? boolean
---@field warlockDemons? table<string, table<string, boolean>> Content row -> allowed demon keys
---@field warlockSacrificeDemons? table<string, table<string, boolean>> Talent group row -> the demon to sacrifice, at
---most one (WoW Forever)
---@field warlockStones? table<string, table<string, boolean>> Talent group row -> the picked stone, at most one (WoW
---Forever)
---@field warlockWrongDemon? boolean
---@field warriorStances? table<string, table<string, boolean>> Talent group row -> allowed stance keys (WoW Forever)
---@field druidForms? table<string, table<string, boolean>> Talent group row -> allowed form keys (WoW Forever)
---@field paladinBlessingsByClass? table<string, (string|false)[]> Class token -> blessing keys in priority order
---@field paladinBlessingScope? "group"|"self"
---@field trackingSpells? table<TrackingKind, table<string, boolean>> Tracking kind -> allowed spell keys (WoW Forever)
---@field paladinAuraOrder? table<string, (string|false)[]> Content row -> aura keys in priority order. An empty row
---accepts any aura
---@field thornsRequest? boolean A tank of another class sees a Thorns request reminder
---@field righteousFuryShow? "tank"|"always"
---@field battleShoutWithoutRage? BattleShoutWithoutRage
---@field battleShoutSeconds? number Seconds before the end of Battle Shout when its reminder warns
---@field mageArmors? table<string, table<string, boolean>> Content row -> the armor that the icon shows and the click
---casts, at most one (WoW Forever)
---@field textPositions? table<TextItem, {zone: TextZone?, offsetX: number?, offsetY: number?}>
---@field textSizes? table<TextItem, number> Screen pixels

---@class CategorySetting
---@field position CategoryPosition
---@field anchorFrame? string Frame name the category anchors to. nil: the screen
---@field anchorPoint? string
---@field iconSize? number
---@field iconWidth? number
---@field countTextSize? number
---@field missingTextSize? number
---@field iconAlpha? number
---@field textAlpha? number
---@field textColor? number[]
---@field spacing? number
---@field layoutDirection? string Growth direction of a split frame. nil follows defaults.growDirection
---@field iconZoom? number
---@field borderSize? number
---@field showExpirationGlow? boolean
---@field showMissingGlow? boolean
---@field expirationThreshold? number
---@field showBuffReminder? boolean
---@field showText? boolean
---@field useCustomAppearance? boolean
---@field useCustomGlow? boolean
---@field useCustomInteraction? boolean clickable, clickableHighlight and showDescriptionTooltips follow defaults while
---false
---@field glowType? number
---@field glowColor? number[]
---@field glowSize? number
---@field glowPixelLines? number
---@field glowPixelFrequency? number
---@field glowPixelLength? number
---@field glowAutocastParticles? number
---@field glowAutocastFrequency? number
---@field glowAutocastScale? number
---@field glowBorderFrequency? number
---@field glowProcDuration? number
---@field glowProcStartAnim? boolean
---@field glowProcUseCustomColor? boolean
---@field glowXOffset? number
---@field glowYOffset? number
---@field missingGlowType? number
---@field missingGlowColor? number[]
---@field missingGlowSize? number
---@field missingGlowPixelLines? number
---@field missingGlowPixelFrequency? number
---@field missingGlowPixelLength? number
---@field missingGlowAutocastParticles? number
---@field missingGlowAutocastFrequency? number
---@field missingGlowAutocastScale? number
---@field missingGlowBorderFrequency? number
---@field missingGlowProcDuration? number
---@field missingGlowProcStartAnim? boolean
---@field missingGlowProcUseCustomColor? boolean
---@field missingGlowXOffset? number
---@field missingGlowYOffset? number
---@field split? boolean
---@field clickable? boolean
---@field clickableHighlight? boolean
---@field showOnlyOnReadyCheck? boolean
---@field showDescriptionTooltips? boolean Loadout ignores it
---@field priority? number

---A new category needs a field here and a member of the CategoryName alias in Core.lua.
---@class AllCategorySettings
---@field main CategorySetting
---@field raid CategorySetting
---@field presence CategorySetting
---@field targeted CategorySetting
---@field self CategorySetting
---@field pet CategorySetting
---@field consumable CategorySetting
---@field utility CategorySetting
---@field custom CategorySetting
---@field loadout CategorySetting

---@class CategoryFrame: Frame
---@field category CategoryName

---@class DetachedIconEntry
---@field position {x: number, y: number}

---@alias DetachedIcons table<string, DetachedIconEntry>

---@class BuffFrame: Frame
---@field key string
---@field spellIDs SpellID
---@field displayName string
---@field buffDef table
---@field icon Texture
---@field border Texture
---@field count FontString
---@field stackCount FontString
---@field buffText? FontString
---@field statLabel? FontString
---@field badgeLabel? FontString
---@field qualityIcon? Texture
---@field isPlayerBuff? boolean
---@field buffCategory CategoryName
---@field glowTexture? Texture
---@field glowAnim? AnimationGroup
---@field glowShowing? boolean
---@field currentGlowStyle? number
---@field clickOverlay? ClickOverlay
---@field actionButtons? SubIconButton[]
---@field extraFrames? BuffFrame[]
---@field isExtraFrame? boolean
---@field mainFrame? BuffFrame
---@field _br_pet_action? PetAction
---@field _br_item? table                   -- Consumable item an expanded extra frame shows
---@field _br_subIcon? boolean             -- A test-mode sub-icon, not a layout frame
---@field _br_pet_label_key? string        -- Cache key for pet label updates
---@field _br_count_key? string          -- Size setting the count text was last written with
---@field _br_textInsetRatio? number      -- Share of the icon size that keeps inside text off the frame art
---@field _br_borderInset? number        -- Border width inside the frame edge, 0 without a native border
---@field _br_artBorder? number          -- Border width from the settings, for sizes that scale with the art
---@field _br_pet_name_text? FontString    -- Pet name label below icon
---@field _br_pet_family_text? FontString  -- Pet spec label below name
---@field _br_pet_extra_text? FontString   -- Spirit Beast label below spec
---@field _cachedItems? table|false
---@field _sameStatItems? table
---@field countdownSweep? Cooldown
---@field countdownTextHost? Frame Keeps the texts above countdownSweep
---@field iconFrameArt? Texture
---@field iconMask? MaskTexture
---@field subLabel? FontString
---@field itemCooldown? Cooldown
---@field _br_pickUnit? string
---@field _br_pickGUID? string
---@field _br_pickSpell? number
---@field _br_rowItems? table[]
---@field _br_rowStart? number
---@field _br_rowDirty? boolean
---@field _br_rowCount? number
---@field _br_rowHasChoices? boolean
---@field _br_hoverCatcher? Frame
---@field _br_resolvedCountdown? boolean
---@field _br_masked? boolean
---@field _br_countdown_exp? number
---@field _br_countdown_onupdate? boolean
---@field loadoutHighlight? Texture

local floor, max, min = math.floor, math.max, math.min
local format = string.format
local random = math.random
local tinsert, tremove, tsort, tconcat = table.insert, table.remove, table.sort, table.concat

local L = BR.L
local GameContext = BR.GameContext

local DEFAULT_BORDER_SIZE = BR.DEFAULT_BORDER_SIZE
local DEFAULT_ICON_ZOOM = BR.DEFAULT_ICON_ZOOM
local TEXCOORD_INSET = BR.TEXCOORD_INSET
local GetAspectCropInsets = BR.GetAspectCropInsets

local PlaySoundFile = PlaySoundFile

local DisplayFonts = BR.DisplayFonts
local Pixels = BR.Pixels
local ApplyFont = DisplayFonts.ApplyPixels
local GetFontPath = DisplayFonts.GetFontPath
local GetOutline = DisplayFonts.GetOutline

local Masque = LibStub("Masque", true)
local masqueGroup = Masque and Masque:Group("BuffReminders")

-- The public API table for other addons.
BuffReminders = {}

local BUFF_TABLES = BR.BuffData.buffTables

local RaidBuffs = BUFF_TABLES.raid
local SelfBuffs = BUFF_TABLES.self
local CustomBuffs = BUFF_TABLES.custom
local LoadoutRules = BUFF_TABLES.loadout

-- A grouped buff stores its settings under its groupId.
local buffKeyToSettingKey = {}
for _, category in ipairs(BR.STATIC_CATEGORIES) do
    for _, buff in ipairs(BUFF_TABLES[category]) do
        if buff.groupId then
            buffKeyToSettingKey[buff.key] = buff.groupId
        end
    end
end

-- ============================================================================
-- BUFF HELPER FUNCTIONS
-- ============================================================================

---Generate a unique key for a custom buff
---@param spellID SpellID
---@return string
local function GenerateCustomBuffKey(spellID)
    local id = type(spellID) == "table" and spellID[1] or spellID
    local base = "custom_" .. id .. "_" .. time()
    -- time() has one-second resolution, so two buffs added in the same second
    -- get the same base key. The second one must not replace the first.
    local existing = BR.profile and BR.profile.customBuffs
    if not existing or not existing[base] then
        return base
    end
    local suffix = 2
    while existing[base .. "_" .. suffix] do
        suffix = suffix + 1
    end
    return base .. "_" .. suffix
end

---Validate a spell ID exists via GetSpellInfo
---@param spellID number
---@return boolean valid
---@return string? name
---@return number? iconID
local function ValidateSpellID(spellID)
    local name, _, iconID
    pcall(function()
        local info = C_Spell.GetSpellInfo(spellID)
        if info then
            name = info.name
            iconID = info.iconID
        end
    end)
    return name ~= nil, name, iconID
end

local function ValidateItemID(itemID)
    local name, iconID
    pcall(function()
        name = C_Item.GetItemNameByID(itemID)
        iconID = C_Item.GetItemIconByID(itemID)
    end)
    return name ~= nil, name, iconID
end

---Rebuild BUFF_TABLES.custom from db.customBuffs. The table keeps its identity.
local function BuildCustomBuffArray()
    local db = BR.profile
    wipe(CustomBuffs)
    if not db or not db.customBuffs then
        return
    end
    local sortedKeys = {}
    for k in pairs(db.customBuffs) do
        sortedKeys[#sortedKeys + 1] = k
    end
    tsort(sortedKeys)
    for _, k in ipairs(sortedKeys) do
        CustomBuffs[#CustomBuffs + 1] = db.customBuffs[k]
    end
end

---Rebuild BUFF_TABLES.loadout from db.loadoutReminders. The table keeps its identity.
---Icons resolve at render time and never go onto a rule, so no derived value lands in SavedVariables.
local function BuildLoadoutRulesArray()
    local db = BR.profile
    -- The cached per-rule verdicts can belong to the definitions of the previous rule set.
    GameContext.Invalidate("loadout")
    wipe(LoadoutRules)
    if not db or not db.loadoutReminders or not BR.IsCategoryAvailable("loadout") then
        return
    end
    local sortedKeys = {}
    for k in pairs(db.loadoutReminders) do
        sortedKeys[#sortedKeys + 1] = k
    end
    tsort(sortedKeys)
    for _, k in ipairs(sortedKeys) do
        LoadoutRules[#LoadoutRules + 1] = db.loadoutReminders[k]
    end
end

BR.CallbackRegistry:RegisterCallback("ProfileChanged", function()
    BuildCustomBuffArray()
    BuildLoadoutRulesArray()
end)

local IsBuffEnabled = BR.Config.IsBuffEnabled

local defaults = BR.defaults

local CODE_DEFAULTS = defaults.defaults
local MISSING_TEXT_KEY = "missingTextSize" -- "NO X" warning text
local COUNT_TEXT_KEY = "countTextSize" -- group counts and countdowns

local mainFrame
---@type table<string, BuffFrame>
local buffFrames = {}
-- Per-category index over buffFrames (category -> key -> frame). Per-category
-- consumers run on every display cycle and must not rescan the full frame table.
local buffFramesByCategory = {}
local updateTicker
local testMode = false
local eventFrame

---@class TestModeData
---@field fakeTotal number Total group size for fake counts
---@field fakeRemaining number Fake time remaining for expiration glow test
---@field fakeMissing table<number, number> Fake missing counts per raid buff index

---@type TestModeData?
local testModeData = nil
local playerClass = GameContext.PLAYER_CLASS

-- Events set the dirty flag, and a throttled OnUpdate renders it.
local dirty = false
local dirtyMode = "full"
local lastUpdateTime = 0
local MIN_UPDATE_INTERVAL = 0.5 -- Seconds

---Track a buff frame in both the flat table and the per-category index
---@param key string
---@param frame BuffFrame
---@param category CategoryName
local function RegisterBuffFrame(key, frame, category)
    buffFrames[key] = frame
    local bucket = buffFramesByCategory[category]
    if not bucket then
        bucket = {}
        buffFramesByCategory[category] = bucket
    end
    bucket[key] = frame
end

---Remove a buff frame from both the flat table and the per-category index
---@param key string
local function UnregisterBuffFrame(key)
    local frame = buffFrames[key]
    if frame and buffFramesByCategory[frame.buffCategory] then
        buffFramesByCategory[frame.buffCategory][key] = nil
    end
    buffFrames[key] = nil
end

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
local function IsTrackedDisplayUnit(unit)
    if not unit then
        return false
    end
    return unit == "player" or unit == "pet" or unit:match("^party%d+$") ~= nil or unit:match("^raid%d+$") ~= nil
end

-- Narrow UNIT_AURA to the player and pet when group payloads cannot matter: in combat they
-- read secret and the ticker owns group refresh, and alone there are no group units.
-- The game filters a narrow registration, so group and nameplate aura churn never reaches Lua.
local auraEventsNarrow -- nil forces the first call to register
local function UpdateAuraEventRegistration()
    local narrow = GameContext.IsInCombat() or GameContext.IsAlone()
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

---@type table<CategoryName, CategoryFrame>
local categoryFrames = {}
local detachedFrames = {} -- Per-icon containers of detached icons
local CATEGORIES = BR.CATEGORY_ORDER

local previouslyVisibleKeys = {} ---@type table<string, boolean>

-- The first cycle after a load or a test mode toggle plays no sound, so login stays silent.
local suppressSound = true
local soundPlayedThisCycle = {} ---@type table<string, boolean>

-- A layout signature joins the visible frame keys. An unchanged signature skips the repositioning.
local lastMainSignature = ""
local lastSplitSignatures = {} ---@type table<string, string>
BR.CATEGORY_LABELS = {
    raid = L["Category.Raid"],
    presence = L["Category.Presence"],
    targeted = L["Category.Targeted"],
    self = L["Category.Self"],
    pet = L["Category.Pet"],
    consumable = L["Category.Consumable"],
    utility = L["Category.Utility"],
    custom = L["Category.Custom"],
    loadout = L["Category.Loadout"],
}

BR.CATEGORIES = CATEGORIES

-- The options UI and the movers list only these. Frames, defaults and state keep every category.
BR.AVAILABLE_CATEGORIES = {}
for _, category in ipairs(CATEGORIES) do
    if BR.IsCategoryAvailable(category) then
        BR.AVAILABLE_CATEGORIES[#BR.AVAILABLE_CATEGORIES + 1] = category
    end
end

-- Created early, so that the split modules can add to it.
BR.Display = BR.Display or {}

---Check if a category is split into its own frame
---@param category string
---@return boolean
local function IsCategorySplit(category)
    local db = BR.profile
    local catSettings = db.categorySettings and db.categorySettings[category]
    return catSettings ~= nil and catSettings.split == true
end

---Resolve the key detach state is stored under. The options drawer stores
---detachment per setting key (the groupId for grouped buffs), while state
---entries and frames carry the individual buff key.
---@param key string Buff key or groupId
---@return string
local function GetDetachKey(key)
    return buffKeyToSettingKey[key] or key
end

---Check if an individual icon is detached from its container
---@param key string Buff key or groupId
---@return boolean
local function IsIconDetached(key)
    local db = BR.profile
    return db.detachedIcons ~= nil and db.detachedIcons[GetDetachKey(key)] ~= nil
end

local DETACHED_DEFAULT_POS = { x = 0, y = 0 }

---Get the saved position for a detached icon
---@param key string Buff key or groupId
---@return table position {x, y}
local function GetDetachedPosition(key)
    local db = BR.profile
    local detachEntry = db.detachedIcons and db.detachedIcons[GetDetachKey(key)]
    if detachEntry then
        return detachEntry.position or DETACHED_DEFAULT_POS
    end
    return DETACHED_DEFAULT_POS
end

---Build the effective settings table for a category with inheritance from defaults
---@param category string
---@return table A table with all effective settings for this category
local function BuildCategorySettings(category)
    local db = BR.profile
    local catSettings = db.categorySettings and db.categorySettings[category]
    local globalDefaults = db.defaults or defaults.defaults

    if category == "main" then
        return {
            position = catSettings and catSettings.position or { point = "CENTER", x = 0, y = 0 },
            iconSize = globalDefaults.iconSize or 64,
            iconWidth = globalDefaults.iconWidth,
            countTextSize = globalDefaults.countTextSize or CODE_DEFAULTS.countTextSize,
            missingTextSize = globalDefaults.missingTextSize or CODE_DEFAULTS.missingTextSize,
            iconAlpha = globalDefaults.iconAlpha or 1,
            textAlpha = globalDefaults.textAlpha or 1,
            textColor = globalDefaults.textColor or { 1, 1, 1 },
            spacing = globalDefaults.spacing or defaults.defaults.spacing,
            iconZoom = globalDefaults.iconZoom or 0,
            borderSize = globalDefaults.borderSize or 2,
            growDirection = globalDefaults.growDirection or "CENTER",
            showBuffReminder = false, -- Main decides per frame, from the category of the buff
        }
    end

    local result = {}
    local defaultCatSettings = defaults.categorySettings[category] or {}

    result.position = catSettings and catSettings.position
        or defaultCatSettings.position
        or { point = "CENTER", x = 0, y = 0 }
    result.split = catSettings and catSettings.split or false

    local useCustomAppearance = catSettings and catSettings.useCustomAppearance
    if useCustomAppearance then
        -- Fall back to code defaults, not to the global defaults: a custom-appearance
        -- category stays independent of later Global Defaults changes. The options panel
        -- copies the current defaults when useCustomAppearance turns on.
        result.iconSize = (catSettings and catSettings.iconSize) or 64
        result.iconWidth = catSettings and catSettings.iconWidth
        result.countTextSize = (catSettings and catSettings.countTextSize) or CODE_DEFAULTS.countTextSize
        result.missingTextSize = (catSettings and catSettings.missingTextSize) or CODE_DEFAULTS.missingTextSize
        result.iconAlpha = (catSettings and catSettings.iconAlpha) or 1
        result.textAlpha = (catSettings and catSettings.textAlpha) or 1
        result.textColor = (catSettings and catSettings.textColor) or { 1, 1, 1 }
        result.spacing = (catSettings and catSettings.spacing) or defaults.defaults.spacing
        result.iconZoom = (catSettings and catSettings.iconZoom) or 0
        result.borderSize = (catSettings and catSettings.borderSize) or 2
    else
        result.iconSize = globalDefaults.iconSize or 64
        result.iconWidth = globalDefaults.iconWidth
        result.countTextSize = globalDefaults.countTextSize or CODE_DEFAULTS.countTextSize
        result.missingTextSize = globalDefaults.missingTextSize or CODE_DEFAULTS.missingTextSize
        result.iconAlpha = globalDefaults.iconAlpha or 1
        result.textAlpha = globalDefaults.textAlpha or 1
        result.textColor = globalDefaults.textColor or { 1, 1, 1 }
        result.spacing = globalDefaults.spacing or defaults.defaults.spacing
        result.iconZoom = globalDefaults.iconZoom or 0
        result.borderSize = globalDefaults.borderSize or 2
    end
    -- The direction inherits on its own: nil follows the Defaults page, whatever the
    -- appearance override says.
    result.growDirection = (catSettings and catSettings.layoutDirection) or globalDefaults.growDirection or "CENTER"

    -- Only the raid category shows the BUFF! text, with its own toggle and no inheritance.
    if category == "raid" then
        result.showBuffReminder = not catSettings or catSettings.showBuffReminder ~= false
    else
        result.showBuffReminder = false
    end

    return result
end

-- Memo for BuildCategorySettings, which render paths call per frame. A setting or profile
-- change wipes it. Each render pass also wipes it, for a write that skips Config.Set.
-- Callers must treat the returned table as read-only.
local categorySettingsCache = {} ---@type table<string, table>

local function WipeCategorySettingsCache()
    wipe(categorySettingsCache)
end
BR.CallbackRegistry:RegisterCallback("SettingChanged", WipeCategorySettingsCache)
BR.CallbackRegistry:RegisterCallback("ProfileChanged", WipeCategorySettingsCache)

---Get settings for a category with inheritance from defaults (memoized)
---@param category string
---@return table A table with all effective settings for this category
local function GetCategorySettings(category)
    local settings = categorySettingsCache[category]
    if not settings then
        settings = BuildCategorySettings(category)
        categorySettingsCache[category] = settings
    end
    return settings
end

---Get the effective category for a frame (its own category if split, otherwise "main")
---@param frame BuffFrame
---@return string
local function GetEffectiveCategory(frame)
    if IsCategorySplit(frame.buffCategory) or BR.Config.HasCustomAppearance(frame.buffCategory) then
        return frame.buffCategory
    end
    return "main"
end

---Check if a category shows overlay text
---@param category? CategoryName
---@return boolean
local function ShouldShowText(category)
    if not category then
        return true
    end
    local cs = BR.profile.categorySettings and BR.profile.categorySettings[category]
    return not cs or cs.showText ~= false
end

---The count fontstring multiplexes three kinds of text: missing-buff labels ("NO X"),
---group counts ("17/20"), and live countdowns. Countdowns always render. The per-category
---showText toggle governs only labels and counts.
---@param entry ReminderEntry
---@return boolean
local function IsCountdownText(entry)
    return entry.countdownExpirationTime ~= nil or entry.displayType == "expiring"
end

---Get effective icon width (falls back to iconSize for square icons)
---@param iconWidth? number Explicit width setting
---@param iconSize number Icon height (used as fallback)
---@return number width
local function GetEffectiveWidth(iconWidth, iconSize)
    return iconWidth or iconSize
end

---Font size in screen pixels of one text of a frame, from its effective category.
---@param frame BuffFrame
---@param key string COUNT_TEXT_KEY or MISSING_TEXT_KEY
---@return number
local function GetFrameFontSize(frame, key)
    return GetCategorySettings(GetEffectiveCategory(frame))[key]
end

---Write the count overlay text and its font size in one step. Labels and counts
---have separate sizes. The frame records which one, so UpdateVisuals can re-apply
---it without a read of the current text.
---@param frame BuffFrame
---@param text string
---@param key string MISSING_TEXT_KEY for labels, COUNT_TEXT_KEY for numbers
local function SetCountText(frame, text, key)
    frame._br_count_key = key
    ApplyFont(frame.count, GetFrameFontSize(frame, key))
    frame.count:SetText(text)
end

local FormatRemainingTime = BR.Reminders.FormatRemainingTime
local FormatCountdownTime = BR.Reminders.FormatCountdownTime
local IsCountdownEntry = BR.Reminders.IsCountdownEntry

local GetBuffIcons = BR.Icons.GetBuffIcons
local GetBuffTexture = BR.Icons.GetBuffTexture
local GetPlayerRole = GameContext.GetPlayerRole

---Resolve the role-dependent texture for a buff at render time. The caller must make
---sure that `def.icons.byRole` is present.
---@param def BuffDef
---@return number? textureID
local function ResolveRoleTexture(def)
    local role = GetPlayerRole()
    local id = role and def.icons.byRole[role]
    if id then
        return GetBuffTexture(id)
    end
    return GetBuffIcons(def)[1]
end

---@param frame BuffFrame
---@return number? textureID
local function ResolveFrameTexture(frame)
    local def = frame.buffDef
    if not def then
        return nil
    end
    if def.icons and def.icons.byRole then
        return ResolveRoleTexture(def)
    end
    return GetBuffIcons(def)[1]
end

---A cosmetic override, for example warlock green fire on Burning Rush, is missing from the
---spell texture read at login, so the cached texture must be read again.
---@param spellID number
local function InvalidateBuffIconBySpellID(spellID)
    BR.Icons.InvalidateSpell(spellID)
    for _, frame in pairs(buffFrames) do
        local def = frame.buffDef
        if def then
            local sid = def.spellID
            local matches = sid == spellID
            if not matches and type(sid) == "table" then
                for _, id in ipairs(sid) do
                    if id == spellID then
                        matches = true
                        break
                    end
                end
            end
            if matches then
                BR.Icons.InvalidateBuffIcons(def)
            end
        end
    end
    SetDirty()
end

local UpdateDisplay, ToggleTestMode
local ResetLayoutSignatures

-- Render wipes and reuses these tables on each cycle.
local reusableVisibleKeys = {} ---@type table<string, boolean>
local reusableMainBuffs = {}
local reusableDetachedSink = {} -- Throw-away target for detached consumable post-processing
local sortComparator = function(a, b)
    return a.sortOrder < b.sortOrder
end

local SetExpirationGlow = BR.Glow.SetExpiration

-- The action-button art of the client: bronze on Forever, gold on retail. The
-- ratios are relative to the icon size.
local BLIZZARD_ICON_ART = {
    frameAtlas = "UI-HUD-ActionBar-IconFrame",
    maskAtlas = "UI-HUD-ActionBar-IconFrame-Mask",
    frameWidthRatio = 46 / 45,
    maskRatio = 91 / 64,
    -- Inset of the count on a 45 px action button.
    textInsetRatio = 5 / 45,
    -- Inset of the cooldown on a 45 px action button. A cooldown swipe ignores masks.
    cooldownInsetRatio = 3 / 45,
}
-- A missing mask atlas would hide the icon, so the style needs both atlases.
BLIZZARD_ICON_ART.available = BR.HasThemeAtlas(BLIZZARD_ICON_ART.frameAtlas)
    and BR.HasThemeAtlas(BLIZZARD_ICON_ART.maskAtlas)

---True when the icons draw the action-button frame and mask. Masque always wins.
local function UsesBlizzardIconStyle()
    if not BLIZZARD_ICON_ART.available then
        return false
    end
    local d = BR.profile.defaults
    local style = d and d.iconStyle or defaults.defaults.iconStyle
    return style == "blizzard" and not BR.Masque.IsActive()
end

-- Glow settings, filled once per render cycle.
local expiringGlowCache = {} ---@type table<string, table>
local missingGlowCache = {} ---@type table<string, table>

---Get the glow settings for a category and glow kind, read once per render cycle.
---@param category string
---@param kind GlowKind
---@return table
local function GetCachedGlowSettings(category, kind)
    local cache = kind == "missing" and missingGlowCache or expiringGlowCache
    local cached = cache[category]
    if cached then
        return cached
    end

    local GetSetting = BR.Config.GetCategorySetting
    ---@type GlowKeyPrefix
    local prefix = kind == "missing" and "missingGlow" or "glow"
    local typeFallback = kind == "missing" and BR.Glow.Type.Pixel or BR.Glow.Type.AutoCast

    local typeIndex = GetSetting(category, prefix .. "Type") or typeFallback
    local color = GetSetting(category, prefix .. "Color")
    if typeIndex == BR.Glow.Type.Proc and not GetSetting(category, prefix .. "ProcUseCustomColor") then
        color = nil
    end
    local size = GetSetting(category, prefix .. "Size") or 2
    local xOff = GetSetting(category, prefix .. "XOffset") or 0
    local yOff = GetSetting(category, prefix .. "YOffset") or 0

    local params
    local keys = BR.Glow.GetAdvancedKeys(typeIndex, prefix)
    if keys then
        local src = {}
        for _, key in pairs(keys) do
            src[key] = GetSetting(category, key)
        end
        params = BR.Glow.BuildAdvancedParams(src, typeIndex, prefix)
    end

    cached = {
        typeIndex = typeIndex,
        color = color,
        size = size,
        params = params,
        glowXOffset = xOff,
        glowYOffset = yOff,
    }
    cache[category] = cached
    return cached
end

---Show a frame with overlay text styling
---@param frame BuffFrame
---@param overlayText? string
---@param shouldGlow? boolean
---@param cachedGlow? {typeIndex: number, color: number[], size: number}
---@return boolean visible Always true, so anyVisible can chain the result
local function ShowTextFrame(frame, overlayText, shouldGlow, cachedGlow)
    frame.stackCount:Hide()
    if frame.statLabel then
        frame.statLabel:Hide()
    end
    if frame.badgeLabel then
        frame.badgeLabel:Hide()
    end
    if frame.qualityIcon then
        frame.qualityIcon:Hide()
    end
    if overlayText then
        SetCountText(frame, overlayText, MISSING_TEXT_KEY)
        frame.count:Show()
    else
        frame.count:Hide()
    end
    frame:Show()
    SetExpirationGlow(frame, shouldGlow or false, cachedGlow)
    return true
end

-- Loadout reminders render the set/talent name below the icon, in the shared
-- BELOW-center "buffReminder" text zone. The width caps near the icon, so multi-word
-- names wrap. A single word that is too long is truncated.
local SUBLABEL_WIDTH_FACTOR = 1.1

-- The fixed anchor point for each growth direction. Icons grow away from it.
local DIRECTION_ANCHORS = {
    LEFT = "RIGHT",
    RIGHT = "LEFT",
    UP = "BOTTOM",
    DOWN = "TOP",
    CENTER = "CENTER",
}
BR.DIRECTION_ANCHORS = DIRECTION_ANCHORS

-- Anchor on an external frame: the opposite of the external point on the cross axis, and the
-- growth direction anchor on the main axis. If both fall on one axis, the growth direction wins.
local EXT_DIRECTION_ANCHORS = {
    TOP = { LEFT = "BOTTOMRIGHT", RIGHT = "BOTTOMLEFT", UP = "BOTTOM", DOWN = "TOP", CENTER = "BOTTOM" },
    BOTTOM = { LEFT = "TOPRIGHT", RIGHT = "TOPLEFT", UP = "BOTTOM", DOWN = "TOP", CENTER = "TOP" },
    LEFT = { LEFT = "RIGHT", RIGHT = "LEFT", UP = "BOTTOMRIGHT", DOWN = "TOPRIGHT", CENTER = "RIGHT" },
    RIGHT = { LEFT = "RIGHT", RIGHT = "LEFT", UP = "BOTTOMLEFT", DOWN = "TOPLEFT", CENTER = "LEFT" },
    CENTER = { LEFT = "RIGHT", RIGHT = "LEFT", UP = "BOTTOM", DOWN = "TOP", CENTER = "CENTER" },
    TOPLEFT = {
        LEFT = "BOTTOMRIGHT",
        RIGHT = "BOTTOMLEFT",
        UP = "BOTTOMRIGHT",
        DOWN = "TOPRIGHT",
        CENTER = "BOTTOMRIGHT",
    },
    TOPRIGHT = {
        LEFT = "BOTTOMRIGHT",
        RIGHT = "BOTTOMLEFT",
        UP = "BOTTOMLEFT",
        DOWN = "TOPLEFT",
        CENTER = "BOTTOMLEFT",
    },
    BOTTOMLEFT = { LEFT = "TOPRIGHT", RIGHT = "TOPLEFT", UP = "BOTTOMRIGHT", DOWN = "TOPRIGHT", CENTER = "TOPRIGHT" },
    BOTTOMRIGHT = { LEFT = "TOPRIGHT", RIGHT = "TOPLEFT", UP = "BOTTOMLEFT", DOWN = "TOPLEFT", CENTER = "TOPLEFT" },
}
BR.EXT_DIRECTION_ANCHORS = EXT_DIRECTION_ANCHORS

-- Returns nil when the category has no valid external anchor frame.
local function ResolveAnchorParent(catKey)
    local db = BR.profile
    local catSettings = db.categorySettings and db.categorySettings[catKey]
    local frame = BR.ResolveAnchorFrame(catSettings and catSettings.anchorFrame)
    if frame then
        return frame, catSettings.anchorPoint or "CENTER"
    end
    return nil, nil
end
BR.Display.ResolveAnchorParent = ResolveAnchorParent

-- Step per icon along a growth direction. The anchor comes from
-- DIRECTION_ANCHORS. CENTER has no entry: it spreads icons around the middle
-- and never steps from an edge. A caller branches on the nil.
local DIRECTION_LAYOUT = {
    LEFT = { xMult = -1, yMult = 0 },
    RIGHT = { xMult = 1, yMult = 0 },
    UP = { xMult = 0, yMult = 1 },
    DOWN = { xMult = 0, yMult = -1 },
}
for direction, layout in pairs(DIRECTION_LAYOUT) do
    layout.anchor = DIRECTION_ANCHORS[direction]
end

local function CreateDetachedFrame(key)
    local pos = GetDetachedPosition(key)
    local frame = CreateFrame("Frame", "BuffReminders_Detached_" .. key, UIParent)
    frame:SetSize(64, 64) -- PositionDetachedIcon sets the real size
    frame:SetPoint("CENTER", UIParent, "CENTER", pos.x or 0, pos.y or 0)
    frame:EnableMouse(false)
    frame:Hide()
    return frame
end

local function CreateCategoryFrame(category)
    local db = BR.profile
    local catSettings = db.categorySettings and db.categorySettings[category] or defaults.categorySettings[category]
    local pos = catSettings.position or defaults.categorySettings[category].position
    local direction = catSettings.layoutDirection
        or (db.defaults and db.defaults.growDirection)
        or defaults.defaults.growDirection
        or "CENTER"
    local anchor = DIRECTION_ANCHORS[direction] or "CENTER"

    local frame = CreateFrame("Frame", "BuffReminders_Category_" .. category, UIParent) --[[@as CategoryFrame]]
    frame:SetSize(200, 50)
    local extFrame, extPoint = ResolveAnchorParent(category)
    if extFrame then
        local extAnchor = EXT_DIRECTION_ANCHORS[extPoint] and EXT_DIRECTION_ANCHORS[extPoint][direction] or anchor
        frame:SetPoint(extAnchor, extFrame, extPoint, pos.x or 0, pos.y or 0)
    else
        frame:SetPoint(anchor, UIParent, "CENTER", pos.x or 0, pos.y or 0)
    end
    frame.category = category
    frame:EnableMouse(false)

    frame:Hide()
    return frame
end

---Width of the icon art inside the border, for the overlays that scale with the icon. It
---reads the settings, not the snapped frame size, so a UI scale change keeps every font
---size, and the set of shared Font objects stays small.
---@param frame table
---@return number
local function ArtSize(frame)
    local catSettings = GetCategorySettings(GetEffectiveCategory(frame))
    local width = GetEffectiveWidth(catSettings.iconWidth, catSettings.iconSize or 64)
    return width - 2 * (frame._br_artBorder or 0)
end

---The art fits the frame, so the frame edge is the visible edge. The icon takes the part of
---the art that an action button gives its icon.
local function SizeBlizzardIconArt(frame, width, height)
    local iconWidth = width / BLIZZARD_ICON_ART.frameWidthRatio
    frame.iconFrameArt:SetSize(width, height)
    frame.icon:ClearAllPoints()
    frame.icon:SetPoint("TOPLEFT")
    frame.icon:SetPoint("BOTTOMRIGHT", -Pixels.Round(width - iconWidth, frame), 0)
    frame.iconMask:SetSize(iconWidth * BLIZZARD_ICON_ART.maskRatio, height * BLIZZARD_ICON_ART.maskRatio)
end

---Create the hidden action-button frame and mask on a frame with an `icon` texture.
---@param frame table
function BLIZZARD_ICON_ART.CreateArt(frame)
    -- Above the icon, below the count and overlay text.
    frame.iconFrameArt = frame:CreateTexture(nil, "ARTWORK", nil, 7)
    frame.iconFrameArt:SetAtlas(BLIZZARD_ICON_ART.frameAtlas)
    frame.iconFrameArt:SetPoint("TOPLEFT", 0, 0)
    frame.iconFrameArt:Hide()

    frame.iconMask = frame:CreateMaskTexture()
    frame.iconMask:SetAtlas(BLIZZARD_ICON_ART.maskAtlas)
    frame.iconMask:SetPoint("CENTER", frame.icon, "CENTER", 0, 0)

    -- Some callers resize a frame after its styling pass, so the art follows the frame.
    frame:HookScript("OnSizeChanged", function(self, width, height)
        if self._br_masked then
            SizeBlizzardIconArt(self, width, height)
        end
    end)
end

---Anchor a cooldown over an icon region. With the frame art shown, the swipe keeps
---inside the art. Safe to call every render pass.
---@param cd table The Cooldown frame
---@param region table The region that the swipe covers
---@param artFrame table The frame that holds the art
function BLIZZARD_ICON_ART.AnchorCooldown(cd, region, artFrame)
    local insetX, insetY = 0, 0
    if artFrame._br_masked then
        -- An anchored icon texture reads 0 until its rect resolves. The frame has an explicit size.
        local width, height = artFrame:GetSize()
        insetX = floor(width * BLIZZARD_ICON_ART.cooldownInsetRatio + 0.5)
        insetY = floor(height * BLIZZARD_ICON_ART.cooldownInsetRatio + 0.5)
    end
    if cd._br_region == region and cd._br_insetX == insetX and cd._br_insetY == insetY then
        return
    end
    cd._br_region, cd._br_insetX, cd._br_insetY = region, insetX, insetY
    cd:ClearAllPoints()
    cd:SetPoint("TOPLEFT", region, "TOPLEFT", insetX, -insetY)
    cd:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", -insetX, insetY)
end

---Give an item cooldown the look of an action-bar cooldown while the frame art shows:
---no edge and no bling. Safe to call every render pass.
---@param cd table The Cooldown frame
---@param artFrame table The frame that holds the art
function BLIZZARD_ICON_ART.StyleItemCooldown(cd, artFrame)
    local actionLook = artFrame._br_masked == true
    if cd._br_actionLook == actionLook then
        return
    end
    cd._br_actionLook = actionLook
    cd:SetDrawEdge(not actionLook)
    cd:SetDrawBling(not actionLook)
end

-- The textures get no position. Call UpdateIconStyling after this.
local function CreateIconTextures(frame, texture)
    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetAllPoints()
    frame.icon:SetDesaturated(false)
    frame.icon:SetVertexColor(1, 1, 1, 1)
    frame.icon._br_desaturated = false
    if texture then
        frame.icon:SetTexture(texture)
    end

    frame.border = frame:CreateTexture(nil, "BACKGROUND")
    frame.border:SetColorTexture(0, 0, 0, 1)

    BLIZZARD_ICON_ART.CreateArt(frame)
end

---Show or hide the action-button frame and mask. AddMaskTexture stacks, so the
---frame remembers whether the icon holds the mask.
local function SetBlizzardIconArt(frame, shown, iconWidth, iconHeight)
    if shown then
        local width, height = frame:GetSize()
        if width > 0 and height > 0 then
            SizeBlizzardIconArt(frame, width, height)
        else
            SizeBlizzardIconArt(frame, iconWidth, iconHeight)
        end
        frame.iconFrameArt:Show()
        frame._br_textInsetRatio = BLIZZARD_ICON_ART.textInsetRatio
        if not frame._br_masked then
            frame.icon:AddMaskTexture(frame.iconMask)
            frame._br_masked = true
        end
    else
        frame.iconFrameArt:Hide()
        frame._br_textInsetRatio = nil
        if frame._br_masked then
            frame.icon:RemoveMaskTexture(frame.iconMask)
            frame._br_masked = false
            -- The art narrowed the icon.
            frame.icon:ClearAllPoints()
            frame.icon:SetAllPoints()
        end
    end
end

-- Apply icon zoom and border sizing, for Masque and for the native style.
local function UpdateIconStyling(frame, catSettings)
    if BR.Masque.IsActive() then
        -- Masque draws its own textures through ReSkin.
        frame.border:Hide()
        SetBlizzardIconArt(frame, false)
        frame._br_borderInset = 0
        frame._br_artBorder = 0
        return
    end
    -- A loaded but disabled Masque leaves its textures behind, for example Backdrop and Gloss.
    if masqueGroup then
        for _, region in next, { frame:GetRegions() } do
            if
                region:IsObjectType("Texture")
                and region ~= frame.icon
                and region ~= frame.border
                and region ~= frame.iconFrameArt
                and region ~= frame.iconMask
            then
                region:Hide()
            end
        end
    end
    -- A Masque skin changes the icon anchors and the border texture, draw layer and alpha.
    frame.border:SetDrawLayer("BACKGROUND")
    frame.border:SetAlpha(1)
    frame.border:SetColorTexture(0, 0, 0, 1)
    -- The action-button frame shows the full icon, with its built-in dark border.
    local blizzardStyle = UsesBlizzardIconStyle()
    -- The border lies inside the frame, so the frame edge is the visible edge.
    local borderInset = blizzardStyle and 0 or Pixels.Snap(catSettings.borderSize or DEFAULT_BORDER_SIZE, frame, true)
    local iconHeight = catSettings.iconSize or 64
    local iconWidth = GetEffectiveWidth(catSettings.iconWidth, iconHeight)
    -- Before the icon anchors: the art anchors the icon in the Blizzard style.
    SetBlizzardIconArt(frame, blizzardStyle, iconWidth, iconHeight)
    frame._br_borderInset = borderInset
    frame._br_artBorder = blizzardStyle and 0 or (catSettings.borderSize or DEFAULT_BORDER_SIZE)
    if borderInset > 0 then
        frame.icon:ClearAllPoints()
        frame.icon:SetPoint("TOPLEFT", borderInset, -borderInset)
        frame.icon:SetPoint("BOTTOMRIGHT", -borderInset, borderInset)
        frame.border:ClearAllPoints()
        frame.border:SetAllPoints()
        frame.border:Show()
    else
        if not blizzardStyle then
            frame.icon:ClearAllPoints()
            frame.icon:SetAllPoints()
        end
        frame.border:Hide()
    end
    local additionalZoom = (catSettings.iconZoom or DEFAULT_ICON_ZOOM) / 100
    local inset = (blizzardStyle and 0 or TEXCOORD_INSET) + additionalZoom
    local artWidth = blizzardStyle and iconWidth / BLIZZARD_ICON_ART.frameWidthRatio or iconWidth - 2 * borderInset
    local xInset, yInset = GetAspectCropInsets(inset, max(1, artWidth), max(1, iconHeight - 2 * borderInset))
    frame.icon:SetTexCoord(xInset, 1 - xInset, yInset, 1 - yInset)
end

local BUFF_KEY_TO_CATEGORY = BR.BUFF_KEY_TO_CATEGORY

---True when the category shows a tooltip on hover. A loadout frame owns its mouse.
---@param category? string
---@return boolean
local function IsDescriptionTooltipOn(category)
    if not category or category == "loadout" then
        return false
    end
    return BR.Config.GetCategorySetting(category, "showDescriptionTooltips") == true
end
BR.Display.IsDescriptionTooltipOn = IsDescriptionTooltipOn

local MODIFIER_DOWN = { SHIFT = IsShiftKeyDown, CTRL = IsControlKeyDown, ALT = IsAltKeyDown }

local hoverOwner, hoverShow, hoverIsDown, hoverFallback
local modifierFrame = CreateFrame("Frame")
modifierFrame:SetScript("OnEvent", function()
    if not hoverOwner then
        return
    end
    if hoverIsDown() then
        hoverShow()
        return
    end
    if GameTooltip:IsOwned(hoverOwner) then
        GameTooltip:Hide()
    end
    if hoverFallback then
        hoverFallback()
    end
end)

---Run `show` now, or, if the user set a tooltip modifier, each time that key goes
---down while the cursor stays on `owner`. Pair every call with EndHoverTooltip on leave.
---@param owner table The hovered frame
---@param show fun() Draws the tooltip on owner
---@param fallback? fun() Draws a short tooltip while the key is up
local function ShowHoverTooltip(owner, show, fallback)
    local profileDefaults = BR.profile.defaults
    local isDown = profileDefaults and MODIFIER_DOWN[profileDefaults.tooltipModifier]
    if not isDown then
        show()
        return
    end
    hoverOwner, hoverShow, hoverIsDown, hoverFallback = owner, show, isDown, fallback
    BR.Client.RegisterEvent(modifierFrame, "MODIFIER_STATE_CHANGED")
    if isDown() then
        show()
    elseif fallback then
        fallback()
    end
end

---@param owner table The frame that the cursor left
local function EndHoverTooltip(owner)
    if hoverOwner ~= owner then
        return
    end
    hoverOwner, hoverShow, hoverIsDown, hoverFallback = nil, nil, nil, nil
    modifierFrame:UnregisterEvent("MODIFIER_STATE_CHANGED")
end
BR.Display.ShowHoverTooltip = ShowHoverTooltip
BR.Display.EndHoverTooltip = EndHoverTooltip

-- Session-only: the frames start locked after each login or reload, so the anchor handles
-- never stay visible across sessions.
local frameLocked = true

-- An icon takes no clicks: the anchor handles drag, and the secure overlays above the icon
-- take the clicks. A frame gets hover events only when its category shows the description
-- tooltip, so the world beneath stays reachable. Unlocked frames take no mouse at all.
local function ApplyBuffFrameMouse(frame, category)
    -- WireLoadoutFrameClick owns the scripts of a loadout frame.
    if category == "loadout" then
        frame:EnableMouse(frameLocked)
        return
    end
    if frameLocked and IsDescriptionTooltipOn(category) then
        frame:SetMouseClickEnabled(false)
        frame:SetMouseMotionEnabled(true)
        frame:SetScript("OnEnter", function(self)
            BR.SecureButtons.ShowDescriptionTooltip(self, self)
        end)
        frame:SetScript("OnLeave", function(self)
            EndHoverTooltip(self)
            GameTooltip:Hide()
        end)
    else
        frame:SetScript("OnEnter", nil)
        frame:SetScript("OnLeave", nil)
        frame:EnableMouse(false)
    end
end

local function CreateBuffFrame(buff, category)
    local parent
    if IsIconDetached(buff.key) then
        local detachKey = GetDetachKey(buff.key)
        if not detachedFrames[detachKey] then
            detachedFrames[detachKey] = CreateDetachedFrame(detachKey)
        end
        parent = detachedFrames[detachKey]
    elseif category and IsCategorySplit(category) and categoryFrames[category] then
        parent = categoryFrames[category]
    else
        parent = mainFrame
    end
    local frame = CreateFrame("Frame", "BuffReminders_" .. buff.key, parent) --[[@as BuffFrame]]
    frame.key = buff.key
    frame.spellIDs = buff.spellID
    frame.displayName = buff.name
    frame.buffCategory = category
    frame.buffDef = buff

    local db = BR.profile
    -- Initial size only. UpdateVisuals and PositionMainContainer apply the final sizes.
    local effectiveCat = (category and (IsCategorySplit(category) or BR.Config.HasCustomAppearance(category)))
            and category
        or "main"
    local catSettings = GetCategorySettings(effectiveCat)
    local iconSize = catSettings.iconSize or 64
    local iconWidth = GetEffectiveWidth(catSettings.iconWidth, iconSize)
    frame:SetSize(iconWidth, iconSize)

    CreateIconTextures(frame, ResolveFrameTexture(frame))

    -- Skins such as Caith style the Normal texture.
    if masqueGroup then
        masqueGroup:AddButton(frame, {
            Icon = frame.icon,
            Normal = frame.border,
        })
    end

    UpdateIconStyling(frame, catSettings)

    local textColor = catSettings.textColor or { 1, 1, 1 }
    local textAlpha = catSettings.textAlpha or 1
    frame.count = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
    do
        local cz, cx, cy = BR.TextPositions.Get("count")
        BR.TextAnchors.Apply(frame.count, frame, cz, cx, cy)
    end
    frame.count:SetTextColor(textColor[1], textColor[2], textColor[3], textAlpha)
    ApplyFont(frame.count, catSettings.countTextSize)

    frame.stackCount = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    do
        local sz, sx, sy = BR.TextPositions.Get("stackCount")
        BR.TextAnchors.Apply(frame.stackCount, frame, sz, sx, sy)
    end
    frame.stackCount:Hide()

    frame:SetAlpha(catSettings.iconAlpha or 1)

    -- The "BUFF!" text shows for the class that provides a raid buff.
    frame.isPlayerBuff = (playerClass == buff.class)
    if frame.isPlayerBuff and category == "raid" then
        frame.buffText = frame:CreateFontString(nil, "OVERLAY")
        local raidCs = db.categorySettings and db.categorySettings.raid
        local bz, bx, by = BR.TextPositions.Get("buffReminder")
        BR.TextAnchors.Apply(frame.buffText, frame, bz, bx, by)
        ApplyFont(frame.buffText, (db.defaults and db.defaults.captionTextSize) or CODE_DEFAULTS.captionTextSize)
        frame.buffText:SetTextColor(textColor[1], textColor[2], textColor[3], textAlpha)
        frame.buffText:SetText(L["Overlay.Buff"])
        if raidCs and raidCs.showBuffReminder == false then
            frame.buffText:Hide()
        end
    end

    -- Loadout sub-label: the name is dynamic, so each render writes the text.
    -- Position and font are set here.
    if category == "loadout" then
        frame.subLabel = frame:CreateFontString(nil, "OVERLAY")
        frame.subLabel:SetWordWrap(true)
        frame.subLabel:SetJustifyH("CENTER")
        frame.subLabel:SetWidth(iconWidth * SUBLABEL_WIDTH_FACTOR)
        local lz, lx, ly = BR.TextPositions.Get("buffReminder")
        BR.TextAnchors.Apply(frame.subLabel, frame, lz, lx, ly)
        ApplyFont(frame.subLabel, (db.defaults and db.defaults.captionTextSize) or CODE_DEFAULTS.captionTextSize)
        frame.subLabel:SetTextColor(textColor[1], textColor[2], textColor[3], textAlpha)
        frame.subLabel:Hide()
    end

    ApplyBuffFrameMouse(frame, category)

    frame:Hide()
    return frame
end

---Get or create an extra frame for the expanded consumable display mode.
---@param frame BuffFrame The main consumable buff frame
---@param index number 1-based index for the extra frame
---@return BuffFrame extra The extra frame. The caller shows or hides it.
local function GetOrCreateExtraFrame(frame, index)
    if not frame.extraFrames then
        frame.extraFrames = {}
    end
    local extra = frame.extraFrames[index]
    if extra then
        return extra
    end

    extra = CreateFrame("Frame", nil, frame:GetParent()) --[[@as BuffFrame]]
    extra.isExtraFrame = true
    extra.mainFrame = frame
    extra.buffCategory = frame.buffCategory
    extra.key = frame.key .. "_extra_" .. index

    local effectiveCat = GetEffectiveCategory(frame)
    local catSettings = GetCategorySettings(effectiveCat)
    local iconSize = catSettings.iconSize or 64
    local iconWidth = GetEffectiveWidth(catSettings.iconWidth, iconSize)
    extra:SetSize(iconWidth, iconSize)

    CreateIconTextures(extra, nil)

    if masqueGroup then
        masqueGroup:AddButton(extra, {
            Icon = extra.icon,
            Normal = extra.border,
        })
    end

    UpdateIconStyling(extra, catSettings)

    -- The zone of the main frame, so that the split icons line up.
    extra.stackCount = extra:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    do
        local sz, sx, sy = BR.TextPositions.Get("stackCount")
        BR.TextAnchors.Apply(extra.stackCount, extra, sz, sx, sy)
    end
    extra.stackCount:Hide()

    -- Expanded frames mostly show stackCount.
    local textColor = catSettings.textColor or { 1, 1, 1 }
    local textAlpha = catSettings.textAlpha or 1
    extra.count = extra:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
    do
        local cz, cx, cy = BR.TextPositions.Get("count")
        BR.TextAnchors.Apply(extra.count, extra, cz, cx, cy)
    end
    extra.count:SetTextColor(textColor[1], textColor[2], textColor[3], textAlpha)
    ApplyFont(extra.count, catSettings.countTextSize)
    extra.count:Hide()

    extra:SetAlpha(catSettings.iconAlpha or 1)
    extra:EnableMouse(false)
    extra:Hide()

    frame.extraFrames[index] = extra
    return extra
end

local function PositionFramesInContainer(container, frames, iconWidth, iconHeight, spacing, direction)
    local count = #frames
    if count == 0 then
        return
    end

    local layout = DIRECTION_LAYOUT[direction]
    for i, frame in ipairs(frames) do
        frame:ClearAllPoints()
        if layout then
            local isVertical = layout.yMult ~= 0
            local step = (i - 1) * ((isVertical and iconHeight or iconWidth) + spacing)
            frame:SetPoint(layout.anchor, container, layout.anchor, layout.xMult * step, layout.yMult * step)
        else -- CENTER (horizontal)
            local totalWidth = count * iconWidth + (count - 1) * spacing
            local startX = -totalWidth / 2 + iconWidth / 2
            frame:SetPoint("CENTER", container, "CENTER", startX + (i - 1) * (iconWidth + spacing), 0)
        end
    end
end

-- Categories sorted by priority. A config change clears the cache.
local cachedSortedCategories = nil

local function InvalidateSortedCategories()
    cachedSortedCategories = nil
end

local function GetSortedCategories()
    if cachedSortedCategories then
        return cachedSortedCategories
    end
    local db = BR.profile
    local sorted = {}
    for i, category in ipairs(CATEGORIES) do
        sorted[#sorted + 1] = { name = category, index = i }
    end
    tsort(sorted, function(a, b)
        local aPri = db.categorySettings and db.categorySettings[a.name] and db.categorySettings[a.name].priority
            or defaults.categorySettings[a.name].priority
        local bPri = db.categorySettings and db.categorySettings[b.name] and db.categorySettings[b.name].priority
            or defaults.categorySettings[b.name].priority
        if aPri == bPri then
            return a.index < b.index
        end
        return aPri < bPri
    end)
    cachedSortedCategories = sorted
    return sorted
end

---Build a signature string from a list of frames (by buffKey)
---@param frames table[]
---@return string
local function BuildLayoutSignature(frames)
    if #frames == 0 then
        return ""
    end
    local keys = {}
    for i, frame in ipairs(frames) do
        keys[i] = (frame.buffDef and frame.buffDef.key) or frame.key or ""
    end
    return tconcat(keys, ",")
end

---Position frames with variable sizes inside the main container, centering smaller frames on the cross-axis.
---@param container table
---@param frames table[]
---@param widths number[] per-frame icon widths
---@param heights number[] per-frame icon heights
---@param gaps number[] gap after each frame, pixel-aligned
---@param direction string grow direction
local function PositionFramesVariable(container, frames, widths, heights, gaps, direction)
    local count = #frames
    if count == 0 then
        return
    end

    -- Anchor points place frames at the center of the cross-axis edge, so smaller frames
    -- center on their own. An odd size difference needs a half pixel to stay on the grid.
    local offset = 0
    local isVertical = direction == "UP" or direction == "DOWN"
    local layout = DIRECTION_LAYOUT[direction]
    local containerWidth, containerHeight = container:GetSize()

    for i, frame in ipairs(frames) do
        local mainSize = isVertical and heights[i] or widths[i]
        local crossX = isVertical and Pixels.CenterOffset(containerWidth, widths[i], container) or 0
        local crossY = isVertical and 0 or Pixels.CenterOffset(containerHeight, heights[i], container)

        frame:ClearAllPoints()
        if layout then
            frame:SetPoint(
                layout.anchor,
                container,
                layout.anchor,
                layout.xMult * offset + crossX,
                layout.yMult * offset + crossY
            )
        else -- CENTER (horizontal)
            local startX = -containerWidth / 2 + offset
            frame:SetPoint("CENTER", container, "CENTER", startX + widths[i] / 2, crossY)
        end

        if i < count then
            offset = offset + mainSize + gaps[i]
        end
    end
end

local function PositionMainContainer(mainFrameBuffs)
    local db = BR.profile

    if #mainFrameBuffs > 0 then
        local sig = BuildLayoutSignature(mainFrameBuffs)
        if sig == lastMainSignature then
            return
        end
        lastMainSignature = sig

        local direction = GetCategorySettings("main").growDirection or "CENTER"
        local isVertical = direction == "UP" or direction == "DOWN"

        local widths = {}
        local heights = {}
        local spacings = {}
        local maxWidth = 0
        local maxHeight = 0
        for i, frame in ipairs(mainFrameBuffs) do
            local effectiveCat = GetEffectiveCategory(frame)
            local settings = GetCategorySettings(effectiveCat)
            local iconSize = Pixels.Snap(settings.iconSize or 64, mainFrame)
            local iconWidth = Pixels.Snap(GetEffectiveWidth(settings.iconWidth, settings.iconSize or 64), mainFrame)
            widths[i] = iconWidth
            heights[i] = iconSize
            spacings[i] = Pixels.Snap(settings.spacing or defaults.defaults.spacing, mainFrame, true)
            frame:SetSize(iconWidth, iconSize)
            if iconWidth > maxWidth then
                maxWidth = iconWidth
            end
            if iconSize > maxHeight then
                maxHeight = iconSize
            end
        end

        local gaps = {}
        local totalMain = 0
        for i = 1, #widths do
            local mainSize = isVertical and heights[i] or widths[i]
            totalMain = totalMain + mainSize
            if i < #widths then
                gaps[i] = max(spacings[i], spacings[i + 1])
                totalMain = totalMain + gaps[i]
            end
        end

        if isVertical then
            mainFrame:SetSize(maxWidth, max(totalMain, maxHeight))
        else
            mainFrame:SetSize(max(totalMain, maxWidth), maxHeight)
        end

        -- The growth direction anchor keeps the first icon at the anchor position.
        local anchor = DIRECTION_ANCHORS[direction] or "CENTER"
        local pos = (db.categorySettings and db.categorySettings.main and db.categorySettings.main.position)
            or db.position
            or { point = "CENTER", x = 0, y = 0 }
        mainFrame:ClearAllPoints()
        local extFrame, extPoint = ResolveAnchorParent("main")
        if extFrame then
            local extAnchor = EXT_DIRECTION_ANCHORS[extPoint] and EXT_DIRECTION_ANCHORS[extPoint][direction] or anchor
            mainFrame:SetPoint(extAnchor, extFrame, extPoint, pos.x or 0, pos.y or 0)
        else
            Pixels.SetPoint(mainFrame, anchor, pos.x or 0, pos.y or 0)
        end

        PositionFramesVariable(mainFrame, mainFrameBuffs, widths, heights, gaps, direction)
        mainFrame:Show()
    else
        lastMainSignature = ""
        mainFrame:Hide()
    end
end

local function PositionSplitCategory(category, frames)
    local catFrame = categoryFrames[category]
    if not catFrame then
        return
    end

    if #frames > 0 then
        local sig = BuildLayoutSignature(frames)
        if sig == (lastSplitSignatures[category] or "") then
            return
        end
        lastSplitSignatures[category] = sig

        local catSettings = GetCategorySettings(category)
        local direction = catSettings.growDirection or "CENTER"
        local anchor = DIRECTION_ANCHORS[direction] or "CENTER"
        local pos = catSettings.position or { point = "CENTER", x = 0, y = 0 }
        local iconSize = Pixels.Snap(catSettings.iconSize or 64, catFrame)
        local iconWidth = Pixels.Snap(GetEffectiveWidth(catSettings.iconWidth, catSettings.iconSize or 64), catFrame)
        local isVertical = direction == "UP" or direction == "DOWN"
        local mainSize = isVertical and iconSize or iconWidth
        local spacing = Pixels.Snap(catSettings.spacing or defaults.defaults.spacing, catFrame, true)

        for _, frame in ipairs(frames) do
            frame:SetSize(iconWidth, iconSize)
        end

        local crossSize = isVertical and iconWidth or iconSize
        local totalSize = #frames * mainSize + (#frames - 1) * spacing
        if isVertical then
            catFrame:SetSize(crossSize, max(totalSize, iconSize))
        else
            catFrame:SetSize(max(totalSize, iconWidth), crossSize)
        end

        catFrame:ClearAllPoints()
        local extFrame, extPoint = ResolveAnchorParent(category)
        if extFrame then
            local extAnchor = EXT_DIRECTION_ANCHORS[extPoint] and EXT_DIRECTION_ANCHORS[extPoint][direction] or anchor
            catFrame:SetPoint(extAnchor, extFrame, extPoint, pos.x or 0, pos.y or 0)
        else
            Pixels.SetPoint(catFrame, anchor, pos.x or 0, pos.y or 0)
        end

        PositionFramesInContainer(catFrame, frames, iconWidth, iconSize, spacing, direction)
        catFrame:Show()
    else
        lastSplitSignatures[category] = ""
        catFrame:Hide()
    end
end

local function PositionSplitCategories(visibleByCategory)
    for _, category in ipairs(CATEGORIES) do
        local catFrame = categoryFrames[category]
        if catFrame then
            if IsCategorySplit(category) then
                local entries = visibleByCategory[category]
                if not entries or #entries == 0 then
                    -- An empty category still gets a position. The mover owns its visibility.
                    PositionSplitCategory(category, {})
                end
            else
                catFrame:Hide()
            end
        end
    end
end

local function PositionDetachedIcon(key, frame)
    local container = detachedFrames[GetDetachKey(key)]
    if not container then
        return
    end

    local effectiveCat = GetEffectiveCategory(frame)
    local catSettings = GetCategorySettings(effectiveCat)
    local iconSize = Pixels.Snap(catSettings.iconSize or 64, container)
    local iconWidth = Pixels.Snap(GetEffectiveWidth(catSettings.iconWidth, catSettings.iconSize or 64), container)

    local totalFrames = 1
    if frame.extraFrames then
        for _, extra in ipairs(frame.extraFrames) do
            if extra:IsShown() and not extra._br_subIcon then
                totalFrames = totalFrames + 1
            end
        end
    end

    -- The visible frames stack horizontally.
    local spacing = totalFrames > 1 and Pixels.Snap(catSettings.spacing or defaults.defaults.spacing, container, true)
        or 0
    local totalWidth = totalFrames * iconWidth + (totalFrames - 1) * spacing
    container:SetSize(totalWidth, iconSize)

    local pos = GetDetachedPosition(key)
    container:ClearAllPoints()
    Pixels.SetPoint(container, "CENTER", pos.x or 0, pos.y or 0)

    frame:SetSize(iconWidth, iconSize)
    frame:ClearAllPoints()
    if totalFrames > 1 then
        frame:SetPoint("LEFT", container, "LEFT", 0, 0)
        local offset = iconWidth + spacing
        for _, extra in ipairs(frame.extraFrames) do
            if extra:IsShown() and not extra._br_subIcon then
                extra:SetSize(iconWidth, iconSize)
                extra:ClearAllPoints()
                extra:SetPoint("LEFT", container, "LEFT", offset, 0)
                offset = offset + iconWidth + spacing
            end
        end
    else
        frame:SetPoint("CENTER", container, "CENTER", 0, 0)
    end

    container:Show()
end

---Generate fake state entries for test mode, so that UpdateDisplay renders them through
---the normal pipeline.
local function GenerateTestEntries()
    assert(testModeData, "GenerateTestEntries called with nil testModeData")

    for _, entry in pairs(BR.Reminders.entries) do
        entry.visible = false
        entry.shouldGlow = false
        entry.countText = nil
        entry.overlayText = nil
        entry.countdownIcon = nil
        entry.countdownExpirationTime = nil
        entry.countdownDuration = nil
        entry.progressText = nil
        entry.petActions = nil
        entry.dynamicIcon = nil
        entry.subLabel = nil
    end

    local raidIndex = 1
    local defs = BR.profile and BR.profile.defaults
    local share = (defs and defs.expirationShare or 25) / 100

    for _, category in ipairs(CATEGORIES) do
        local exGlowEnabled = BR.Config.GetCategorySetting(category, "showExpirationGlow") ~= false
        local missGlowEnabled = BR.Config.GetCategorySetting(category, "showMissingGlow") ~= false
        local threshold = BR.Config.GetCategorySetting(category, "expirationThreshold") or 15
        -- The sample buff lasts 60 min.
        local testLead = BR.Auras.Lead.Of(3600, threshold * 60, nil, share) or 0
        local testRemaining = min(testModeData.fakeRemaining, testLead)
        local expiringShown = false

        for i, buff in ipairs(BUFF_TABLES[category]) do
            local settingKey = buff.groupId or buff.key
            if IsBuffEnabled(settingKey) then
                local entry = BR.Reminders.entries[buff.key]
                if not entry then
                    entry = {
                        key = buff.key,
                        category = category,
                        sortOrder = i,
                        visible = false,
                        displayType = "text",
                        shouldGlow = false,
                    }
                    BR.Reminders.entries[buff.key] = entry
                end
                entry.category = category
                entry.sortOrder = i
                entry.visible = true

                if category == "raid" then
                    if threshold > 0 and not expiringShown then
                        entry.displayType = "expiring"
                        entry.countText = FormatRemainingTime(testRemaining)
                        entry.shouldGlow = exGlowEnabled
                        expiringShown = true
                    else
                        entry.displayType = "count"
                        local fakeBuffed = testModeData.fakeTotal - testModeData.fakeMissing[raidIndex]
                        entry.countText = fakeBuffed .. "/" .. testModeData.fakeTotal
                        entry.shouldGlow = missGlowEnabled
                    end
                    raidIndex = raidIndex + 1
                elseif category == "pet" then
                    entry.displayType = "text"
                    entry.overlayText = buff.overlayText
                    entry.shouldGlow = missGlowEnabled
                    if buff.groupId == "pets" and BR.PetHelpers then
                        local actions = BR.PetHelpers.GetPetActions(playerClass)
                        if actions and #actions > 0 then
                            entry.petActions = actions
                        end
                    end
                else
                    entry.displayType = "text"
                    entry.overlayText = buff.overlayTextFn and buff.overlayTextFn() or buff.overlayText
                    entry.shouldGlow = missGlowEnabled

                    -- A loadout rule has no saved icon. The real evaluation sets dynamicIcon
                    -- and subLabel, so the preview must set them too.
                    if category == "loadout" then
                        entry.dynamicIcon = BR.Loadouts.GetRuleIcon(buff)
                        entry.subLabel = buff.name
                    end

                    -- The first buff previews the expiration countdown.
                    if threshold > 0 and not buff.noExpirationGlow and not expiringShown then
                        entry.displayType = "expiring"
                        entry.countText = FormatRemainingTime(testRemaining)
                        entry.shouldGlow = exGlowEnabled
                        expiringShown = true
                    end
                end
            end
        end
    end

    for _, list in pairs(BR.Reminders.visibleByCategory) do
        wipe(list)
    end
    for _, entry in pairs(BR.Reminders.entries) do
        if entry.visible then
            local cat = entry.category
            if not BR.Reminders.visibleByCategory[cat] then
                BR.Reminders.visibleByCategory[cat] = {}
            end
            tinsert(BR.Reminders.visibleByCategory[cat], entry)
        end
    end

    for _, list in pairs(BR.Reminders.visibleByCategory) do
        local sorted = true
        for j = 2, #list do
            if list[j].sortOrder < list[j - 1].sortOrder then
                sorted = false
                break
            end
        end
        list._sorted = sorted
    end
end

-- Returns true when test mode is on after the toggle.
ToggleTestMode = function()
    if testMode then
        testMode = false
        testModeData = nil
        -- previouslyVisibleKeys lacks the frames that test mode showed, so UpdateDisplay
        -- would leave them visible.
        for _, frame in pairs(buffFrames) do
            SetExpirationGlow(frame, false)
            frame:Hide()
            if frame.extraFrames then
                for _, extra in ipairs(frame.extraFrames) do
                    extra:Hide()
                end
            end
        end
        wipe(previouslyVisibleKeys)
        suppressSound = true
        lastMainSignature = ""
        wipe(lastSplitSignatures)
        BR.CallbackRegistry:TriggerEvent("TestModeChanged", false)
        UpdateDisplay()
        return false
    else
        -- Seed the fake values before testMode turns true. If the seed throws, testMode stays
        -- false, and OnUpdate never calls GenerateTestEntries with nil testModeData.
        local db = BR.profile
        local threshold = max(1, (db.defaults and db.defaults.expirationThreshold) or 15)
        local data = {
            fakeTotal = random(10, 20),
            fakeRemaining = random(1, threshold) * 60,
            fakeMissing = {},
        }
        for i = 1, #RaidBuffs do
            data.fakeMissing[i] = random(1, 5)
        end
        testModeData = data
        testMode = true
        BR.SecureButtons.HideAllSecureFrames()
        lastMainSignature = ""
        wipe(lastSplitSignatures)
        BR.CallbackRegistry:TriggerEvent("TestModeChanged", true)
        UpdateDisplay()
        return true
    end
end

local function HideAllDisplayFrames()
    mainFrame:Hide()
    for _, category in ipairs(CATEGORIES) do
        if categoryFrames[category] then
            categoryFrames[category]:Hide()
        end
    end
    for _, container in pairs(detachedFrames) do
        container:Hide()
    end
    wipe(previouslyVisibleKeys)
    -- A matching signature returns before the Show call, so the hidden frames would stay hidden.
    lastMainSignature = ""
    wipe(lastSplitSignatures)
    for _, frame in pairs(buffFrames) do
        frame:Hide()
        if frame.extraFrames then
            for _, extra in ipairs(frame.extraFrames) do
                extra:Hide()
            end
        end
    end
    BR.SecureButtons.HideAllSecureFrames()
end

---Apply the consumable overlays to a frame: the stat label, the badge and the quality icon.
---@param frame BuffFrame
---@param item table Bucket item with .statLabel, .badge, and .qualityAtlas fields
---@param iconSize number? Icon art width for the overlay sizes. Nil reads it from the frame.
local function ApplyConsumableOverlays(frame, item, iconSize)
    if not item.statLabel and not item.badge and not item.qualityAtlas then
        return
    end
    iconSize = iconSize or ArtSize(frame)
    local hideLabels = (BR.profile.defaults or {}).hideConsumableLabels
    if item.statLabel and not hideLabels then
        if not frame.statLabel then
            frame.statLabel = frame:CreateFontString(nil, "OVERLAY")
        end
        do
            local sz, sx, sy = BR.TextPositions.Get("statLabel")
            BR.TextAnchors.Apply(frame.statLabel, frame, sz, sx, sy)
        end
        ApplyFont(frame.statLabel, BR.SecureButtons.ComputeConsumableFontSize("statLabel"))
        frame.statLabel:SetTextColor(1, 1, 1, 1)
        frame.statLabel:SetText(item.statLabel)
        frame.statLabel:Show()
    elseif frame.statLabel then
        frame.statLabel:Hide()
    end
    -- The crafted quality tier, in the bottom-left corner.
    if item.qualityAtlas then
        if not frame.qualityIcon then
            local holder = CreateFrame("Frame", nil, frame)
            holder:SetAllPoints()
            holder:SetFrameLevel(frame:GetFrameLevel() + 10)
            frame.qualityIcon = holder:CreateTexture(nil, "OVERLAY", nil, 7)
        end
        local qOffset = (frame._br_borderInset or 0) - floor(iconSize * 0.125)
        local qSize = max(14, floor(iconSize * 0.45))
        frame.qualityIcon:ClearAllPoints()
        frame.qualityIcon:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", qOffset, qOffset)
        frame.qualityIcon:SetSize(qSize, qSize)
        frame.qualityIcon:SetAtlas(item.qualityAtlas)
        frame.qualityIcon:Show()
    elseif frame.qualityIcon then
        frame.qualityIcon:Hide()
    end
    -- A text badge, for example "F" for fleeting or "H" for hearty.
    if item.badge then
        local bc = BR.SecureButtons.BADGE_COLORS[item.badge]
        if bc then
            if not frame.badgeLabel then
                frame.badgeLabel = frame:CreateFontString(nil, "OVERLAY")
            end
            do
                local bz, bx, by = BR.TextPositions.Get("badge")
                BR.TextAnchors.Apply(frame.badgeLabel, frame, bz, bx, by)
            end
            ApplyFont(frame.badgeLabel, BR.SecureButtons.ComputeConsumableFontSize("badge"))
            frame.badgeLabel:SetTextColor(bc.r, bc.g, bc.b, 1)
            frame.badgeLabel:SetText(item.badge)
            frame.badgeLabel:Show()
        end
    elseif frame.badgeLabel then
        frame.badgeLabel:Hide()
    end
end

-- A permanent item is never consumed, so its icon carries its cooldown where a
-- consumed item carries a stack count. The Cooldown frame is built on first use.
---@param frame BuffFrame
---@param item table?
local function ApplyItemCooldown(frame, item)
    local start, duration
    if item and item.permanent then
        start, duration = BR.SecureButtons.GetItemCooldown(item.itemID)
    end
    if not (start and duration) then
        if frame.itemCooldown then
            frame.itemCooldown:Clear()
        end
        return
    end
    if not frame.itemCooldown then
        local cd = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate") --[[@as Cooldown]]
        cd:SetFrameLevel(frame:GetFrameLevel() + 1)
        cd:EnableMouse(false)
        frame.itemCooldown = cd
    end
    BLIZZARD_ICON_ART.AnchorCooldown(frame.itemCooldown, frame.icon, frame)
    BLIZZARD_ICON_ART.StyleItemCooldown(frame.itemCooldown, frame)
    frame.itemCooldown:SetCooldown(start, duration)
end

---Sweep that fills toward the end of a countdown. A nil duration clears it.
---@param frame BuffFrame
---@param expTime? number
---@param duration? number
local function ApplyCountdownSweep(frame, expTime, duration)
    local sweep = frame.countdownSweep
    if not (expTime and duration) then
        if sweep then
            sweep:Clear()
        end
        return
    end
    if not sweep then
        sweep = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate") --[[@as Cooldown]]
        sweep:SetDrawBling(false)
        sweep:SetHideCountdownNumbers(true)
        sweep.noCooldownCount = true
        sweep:EnableMouse(false)
        -- The sweep is a child frame, so it draws over every region of the icon.
        -- The texts go on a carrier above it.
        local textHost = CreateFrame("Frame", nil, frame)
        textHost:SetAllPoints()
        textHost:EnableMouse(false)
        ---@diagnostic disable-next-line: undefined-field
        frame.count:SetParent(textHost)
        ---@diagnostic disable-next-line: undefined-field
        frame.stackCount:SetParent(textHost)
        frame.countdownSweep = sweep
        frame.countdownTextHost = textHost
    end
    frame.countdownTextHost:SetFrameLevel(sweep:GetFrameLevel() + 2)
    BLIZZARD_ICON_ART.AnchorCooldown(sweep, frame.icon, frame)
    sweep:SetCooldown(expTime - duration, duration)
end

---Clear consumable overlays from a frame.
---@param frame BuffFrame
local function ClearConsumableOverlays(frame)
    if frame.statLabel then
        frame.statLabel:Hide()
    end
    if frame.badgeLabel then
        frame.badgeLabel:Hide()
    end
    if frame.qualityIcon then
        frame.qualityIcon:Hide()
    end
end

-- Desaturate and dim the icon of a consumable frame without bag items. Safe to call
-- every render pass.
local function SetIconDesaturated(icon, desaturate)
    if icon._br_desaturated == desaturate then
        return
    end
    icon._br_desaturated = desaturate
    icon:SetDesaturated(desaturate)
    if desaturate then
        icon:SetVertexColor(0.6, 0.6, 0.6, 1)
    else
        icon:SetVertexColor(1, 1, 1, 1)
    end
end

-- Reset a consumable frame's icon to its buff definition fallback and clear overlays.
local function RestoreFallbackIcon(frame)
    ClearConsumableOverlays(frame)
    local def = frame.buffDef
    local fallback = def and GetBuffIcons(def)[1]
    if fallback then
        frame.icon:SetTexture(fallback)
    end
end

-- Bag items for a consumable frame, memoized for the render cycle. `false` records a
-- scan that found nothing, so an empty bag never repeats it.
---@param frame BuffFrame
---@return table[]|false items
local function GetCachedItems(frame)
    local items = frame._cachedItems
    if items == nil then
        items = BR.SecureButtons.GetConsumableActionItems(frame.buffDef) or false
        frame._cachedItems = items
    end
    return items
end

-- items[1] followed by the other bag items that share its stat label, in bag sort
-- order. An unlabeled item has no "same" variant. The list is reused per frame.
---@param frame BuffFrame
---@param items table[]
---@return table[]
local function GetSameStatItems(frame, items)
    local list = frame._sameStatItems
    if not list then
        list = {}
        frame._sameStatItems = list
    end
    wipe(list)
    local first = items[1]
    list[1] = first
    local label = first and first.statLabel
    if label then
        for i = 2, #items do
            if items[i].statLabel == label then
                list[#list + 1] = items[i]
            end
        end
    end
    return list
end

-- Drop the memo so the next read rescans the bags.
---@param frame BuffFrame
local function InvalidateCachedItems(frame)
    frame._cachedItems = nil
end

---@param frame BuffFrame
---@return "items"|"missing"|false result
local function ResolveConsumableFrame(frame)
    local items = GetCachedItems(frame)
    if items and items[1] then
        if items[1].icon then
            frame.icon:SetTexture(items[1].icon)
        end
        SetIconDesaturated(frame.icon, false)
        local mainSize = ArtSize(frame)
        frame.count:Hide()
        ApplyFont(frame.stackCount, BR.SecureButtons.ComputeConsumableFontSize("stackCount"))
        frame.stackCount:SetText(BR.SecureButtons.FormatStackCount(items[1]))
        frame.stackCount:Show()
        ApplyConsumableOverlays(frame, items[1], mainSize)
        ApplyItemCooldown(frame, items[1])
        return "items"
    end
    RestoreFallbackIcon(frame)
    ApplyItemCooldown(frame, nil)
    local defs = BR.profile.defaults or {}
    if defs.showConsumablesWithoutItems then
        if defs.showWithoutItemsOnlyOnReadyCheck and not GameContext.IsInReadyCheck() then
            return false
        end
        SetIconDesaturated(frame.icon, true)
        return "missing"
    end
    return false
end

local function ShouldShowBuffText()
    local raidCs = BR.profile.categorySettings and BR.profile.categorySettings.raid
    if raidCs and raidCs.showBuffReminder == false then
        return false
    end
    return testMode or not BR.GameContext.IsAlone()
end

-- Returns false when the frame stays hidden, for example a consumable without bag items
-- while showConsumablesWithoutItems is off.
local function RenderVisibleEntry(frame, entry)
    -- The paths below apply the overlays again.
    ClearConsumableOverlays(frame)
    if frame.buffText then
        frame.buffText:SetShown(ShouldShowBuffText())
    end

    frame.stackCount:Hide()

    -- These fields are a Reminders snapshot, so no flag can change in the middle of a cycle.
    local expTime = entry.countdownExpirationTime
    if expTime then
        SetIconDesaturated(frame.icon, false)
        local icon = entry.countdownIcon or entry.dynamicIcon
        if icon then
            frame.icon:SetTexture(icon)
        end
        frame._br_countdown_exp = expTime
        local remaining = expTime - GetTime()
        if remaining > 0 then
            SetCountText(frame, FormatCountdownTime(remaining), COUNT_TEXT_KEY)
            frame.count:Show()
            -- The handler reads the end from the frame, so a later render can move it.
            if not frame._br_countdown_onupdate then
                frame:SetScript("OnUpdate", function()
                    local rem = (frame._br_countdown_exp or 0) - GetTime()
                    if rem > 0 then
                        frame.count:SetText(FormatCountdownTime(rem))
                    else
                        frame.count:Hide()
                        frame:SetScript("OnUpdate", nil)
                        frame._br_countdown_onupdate = nil
                    end
                end)
                frame._br_countdown_onupdate = true
            end
        else
            frame.count:Hide()
        end
        if entry.progressText then
            ApplyFont(frame.stackCount, BR.SecureButtons.ComputeConsumableFontSize("stackCount"))
            frame.stackCount:SetText(entry.progressText)
            frame.stackCount:Show()
        end
        ApplyCountdownSweep(frame, expTime, entry.countdownDuration)
        frame:Show()
        SetExpirationGlow(frame, false)
        return true
    end
    ApplyCountdownSweep(frame, nil)
    if frame._br_countdown_onupdate then
        frame:SetScript("OnUpdate", nil)
        frame._br_countdown_onupdate = nil
    end
    frame._br_countdown_exp = nil

    local glowKind = entry.glowKindOverride or (entry.displayType == "expiring" and "expiring" or "missing")
    local cachedGlow = entry.category and GetCachedGlowSettings(entry.category, glowKind) or nil

    -- The render owns the icon. The consumable and pet paths below paint over it.
    local texture = entry.dynamicIcon or ResolveFrameTexture(frame)
    if texture then
        frame.icon:SetTexture(texture)
    end

    if entry.displayType == "count" or entry.displayType == "expiring" then
        if frame.buffCategory == "consumable" then
            SetIconDesaturated(frame.icon, false)
        end
        SetCountText(frame, entry.countText or "", COUNT_TEXT_KEY)
        frame.count:Show()
        frame:Show()
        SetExpirationGlow(frame, entry.shouldGlow, cachedGlow)
        if entry.displayType == "expiring" and BUFF_KEY_TO_CATEGORY[frame.key] then
            local items = GetCachedItems(frame)
            -- The icon must show the item the click uses. The bag sort puts the item
            -- behind the running aura first, so the icon and the aura agree when the
            -- player carries it. With no bag item, entry.dynamicIcon shows the aura.
            local item = items and items[1] or nil
            ApplyItemCooldown(frame, item)
            if item then
                if item.icon then
                    frame.icon:SetTexture(item.icon)
                end
                ApplyConsumableOverlays(frame, item)
            elseif not entry.dynamicIcon then
                RestoreFallbackIcon(frame)
            end
        end
    else -- "text"
        if BUFF_KEY_TO_CATEGORY[frame.key] then
            local result = ResolveConsumableFrame(frame)
            if result == "items" then
                frame:Show()
                SetExpirationGlow(frame, entry.shouldGlow, cachedGlow)
            elseif result == "missing" then
                ShowTextFrame(frame, entry.overlayText, entry.shouldGlow, cachedGlow)
            else
                if testMode then
                    ShowTextFrame(frame, entry.overlayText, entry.shouldGlow, cachedGlow)
                else
                    return false
                end
            end
        else
            ShowTextFrame(frame, entry.overlayText, entry.shouldGlow, cachedGlow)
        end
    end

    if entry.stackText then
        ApplyFont(frame.stackCount, BR.SecureButtons.ComputeConsumableFontSize("stackCount"))
        frame.stackCount:SetText(entry.stackText)
        frame.stackCount:Show()
    end

    -- On a loadout reminder, the icon shows what is wrong, and frame.subLabel shows the
    -- set or talent name.
    if frame.subLabel then
        if entry.category == "loadout" and entry.subLabel and ShouldShowText(frame.buffCategory) then
            frame.subLabel:SetText(entry.subLabel)
            frame.subLabel:Show()
        else
            frame.subLabel:Hide()
        end
    end

    -- The text toggle reads the own category of the buff, not the effective category.
    if not ShouldShowText(frame.buffCategory) and not IsCountdownText(entry) then
        frame.count:Hide()
        frame.stackCount:Hide()
        ClearConsumableOverlays(frame)
    end
    return true
end

---Apply consumable display mode (sub-icons or expanded extra frames) to a consumable frame.
---@param frame BuffFrame
---@param entry ReminderEntry
---@param frameList table[] List to append extra frames to (for positioning)
---@param parentFrame Frame? Parent for extra frames
local function ApplyConsumableDisplayMode(frame, entry, frameList, parentFrame)
    -- Hide the extra frames first, so a state change leaves no orphan.
    if frame.extraFrames then
        for _, extra in ipairs(frame.extraFrames) do
            extra:Hide()
        end
    end

    -- Every variant fans out when the buff is fully gone. An expiring buff fans out
    -- only the other qualities of the stat it refreshes. A meal in progress keeps one icon.
    local expiring = entry.displayType == "expiring"
    if (entry.displayType ~= "text" and not expiring) or entry.countdownExpirationTime then
        BR.SecureButtons.SetItemRow(frame, nil)
        return
    end
    if not BUFF_KEY_TO_CATEGORY[frame.key] or not frame:IsShown() then
        return
    end

    local displayMode = (BR.profile.defaults or {}).consumableDisplayMode or "sub_icons"
    local items = GetCachedItems(frame)
    if expiring and items then
        items = GetSameStatItems(frame, items)
    end

    if displayMode == "sub_icons" then
        if testMode and items and #items > 1 then
            -- Test mode draws plain sub-icon frames, without secure buttons.
            local iconSize = ArtSize(frame)
            local size, spacing = BR.SubIcons.Metrics(iconSize)
            size, spacing = Pixels.Snap(size, frame), Pixels.Snap(spacing, frame)
            local side = (BR.profile.defaults or {}).subIconSide or "BOTTOM"
            local width, height = frame:GetWidth(), frame:GetHeight()
            local hostInset = frame._br_borderInset or 0
            local cFontSize = BR.SecureButtons.ComputeConsumableFontSize("stackCount")
            for i = 2, #items do
                local extra = GetOrCreateExtraFrame(frame, i - 1)
                extra._br_subIcon = true
                extra:SetParent(frame)
                extra:SetSize(size, size)
                extra.icon:SetTexture(items[i].icon)
                ApplyFont(extra.stackCount, cFontSize)
                extra.stackCount:SetText(BR.SecureButtons.FormatStackCount(items[i]))
                ApplyItemCooldown(extra, items[i])
                extra.stackCount:Show()
                extra.count:Hide()
                SetExpirationGlow(extra, false)
                extra:SetFrameLevel(frame:GetFrameLevel() + 4)

                local x, y = BR.SubIcons.Position(
                    i - 2,
                    #items - 1,
                    side,
                    hostInset,
                    hostInset,
                    width - 2 * hostInset,
                    height - 2 * hostInset,
                    size,
                    spacing
                )
                extra:ClearAllPoints()
                extra:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", Pixels.Round(x, frame), Pixels.Round(y, frame))
                extra:Show()
            end
        elseif not testMode then
            -- The main icon shows the first item.
            BR.SecureButtons.SetItemRow(frame, items, 2)
        end
    else
        BR.SecureButtons.SetItemRow(frame, nil)
        if displayMode == "expanded" and items and #items > 1 then
            local cachedGlow = entry.category
                    and GetCachedGlowSettings(
                        entry.category,
                        entry.glowKindOverride or (expiring and "expiring" or "missing")
                    )
                or nil
            local expandedSize = ArtSize(frame)
            local stackFontSize = BR.SecureButtons.ComputeConsumableFontSize("stackCount")
            for i = 2, #items do
                local extra = GetOrCreateExtraFrame(frame, i - 1)
                extra._br_subIcon = nil
                extra._br_item = items[i] -- The click overlay uses the item this frame shows.
                extra:SetParent(parentFrame)
                extra:SetSize(frame:GetWidth(), frame:GetHeight())
                extra.icon:SetTexture(items[i].icon)
                ApplyFont(extra.stackCount, stackFontSize)
                extra.stackCount:SetText(BR.SecureButtons.FormatStackCount(items[i]))
                ApplyItemCooldown(extra, items[i])
                extra.count:Hide()
                local showText = ShouldShowText(frame.buffCategory)
                if showText then
                    extra.stackCount:Show()
                else
                    extra.stackCount:Hide()
                end
                extra:Show()
                SetExpirationGlow(extra, entry.shouldGlow, cachedGlow)
                -- Clear first, so that the overlays go away when the text toggle turns off.
                ClearConsumableOverlays(extra)
                if showText then
                    ApplyConsumableOverlays(extra, items[i], expandedSize)
                end
                frameList[#frameList + 1] = extra
            end
        end
    end
end

---Show or hide the pet name and family labels below a frame. Safe to call every render pass.
---@param frame BuffFrame
---@param petAction PetAction?
local function UpdatePetLabels(frame, petAction)
    local defs = BR.profile.defaults or {}
    local showLabels = defs.petLabels ~= false
    local petClassVis = defs.petLabelClasses
    local classLabelsOff = playerClass and petClassVis and petClassVis[playerClass] == false
    if not petAction or not showLabels or classLabelsOff then
        if frame._br_pet_label_key then
            frame._br_pet_label_key = nil
            if frame._br_pet_name_text then
                frame._br_pet_name_text:Hide()
            end
            if frame._br_pet_family_text then
                frame._br_pet_family_text:Hide()
            end
            if frame._br_pet_extra_text then
                frame._br_pet_extra_text:Hide()
            end
        end
        return
    end

    -- Every input the labels derive from is part of the cache key: zone and
    -- offsets so live position edits re-anchor, the border inset because the
    -- anchors step over it, and the shared font and outline because ApplyFont
    -- reads those.
    local size = defs.petLabelSize or CODE_DEFAULTS.petLabelSize --[[@as number]]
    local zone, offX, offY = BR.TextPositions.Get("petLabel")
    local cacheKey = format(
        "%s:%s:%s:%d:%s:%s:%s:%s:%s:%s",
        petAction.key,
        petAction.label or "",
        petAction.petFamily or "",
        size,
        zone,
        tostring(offX),
        tostring(offY),
        tostring(frame._br_borderInset or 0),
        GetFontPath(),
        GetOutline()
    )
    if frame._br_pet_label_key == cacheKey then
        return
    end
    frame._br_pet_label_key = cacheKey

    if not frame._br_pet_name_text then
        frame._br_pet_name_text = frame:CreateFontString(nil, "OVERLAY")
        frame._br_pet_family_text = frame:CreateFontString(nil, "OVERLAY")
        frame._br_pet_extra_text = frame:CreateFontString(nil, "OVERLAY")
    end

    local nameSize = size
    local familySize = size * 0.85
    ApplyFont(frame._br_pet_name_text, nameSize)
    BR.TextAnchors.Apply(frame._br_pet_name_text, frame, zone, offX, offY)
    frame._br_pet_name_text:SetText(petAction.label or "")
    frame._br_pet_name_text:SetTextColor(1, 1, 1)
    frame._br_pet_name_text:Show()

    local family = petAction.petFamily
    if family and family ~= "" then
        ApplyFont(frame._br_pet_family_text, familySize)
        frame._br_pet_family_text:ClearAllPoints()
        frame._br_pet_family_text:SetPoint("TOP", frame._br_pet_name_text, "BOTTOM", 0, -1)
        frame._br_pet_family_text:SetText(family)
        frame._br_pet_family_text:SetTextColor(1, 1, 1)
        frame._br_pet_family_text:Show()
    else
        frame._br_pet_family_text:Hide()
    end

    if petAction.petSpiritBeast then
        local anchor = (family and family ~= "") and frame._br_pet_family_text or frame._br_pet_name_text
        ApplyFont(frame._br_pet_extra_text, familySize)
        frame._br_pet_extra_text:ClearAllPoints()
        frame._br_pet_extra_text:SetPoint("TOP", anchor, "BOTTOM", 0, -1)
        frame._br_pet_extra_text:SetText(L["Pet.SpiritBeast"])
        frame._br_pet_extra_text:SetTextColor(1, 1, 1)
        frame._br_pet_extra_text:Show()
    else
        frame._br_pet_extra_text:Hide()
    end
end

local function SetupPetExtraFrame(frame, index, action, entry, cachedGlow, frameList)
    local extra = GetOrCreateExtraFrame(frame, index)
    extra:SetParent(frame:GetParent())
    extra:SetSize(frame:GetWidth(), frame:GetHeight())
    extra.icon:SetTexture(action.icon)
    extra.count:Hide()
    extra.stackCount:Hide()
    extra._br_pet_action = action
    UpdatePetLabels(extra, action)
    BR.SecureButtons.ReapplyPetSpecIconIfHovered(extra)
    extra:Show()
    SetExpirationGlow(extra, entry.shouldGlow, cachedGlow)
    if frameList then
        frameList[#frameList + 1] = extra
    end
end

---Apply pet display mode to a frame: expand into extra frames or restore generic icon.
---@param frame BuffFrame
---@param entry ReminderEntry
---@param frameList? table[] List to append extra frames to (for positioning)
local function ApplyPetDisplayMode(frame, entry, frameList)
    if not entry.petActions or #entry.petActions == 0 or not frame:IsShown() then
        frame._br_pet_action = nil
        UpdatePetLabels(frame, nil)
        return
    end

    -- Hide all extras first, so a smaller action count leaves no orphan frame.
    if frame.extraFrames then
        for _, extra in ipairs(frame.extraFrames) do
            extra:Hide()
            UpdatePetLabels(extra, nil)
        end
    end

    local petMode = (BR.profile.defaults or {}).petDisplayMode or "generic"

    if petMode == "expanded" then
        local first = entry.petActions[1]
        frame.icon:SetTexture(first.icon)
        frame.count:Hide()
        frame._br_pet_action = first
        UpdatePetLabels(frame, first)
    else
        local gi = entry.petActions.genericIndex or 1
        local preferredAction = entry.petActions[gi]
        -- A list with genericIndex names one pet to summon, so the icon shows that pet.
        local texture = entry.petActions.genericIndex and preferredAction and preferredAction.icon
            or ResolveFrameTexture(frame)
        if texture then
            frame.icon:SetTexture(texture)
        end
        frame._br_pet_action = preferredAction
        UpdatePetLabels(frame, preferredAction)
    end
    BR.SecureButtons.ReapplyPetSpecIconIfHovered(frame)

    local cachedGlow = entry.category and GetCachedGlowSettings(entry.category, "missing") or nil
    local extraIndex = 0
    for i, action in ipairs(entry.petActions) do
        local showAsExtra = (petMode == "expanded" and i >= 2)
            or (petMode ~= "expanded" and action.spellID == BR.PetHelpers.REVIVE_PET_ID)
        if showAsExtra then
            extraIndex = extraIndex + 1
            SetupPetExtraFrame(frame, extraIndex, action, entry, cachedGlow, frameList)
        end
    end
end

-- ============================================================================
-- SNOOZE
-- ============================================================================

---Snooze reminders and confirm it in chat.
---@param scope SnoozeScope
---@param id? string The reminder key or the category. Ignored for "all"
---@param label string The name of what the snooze hides
function BR.Snooze(scope, id, label)
    local record = BR.Reminders.Snooze(scope, id)
    if not record then
        return
    end
    UpdateDisplay()
    local message = record.rest and L["Display.SnoozeChat.Rest"] or L["Display.SnoozeChat.Loading"]
    print("|cff00ccffBuffReminders:|r " .. format(message, label))
end

local function ClearSnoozes()
    BR.Reminders.EndSnoozes("all")
    UpdateDisplay()
    print("|cff00ccffBuffReminders:|r " .. L["Display.UnsnoozeChat"])
end

-- The names that a category snooze shows in the menu and in chat.
local SNOOZE_CATEGORY_LABELS = {
    raid = L["Category.RaidBuffs"],
    presence = L["Category.PresenceBuffs"],
    targeted = L["Category.TargetedBuffs"],
    self = L["Category.SelfBuffs"],
    pet = L["Category.PetReminders"],
    consumable = L["Category.Consumables"],
    utility = L["Category.UtilityReminders"],
    custom = L["Category.CustomBuffs"],
    loadout = L["Category.LoadoutReminders"],
}

local function SnoozeCommand()
    if BR.Reminders.CountSnoozes() > 0 then
        ClearSnoozes()
    else
        BR.Snooze("all", nil, L["Menu.AllReminders"])
    end
end

---Open the right-click menu of a reminder. Out of combat only.
---@param owner table The frame that the menu opens at
---@param frame BuffFrame The buff frame, or one of its extra frames
function BR.Display.OpenReminderMenu(owner, frame)
    if InCombatLockdown() then
        return
    end
    local host = frame.isExtraFrame and frame.mainFrame or frame
    local category = host.buffCategory
    local groupId = host.buffDef and host.buffDef.groupId
    local group = groupId and BR.BuffGroups[groupId]
    local key = groupId or host.key
    local name = group and group.displayName or host.displayName or key
    local categoryLabel = SNOOZE_CATEGORY_LABELS[category] or category
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateButton(format(L["Menu.Snooze"], name), function()
            BR.Snooze("reminder", key, name)
        end)
        root:CreateButton(format(L["Menu.Snooze"], categoryLabel), function()
            BR.Snooze("category", category, categoryLabel)
        end)
        root:CreateButton(L["Menu.SnoozeAll"], function()
            BR.Snooze("all", nil, L["Menu.AllReminders"])
        end)
        root:CreateDivider()
        local unsnooze = root:CreateButton(L["Menu.UnsnoozeAll"], ClearSnoozes)
        unsnooze:SetEnabled(BR.Reminders.CountSnoozes() > 0)
        root:CreateDivider()
        root:CreateButton(L["Menu.Settings"], function()
            BR.Options.OpenReminderSettings(host.buffDef, category)
        end)
    end)
end

-- Play the sound of a buff when its icon first appears.
local function TryPlayBuffSound(key, buffSounds)
    local settingKey = buffKeyToSettingKey[key] or key
    -- A group sound plays once per cycle.
    if soundPlayedThisCycle[settingKey] then
        return
    end
    local soundName = buffSounds[settingKey]
    if soundName then
        local soundFile = BR.Sounds.Resolve(soundName)
        if soundFile then
            PlaySoundFile(soundFile, "Master")
        end
        soundPlayedThisCycle[settingKey] = true
    end
end

-- One armed timer for the next time-driven display change that Reminders.Refresh computes,
-- for example a minute tick of a text, a threshold crossing, or a weapon enchant expiry.
-- Out of restricted contexts, it replaces fast polling. The slow safety tick in
-- StartUpdates bounds any change that the refresh missed.
local nextChangeTimer, nextChangeAt
local function ArmNextChangeTimer(refreshMode)
    local delay = BR.Reminders.GetNextTimedChange()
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

do
    ---@param visibleByCategory table<CategoryName, VisibleEntryList>
    ---@param refreshMode RefreshMode
    ---@param hideReason HideAllReason?
    local function Render(visibleByCategory, refreshMode, hideReason)
        local groupOnly = refreshMode == "group"

        -- Clear the per-cycle caches before any early return.
        wipe(categorySettingsCache)
        if not groupOnly then
            wipe(expiringGlowCache)
            wipe(missingGlowCache)
            for key in pairs(BUFF_KEY_TO_CATEGORY) do
                local frame = buffFrames[key]
                if frame then
                    InvalidateCachedItems(frame)
                end
            end
        end

        if hideReason then
            HideAllDisplayFrames()
            return
        end

        local anyVisible = false

        -- nil skips every sound check of the cycle.
        local buffSounds = (not testMode and not suppressSound) and BR.profile.buffSounds or nil
        if buffSounds and not next(buffSounds) then
            buffSounds = nil
        end
        wipe(soundPlayedThisCycle)

        wipe(reusableVisibleKeys)
        wipe(reusableMainBuffs)

        for _, catEntry in ipairs(GetSortedCategories()) do
            local category = catEntry.name
            local entries = visibleByCategory[category]

            if entries and #entries > 0 then
                if not entries._sorted then
                    tsort(entries, sortComparator)
                end
                anyVisible = true

                if IsCategorySplit(category) then
                    local frames = {}
                    for _, entry in ipairs(entries) do
                        local frame = buffFrames[entry.key]
                        if frame then
                            local shown = RenderVisibleEntry(frame, entry)
                            if shown then
                                if buffSounds and not previouslyVisibleKeys[entry.key] then
                                    TryPlayBuffSound(entry.key, buffSounds)
                                end
                                if IsIconDetached(entry.key) then
                                    PositionDetachedIcon(entry.key, frame)
                                else
                                    frames[#frames + 1] = frame
                                end
                                reusableVisibleKeys[entry.key] = true
                            end
                            if category == "consumable" then
                                if IsIconDetached(entry.key) then
                                    wipe(reusableDetachedSink)
                                    ApplyConsumableDisplayMode(frame, entry, reusableDetachedSink, frame:GetParent())
                                    if shown then
                                        PositionDetachedIcon(entry.key, frame)
                                    end
                                else
                                    ApplyConsumableDisplayMode(frame, entry, frames, frame:GetParent())
                                end
                            elseif category == "pet" then
                                if IsIconDetached(entry.key) then
                                    -- The first positioning pass sees the extras of the last render.
                                    -- A second pass fits the container to the current ones.
                                    ApplyPetDisplayMode(frame, entry, nil)
                                    if shown then
                                        PositionDetachedIcon(entry.key, frame)
                                    end
                                else
                                    ApplyPetDisplayMode(frame, entry, frames)
                                end
                            end
                        end
                    end
                    PositionSplitCategory(category, frames)
                else
                    for _, entry in ipairs(entries) do
                        local frame = buffFrames[entry.key]
                        if frame then
                            local shown = RenderVisibleEntry(frame, entry)
                            if shown then
                                if buffSounds and not previouslyVisibleKeys[entry.key] then
                                    TryPlayBuffSound(entry.key, buffSounds)
                                end
                                if IsIconDetached(entry.key) then
                                    PositionDetachedIcon(entry.key, frame)
                                else
                                    reusableMainBuffs[#reusableMainBuffs + 1] = frame
                                end
                                reusableVisibleKeys[entry.key] = true
                            end
                            if category == "consumable" then
                                if IsIconDetached(entry.key) then
                                    wipe(reusableDetachedSink)
                                    ApplyConsumableDisplayMode(frame, entry, reusableDetachedSink, frame:GetParent())
                                    if shown then
                                        PositionDetachedIcon(entry.key, frame)
                                    end
                                else
                                    ApplyConsumableDisplayMode(frame, entry, reusableMainBuffs, frame:GetParent())
                                end
                            elseif category == "pet" then
                                if IsIconDetached(entry.key) then
                                    ApplyPetDisplayMode(frame, entry, nil)
                                    if shown then
                                        PositionDetachedIcon(entry.key, frame)
                                    end
                                else
                                    ApplyPetDisplayMode(frame, entry, reusableMainBuffs)
                                end
                            end
                        end
                    end
                end
            end
        end

        for key in pairs(previouslyVisibleKeys) do
            if not reusableVisibleKeys[key] then
                local frame = buffFrames[key]
                if frame then
                    -- The glow overlay is a child of the frame, so Hide() pauses its OnUpdate.
                    -- On re-show the glow continues, and SetExpirationGlow clears it if not needed.
                    frame:Hide()
                    InvalidateCachedItems(frame)
                    UpdatePetLabels(frame, nil)
                    if frame.extraFrames then
                        for _, extra in ipairs(frame.extraFrames) do
                            extra:Hide()
                            UpdatePetLabels(extra, nil)
                        end
                    end
                    local detachKey = GetDetachKey(key)
                    if detachedFrames[detachKey] then
                        -- Grouped buffs share one container. It stays while another member is visible.
                        local containerInUse = false
                        for visibleKey in pairs(reusableVisibleKeys) do
                            if GetDetachKey(visibleKey) == detachKey then
                                containerInUse = true
                                break
                            end
                        end
                        if not containerInUse then
                            detachedFrames[detachKey]:Hide()
                        end
                    end
                end
            end
        end
        wipe(previouslyVisibleKeys)
        for key in pairs(reusableVisibleKeys) do
            previouslyVisibleKeys[key] = true
        end
        suppressSound = false

        PositionMainContainer(reusableMainBuffs)

        PositionSplitCategories(visibleByCategory)

        if not anyVisible then
            HideAllDisplayFrames()
        end
        BR.Movers.UpdateAnchor()

        -- Test mode hides the secure frames.
        if not testMode then
            BR.SecureButtons.ScheduleSecureSync()

            -- Only UpdateActionButtons wires the click overlays of the expanded extra frames.
            if not groupOnly and not InCombatLockdown() then
                local displayMode = (BR.profile.defaults or {}).consumableDisplayMode
                local resolveConsumables = displayMode == "expanded"
                -- The bag event that starts a meal resolves before the refresh, and the end of a meal fires none.
                local consumables = visibleByCategory.consumable
                if not resolveConsumables and consumables then
                    for _, entry in ipairs(consumables) do
                        local frame = buffFrames[entry.key]
                        if frame and frame._br_resolvedCountdown ~= IsCountdownEntry(entry) then
                            resolveConsumables = true
                            break
                        end
                    end
                end
                if resolveConsumables then
                    BR.SecureButtons.UpdateActionButtons("consumable")
                end
                BR.SecureButtons.UpdateActionButtons("pet")
                BR.SecureButtons.UpdateActionButtons("custom")
                -- An aura can change the action of a utility reminder (the camp stage).
                BR.SecureButtons.UpdateActionButtons("utility")
            end
            -- The cast unit follows the roster, the auras, the remembered target and the bags.
            if not InCombatLockdown() then
                BR.SecureButtons.UpdateActionButtons("raid")
                BR.SecureButtons.UpdateActionButtons("presence")
                BR.SecureButtons.UpdateActionButtons("targeted")
            end
        end
    end

    ---@param refreshMode? RefreshMode
    UpdateDisplay = function(refreshMode)
        if not mainFrame then
            return
        end
        refreshMode = refreshMode or "full"
        if testMode then
            GenerateTestEntries()
            Render(BR.Reminders.visibleByCategory, refreshMode, nil)
            return
        end
        BR.Reminders.Compute(refreshMode)
        if not BR.Reminders.hideReason then
            ArmNextChangeTimer(refreshMode)
        end
    end

    BR.CallbackRegistry:RegisterCallback("StateChanged", function(_, refreshMode)
        if not mainFrame or testMode then
            return
        end
        Render(BR.Reminders.visibleByCategory, refreshMode, BR.Reminders.hideReason)
    end)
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
        if safetyTicks >= 10 or BR.Reminders.IsRestricted() then
            safetyTicks = 0
            SetDirty("full")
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
        local refreshMode = dirtyMode
        dirty = false
        dirtyMode = "full"
        lastUpdateTime = now
        UpdateDisplay(refreshMode)
    end)
    dirty = false
    dirtyMode = "full"
    lastUpdateTime = GetTime()
    UpdateDisplay("full")
end

local ReparentBuffFrames

-- A plain click fixes a loadout reminder. Out of combat, a gear set equip and the talent
-- UI are not protected actions, so the frame needs no secure overlay.
local function WireLoadoutFrameClick(frame)
    frame:SetScript("OnMouseUp", function(self, button)
        local db = BR.profile
        if button == "RightButton" and db.defaults.rightClickMenu ~= false then
            if BR.Config.GetCategorySetting("loadout", "clickable") == true then
                BR.Display.OpenReminderMenu(self, self)
            end
            return
        end
        if button ~= "LeftButton" and button ~= "RightButton" then
            return
        end
        local rule = db and db.loadoutReminders and db.loadoutReminders[self.key]
        if rule and rule.clickToFix then
            BR.LoadoutActions.ApplyFix(rule)
        end
    end)
    -- The highlight matches the click-to-cast overlay and needs no opt-in.
    if not frame.loadoutHighlight then
        local highlight = frame:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints(frame.icon)
        highlight:SetTexCoord(TEXCOORD_INSET, 1 - TEXCOORD_INSET, TEXCOORD_INSET, 1 - TEXCOORD_INSET)
        highlight:SetColorTexture(1, 1, 1, 0.2)
        frame.loadoutHighlight = highlight
    end
end

local function InitializeFrames()
    mainFrame = CreateFrame("Frame", "BuffRemindersFrame", UIParent)
    mainFrame:SetSize(200, 50)

    local db = BR.profile
    local pos = (db.categorySettings and db.categorySettings.main and db.categorySettings.main.position)
        or db.position
        or { point = "CENTER", x = 0, y = 0 }
    local initDirection = (db.defaults and db.defaults.growDirection) or "CENTER"
    local anchor = DIRECTION_ANCHORS[initDirection] or "CENTER"
    local extFrame, extPoint = ResolveAnchorParent("main")
    if extFrame then
        local extAnchor = EXT_DIRECTION_ANCHORS[extPoint] and EXT_DIRECTION_ANCHORS[extPoint][initDirection] or anchor
        mainFrame:SetPoint(extAnchor, extFrame, extPoint, pos.x or 0, pos.y or 0)
    else
        mainFrame:SetPoint(anchor, UIParent, "CENTER", pos.x or 0, pos.y or 0)
    end
    mainFrame:EnableMouse(false)

    for _, category in ipairs(CATEGORIES) do
        categoryFrames[category] = CreateCategoryFrame(category)
    end

    -- Pre-create detached container frames for icons detached in saved variables
    if db.detachedIcons then
        for key in pairs(db.detachedIcons) do
            detachedFrames[key] = CreateDetachedFrame(key)
        end
    end

    BR.Display.mainFrame = mainFrame
    BR.Display.categoryFrames = categoryFrames
    BR.Display.detachedFrames = detachedFrames
    BR.Display.frames = buffFrames
    BR.Display.framesByCategory = buffFramesByCategory

    BR.Movers.Initialize()

    for category, buffArray in pairs(BUFF_TABLES) do
        for _, buff in ipairs(buffArray) do
            local frame = CreateBuffFrame(buff, category)
            RegisterBuffFrame(buff.key, frame, category)
            if category == "loadout" then
                WireLoadoutFrameClick(frame)
            end
        end
    end

    ReparentBuffFrames()

    mainFrame:Hide()
end

---Create the frame of a custom buff that the user adds at runtime.
---@param customBuff CustomBuff
local function CreateCustomBuffFrameRuntime(customBuff)
    if not mainFrame then
        return
    end
    local frame = CreateBuffFrame(customBuff, "custom")
    RegisterBuffFrame(customBuff.key, frame, "custom")
    tinsert(CustomBuffs, customBuff)
    GameContext.RebuildGlowRegistry()
    if BR.SecureButtons then
        BR.SecureButtons.UpdateActionButtons("custom")
    end
    -- The next UpdateDisplay of the caller then repositions every frame.
    ResetLayoutSignatures()
end

---Look up the category of a buff, from its frame or else from BUFF_TABLES.
---@param key string Buff key or groupId
---@return string? category
local function GetCategoryForBuff(key)
    local frame = buffFrames[key]
    if frame then
        return frame.buffCategory
    end
    for catName, buffArray in pairs(BUFF_TABLES) do
        for _, buff in ipairs(buffArray) do
            if buff.key == key or buff.groupId == key then
                return catName
            end
        end
    end
    return nil
end

---Default position of a detached icon that has none: next to the saved position of its
---source category, else of the main frame. At the screen center the user cannot find it.
---@param key string Buff key
---@return number x, number y
local function ComputeSmartDetachPosition(key)
    local DETACH_OFFSET_X, DETACH_OFFSET_Y = 40, -40
    local db = BR.profile
    local catSettings = db.categorySettings
    local category = GetCategoryForBuff(key)

    local sourcePos
    if category and catSettings and catSettings[category] and catSettings[category].position then
        sourcePos = catSettings[category].position
    elseif catSettings and catSettings.main and catSettings.main.position then
        sourcePos = catSettings.main.position
    end

    local x = (sourcePos and sourcePos.x or 0) + DETACH_OFFSET_X
    local y = (sourcePos and sourcePos.y or 0) + DETACH_OFFSET_Y
    return x, y
end

-- A detach or a position reset writes an entry without a position, which gets the default.
BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
    local key = path:match("^detachedIcons%.([^.]+)")
    local entry = key and BR.profile.detachedIcons[key]
    if entry and not entry.position then
        local x, y = ComputeSmartDetachPosition(key)
        entry.position = { x = x, y = y }
    end
end)

-- Parent each buff frame to its detached container, its split category frame, or the main frame.
ReparentBuffFrames = function()
    for _, frame in pairs(buffFrames) do
        local key = frame.key
        local category = frame.buffCategory
        if IsIconDetached(key) then
            local detachKey = GetDetachKey(key)
            if not detachedFrames[detachKey] then
                detachedFrames[detachKey] = CreateDetachedFrame(detachKey)
            end
            frame:SetParent(detachedFrames[detachKey])
            frame:ClearAllPoints()
        elseif category and IsCategorySplit(category) and categoryFrames[category] then
            frame:SetParent(categoryFrames[category])
            frame:ClearAllPoints()
        else
            frame:SetParent(mainFrame)
            frame:ClearAllPoints()
        end
        if frame.extraFrames then
            for _, extra in ipairs(frame.extraFrames) do
                extra:SetParent(frame:GetParent())
            end
        end
    end
    -- A reattached icon leaves its detached container behind.
    local detachedIcons = BR.profile.detachedIcons
    for detachKey, container in pairs(detachedFrames) do
        if not (detachedIcons and detachedIcons[detachKey]) then
            container:Hide()
        end
    end
end

---Resolve the display name of a buff or a buff group. Falls back to the raw key.
---@param key string Buff key or groupId
---@return string
local function GetBuffDisplayName(key)
    local frame = buffFrames[key]
    if frame and frame.displayName then
        return frame.displayName
    end
    local db = BR.profile
    if db and db.customBuffs and db.customBuffs[key] and db.customBuffs[key].name then
        return db.customBuffs[key].name
    end
    for _, buffArray in pairs(BUFF_TABLES) do
        for _, buff in ipairs(buffArray) do
            if buff.key == key and buff.name then
                return buff.name
            end
        end
    end
    local group = BR.BuffGroups and BR.BuffGroups[key]
    if group and group.displayName then
        return group.displayName
    end
    return key
end

---Remove the frame of a custom buff that the user deletes at runtime.
---@param key string
local function RemoveCustomBuffFrame(key)
    local frame = buffFrames[key]
    if frame then
        -- Unregister the state driver before the hide.
        if frame.clickOverlay and not InCombatLockdown() then
            UnregisterStateDriver(frame.clickOverlay, "visibility")
            frame.clickOverlay:EnableMouse(false)
            frame.clickOverlay:Hide()
            frame.clickOverlay = nil
        end
        if frame.actionButtons and not InCombatLockdown() then
            for _, btn in ipairs(frame.actionButtons) do
                UnregisterStateDriver(btn, "visibility")
                btn:Hide()
            end
            frame.actionButtons = nil
        end
        -- The extra frames carry secure overlays too, so they must go with the frame.
        if frame.extraFrames and not InCombatLockdown() then
            for _, extra in ipairs(frame.extraFrames) do
                if extra.clickOverlay then
                    UnregisterStateDriver(extra.clickOverlay, "visibility")
                    extra.clickOverlay:EnableMouse(false)
                    extra.clickOverlay:Hide()
                    extra.clickOverlay = nil
                end
                extra:Hide()
            end
            frame.extraFrames = nil
        end
        frame:Hide()
        frame:SetParent(nil)
        UnregisterBuffFrame(key)
        -- Drop the frame from the secure-host set only when its secure children are gone. An
        -- in-combat deletion leaves a live overlay that the next SyncSecureButtons must hide.
        if not InCombatLockdown() then
            BR.SecureButtons.UnregisterSecureHost(frame)
        end
    end
    local db = BR.profile
    if db.detachedIcons then
        db.detachedIcons[key] = nil
    end
    if detachedFrames[key] then
        detachedFrames[key]:Hide()
    end
    for i = #CustomBuffs, 1, -1 do
        if CustomBuffs[i].key == key then
            tremove(CustomBuffs, i)
            break
        end
    end
    GameContext.RebuildGlowRegistry()
    -- The next UpdateDisplay of the caller then reclaims the slot.
    ResetLayoutSignatures()
end

---Point an existing custom buff frame at its new saved entry.
---@param frame BuffFrame
---@param customBuff CustomBuff
local function UpdateCustomBuffFrame(frame, customBuff)
    frame.displayName = customBuff.name
    frame.spellIDs = customBuff.spellID
    -- An edit writes a new table to db.customBuffs[key], so the array holds a stale one.
    BuildCustomBuffArray()
    GameContext.RebuildGlowRegistry()
    -- The click actions read the new fields through buffDef.
    frame.buffDef = customBuff
    if BR.SecureButtons then
        BR.SecureButtons.UpdateActionButtons("custom")
    end
end

---Create, update or remove the frame of a custom buff, so that it matches the saved entry.
---@param key string
local function SyncCustomBuff(key)
    local customBuff = BR.profile.customBuffs and BR.profile.customBuffs[key]
    local frame = buffFrames[key]
    if not customBuff then
        RemoveCustomBuffFrame(key)
    elseif frame then
        UpdateCustomBuffFrame(frame, customBuff)
    else
        CreateCustomBuffFrameRuntime(customBuff)
    end
end

---Create a frame for a newly added loadout rule (runtime add from the dialog).
---@param rule LoadoutRule
local function CreateLoadoutRuleFrameRuntime(rule)
    -- An edited rule keeps its key but can require another set, talent or loadout. The
    -- invalidation must run before the mainFrame guard.
    GameContext.Invalidate("loadout")
    if not mainFrame then
        return
    end
    local frame = CreateBuffFrame(rule, "loadout")
    RegisterBuffFrame(rule.key, frame, "loadout")
    WireLoadoutFrameClick(frame)
    tinsert(LoadoutRules, rule)
    -- Reminders derives sortOrder from the array index, so the array keeps the key order of
    -- BuildLoadoutRulesArray. The display order then matches the order after a reload.
    tsort(LoadoutRules, function(a, b)
        return a.key < b.key
    end)
    ResetLayoutSignatures()
end

---Tear down a loadout rule's frame and drop it from the runtime array.
---@param key string
local function RemoveLoadoutRuleFrame(key)
    GameContext.Invalidate("loadout")
    local frame = buffFrames[key]
    if frame then
        frame:Hide()
        frame:SetParent(nil)
        UnregisterBuffFrame(key)
    end
    local db = BR.profile
    if db.detachedIcons then
        db.detachedIcons[key] = nil
    end
    if detachedFrames[key] then
        detachedFrames[key]:Hide()
    end
    for i = #LoadoutRules, 1, -1 do
        if LoadoutRules[i].key == key then
            tremove(LoadoutRules, i)
            break
        end
    end
    ResetLayoutSignatures()
end

---Rebuild the frame of a loadout rule from its saved entry, or remove it. A new definition
---and icon take effect only on a new frame.
---@param key string
local function SyncLoadoutRule(key)
    RemoveLoadoutRuleFrame(key)
    local rule = BR.profile.loadoutReminders and BR.profile.loadoutReminders[key]
    if rule then
        CreateLoadoutRuleFrameRuntime(rule)
    end
end

-- Update the icon sizes and the texts after a settings change.
local function UpdateVisuals()
    wipe(categorySettingsCache)
    for _, frame in pairs(buffFrames) do
        local effectiveCat = GetEffectiveCategory(frame)
        local catSettings = GetCategorySettings(effectiveCat)
        local size = catSettings.iconSize or 64
        local width = GetEffectiveWidth(catSettings.iconWidth, size)
        frame:SetSize(width, size)
        -- Before the text anchors: the icon style sets their inset.
        UpdateIconStyling(frame, catSettings)
        -- The size key of the current text, so that a "NO X" label keeps the label size.
        ApplyFont(frame.count, GetFrameFontSize(frame, frame._br_count_key or COUNT_TEXT_KEY))

        do
            local cz, cx, cy = BR.TextPositions.Get("count")
            BR.TextAnchors.Apply(frame.count, frame, cz, cx, cy)
        end
        if frame.stackCount then
            local sz, sx, sy = BR.TextPositions.Get("stackCount")
            BR.TextAnchors.Apply(frame.stackCount, frame, sz, sx, sy)
        end

        local tc = catSettings.textColor or { 1, 1, 1 }
        local ta = catSettings.textAlpha or 1
        frame.count:SetTextColor(tc[1], tc[2], tc[3], ta)

        frame:SetAlpha(catSettings.iconAlpha or 1)

        if frame.statLabel or frame.badgeLabel or frame.qualityIcon then
            local artSize = ArtSize(frame)
            if frame.statLabel then
                ApplyFont(frame.statLabel, BR.SecureButtons.ComputeConsumableFontSize("statLabel"))
                local sz, sx, sy = BR.TextPositions.Get("statLabel")
                BR.TextAnchors.Apply(frame.statLabel, frame, sz, sx, sy)
            end
            if frame.badgeLabel then
                ApplyFont(frame.badgeLabel, BR.SecureButtons.ComputeConsumableFontSize("badge"))
                local bz, bx, by = BR.TextPositions.Get("badge")
                BR.TextAnchors.Apply(frame.badgeLabel, frame, bz, bx, by)
            end
            if frame.qualityIcon then
                local qOffset = (frame._br_borderInset or 0) - floor(artSize * 0.125)
                local qSize = max(14, floor(artSize * 0.45))
                frame.qualityIcon:ClearAllPoints()
                frame.qualityIcon:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", qOffset, qOffset)
                frame.qualityIcon:SetSize(qSize, qSize)
            end
        end
        if frame.buffText then
            ApplyFont(
                frame.buffText,
                (BR.profile.defaults and BR.profile.defaults.captionTextSize) or CODE_DEFAULTS.captionTextSize
            )
            frame.buffText:SetTextColor(tc[1], tc[2], tc[3], ta)
            local bz, bx, by = BR.TextPositions.Get("buffReminder")
            BR.TextAnchors.Apply(frame.buffText, frame, bz, bx, by)
            frame.buffText:SetShown(frame.buffCategory == "raid" and ShouldShowBuffText())
        end
        if frame.subLabel then
            ApplyFont(
                frame.subLabel,
                (BR.profile.defaults and BR.profile.defaults.captionTextSize) or CODE_DEFAULTS.captionTextSize
            )
            frame.subLabel:SetTextColor(tc[1], tc[2], tc[3], ta)
            frame.subLabel:SetWidth(width * SUBLABEL_WIDTH_FACTOR)
            local lz, lx, ly = BR.TextPositions.Get("buffReminder")
            BR.TextAnchors.Apply(frame.subLabel, frame, lz, lx, ly)
        end

        ApplyBuffFrameMouse(frame, frame.buffCategory)

        if not ShouldShowText(frame.buffCategory) then
            frame.count:Hide()
            ClearConsumableOverlays(frame)
        end

        if frame.extraFrames then
            for _, extra in ipairs(frame.extraFrames) do
                extra:SetSize(width, size)
                UpdateIconStyling(extra, catSettings)
                do
                    local sz, sx, sy = BR.TextPositions.Get("stackCount")
                    BR.TextAnchors.Apply(extra.stackCount, extra, sz, sx, sy)
                    local cz, cx, cy = BR.TextPositions.Get("count")
                    BR.TextAnchors.Apply(extra.count, extra, cz, cx, cy)
                end
                extra:SetAlpha(catSettings.iconAlpha or 1)
            end
        end
    end
    if BR.Masque.IsActive() then
        masqueGroup:ReSkin()
    end
    UpdateDisplay()
end

-- ============================================================================
-- CALLBACK REGISTRY SUBSCRIPTIONS
-- ============================================================================

local CallbackRegistry = BR.CallbackRegistry

---Reset the layout signatures, so that the next UpdateDisplay repositions every frame.
ResetLayoutSignatures = function()
    lastMainSignature = ""
    wipe(lastSplitSignatures)
end

CallbackRegistry:RegisterCallback("VisualsRefresh", function()
    DisplayFonts.Resolve()
    ResetLayoutSignatures()
    wipe(expiringGlowCache)
    wipe(missingGlowCache)
    UpdateVisuals()
    for _, mover in pairs(BR.Movers.GetMoverFrames()) do
        mover:UpdateSize()
    end
    for _, mover in pairs(BR.Movers.GetDetachedMoverFrames()) do
        mover:UpdateSize()
    end
end)

CallbackRegistry:RegisterCallback("LayoutRefresh", function()
    -- A growth direction change converts the saved positions, so the frames stay in place.
    BR.Movers.ConvertDirectionPositions()
    ResetLayoutSignatures()
    InvalidateSortedCategories()

    UpdateDisplay()
end)

local function RefreshDisplay()
    ResetLayoutSignatures()
    InvalidateSortedCategories()
    UpdateDisplay()
    -- The consumable pass also runs where click to cast is off, to hide the sub-icons
    -- of a display mode change. A setting can change the right-click mode of any overlay.
    if not InCombatLockdown() then
        BR.SecureButtons.UpdateActionButtons("consumable")
    end
    BR.SecureButtons.RefreshOverlaySpells()
end
CallbackRegistry:RegisterCallback("DisplayRefresh", RefreshDisplay)

-- The path names one entry, so only that frame changes.
CallbackRegistry:RegisterCallback("CustomBuffsChanged", function(_, path)
    local key = path and path:match("^customBuffs%.([^.]+)")
    if key then
        SyncCustomBuff(key)
    end
    RefreshDisplay()
end)

CallbackRegistry:RegisterCallback("LoadoutRulesChanged", function(_, path)
    local key = path and path:match("^loadoutReminders%.([^.]+)")
    if key then
        SyncLoadoutRule(key)
    end
    RefreshDisplay()
end)

CallbackRegistry:RegisterCallback("VisibilityRefresh", function()
    UpdateDisplay()
end)

CallbackRegistry:RegisterCallback("RenderRequested", function(_, urgent)
    if urgent then
        UpdateDisplay()
    else
        SetDirty()
    end
end)

CallbackRegistry:RegisterCallback("FramesReparent", function()
    ResetLayoutSignatures()
    InvalidateSortedCategories()
    ReparentBuffFrames()
    UpdateVisuals()
end)

-- Masque changes the button regions after it fires its callback, so the restyle waits one frame.
if masqueGroup then
    masqueGroup:RegisterCallback(function()
        C_Timer.After(0, function()
            wipe(expiringGlowCache)
            wipe(missingGlowCache)
            UpdateVisuals()
            BR.Components.RefreshAll()
        end)
    end)
end

BR.Helpers = {
    GetCategorySettings = GetCategorySettings,
    IsCategorySplit = IsCategorySplit,
    IsIconDetached = IsIconDetached,
    GetCategoryForBuff = GetCategoryForBuff,
    GetBuffDisplayName = GetBuffDisplayName,
    ValidateSpellID = ValidateSpellID,
    ValidateItemID = ValidateItemID,
    GenerateCustomBuffKey = GenerateCustomBuffKey,
    SetBuffSound = function(key, soundName)
        local db = BR.profile
        if soundName then
            if not db.buffSounds then
                db.buffSounds = {}
            end
            db.buffSounds[key] = soundName
        elseif db.buffSounds then
            db.buffSounds[key] = nil
            if not next(db.buffSounds) then
                db.buffSounds = nil
            end
        end
    end,
}

local function IsFrameLocked()
    return frameLocked
end
local function SetFrameLocked(locked)
    frameLocked = locked
    for _, frame in pairs(buffFrames) do
        ApplyBuffFrameMouse(frame, frame.buffCategory)
    end
    if locked then
        BR.Movers.HideAll()
    else
        BR.Movers.UpdateAnchor()
    end
    CallbackRegistry:TriggerEvent("FrameLockChanged", locked)
end

local function ToggleLock()
    SetFrameLocked(not frameLocked)
    return frameLocked
end

BR.Display.Update = UpdateDisplay
BR.Display.ToggleTestMode = ToggleTestMode
BR.Display.BuildCustomBuffArray = BuildCustomBuffArray
BR.Display.BuildLoadoutRulesArray = BuildLoadoutRulesArray
BR.Display.ToggleLock = ToggleLock
BR.Display.IsFrameLocked = IsFrameLocked
BR.Display.SetFrameLocked = SetFrameLocked
BR.Display.UpdateVisuals = UpdateVisuals
BR.Display.IsTestMode = function()
    return testMode
end
BR.Display.ResetCategoryFramePosition = function(category, x, y)
    BR.Movers.SavePosition(category, x or 0, y or 0)
    local catSettings = BR.profile.categorySettings and BR.profile.categorySettings[category]
    if catSettings and (catSettings.anchorFrame or catSettings.anchorPoint) then
        -- The reset also drops the external anchor. The anchor writes refresh the layout.
        local prefix = "categorySettings." .. category
        BR.Config.Set(prefix .. ".anchorPoint", nil)
        BR.Config.Set(prefix .. ".anchorFrame", nil)
    else
        BR.CallbackRegistry:TriggerEvent("LayoutRefresh")
    end
end

BR.IconStyle = {
    UsesBlizzardArt = UsesBlizzardIconStyle,
    CreateArt = BLIZZARD_ICON_ART.CreateArt,
    SetArt = SetBlizzardIconArt,
    AnchorCooldown = BLIZZARD_ICON_ART.AnchorCooldown,
    StyleItemCooldown = BLIZZARD_ICON_ART.StyleItemCooldown,
    ARTWORK_AVAILABLE = BLIZZARD_ICON_ART.available,
}

BR.Masque = {
    IsActive = function()
        return masqueGroup ~= nil and not masqueGroup.db.Disabled
    end,
}

---The first argument after the command word, or nil.
---@param msg string
---@return string?
local function SlashArg(msg)
    return msg:match("^%S+%s+(%S+)")
end

---@type table<string, fun(msg: string)>
local SLASH_COMMANDS = {
    test = function()
        ToggleTestMode()
        BR.Components.RefreshAll()
    end,
    snooze = SnoozeCommand,
    lock = function()
        SetFrameLocked(true)
        BR.Components.RefreshAll()
        print("|cff00ccffBuffReminders:|r " .. L["Display.FramesLocked"])
    end,
    unlock = function()
        SetFrameLocked(false)
        BR.Components.RefreshAll()
        print("|cff00ccffBuffReminders:|r " .. L["Display.FramesUnlocked"])
    end,
    minimap = function()
        BR.aceDB.global.minimap.hide = not BR.aceDB.global.minimap.hide
        if BR.MinimapButton then
            if BR.aceDB.global.minimap.hide then
                BR.MinimapButton.Icon:Hide("BuffReminders")
                print("|cff00ccffBuffReminders:|r " .. L["Display.MinimapHidden"])
            else
                BR.MinimapButton.Icon:Show("BuffReminders")
                print("|cff00ccffBuffReminders:|r " .. L["Display.MinimapShown"])
            end
        end
        BR.Components.RefreshAll()
    end,
    runedebug = function()
        BR.Display.PrintRuneDebug()
    end,
    secretdebug = function(msg)
        BR.Display.PrintSecretDebug(SlashArg(msg))
    end,
    spelldebug = function()
        BR.Display.ShowSpellDebug()
    end,
    auras = function(msg)
        BR.Options.Dialogs.AuraPicker.Show(SlashArg(msg))
    end,
    shownew = function(msg)
        local WhatsNew = BR.Options.WhatsNew
        local arg = SlashArg(msg)
        local counts = WhatsNew.GetCohorts()
        local seen = BR.aceDB.global.seenVersions or {}
        local PREFIX = "|cff00ccffBuffReminders what's-new:|r "
        if arg == "all" then
            BR.aceDB.global.seenVersions = {}
            WhatsNew.Refresh()
            print(PREFIX .. "cleared every cohort - all tagged features will show as new (open options).")
        elseif arg then
            if counts[arg] then
                WhatsNew.Unsee(arg)
                print(PREFIX .. "un-acknowledged " .. arg .. " (" .. counts[arg] .. " item(s)) - open options to view.")
            else
                local known = {}
                for cohort in pairs(counts) do
                    known[#known + 1] = cohort
                end
                print(PREFIX .. "unknown cohort '" .. arg .. "'. Known: " .. table.concat(known, ", "))
            end
        else
            local any = false
            for cohort, n in pairs(counts) do
                any = true
                print(PREFIX .. cohort .. " - " .. n .. " item(s) - " .. (seen[cohort] and "seen" or "UNSEEN"))
            end
            print(PREFIX .. (any and "usage: /br shownew <cohort>|all" or "no cohorts registered."))
        end
    end,
}

---@param msg string
local function SlashHandler(msg)
    local command = SLASH_COMMANDS[(msg:match("^(%S*)") or ""):lower()]
    if command then
        command(msg)
    else
        BR.Options.Toggle()
    end
end

SLASH_BUFFREMINDERS1 = "/br"
SLASH_BUFFREMINDERS2 = "/buffreminders"
SlashCmdList["BUFFREMINDERS"] = SlashHandler

eventFrame = CreateFrame("Frame")
UpdateAuraEventRegistration()

-- The repair macro branches on whether the repair mount can be summoned here, and
-- that answer follows the subzone. Subzone crossings are frequent, so the secure
-- rebuild waits for a changed verdict. A verdict that changes in combat still
-- lands: PLAYER_REGEN_ENABLED rebuilds every action button.
local lastRepairMountUsable
local function RefreshRepairAction()
    local usable = GameContext.Equipment.IsRepairMountUsable()
    if usable == lastRepairMountUsable then
        return
    end
    lastRepairMountUsable = usable
    BR.SecureButtons.UpdateActionButtons("utility")
end

local eventHandlers = {}

eventHandlers.PLAYER_ENTERING_WORLD = function()
    UpdateAuraEventRegistration()
    GameContext.Eating.Scan()
    DisplayFonts.Resolve()
    if not mainFrame then
        InitializeFrames()
        -- Wire the categories that can resolve a click action: click-to-cast on,
        -- custom buffs with their own action, or a category that hosts a chat
        -- request, which answers the Chat Requests toggle instead.
        for _, cat in ipairs(CATEGORIES) do
            if
                BR.Config.GetCategorySetting(cat, "clickable") == true
                or cat == "custom"
                or BR.ChatRequest.WantsCategory(cat)
            then
                BR.SecureButtons.UpdateActionButtons(cat)
            end
        end
        -- The client applies some cosmetic overrides after login, for example warlock green
        -- fire on Burning Rush. The resolve also covers a custom buff with the same spell ID.
        C_Timer.After(2, function()
            for _, def in ipairs(SelfBuffs) do
                if def.key == "burningRush" then
                    InvalidateBuffIconBySpellID(def.spellID --[[@as number]])
                    return
                end
            end
        end)
    end
    -- The first action-button setup above can scan the bags, so this clear must come after it.
    GameContext.Invalidate("consumables")
    -- An instance entry, for example a solo dungeon, can flip IsInGroup(2) without GROUP_ROSTER_UPDATE.
    BR.SecureButtons.RefreshChatRequestMacros()
    -- IsIndoors() still answers for the old zone while the loading screen runs, so
    -- the repair macro waits for the zone to settle.
    lastRepairMountUsable = nil
    C_Timer.After(1, RefreshRepairAction)
    if not GameContext.IsInCombat() then
        StartUpdates()
    end
    -- Glow events can fire after a reload.
    C_Timer.After(0.5, SetDirty)
    C_Timer.After(1.5, BR.Icons.PreFillIconCaches)
end

-- Instance-group state can flip on a zone change without GROUP_ROSTER_UPDATE
-- (delves and follower dungeons have no loading screen).
CallbackRegistry:RegisterCallback("RenderRequested", function(_, _, reason)
    if reason == "zoneSettled" then
        UpdateAuraEventRegistration()
        RefreshRepairAction()
    end
end)

-- A subzone can block mounts on its own, so the repair macro tracks both events.
eventHandlers.ZONE_CHANGED = RefreshRepairAction
eventHandlers.ZONE_CHANGED_INDOORS = RefreshRepairAction

eventHandlers.GROUP_ROSTER_UPDATE = function()
    UpdateAuraEventRegistration()
    SetDirty("group")
    -- The chat-request prefix follows the party, raid and instance transitions. A rebuild in
    -- PreClick comes too late: the secure dispatcher can read the old macrotext and send to
    -- the wrong channel.
    BR.SecureButtons.RefreshChatRequestMacros()
end
eventHandlers.GROUP_FORMED = eventHandlers.GROUP_ROSTER_UPDATE

-- A role can change without a roster change, and the roles decide whether the
-- refreshment-table reminder shows.
eventHandlers.PLAYER_ROLES_ASSIGNED = function()
    SetDirty("group")
end

eventHandlers.PLAYER_REGEN_ENABLED = function()
    UpdateAuraEventRegistration()
    GameContext.Eating.Scan()
    BR.SecureButtons.RefreshOverlaySpells()
    StartUpdates()
end

eventHandlers.PLAYER_REGEN_DISABLED = function()
    UpdateAuraEventRegistration()
    SetDirty()
end
eventHandlers.ENCOUNTER_START = eventHandlers.PLAYER_REGEN_DISABLED

eventHandlers.ENCOUNTER_END = function()
    UpdateAuraEventRegistration()
    SetDirty()
end

eventHandlers.PLAYER_DEAD = function()
    HideAllDisplayFrames()
end

eventHandlers.PLAYER_UNGHOST = function()
    SetDirty("full")
    -- A ghost cannot mount, so a corpse run resolves the repair macro to the item.
    RefreshRepairAction()
end

eventHandlers.UNIT_AURA = function(arg1, arg2)
    if not IsTrackedDisplayUnit(arg1) then
        return
    end
    if arg1 == "player" then
        GameContext.Eating.Update(arg2)
        SetDirty("full")
    elseif arg1 == "pet" then
        SetDirty("full")
    elseif BR.Reminders.GroupAuraUpdateMatters(arg1, arg2) then
        -- Most group payloads, for example HoTs, procs and debuffs, cannot affect the display
        -- and skip the rescan. The 3-second fallback ticker bounds what the filter cannot
        -- see: secret values and unrecordable instance IDs.
        SetDirty("group")
    end
end

eventHandlers.UNIT_FLAGS = function(arg1)
    if IsTrackedDisplayUnit(arg1) then
        if arg1 == "player" or arg1 == "pet" then
            SetDirty("full")
        else
            SetDirty("group")
        end
    end
end
eventHandlers.UNIT_CONNECTION = eventHandlers.UNIT_FLAGS
eventHandlers.UNIT_PHASE = eventHandlers.UNIT_FLAGS

eventHandlers.UNIT_PET = function(arg1)
    if arg1 == "player" then
        SetDirty("full")
    end
end

eventHandlers.PET_BAR_UPDATE = function()
    SetDirty()
end

eventHandlers.UPDATE_SHAPESHIFT_FORM = function()
    SetDirty()
end
eventHandlers.UPDATE_SHAPESHIFT_FORMS = eventHandlers.UPDATE_SHAPESHIFT_FORM

eventHandlers.PET_STABLE_UPDATE = function()
    SetDirty()
end

eventHandlers.PLAYER_DIFFICULTY_CHANGED = function()
    SetDirty()
end

-- A keystone changes the challenge map ID and the difficulty without a loading screen,
-- so the cached instance context must refill. PLAYER_DIFFICULTY_CHANGED does not fire
-- for every member.
eventHandlers.CHALLENGE_MODE_START = function()
    SetDirty()
end
eventHandlers.CHALLENGE_MODE_COMPLETED = eventHandlers.CHALLENGE_MODE_START
eventHandlers.CHALLENGE_MODE_RESET = eventHandlers.CHALLENGE_MODE_START

eventHandlers.PVP_MATCH_STATE_CHANGED = function()
    SetDirty()
end

-- GameContext updates the state for these events. Display only requests the render.
-- SetDirty cannot be the handler: it takes the first event argument as its mode.
eventHandlers.PLAYER_UPDATE_RESTING = function()
    SetDirty()
end
eventHandlers.PLAYER_LEVEL_UP = eventHandlers.PLAYER_UPDATE_RESTING
eventHandlers.UPDATE_EXPANSION_LEVEL = eventHandlers.PLAYER_UPDATE_RESTING
eventHandlers.PLAYER_MOUNT_DISPLAY_CHANGED = eventHandlers.PLAYER_UPDATE_RESTING
eventHandlers.SPELL_ACTIVATION_OVERLAY_GLOW_SHOW = eventHandlers.PLAYER_UPDATE_RESTING
eventHandlers.SPELL_ACTIVATION_OVERLAY_GLOW_HIDE = eventHandlers.PLAYER_UPDATE_RESTING
eventHandlers.ACTIVE_TALENT_GROUP_CHANGED = eventHandlers.PLAYER_UPDATE_RESTING

eventHandlers.PLAYER_SPECIALIZATION_CHANGED = function(arg1)
    if arg1 ~= "player" then
        return
    end
    BR.SecureButtons.RefreshOverlaySpells()
    UpdateDisplay()
    -- Spells can become available shortly after a spec swap. An external loadout addon
    -- rebuilds its list after a short delay, so the loadout verdicts clear again too.
    C_Timer.After(0.5, function()
        if not InCombatLockdown() then
            BR.SecureButtons.RefreshOverlaySpells()
        end
        GameContext.Invalidate("loadout")
        SetDirty()
    end)
end

eventHandlers.TRAIT_CONFIG_UPDATED = function()
    BR.SecureButtons.RefreshOverlaySpells()
    SetDirty()
    -- An external loadout addon rebuilds its list after a short delay, so the loadout
    -- verdicts clear again.
    C_Timer.After(0.5, function()
        GameContext.Invalidate("loadout")
        SetDirty()
    end)
end

do
    local overlayRefreshPending = false

    local function RefreshOverlaySpellsSoon()
        overlayRefreshPending = false
        BR.SecureButtons.RefreshOverlaySpells()
    end

    eventHandlers.SPELLS_CHANGED = function()
        SetDirty()
        -- A stored click action keeps its spell ID, so a newly learned rank needs a resolve.
        -- The event comes in bursts, so one resolve covers the burst.
        if not overlayRefreshPending then
            overlayRefreshPending = true
            C_Timer.After(0.2, RefreshOverlaySpellsSoon)
        end
    end
end

eventHandlers.PLAYER_EQUIPMENT_CHANGED = function()
    SetDirty()
end

eventHandlers.UPDATE_INVENTORY_DURABILITY = function()
    SetDirty()
end

eventHandlers.EQUIPMENT_SETS_CHANGED = function()
    -- A set icon can change too, so the rule array rebuilds. The rebuild clears the loadout cache.
    BuildLoadoutRulesArray()
    SetDirty()
end

eventHandlers.BAG_UPDATE_DELAYED = function()
    SetDirty()
    BR.SecureButtons.UpdateActionButtons("consumable")
    BR.SecureButtons.UpdateActionButtons("utility")
end

-- A newly collected repair mount changes the repair reminder's click action.
eventHandlers.NEW_MOUNT_ADDED = function()
    BR.SecureButtons.UpdateActionButtons("utility")
end

eventHandlers.UNIT_ENTERED_VEHICLE = function(arg1)
    if arg1 == "player" then
        UpdateDisplay()
    end
end
eventHandlers.UNIT_EXITED_VEHICLE = eventHandlers.UNIT_ENTERED_VEHICLE

-- Icon sizes, borders and gaps snap to the screen pixel grid, which moves with the scale and
-- the resolution. UIParent:SetScale() from another addon fires no event, and a scale slider
-- calls it every frame, so one refresh covers the calls of a short window.
local function OnPixelGridChanged()
    if not mainFrame then
        -- No layout yet, but the externals can hold pixel-sized fonts already.
        DisplayFonts.Resolve()
        return
    end
    if eventFrame._br_pixelGridPending then
        return
    end
    eventFrame._br_pixelGridPending = true
    C_Timer.After(0.2, function()
        eventFrame._br_pixelGridPending = nil
        CallbackRegistry:TriggerEvent("VisualsRefresh")
    end)
end
eventHandlers.UI_SCALE_CHANGED = OnPixelGridChanged
eventHandlers.DISPLAY_SIZE_CHANGED = OnPixelGridChanged
hooksecurefunc(UIParent, "SetScale", OnPixelGridChanged)

-- Click overlays sit at screen coordinates, so they do not follow an anchor frame that Edit Mode moves.
eventHandlers.EDIT_MODE_LAYOUTS_UPDATED = function()
    BR.SecureButtons.ScheduleSecureSync()
end

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
    GameContext.HandleEvent(event, arg1, arg2, arg3)
    local handler = eventHandlers[event]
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
for event in pairs(eventHandlers) do
    RegisterIfValid(event)
end
for event in GameContext.EachEvent() do
    RegisterIfValid(event)
end
