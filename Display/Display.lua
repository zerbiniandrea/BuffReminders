local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@alias IconStyle "modern"|"blizzard"
---@alias SubIconReveal "hover"|"always"
---@alias PlacedItemOrder "first"|"last"
---@alias IconDisplayMode "icon_only"|"sub_icons"|"expanded"

---@class DefaultSettings
---@field iconSize number
---@field squareIcon boolean
---@field iconWidth? number
---@field timerTextSize number Screen pixels
---@field captionTextSize number Screen pixels
---@field showTimer boolean
---@field timerZone TextZone
---@field timerX number
---@field timerY number
---@field showStatusWord boolean
---@field statusWordTextSize number Screen pixels
---@field statusWordZone TextZone
---@field statusWordX number
---@field statusWordY number
---@field showCaption boolean
---@field captionZone TextZone
---@field captionX number
---@field captionY number
---@field iconAlpha number
---@field textAlpha number
---@field textColor RGBA
---@field spacing number
---@field iconZoom number
---@field borderSize number
---@field iconStyle IconStyle Global only. "blizzard" draws the action-button frame and mask
---@field showExpirationGlow boolean
---@field showMissingGlow boolean
---@field expirationThreshold number
---@field expirationShare? number Percent of a buff duration
---@field preKeyThreshold number
---@field countdownStyle CountdownStyle Global only
---@field roundMinutesUp boolean Global only. false rounds the minutes of a countdown down
---@field glowType number
---@field glowColor? RGBA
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
---@field missingGlowColor? RGBA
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
---@field missingItems MissingItemsMode
---@field contentVisibility ContentVisibility
---@field showOnlyOnReadyCheck boolean
---@field delveFoodOnly? boolean
---@field delveFoodTimer? boolean
---@field freeConsumableMode "follow"|"override"
---@field freeConsumableVisibility ContentVisibility
---@field healthstoneVisibility? "readyCheck"|"always"|"casterOnly"
---@field healthstoneThreshold? number
---@field healthstoneLowStock? boolean
---@field manaGemVisibility? "readyCheck"|"always"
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
---@field groupCastMode? GroupCastMode
---@field driveByGreeting? "none"|"whisper"|"emote"
---@field driveByWhisper? string Greeting whisper. nil = the localized default
---@field driveByEmote? string Emote token for DoEmote, or "CUSTOM" for driveByEmoteText
---@field driveByEmoteText? string Custom greeting emote. nil = the localized default
---@field driveByAllowPvP? boolean Drive-by buffs also offer PvP-flagged targets
---@field shamanImbues? table<string, table<string, boolean>> Talent group row -> the imbue that the click casts, at
---most one (WoW Forever)
---@field placeAtPlayer? boolean
---@field foodMacroBefore string Macro lines that run before a click eats the food
---@field foodMacroAfter string Macro lines that run after a click eats the food
---@field consumableDisplayMode IconDisplayMode
---@field consumableBadgeOnSubIcons? boolean
---@field clickable? boolean
---@field clickableHighlight? boolean
---@field showDescriptionTooltips? boolean
---@field tooltipModifier? "SHIFT"|"CTRL"|"ALT" Key that hover tooltips wait for. nil: no key
---@field rightClickMenu? boolean false: the right click does the left-click action
---@field subIconReveal? SubIconReveal
---@field hideLegacyConsumables? boolean
---@field preferReusableRunes? boolean
---@field placedItemOrder PlacedItemOrder Whether a click uses a feast or a cauldron before or after the other items
---@field ignoredConsumableItems? table<number, true> Item ID -> true. The bag scan skips the item
---@field petDisplayMode IconDisplayMode
---@field petSpecIconOnHover? boolean
---@field petLabelClasses? table<ClassName, boolean>
---@field useFelDomination? boolean
---@field warlockDemons? table<string, table<WarlockDemonKey, boolean>> Content row -> allowed demon keys
---@field warlockSacrificeDemons? table<string, table<WarlockDemonKey, boolean>> Talent group row -> the demon to sacrifice, at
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
---@field battleShoutSeconds number Seconds before the end of Battle Shout when its reminder warns
---@field sleepingBagSeconds? number Seconds before the end of Well-Rested when the sleeping bag reminder warns
---@field mageArmors? table<string, table<string, boolean>> Content row -> the armor that the icon shows and the click
---casts, at most one (WoW Forever)

---@alias LayoutDirection "CENTER"|"LEFT"|"RIGHT"|"UP"|"DOWN"
---@alias IconsPerRow integer|"off"
---On a horizontal frame, the next row stacks down forward and up backward. On a vertical frame, the next
---column stacks right forward and left backward.
---@alias WrapDirection "forward"|"backward"

---@class CategorySetting
---@field position CategoryPosition
---@field anchorFrame? string Frame name the category anchors to. nil: the screen
---@field anchorPoint? string
---@field iconSize? number
---@field squareIcon? boolean
---@field iconWidth? number
---@field countTextSize? number
---@field timerTextSize? number
---@field captionTextSize? number
---@field stackCountTextSize? number
---@field itemDetailsTextSize? number
---@field badgeTextSize? number
---@field showCount? boolean
---@field countZone? TextZone
---@field countX? number
---@field countY? number
---@field showTimer? boolean
---@field timerZone? TextZone
---@field timerX? number
---@field timerY? number
---@field showStatusWord? boolean
---@field statusWordTextSize? number
---@field statusWordZone? TextZone
---@field statusWordX? number
---@field statusWordY? number
---@field showCaption? boolean
---@field captionZone? TextZone
---@field captionX? number
---@field captionY? number
---@field showStackCount? boolean
---@field stackCountZone? TextZone
---@field stackCountX? number
---@field stackCountY? number
---@field showItemDetails? boolean
---@field itemDetailsZone? TextZone
---@field itemDetailsX? number
---@field itemDetailsY? number
---@field showBadge? boolean
---@field badgeZone? TextZone
---@field badgeX? number
---@field badgeY? number
---@field iconAlpha? number
---@field textAlpha? number
---@field textColor? RGBA
---@field spacing? number
---@field layoutDirection? LayoutDirection nil follows the main frame
---@field iconsPerRow? IconsPerRow nil follows the main frame
---@field wrapDirection? WrapDirection nil follows the main frame
---@field lineSpacing? number Extra space between wrapped lines. nil follows the main frame
---@field iconZoom? number
---@field borderSize? number
---@field showExpirationGlow? boolean
---@field showMissingGlow? boolean
---@field expirationThreshold? number
---@field glowType? number
---@field glowColor? RGBA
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
---@field missingGlowColor? RGBA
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
---@field contentVisibility? ContentVisibility The leaves that differ from All categories
---@field showDescriptionTooltips? boolean Loadout ignores it
---@field priority? number
---@field subIconSide? IconSide The side where a row of alternatives opens

---@class RaidCategorySetting: CategorySetting
---@field captionContent CaptionContent

---@class ConsumableCategorySetting: CategorySetting
---@field showQualityIcon boolean The crafted quality tier icon of an item

---A new category needs a field here and a member of the CategoryName alias in Core.lua.
---@class AllCategorySettings
---@field main CategorySetting
---@field raid RaidCategorySetting
---@field presence CategorySetting
---@field targeted CategorySetting
---@field self CategorySetting
---@field pet CategorySetting
---@field consumable ConsumableCategorySetting
---@field utility CategorySetting
---@field custom CategorySetting
---@field loadout CategorySetting

---@class IconContainer: Frame
---@field wrapExtra number How far the lines after the first reach past it on the cross axis

---@class CategoryFrame: IconContainer
---@field category CategoryName

---@class DetachedIconEntry
---@field position {x: number, y: number}

---@alias DetachedIcons table<string, DetachedIconEntry>

---@class BuffFrame: Frame
---@field key string
---@field _br_visibility_hooked? boolean
---@field spellIDs SpellID
---@field displayName string
---@field buffDef table
---@field icon Texture
---@field border Texture
---@field count FontString
---@field stackCount FontString
---@field caption? FontString
---@field statLabel? FontString Item details: the stat label
---@field badgeLabel? FontString The colored quality letter
---@field qualityIcon? Texture
---@field subQualityIcon? Texture The quality icon of a plain sub-icon
---@field subBadgeLabel? FontString The quality letter of a plain sub-icon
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
---@field _br_subIcon? boolean             -- A plain sub-icon of test mode or the preview, not a layout frame
---@field _br_pet_label_key? string        -- Cache key for pet label updates
---@field _br_count_word? boolean        -- The count text holds a word, like NO PET, so the status word label owns it
---@field _br_textInsetRatio? number      -- Share of the icon size that keeps inside text off the frame art
---@field _br_borderInset? number        -- Border width inside the frame edge, 0 without a native border
---@field _br_artBorder? number          -- Border width from the settings, for sizes that scale with the art
---@field _br_sample? boolean           -- A preview icon, which draws plain rows
---@field _br_labelsAbove? number        -- Height of the labels that stack above the icon
---@field _br_labelsBelow? number        -- Height of the labels that stack below the icon
---@field _br_rowOpen? true              -- A sub-icon row of the frame is open and covers the texts on its side
---@field _br_pet_name_text? FontString    -- Pet name label below icon
---@field _br_pet_family_text? FontString  -- Pet spec label below name
---@field _br_pet_extra_text? FontString   -- Spirit Beast label below spec
---@field _cachedItems? table|false
---@field _sameSpellItems? table
---@field countdown? Cooldown
---@field countdownTextHost? Frame Keeps the texts above countdown
---@field iconFrameArt? Texture
---@field iconMask? MaskTexture
---@field itemCooldown? Cooldown
---@field _br_rowItems? table[]
---@field _br_rowStart? number
---@field _br_rowKind? RowKind
---@field _br_rowDirty? boolean
---@field _br_rowCount? number
---@field _br_rowHasChoices? boolean
---@field _br_hoverCatcher? Frame
---@field _br_resolvedCountdown? boolean
---@field _br_masked? boolean
---@field loadoutHighlight? Texture

local floor, max, min = math.floor, math.max, math.min
local format = string.format
local random = math.random
local tinsert, tsort, tconcat = table.insert, table.sort, table.concat

local L = BR.L
local GameContext = BR.GameContext
local OverlayTextOf = BR.OverlayTextOf

local DEFAULT_BORDER_SIZE = BR.DEFAULT_BORDER_SIZE
local DEFAULT_ICON_ZOOM = BR.DEFAULT_ICON_ZOOM
local TEXCOORD_INSET = BR.TEXCOORD_INSET
local GetAspectCropInsets = BR.GetAspectCropInsets

local DisplayFonts = BR.DisplayFonts
local Pixels = BR.Pixels
local ICON_TEXTS = BR.TextAnchors.ICON_TEXTS
local TextPositions = BR.TextPositions
local LABELS = TextPositions.LABELS
local SetRowCover = BR.TextAnchors.SetRowCover
local AnchorLabels = BR.TextAnchors.AnchorLabels
local CountLabel = BR.TextAnchors.CountLabel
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

local IsBuffEnabled = BR.Config.IsBuffEnabled
local IsVerticalDirection = BR.Config.IsVerticalDirection

local defaults = BR.defaults

local mainFrame ---@type IconContainer
---@type table<string, BuffFrame>
local buffFrames = {}
-- Per-category index over buffFrames (category -> key -> frame). Per-category
-- consumers run on every display cycle and must not rescan the full frame table.
local buffFramesByCategory = {}
local testMode = false

---@class TestModeData
---@field fakeTotal number Total group size for fake counts
---@field fakeRemaining number Fake time remaining for expiration glow test
---@field fakeMissing table<number, number> Fake missing counts per raid buff index

---@type TestModeData?
local testModeData = nil
---@type table<string, ReminderEntry>
local testEntries = {}
---@type table<CategoryName, VisibleEntryList>
local testVisibleByCategory = {}
local playerClass = GameContext.PLAYER_CLASS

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

---Build the effective settings table for a category. "main" reads the global defaults.
---@param category string
---@return table A table with all effective settings for this category
local function BuildCategorySettings(category)
    local GetSetting = BR.Config.GetCategorySetting
    local catSettings = BR.profile.categorySettings[category]

    local result = {}
    result.position = catSettings.position
    result.split = catSettings and catSettings.split or false

    local iconSize = GetSetting(category, "iconSize")
    result.iconSize = iconSize
    result.iconWidth = not GetSetting(category, "squareIcon") and GetSetting(category, "iconWidth") or iconSize
    result.iconAlpha = GetSetting(category, "iconAlpha")
    result.textAlpha = GetSetting(category, "textAlpha")
    result.textColor = GetSetting(category, "textColor")
    result.spacing = GetSetting(category, "spacing")
    result.iconZoom = GetSetting(category, "iconZoom")
    result.borderSize = GetSetting(category, "borderSize")
    local GetFrameLayoutSetting = BR.Config.GetFrameLayoutSetting
    result.growDirection = GetFrameLayoutSetting(category, "layoutDirection")
    result.iconsPerRow = GetFrameLayoutSetting(category, "iconsPerRow")
    result.wrapDirection = GetFrameLayoutSetting(category, "wrapDirection")
    result.lineSpacing = GetFrameLayoutSetting(category, "lineSpacing")

    local labels = {} ---@type table<IconLabel, LabelStyle>
    for _, label in ipairs(LABELS) do
        local zone, x, y = TextPositions.Get(category, label)
        labels[label] = {
            zone = zone,
            x = x,
            y = y,
            size = TextPositions.Size(category, label),
            shown = TextPositions.IsShown(category, label),
        }
    end
    result.labels = labels
    result.shownCaption = TextPositions.ShownCaption(category)
    result.showQualityIcon = category == "consumable" and BR.profile.categorySettings.consumable.showQualityIcon
    result.subIconSide = catSettings.subIconSide

    result.expiringGlowOn = GetSetting(category, "showExpirationGlow")
    result.missingGlowOn = GetSetting(category, "showMissingGlow")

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

---The category whose settings style a frame.
---@param frame BuffFrame
---@return string
local function GetStyleCategory(frame)
    return frame.buffCategory or "main"
end

---The font size in screen pixels of the count text of a frame: the size of the label of its
---current text, from its style category.
---@param frame BuffFrame
---@return number?
local function CountFontSize(frame)
    return GetCategorySettings(GetStyleCategory(frame)).labels[CountLabel(frame)].size
end

---Apply the size of a label to its text. A label with no size keeps the font, because its category
---never shows the text.
---@param text FontString
---@param size number?
local function ApplyLabelFont(text, size)
    if size then
        ApplyFont(text, size)
    end
end

---Write the count overlay text and its font size in one step. A word and a count belong to
---different labels. The frame records which one, so StyleIconFrame can re-apply the size
---without a read of the current text.
---@param frame BuffFrame
---@param text string
---@param word boolean The text is a word, like NO PET
local function SetCountText(frame, text, word)
    frame._br_count_word = word
    ApplyLabelFont(frame.count, CountFontSize(frame))
    frame.count:SetText(text)
end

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

---@param def BuffDef
---@return number? textureID
local function ResolveDefTexture(def)
    if def.icons and def.icons.byRole then
        return ResolveRoleTexture(def)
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
    return ResolveDefTexture(def)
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
    BR.CallbackRegistry:TriggerEvent("RenderRequested", false)
end

local UpdateDisplay, RenderPublished, ToggleTestMode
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

---@alias IconStyleLock
---| "noArt" # The client has no action-button art
---| "masque" # Masque skins the icons

---What keeps the icon style fixed, absent when the user can pick it.
---@return IconStyleLock?
local function IconStyleLock()
    if not BLIZZARD_ICON_ART.available then
        return "noArt"
    end
    if BR.Masque.IsActive() then
        return "masque"
    end
    return nil
end

---True when the icons draw the action-button frame and mask. Masque always wins.
local function UsesBlizzardIconStyle()
    return IconStyleLock() == nil and BR.profile.defaults.iconStyle == "blizzard"
end

-- Glow settings, filled once per render cycle.
local expiringGlowCache = {} ---@type table<string, table>
local missingGlowCache = {} ---@type table<string, table>

---Wipe the per-cycle memos of the category settings and the glow settings.
local function WipeStyleCaches()
    wipe(categorySettingsCache)
    wipe(expiringGlowCache)
    wipe(missingGlowCache)
end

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
    local typeIndex, color = BR.Glow.ResolveLook(function(key)
        return GetSetting(category, key)
    end, prefix)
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

---@param entry ReminderEntry
---@return GlowKind
local function GlowKindOf(entry)
    return entry.glowKindOverride or (entry.displayType == "expiring" and "expiring" or "missing")
end

---Whether the glow of a shown entry is on.
---@param entry ReminderEntry
---@return boolean
local function IsGlowOn(entry)
    local settings = GetCategorySettings(entry.category)
    if GlowKindOf(entry) == "expiring" then
        return settings.expiringGlowOn
    end
    return settings.missingGlowOn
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
    if frame.subQualityIcon then
        frame.subQualityIcon:Hide()
    end
    if frame.subBadgeLabel then
        frame.subBadgeLabel:Hide()
    end
end

---Show a frame with overlay text styling
---@param frame BuffFrame
---@param overlayText? string
---@param shouldGlow? boolean
---@param cachedGlow? {typeIndex: number, color: RGBA, size: number}
---@return boolean visible Always true, so anyVisible can chain the result
local function ShowTextFrame(frame, overlayText, shouldGlow, cachedGlow)
    frame.stackCount:Hide()
    ClearConsumableOverlays(frame)
    if overlayText then
        SetCountText(frame, overlayText, true)
        frame.count:Show()
    else
        frame.count:Hide()
    end
    frame:Show()
    SetExpirationGlow(frame, shouldGlow or false, cachedGlow)
    return true
end

---The width of the caption of a category. 0 leaves the text its own width. A name caption
---reaches a quarter of the gap on each side, so it never overlaps the caption of the next icon.
---@param settings table The settings of the category
---@return number
local function CaptionWidth(settings)
    if settings.shownCaption == "name" then
        return settings.iconWidth + settings.spacing / 2
    end
    return 0
end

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

local ContainerAnchor, AnchorContainer, PositionFrames
do
    ---The edge of a container that holds the first line, and the sign of the offsets that point
    ---from it into the container.
    ---@param direction LayoutDirection
    ---@param wrapDirection WrapDirection
    ---@return FramePoint edge
    ---@return number sign
    local function FirstLineEdge(direction, wrapDirection)
        local backward = wrapDirection == "backward"
        if IsVerticalDirection(direction) then
            if backward then
                return "RIGHT", -1
            end
            return "LEFT", 1
        end
        if backward then
            return "BOTTOM", 1
        end
        return "TOP", -1
    end

    local OPPOSITE_EDGE = { LEFT = "RIGHT", RIGHT = "LEFT", TOP = "BOTTOM", BOTTOM = "TOP" }

    ---The offset of a container anchor that keeps the first line where a single line would sit.
    ---@param point FramePoint The anchor point of the container
    ---@param direction LayoutDirection
    ---@param wrapDirection WrapDirection
    ---@param extra number
    ---@return number x
    ---@return number y
    local function WrapShift(point, direction, wrapDirection, extra)
        local edge, sign = FirstLineEdge(direction, wrapDirection)
        -- A point on the first line edge stays. A point on the far edge moves by all of the extra room.
        local share = point:find(edge) and 0 or point:find(OPPOSITE_EDGE[edge]) and 1 or 0.5
        if edge == "LEFT" or edge == "RIGHT" then
            return sign * share * extra, 0
        end
        return 0, sign * share * extra
    end

    ---The anchor of the container of a category key. The growth direction picks the point of the
    ---container, so the first icon stays at the saved position.
    ---@param catKey string "main" or a category
    ---@return FramePoint point
    ---@return Frame? anchorFrame nil anchors to the screen center
    ---@return FramePoint? anchorPoint
    function ContainerAnchor(catKey)
        local direction = GetCategorySettings(catKey).growDirection
        local point = DIRECTION_ANCHORS[direction]
        local extFrame, extPoint = ResolveAnchorParent(catKey)
        if extFrame then
            local byDirection = EXT_DIRECTION_ANCHORS[extPoint]
            return byDirection and byDirection[direction] or point, extFrame, extPoint
        end
        return point
    end

    ---Anchor a container at a saved position, on its anchor frame or else on the screen center.
    ---@param container IconContainer
    ---@param catKey string "main" or a category
    ---@param x number
    ---@param y number
    function AnchorContainer(container, catKey, x, y)
        local settings = GetCategorySettings(catKey)
        local point, extFrame, extPoint = ContainerAnchor(catKey)
        local shiftX, shiftY = WrapShift(point, settings.growDirection, settings.wrapDirection, container.wrapExtra)
        container:ClearAllPoints()
        if extFrame then
            local roundX, roundY = Pixels.Round(shiftX, container), Pixels.Round(shiftY, container)
            container:SetPoint(point, extFrame, extPoint, x + roundX, y + roundY)
        else
            -- Pixels.SetPoint snaps the sum. A shift rounded first can land a pixel off on a centered axis.
            Pixels.SetPoint(container, point, x + shiftX, y + shiftY)
        end
    end

    ---The offset of a centered inner length from the low end of an outer length, on the pixel grid.
    ---@param outer number
    ---@param inner number
    ---@param frame Frame Frame whose effective scale applies
    ---@return number
    local function CenteredStart(outer, inner, frame)
        return (outer - inner) / 2 + Pixels.CenterOffset(outer, inner, frame)
    end

    ---@class LayoutLine
    ---@field first integer Index of the first frame
    ---@field last integer Index of the last frame
    ---@field length number Main axis length
    ---@field crossSize number Cross axis size of the largest frame
    ---@field spacing number The largest spacing of its frames
    ---@field above number The tallest labels above its frames, on a horizontal frame
    ---@field below number The tallest labels below its frames, on a horizontal frame
    ---@field gap? number The cross axis gap to the next line

    ---Size frames from the settings of their category, size the container to fit them, and place
    ---them along the growth direction of a layout category. A line holds at most the icons per row
    ---of that category, and each next line stacks past it in the wrap direction. A frame smaller
    ---than the largest of its line centers on the cross axis.
    ---@param container Frame
    ---@param frames BuffFrame[]
    ---@param layoutCategory string "main" or a split category
    ---@return number extra How far the lines after the first reach past it on the cross axis
    function PositionFrames(container, frames, layoutCategory)
        local count = #frames
        if count == 0 then
            return 0
        end
        local layout = GetCategorySettings(layoutCategory)
        local direction = layout.growDirection
        local isVertical = IsVerticalDirection(direction)
        local perLine = layout.iconsPerRow == "off" and count or layout.iconsPerRow
        local mains, crosses, spacings = {}, {}, {}
        local maxMain, maxCross = 0, 0
        for i, frame in ipairs(frames) do
            local settings = GetCategorySettings(GetStyleCategory(frame))
            local height = Pixels.Snap(settings.iconSize, container)
            local width = Pixels.Snap(settings.iconWidth, container)
            frame:SetSize(width, height)
            mains[i] = isVertical and height or width
            crosses[i] = isVertical and width or height
            spacings[i] = Pixels.Snap(settings.spacing, container, true)
            maxMain = max(maxMain, mains[i])
            maxCross = max(maxCross, crosses[i])
        end

        local backward = layout.wrapDirection == "backward"
        local lineSpacing = Pixels.Snap(layout.lineSpacing, container, true)
        local lines = {} ---@type LayoutLine[]
        local longestLine, totalCross = 0, 0
        for first = 1, count, perLine do
            local line = {
                first = first,
                last = min(first + perLine - 1, count),
                length = 0,
                crossSize = 0,
                spacing = spacings[first],
                above = 0,
                below = 0,
            }
            for i = first, line.last do
                line.length = line.length + mains[i]
                if i < line.last then
                    line.length = line.length + max(spacings[i], spacings[i + 1])
                end
                line.crossSize = max(line.crossSize, crosses[i])
                line.spacing = max(line.spacing, spacings[i])
                if not isVertical then
                    local frame = frames[i]
                    line.above = max(line.above, Pixels.Snap(frame._br_labelsAbove or 0, container))
                    line.below = max(line.below, Pixels.Snap(frame._br_labelsBelow or 0, container))
                end
            end
            local previous = lines[#lines]
            if previous then
                -- The labels that hang between two rows take room of the gap.
                local labels = backward and previous.above + line.below or previous.below + line.above
                previous.gap = max(previous.spacing, line.spacing) + labels + lineSpacing
                totalCross = totalCross + previous.gap
            end
            totalCross = totalCross + line.crossSize
            longestLine = max(longestLine, line.length)
            lines[#lines + 1] = line
        end
        local mainLength, crossLength = max(longestLine, maxMain), max(totalCross, maxCross)
        if isVertical then
            container:SetSize(crossLength, mainLength)
        else
            container:SetSize(mainLength, crossLength)
        end

        local edge, sign = FirstLineEdge(direction, layout.wrapDirection)
        local mainEdge, mainSign
        if isVertical then
            mainEdge, mainSign = direction == "UP" and "BOTTOM" or "TOP", direction == "UP" and 1 or -1
        else
            mainEdge, mainSign = direction == "LEFT" and "RIGHT" or "LEFT", direction == "LEFT" and -1 or 1
        end
        local point = isVertical and mainEdge .. edge or edge .. mainEdge
        local lineStart = 0
        for _, line in ipairs(lines) do
            local cursor = direction == "CENTER" and CenteredStart(longestLine, line.length, container) or 0
            for i = line.first, line.last do
                -- Both edges center from the low end, so an odd size difference rounds to one side.
                local fromLow = CenteredStart(line.crossSize, crosses[i], container)
                local fromEdge = sign > 0 and fromLow or line.crossSize - crosses[i] - fromLow
                local crossOffset = sign * (lineStart + fromEdge)
                local mainOffset = mainSign * cursor
                local frame = frames[i]
                frame:ClearAllPoints()
                if isVertical then
                    frame:SetPoint(point, container, point, crossOffset, mainOffset)
                else
                    frame:SetPoint(point, container, point, mainOffset, crossOffset)
                end
                if i < line.last then
                    cursor = cursor + mains[i] + max(spacings[i], spacings[i + 1])
                end
            end
            if line.gap then
                lineStart = lineStart + line.crossSize + line.gap
            end
        end
        return max(0, crossLength - lines[1].crossSize)
    end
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
    local pos = GetCategorySettings(category).position
    local frame = CreateFrame("Frame", "BuffReminders_Category_" .. category, UIParent) --[[@as CategoryFrame]]
    frame:SetSize(200, 50)
    frame.wrapExtra = 0
    AnchorContainer(frame, category, pos.x, pos.y)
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
    local catSettings = GetCategorySettings(GetStyleCategory(frame))
    local width = catSettings.iconWidth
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
---no bling. Safe to call every render pass.
---@param cd table The Cooldown frame
---@param artFrame table The frame that holds the art
function BLIZZARD_ICON_ART.StyleItemCooldown(cd, artFrame)
    local actionLook = artFrame._br_masked == true
    if cd._br_actionLook == actionLook then
        return
    end
    cd._br_actionLook = actionLook
    cd:SetDrawEdge(false)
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
    local iconHeight = catSettings.iconSize
    local iconWidth = catSettings.iconWidth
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

---@param frame BuffFrame
local function StyleCountdownText(frame)
    if not frame.countdown then
        return
    end
    BR.CountdownText.Style(frame.countdown, GetCategorySettings(GetStyleCategory(frame)))
end

---Paint every text of an icon frame in the text color and alpha of its style category.
---@param frame BuffFrame
local function PaintIconTexts(frame)
    local catSettings = GetCategorySettings(GetStyleCategory(frame))
    local color, alpha = catSettings.textColor, catSettings.textAlpha
    for _, entry in ipairs(ICON_TEXTS) do
        local text = frame[entry.field]
        if text then
            text:SetTextColor(color[1], color[2], color[3], alpha)
        end
    end
end

---Apply the look of the style category to an icon frame: size, border, zoom, text fonts,
---text anchors, text color and alpha. Safe to call on every style refresh.
---@param frame BuffFrame
local function StyleIconFrame(frame)
    local catSettings = GetCategorySettings(GetStyleCategory(frame))
    frame:SetSize(catSettings.iconWidth, catSettings.iconSize)
    -- Before the text anchors: the icon style sets their inset.
    UpdateIconStyling(frame, catSettings)
    -- The size key of the current text, so that a "NO X" label keeps the label size.
    local labels = catSettings.labels
    ApplyLabelFont(frame.count, CountFontSize(frame))
    ApplyLabelFont(frame.stackCount, labels.stackCount.size)
    if frame.statLabel then
        ApplyLabelFont(frame.statLabel, labels.itemDetails.size)
    end
    if frame.badgeLabel then
        ApplyLabelFont(frame.badgeLabel, labels.badge.size)
    end
    if frame.caption then
        ApplyFont(frame.caption, labels.caption.size)
        frame.caption:SetWidth(CaptionWidth(catSettings))
    end
    StyleCountdownText(frame)
    AnchorLabels(frame, catSettings.labels)
    PaintIconTexts(frame)
    frame:SetAlpha(catSettings.iconAlpha)
end

---Create a hidden icon frame with the textures and texts of a reminder icon, styled for its category.
---The frame takes no mouse input.
---@param parent Frame
---@param name? string
---@param category CategoryName
---@return BuffFrame
local function CreateIconFrame(parent, name, category)
    local frame = CreateFrame("Frame", name, parent) --[[@as BuffFrame]]
    frame.buffCategory = category
    CreateIconTextures(frame, nil)
    -- Masque skins the frame at its size when it adds it.
    local catSettings = GetCategorySettings(GetStyleCategory(frame))
    frame:SetSize(catSettings.iconWidth, catSettings.iconSize)
    -- Skins such as Caith style the Normal texture.
    if masqueGroup then
        masqueGroup:AddButton(frame, {
            Icon = frame.icon,
            Normal = frame.border,
        })
    end
    frame.count = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
    frame.stackCount = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    frame.stackCount:Hide()
    StyleIconFrame(frame)
    frame:EnableMouse(false)
    frame:Hide()
    return frame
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
    local frame = CreateIconFrame(parent, "BuffReminders_" .. buff.key, category)
    frame.key = buff.key
    frame.spellIDs = buff.spellID
    frame.displayName = buff.name
    frame.buffDef = buff
    local texture = ResolveFrameTexture(frame)
    if texture then
        frame.icon:SetTexture(texture)
    end

    -- The "BUFF!" caption shows for the class that provides a raid buff.
    frame.isPlayerBuff = (playerClass == buff.class)

    PaintIconTexts(frame)
    ApplyBuffFrameMouse(frame, category)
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

    extra = CreateIconFrame(frame:GetParent() --[[@as Frame]], nil, frame.buffCategory)
    extra.isExtraFrame = true
    extra.mainFrame = frame
    extra.key = frame.key .. "_extra_" .. index
    extra.count:Hide()

    frame.extraFrames[index] = extra
    return extra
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

---Build a signature string from a list of frames: the buff key of each, and the snapped reach
---of its labels, which sets the gap between wrapped rows.
---@param frames table[]
---@return string
local function BuildLayoutSignature(frames)
    if #frames == 0 then
        return ""
    end
    local keys = {}
    for i, frame in ipairs(frames) do
        local key = (frame.buffDef and frame.buffDef.key) or frame.key or ""
        local above = Pixels.Snap(frame._br_labelsAbove or 0, frame)
        local below = Pixels.Snap(frame._br_labelsBelow or 0, frame)
        if above > 0 or below > 0 then
            key = key .. ":" .. above .. ":" .. below
        end
        keys[i] = key
    end
    return tconcat(keys, ",")
end

local function PositionMainContainer(mainFrameBuffs)
    if #mainFrameBuffs > 0 then
        local sig = BuildLayoutSignature(mainFrameBuffs)
        if sig == lastMainSignature then
            return
        end
        lastMainSignature = sig

        mainFrame.wrapExtra = PositionFrames(mainFrame, mainFrameBuffs, "main")
        local pos = GetCategorySettings("main").position
        AnchorContainer(mainFrame, "main", pos.x, pos.y)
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

        catFrame.wrapExtra = PositionFrames(catFrame, frames, category)
        local pos = GetCategorySettings(category).position
        AnchorContainer(catFrame, category, pos.x, pos.y)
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

    local effectiveCat = GetStyleCategory(frame)
    local catSettings = GetCategorySettings(effectiveCat)
    local iconSize = Pixels.Snap(catSettings.iconSize, container)
    local iconWidth = Pixels.Snap(catSettings.iconWidth, container)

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

---The warning lead of a sample buff that lasts 60 minutes, for the fake expiring icons.
---@param category CategoryName
---@return number lead Seconds. 0 when the category never warns
local function SampleExpiringLead(category)
    local threshold = BR.Config.GetCategorySetting(category, "expirationThreshold")
    local share = BR.profile.defaults.expirationShare / 100
    return BR.Auras.Lead.Of(3600, threshold * 60, nil, share) or 0
end

---Whether a sample of the buff can show the expiration countdown.
---@param category CategoryName
---@param def BuffDef
---@return boolean
local function SampleCanExpire(category, def)
    -- Pet data sets no expiryWarning, because a pet never expires.
    return category ~= "pet" and def.expiryWarning ~= "never" and TextPositions.HasLabel(category, "timer")
end

---Fill the fake entry of a sample buff: its text, and the icon and the label of a loadout rule.
---@param entry ReminderEntry Its category is set
---@param def BuffDef
---@param expiresAt? number Shows the expiration countdown, if the buff can expire
---@return boolean expiring
local function FillSampleEntry(entry, def, expiresAt)
    local category = entry.category
    entry.overlayText = OverlayTextOf(def)
    -- A loadout rule has no saved icon.
    if category == "loadout" then
        entry.dynamicIcon = BR.Loadouts.GetRuleIcon(def --[[@as LoadoutRule]])
        entry.subLabel = def.name
    end
    if expiresAt and SampleCanExpire(category, def) then
        entry.displayType = "expiring"
        entry.expiresAt = expiresAt
        return true
    end
    entry.displayType = "text"
    return false
end

---Build the fake entries of test mode in Display tables, so that the engine state stays real.
---@return table<CategoryName, VisibleEntryList>
local function GenerateTestEntries()
    assert(testModeData, "GenerateTestEntries called with nil testModeData")

    for _, entry in pairs(testEntries) do
        entry.visible = false
        entry.countText = nil
        entry.overlayText = nil
        entry.countdownIcon = nil
        entry.countdownExpirationTime = nil
        entry.countdownDuration = nil
        entry.expiresAt = nil
        entry.progressText = nil
        entry.petActions = nil
        entry.dynamicIcon = nil
        entry.subLabel = nil
    end

    local raidIndex = 1

    for _, category in ipairs(CATEGORIES) do
        local testLead = SampleExpiringLead(category)
        local testRemaining = min(testModeData.fakeRemaining, testLead)
        local expiringShown = false

        for i, buff in ipairs(BUFF_TABLES[category]) do
            local settingKey = buff.groupId or buff.key
            if IsBuffEnabled(settingKey) then
                local entry = testEntries[buff.key]
                if not entry then
                    entry = {
                        key = buff.key,
                        category = category,
                        sortOrder = i,
                        visible = false,
                        displayType = "text",
                    }
                    testEntries[buff.key] = entry
                end
                entry.category = category
                entry.sortOrder = i
                entry.visible = true

                if category == "raid" then
                    if testLead > 0 and not expiringShown then
                        entry.displayType = "expiring"
                        entry.expiresAt = GetTime() + testRemaining
                        expiringShown = true
                    else
                        entry.displayType = "count"
                        entry.countText = BR.GroupCountText(
                            testModeData.fakeMissing[raidIndex],
                            testModeData.fakeTotal,
                            BR.profile.showMissingCountOnly
                        )
                    end
                    raidIndex = raidIndex + 1
                elseif category == "pet" then
                    FillSampleEntry(entry, buff, nil)
                    if BR.IsMissingPetReminder(buff) and BR.PetHelpers then
                        local actions = BR.PetHelpers.GetPetActions(playerClass)
                        if actions and #actions > 0 then
                            entry.petActions = actions
                        end
                    end
                else
                    -- The first buff that can expire previews the expiration countdown.
                    local expiresAt = testLead > 0 and not expiringShown and GetTime() + testRemaining or nil
                    if FillSampleEntry(entry, buff, expiresAt) then
                        expiringShown = true
                    end
                end
            end
        end
    end

    for _, list in pairs(testVisibleByCategory) do
        wipe(list)
    end
    for _, entry in pairs(testEntries) do
        if entry.visible then
            local cat = entry.category
            if not testVisibleByCategory[cat] then
                testVisibleByCategory[cat] = {}
            end
            tinsert(testVisibleByCategory[cat], entry)
        end
    end

    for _, list in pairs(testVisibleByCategory) do
        local sorted = true
        for j = 2, #list do
            if list[j].sortOrder < list[j - 1].sortOrder then
                sorted = false
                break
            end
        end
        list._sorted = sorted
    end
    return testVisibleByCategory
end

-- Returns true when test mode is on after the toggle.
ToggleTestMode = function()
    if testMode then
        testMode = false
        testModeData = nil
        wipe(testEntries)
        wipe(testVisibleByCategory)
        -- The wipe of previouslyVisibleKeys below stops the real render from hiding the test frames.
        for _, frame in pairs(buffFrames) do
            SetExpirationGlow(frame, false)
            SetRowCover(frame, false)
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
        return false
    else
        -- Seed the fake values before testMode turns true. If the seed throws, testMode stays
        -- false, and no render calls GenerateTestEntries with nil testModeData.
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

---Show a text of an item label on a frame, or hide it when the label is off or has no text.
---The text is created on first use.
---@param frame BuffFrame
---@param field "statLabel"|"badgeLabel"
---@param style LabelStyle
---@param text string?
local function ApplyItemText(frame, field, style, text)
    local fontString = frame[field]
    if style.shown and text then
        if not fontString then
            fontString = frame:CreateFontString(nil, "OVERLAY")
            frame[field] = fontString
            ApplyLabelFont(fontString, style.size)
            PaintIconTexts(frame)
        end
        fontString:SetText(text)
        fontString:Show()
    elseif fontString then
        fontString:Hide()
    end
end

---Apply the item labels to a frame: the stat label, the quality letter in its color, and the
---quality icon.
---@param frame BuffFrame
---@param item table Bucket item with .statLabel, .badge, and .qualityAtlas fields
---@param iconSize number? Icon art width for the overlay sizes. Nil reads it from the frame.
local function ApplyConsumableOverlays(frame, item, iconSize)
    local settings = GetCategorySettings(GetStyleCategory(frame))
    local labels = settings.labels
    ApplyItemText(frame, "statLabel", labels.itemDetails, item.statLabel)
    local color = item.badge and BR.ConsumableData.badgeColors[item.badge]
    ApplyItemText(frame, "badgeLabel", labels.badge, color and BR.ColorCode(color) .. item.badge .. "|r")
    -- The crafted quality tier, in the bottom-left corner.
    if settings.showQualityIcon and item.qualityAtlas then
        if not frame.qualityIcon then
            local holder = CreateFrame("Frame", nil, frame)
            holder:SetAllPoints()
            holder:SetFrameLevel(frame:GetFrameLevel() + 10)
            frame.qualityIcon = holder:CreateTexture(nil, "OVERLAY", nil, 7)
        end
        BR.SubIcons.PlaceQualityIcon(
            frame.qualityIcon,
            frame,
            iconSize or ArtSize(frame),
            14,
            frame._br_borderInset or 0
        )
        frame.qualityIcon:SetAtlas(item.qualityAtlas)
        frame.qualityIcon:Show()
    elseif frame.qualityIcon then
        frame.qualityIcon:Hide()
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

---Countdown toward endTime. The engine draws the number, and a duration adds a sweep that
---fills toward the end. A nil endTime clears it.
---@param frame BuffFrame
---@param endTime? number
---@param duration? number
local function ApplyCountdown(frame, endTime, duration)
    local widget = frame.countdown
    if not endTime then
        if widget then
            widget:Clear()
        end
        return
    end
    if not widget then
        widget = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate") --[[@as Cooldown]]
        widget:SetDrawBling(false)
        widget:SetDrawEdge(false)
        widget.noCooldownCount = true
        widget:EnableMouse(false)
        -- The sweep is a child frame, so it draws over every region of the icon.
        -- The texts go on a carrier above it.
        local textHost = CreateFrame("Frame", nil, frame)
        textHost:SetAllPoints()
        textHost:EnableMouse(false)
        ---@diagnostic disable-next-line: undefined-field
        frame.count:SetParent(textHost)
        ---@diagnostic disable-next-line: undefined-field
        frame.stackCount:SetParent(textHost)
        frame.countdown = widget
        frame.countdownTextHost = textHost
        StyleCountdownText(frame)
    end
    frame.countdownTextHost:SetFrameLevel(widget:GetFrameLevel() + 2)
    BLIZZARD_ICON_ART.AnchorCooldown(widget, frame.icon, frame)
    widget:SetDrawSwipe(duration ~= nil)
    duration = duration or max(endTime - GetTime(), 0)
    widget:SetCooldown(endTime - duration, duration)
end

---Hide the count text, the status word and the stack count where the category turns them off,
---then anchor the labels. Call after the texts are set.
---@param frame BuffFrame
local function ApplyLabels(frame)
    local settings = GetCategorySettings(GetStyleCategory(frame))
    if CountLabel(frame) == "statusWord" then
        if not settings.labels.statusWord.shown then
            frame.count:Hide()
        end
    elseif not settings.labels.count.shown then
        frame.count:Hide()
    end
    if not settings.labels.stackCount.shown then
        frame.stackCount:Hide()
    end
    AnchorLabels(frame, settings.labels)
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

-- Bag items for a consumable frame, memoized for the render cycle. false records an empty result.
-- A preview sample holds its sample items in the memo.
---@param frame BuffFrame
---@return table[]|false|nil items nil when the frame shows no bag items
local function GetCachedItems(frame)
    local items = frame._cachedItems
    if items == nil and BUFF_KEY_TO_CATEGORY[frame.key] then
        items = BR.ClickActions.GetConsumableItems(frame.buffDef) or false
        frame._cachedItems = items
    end
    return items
end

-- items[1] followed by the other bag items that cast its use spell, in bag sort order.
-- The list is reused per frame.
---@param frame BuffFrame
---@param items table[]
---@return table[]
local function GetSameSpellItems(frame, items)
    local list = frame._sameSpellItems
    if not list then
        list = {}
        frame._sameSpellItems = list
    end
    wipe(list)
    local first = items[1]
    list[1] = first
    local spellID = first and first.useSpellID
    if spellID then
        for i = 2, #items do
            if items[i].useSpellID == spellID then
                list[#list + 1] = items[i]
            end
        end
    end
    return list
end

-- Drop the memo so the next read asks for the current click order.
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
        frame.stackCount:SetText(BR.SubIcons.FormatStackCount(items[1]))
        frame.stackCount:Show()
        ApplyConsumableOverlays(frame, items[1], mainSize)
        ApplyItemCooldown(frame, items[1])
        return "items"
    end
    RestoreFallbackIcon(frame)
    ApplyItemCooldown(frame, nil)
    local missingItems = BR.profile.defaults.missingItems
    if missingItems == "never" or (missingItems == "readyCheck" and not GameContext.IsInReadyCheck()) then
        return false
    end
    SetIconDesaturated(frame.icon, true)
    return "missing"
end

---Test mode and the preview icons draw plain sub-icons, with no secure row.
---@param frame BuffFrame
---@return boolean
local function IsPlainFrame(frame)
    return testMode or frame._br_sample == true
end

---The texture of the spell that a click on a raid buff with a choice row casts.
---@param frame BuffFrame
---@param entry ReminderEntry
---@return number? textureID nil where the click casts nothing or picks no spell
local function ClickCastTexture(frame, entry)
    local def = frame.buffDef
    -- PreClick cannot pick again in combat, so the icon claims no pick there.
    if
        InCombatLockdown()
        or IsPlainFrame(frame)
        or entry.noClick
        or frame.buffCategory ~= "raid"
        or not def.castOnMissing
        or not BR.ClickActions.RowOf(def)
        or not BR.Config.CanOpenRow("raid")
    then
        return nil
    end
    local spellID = BR.ClickActions.RaidPickCast(def)
    return spellID and GetBuffTexture(spellID) or nil
end

---@param frame BuffFrame
---@param entry ReminderEntry
local function ApplyEntryTexture(frame, entry)
    local texture = ClickCastTexture(frame, entry) or entry.dynamicIcon or ResolveFrameTexture(frame)
    if texture then
        frame.icon:SetTexture(texture)
    end
end

---The caption of a frame, or nil when its category shows none for it.
---@param frame BuffFrame
---@param entry ReminderEntry
---@return string?
local function CaptionText(frame, entry)
    local category = frame.buffCategory
    local settings = GetCategorySettings(GetStyleCategory(frame))
    local content = settings.shownCaption
    if content == "ownBuff" then
        local inGroup = IsPlainFrame(frame) or not GameContext.IsAlone()
        if frame.isPlayerBuff and inGroup then
            return L["Overlay.Buff"]
        end
    elseif content == "name" then
        -- UpdatePetLabels draws the caption of a pet frame.
        local name = entry.subLabel or frame.displayName
        if category ~= "pet" and name ~= "" then
            return name
        end
    end
    return nil
end

---@param frame BuffFrame
---@param entry ReminderEntry
local function ApplyCaption(frame, entry)
    local text = CaptionText(frame, entry)
    local caption = frame.caption
    if not text then
        if caption then
            caption:Hide()
        end
        return
    end
    if not caption then
        local settings = GetCategorySettings(GetStyleCategory(frame))
        caption = frame:CreateFontString(nil, "OVERLAY")
        caption:SetWordWrap(true)
        caption:SetJustifyH("CENTER")
        caption:SetWidth(CaptionWidth(settings))
        ApplyFont(caption, settings.labels.caption.size)
        frame.caption = caption
        PaintIconTexts(frame)
    end
    caption:SetText(text)
    caption:Show()
end

-- Returns false when the frame stays hidden, for example a consumable without bag items
-- that the missingItems choice hides.
local function RenderVisibleEntry(frame, entry)
    -- The paths below apply the overlays again.
    ClearConsumableOverlays(frame)
    ApplyCaption(frame, entry)

    frame.stackCount:Hide()

    -- These fields are a Reminders snapshot, so no flag can change in the middle of a cycle.
    local expTime = entry.countdownExpirationTime
    if expTime then
        SetIconDesaturated(frame.icon, false)
        local icon = entry.countdownIcon or entry.dynamicIcon
        if icon then
            frame.icon:SetTexture(icon)
        end
        frame.count:Hide()
        if entry.progressText then
            frame.stackCount:SetText(entry.progressText)
            frame.stackCount:Show()
        end
        ApplyCountdown(frame, expTime, entry.countdownDuration)
        frame:Show()
        SetExpirationGlow(frame, false)
        ApplyLabels(frame)
        return true
    end
    ApplyCountdown(frame, entry.expiresAt)

    local cachedGlow = entry.category and GetCachedGlowSettings(entry.category, GlowKindOf(entry)) or nil
    local shouldGlow = IsGlowOn(entry)

    -- The render owns the icon. The consumable and pet paths below paint over it.
    ApplyEntryTexture(frame, entry)

    if entry.displayType == "count" or entry.displayType == "expiring" then
        if frame.buffCategory == "consumable" then
            SetIconDesaturated(frame.icon, false)
        end
        if entry.expiresAt then
            frame.count:Hide()
        else
            SetCountText(frame, entry.countText or "", false)
            frame.count:Show()
        end
        frame:Show()
        SetExpirationGlow(frame, shouldGlow, cachedGlow)
        if entry.displayType == "expiring" then
            local items = GetCachedItems(frame)
            if items ~= nil then
                -- The icon must show the item the click uses. The bag sort puts the item
                -- behind the running aura first, so the icon and the aura agree when the
                -- player carries it. With no bag item, entry.dynamicIcon shows the running consumable.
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
        end
    else -- "text"
        if GetCachedItems(frame) ~= nil then
            local result = ResolveConsumableFrame(frame)
            if result == "items" then
                frame:Show()
                SetExpirationGlow(frame, shouldGlow, cachedGlow)
            elseif result == "missing" then
                ShowTextFrame(frame, entry.overlayText, shouldGlow, cachedGlow)
            else
                if testMode then
                    ShowTextFrame(frame, entry.overlayText, shouldGlow, cachedGlow)
                else
                    return false
                end
            end
        else
            ShowTextFrame(frame, entry.overlayText, shouldGlow, cachedGlow)
        end
    end

    if entry.stackText then
        frame.stackCount:SetText(entry.stackText)
        frame.stackCount:Show()
    end

    ApplyLabels(frame)
    return true
end

---Draw plain sub-icon frames on a frame in test mode or in the preview, which have no secure buttons.
---@param frame BuffFrame
---@param first number Index of the first extra frame to use
---@param count number
---@param fill fun(extra: BuffFrame, index: number) Sets the art of sub-icon index (1..count)
local function ShowPlainSubIcons(frame, first, count, fill)
    local size, spacing = BR.SubIcons.Metrics(ArtSize(frame))
    size, spacing = Pixels.Snap(size, frame), Pixels.Snap(spacing, frame)
    local side = GetCategorySettings(GetStyleCategory(frame)).subIconSide
    local width, height = frame:GetWidth(), frame:GetHeight()
    local hostInset = frame._br_borderInset or 0
    for i = 1, count do
        local extra = GetOrCreateExtraFrame(frame, first + i - 1)
        extra._br_subIcon = true
        extra:SetParent(frame)
        extra:SetSize(size, size)
        fill(extra, i)
        SetExpirationGlow(extra, false)
        extra:SetFrameLevel(frame:GetFrameLevel() + 4)
        local x, y = BR.SubIcons.Position(
            i - 1,
            count,
            side,
            hostInset,
            hostInset,
            width - 2 * hostInset,
            height - 2 * hostInset,
            size,
            spacing
        )
        x, y = Pixels.Round(x, frame), Pixels.Round(y, frame)
        extra:ClearAllPoints()
        extra:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, y)
        extra:Show()
    end
    SetRowCover(frame, count > 0)
end

---Fill a plain sub-icon with an icon and no text.
---@param extra BuffFrame
---@param texture number|string
local function FillIconOnly(extra, texture)
    extra.icon:SetTexture(texture)
    extra.count:Hide()
    extra.stackCount:Hide()
    ClearConsumableOverlays(extra)
    extra._br_pet_action = nil
end

---Fill a plain sub-icon with a bag item and the labels that the secure row draws.
---@param extra BuffFrame
---@param item BagItem
local function FillItemSubIcon(extra, item)
    extra.icon:SetTexture(item.icon)
    extra.count:Hide()
    ClearConsumableOverlays(extra)
    ApplyItemCooldown(extra, item)
    local settings = GetCategorySettings(GetStyleCategory(extra))
    local labels = settings.labels
    local showBadge = labels.badge.shown and BR.profile.defaults.consumableBadgeOnSubIcons == true
    local SubIcons = BR.SubIcons
    SubIcons.ApplyItemLabels(
        extra,
        extra.stackCount,
        item,
        extra:GetWidth(),
        SubIcons.TextInset(extra),
        labels,
        showBadge,
        settings.showQualityIcon
    )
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
    local plain = IsPlainFrame(frame)
    if plain then
        SetRowCover(frame, false)
    end

    -- Every variant fans out when the buff is fully gone. An expiring buff fans out
    -- only the other forms of the consumable it refreshes. A meal in progress keeps one icon.
    local expiring = entry.displayType == "expiring"
    if (entry.displayType ~= "text" and not expiring) or entry.countdownExpirationTime then
        BR.SecureButtons.SetItemRow(frame, nil)
        return
    end
    local items = GetCachedItems(frame)
    if items == nil or not frame:IsShown() then
        return
    end

    local displayMode = BR.profile.defaults.consumableDisplayMode
    if expiring and items then
        items = GetSameSpellItems(frame, items)
    end

    if BR.Config.ItemRowOpens("consumable") then
        if plain and items and #items > 1 then
            ShowPlainSubIcons(frame, 1, #items - 1, function(extra, i)
                FillItemSubIcon(extra, items[i + 1])
            end)
        elseif not plain then
            -- The main icon shows the first item.
            BR.SecureButtons.SetItemRow(frame, items, 2, "item")
        end
    else
        BR.SecureButtons.SetItemRow(frame, nil)
        if displayMode == "expanded" and items and #items > 1 then
            local cachedGlow = entry.category and GetCachedGlowSettings(entry.category, GlowKindOf(entry)) or nil
            local expandedSize = ArtSize(frame)
            local shouldGlow = IsGlowOn(entry)
            for i = 2, #items do
                local extra = GetOrCreateExtraFrame(frame, i - 1)
                extra._br_subIcon = nil
                extra._br_item = items[i] -- The click overlay uses the item this frame shows.
                extra:SetParent(parentFrame)
                extra:SetSize(frame:GetWidth(), frame:GetHeight())
                extra.icon:SetTexture(items[i].icon)
                extra.stackCount:SetText(BR.SubIcons.FormatStackCount(items[i]))
                ApplyItemCooldown(extra, items[i])
                extra.count:Hide()
                extra.stackCount:Show()
                extra:Show()
                SetExpirationGlow(extra, shouldGlow, cachedGlow)
                ClearConsumableOverlays(extra)
                ApplyConsumableOverlays(extra, items[i], expandedSize)
                ApplyLabels(extra)
                frameList[#frameList + 1] = extra
            end
        end
    end
end

---Show or hide the pet name lines of a frame: the caption of a pet. Safe to call every render pass.
---@param frame BuffFrame
---@param pet PetLabel?
local function UpdatePetLabels(frame, pet)
    local settings = GetCategorySettings(GetStyleCategory(frame))
    local classLabelsOff = playerClass and BR.profile.defaults.petLabelClasses[playerClass] == false
    if not pet or not settings.labels.caption.shown or classLabelsOff then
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

    -- The anchors step over the border inset, and ApplyFont reads the shared font and outline,
    -- so the cache key holds them. AnchorLabels places the name on each call.
    local size = settings.labels.caption.size
    local width = CaptionWidth(settings)
    local cacheKey = format(
        "%s:%s:%s:%d:%s:%s:%s:%s",
        pet.key,
        pet.label or "",
        pet.petFamily or "",
        size,
        tostring(width),
        tostring(frame._br_borderInset or 0),
        GetFontPath(),
        GetOutline()
    )
    if frame._br_pet_label_key ~= cacheKey then
        frame._br_pet_label_key = cacheKey

        if not frame._br_pet_name_text then
            frame._br_pet_name_text = frame:CreateFontString(nil, "OVERLAY")
            frame._br_pet_family_text = frame:CreateFontString(nil, "OVERLAY")
            frame._br_pet_extra_text = frame:CreateFontString(nil, "OVERLAY")
            frame._br_pet_name_text:SetWordWrap(false)
            frame._br_pet_family_text:SetWordWrap(false)
            frame._br_pet_extra_text:SetWordWrap(false)
            PaintIconTexts(frame)
        end

        local familySize = size * 0.85
        ApplyFont(frame._br_pet_name_text, size)
        frame._br_pet_name_text:SetWidth(width)
        frame._br_pet_name_text:SetText(pet.label or "")
        frame._br_pet_name_text:Show()

        local family = pet.petFamily
        if family and family ~= "" then
            ApplyFont(frame._br_pet_family_text, familySize)
            frame._br_pet_family_text:SetWidth(width)
            frame._br_pet_family_text:ClearAllPoints()
            frame._br_pet_family_text:SetPoint("TOP", frame._br_pet_name_text, "BOTTOM", 0, -1)
            frame._br_pet_family_text:SetText(family)
            frame._br_pet_family_text:Show()
        else
            frame._br_pet_family_text:Hide()
        end

        if pet.petSpiritBeast then
            local anchor = (family and family ~= "") and frame._br_pet_family_text or frame._br_pet_name_text
            ApplyFont(frame._br_pet_extra_text, familySize)
            frame._br_pet_extra_text:SetWidth(width)
            frame._br_pet_extra_text:ClearAllPoints()
            frame._br_pet_extra_text:SetPoint("TOP", anchor, "BOTTOM", 0, -1)
            frame._br_pet_extra_text:SetText(L["Pet.SpiritBeast"])
            frame._br_pet_extra_text:Show()
        else
            frame._br_pet_extra_text:Hide()
        end
    end
    AnchorLabels(frame, settings.labels)
end

local function SetupPetExtraFrame(frame, index, action, entry, cachedGlow, frameList)
    local extra = GetOrCreateExtraFrame(frame, index)
    extra._br_subIcon = nil
    extra:SetParent(frame:GetParent())
    extra:SetSize(frame:GetWidth(), frame:GetHeight())
    extra.icon:SetTexture(action.icon)
    extra.count:Hide()
    extra.stackCount:Hide()
    ClearConsumableOverlays(extra)
    extra._br_pet_action = action
    UpdatePetLabels(extra, action)
    BR.SecureButtons.ReapplyPetSpecIconIfHovered(extra)
    extra:Show()
    SetExpirationGlow(extra, IsGlowOn(entry), cachedGlow)
    if frameList then
        frameList[#frameList + 1] = extra
    end
end

---Apply pet display mode to a frame: one icon with sub-icons, extra frames, or one generic icon.
---@param frame BuffFrame
---@param entry ReminderEntry
---@param frameList? table[] List to append extra frames to (for positioning)
local function ApplyPetDisplayMode(frame, entry, frameList)
    local plain = IsPlainFrame(frame)
    if plain then
        SetRowCover(frame, false)
    end
    if not entry.petActions or #entry.petActions == 0 or not frame:IsShown() then
        frame._br_pet_action = nil
        UpdatePetLabels(frame, nil)
        BR.SecureButtons.SetItemRow(frame, nil)
        return
    end

    -- Hide all extras first, so a smaller action count leaves no orphan frame.
    if frame.extraFrames then
        for _, extra in ipairs(frame.extraFrames) do
            extra:Hide()
            UpdatePetLabels(extra, nil)
        end
    end
    local petMode = BR.profile.defaults.petDisplayMode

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

    local cachedGlow = entry.category and GetCachedGlowSettings(entry.category, GlowKindOf(entry)) or nil
    local extraIndex = 0
    for i, action in ipairs(entry.petActions) do
        local showAsExtra = (petMode == "expanded" and i >= 2)
            or (petMode ~= "expanded" and action.spellID == BR.PetHelpers.REVIVE_PET_ID)
        if showAsExtra then
            extraIndex = extraIndex + 1
            SetupPetExtraFrame(frame, extraIndex, action, entry, cachedGlow, frameList)
        end
    end

    local choices = BR.Config.ItemRowOpens("pet") and entry.petActions.choices
    if not plain then
        BR.SecureButtons.SetItemRow(frame, choices, 1, "pet")
    elseif choices and #choices > 0 then
        ShowPlainSubIcons(frame, extraIndex + 1, #choices, function(extra, i)
            FillIconOnly(extra, choices[i].icon)
        end)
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
    BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
    local message = record.rest and L["Display.SnoozeChat.Rest"] or L["Display.SnoozeChat.Loading"]
    print("|cff00ccffBuffReminders:|r " .. format(message, label))
end

local function ClearSnoozes()
    BR.Reminders.EndSnoozes("all")
    BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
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

---Open the right-click menu of a reminder. Out of combat only.
---@param frame BuffFrame The buff frame, or one of its extra frames
function BR.Display.OpenReminderMenu(frame)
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
    BR.Components.OpenContextMenu(frame, {
        {
            label = format(L["Menu.Snooze"], name),
            onClick = function()
                BR.Snooze("reminder", key, name)
            end,
        },
        {
            label = format(L["Menu.Snooze"], categoryLabel),
            onClick = function()
                BR.Snooze("category", category, categoryLabel)
            end,
        },
        {
            label = L["Menu.SnoozeAll"],
            onClick = function()
                BR.Snooze("all", nil, L["Menu.AllReminders"])
            end,
        },
        "divider",
        { label = L["Menu.UnsnoozeAll"], onClick = ClearSnoozes, disabled = BR.Reminders.CountSnoozes() == 0 },
        "divider",
        {
            label = L["Menu.Settings"],
            onClick = function()
                BR.Options.OpenReminderSettings(host.buffDef, category)
            end,
        },
    })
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

do
    ---@param visibleByCategory table<CategoryName, VisibleEntryList>
    ---@param refreshMode RefreshMode
    ---@param hideReason HideAllReason?
    local function Render(visibleByCategory, refreshMode, hideReason)
        local groupOnly = refreshMode == "group"

        -- Clear the per-cycle caches before any early return.
        if groupOnly then
            wipe(categorySettingsCache)
        else
            WipeStyleCaches()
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

                local split = IsCategorySplit(category)
                local sink = split and {} or reusableMainBuffs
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
                                sink[#sink + 1] = frame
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
                                ApplyConsumableDisplayMode(frame, entry, sink, frame:GetParent())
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
                                ApplyPetDisplayMode(frame, entry, sink)
                            end
                        end
                    end
                end
                if split then
                    PositionSplitCategory(category, sink)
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
            BR.SecureButtons.ScheduleSecureSync("render")

            -- Only UpdateActionButtons wires the click overlays of the expanded extra frames.
            if not groupOnly and not InCombatLockdown() then
                local displayMode = BR.profile.defaults.consumableDisplayMode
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
                BR.SecureButtons.RefreshHoverTip()
            end
        end
    end

    ---Render the published state, without a compute. Safe only after a change that the compute does not read.
    ---@param refreshMode? RefreshMode
    RenderPublished = function(refreshMode)
        if not mainFrame then
            return
        end
        if testMode then
            Render(GenerateTestEntries(), "full", nil)
            return
        end
        Render(BR.Reminders.visibleByCategory, refreshMode or "full", BR.Reminders.hideReason)
    end

    UpdateDisplay = function()
        if testMode then
            RenderPublished()
            return
        end
        if mainFrame then
            BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
        end
    end

    BR.CallbackRegistry:RegisterCallback("StateChanged", function(_, refreshMode)
        if not testMode then
            RenderPublished(refreshMode)
        end
    end)

    -- The icon of a raid buff shows what the click casts, and a hover can pick again between computes.
    BR.CallbackRegistry:RegisterCallback("ClickPickChanged", function(_, key)
        local frame = buffFrames[key]
        local entry = BR.Reminders.entries[key]
        if not testMode and frame and entry and frame.buffCategory == "raid" and frame:IsShown() then
            ApplyEntryTexture(frame, entry)
        end
    end)
end

local ReparentBuffFrames

-- A plain click fixes a loadout reminder. Out of combat, a gear set equip and the talent
-- UI are not protected actions, so the frame needs no secure overlay.
local function WireLoadoutFrameClick(frame)
    frame:SetScript("OnMouseUp", function(self, button)
        local db = BR.profile
        if button == "RightButton" and db.defaults.rightClickMenu ~= false then
            if BR.Config.GetCategorySetting("loadout", "clickable") == true then
                BR.Display.OpenReminderMenu(self)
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
    mainFrame = CreateFrame("Frame", "BuffRemindersFrame", UIParent) --[[@as IconContainer]]
    mainFrame:SetSize(200, 50)
    mainFrame.wrapExtra = 0

    local pos = GetCategorySettings("main").position
    AnchorContainer(mainFrame, "main", pos.x, pos.y)
    mainFrame:EnableMouse(false)

    for _, category in ipairs(CATEGORIES) do
        categoryFrames[category] = CreateCategoryFrame(category)
    end

    -- Pre-create detached container frames for icons detached in saved variables
    local db = BR.profile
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
    if BR.SecureButtons then
        BR.SecureButtons.UpdateActionButtons("custom")
    end
    -- The next render then repositions every frame.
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

---Masque and the glow pool hold a frame and its extras until this call.
---@param frame BuffFrame
local function ReleaseBuffFrame(frame)
    ApplyCountdown(frame, nil)
    SetExpirationGlow(frame, false)
    if masqueGroup then
        masqueGroup:RemoveButton(frame)
    end
    for _, extra in ipairs(frame.extraFrames or {}) do
        SetExpirationGlow(extra, false)
        if masqueGroup then
            masqueGroup:RemoveButton(extra)
        end
    end
end

---Remove the frame of a custom buff that the user deletes at runtime.
---@param key string
local function RemoveCustomBuffFrame(key)
    local frame = buffFrames[key]
    if frame then
        ReleaseBuffFrame(frame)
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
    if detachedFrames[key] then
        detachedFrames[key]:Hide()
    end
    -- The next render then reclaims the slot.
    ResetLayoutSignatures()
end

---Point an existing custom buff frame at its new saved entry.
---@param frame BuffFrame
---@param customBuff CustomBuff
local function UpdateCustomBuffFrame(frame, customBuff)
    frame.displayName = customBuff.name
    frame.spellIDs = customBuff.spellID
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

---Create the frame of a loadout rule at runtime.
---@param rule LoadoutRule
local function CreateLoadoutRuleFrameRuntime(rule)
    if not mainFrame then
        return
    end
    local frame = CreateBuffFrame(rule, "loadout")
    RegisterBuffFrame(rule.key, frame, "loadout")
    WireLoadoutFrameClick(frame)
    ResetLayoutSignatures()
end

---@param key string
local function RemoveLoadoutRuleFrame(key)
    local frame = buffFrames[key]
    if frame then
        ReleaseBuffFrame(frame)
        frame:Hide()
        frame:SetParent(nil)
        UnregisterBuffFrame(key)
    end
    if detachedFrames[key] then
        detachedFrames[key]:Hide()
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
        StyleIconFrame(frame)

        if frame.qualityIcon then
            BR.SubIcons.PlaceQualityIcon(frame.qualityIcon, frame, ArtSize(frame), 14, frame._br_borderInset or 0)
        end

        ApplyBuffFrameMouse(frame, frame.buffCategory)

        if frame.extraFrames then
            for _, extra in ipairs(frame.extraFrames) do
                StyleIconFrame(extra)
            end
        end
    end
    if BR.Masque.IsActive() then
        masqueGroup:ReSkin()
    end
    RenderPublished()
    BR.Display.SchedulePreviewRefresh()
end

-- ============================================================================
-- CALLBACK REGISTRY SUBSCRIPTIONS
-- ============================================================================

local CallbackRegistry = BR.CallbackRegistry

---Reset the layout signatures, so that the next render repositions every frame.
ResetLayoutSignatures = function()
    lastMainSignature = ""
    wipe(lastSplitSignatures)
end

CallbackRegistry:RegisterCallback("VisualsRefresh", function()
    DisplayFonts.Resolve()
    ResetLayoutSignatures()
    WipeStyleCaches()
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

    RenderPublished()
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

---The keys of the existing frames join the list keys, so a removed entry loses its frame.
---@param list UserBuffList
local function SyncUserBuffList(list)
    local sync = list == "custom" and SyncCustomBuff or SyncLoadoutRule
    local keys = {}
    for key in pairs(buffFramesByCategory[list] or {}) do
        keys[key] = true
    end
    for _, buff in ipairs(BUFF_TABLES[list]) do
        keys[buff.key] = true
    end
    for key in pairs(keys) do
        sync(key)
    end
end

---@param list UserBuffList
---@param key? string The entry that changed. Without it, the whole list changed.
CallbackRegistry:RegisterCallback("BuffListsChanged", function(_, list, key)
    if key and list == "custom" then
        SyncCustomBuff(key)
    elseif key then
        SyncLoadoutRule(key)
    else
        SyncUserBuffList(list)
    end
end)

CallbackRegistry:RegisterCallback("VisibilityRefresh", function()
    UpdateDisplay()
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
            WipeStyleCaches()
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

BR.Display.ToggleTestMode = ToggleTestMode
BR.Display.ClearSnoozes = ClearSnoozes
BR.Display.ToggleLock = ToggleLock
BR.Display.IsFrameLocked = IsFrameLocked
BR.Display.SetFrameLocked = SetFrameLocked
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
}

BR.Masque = {
    IsActive = function()
        return masqueGroup ~= nil and not masqueGroup.db.Disabled
    end,
}

BR.Display.IconStyleLock = IconStyleLock
BR.Display.AnchorContainer = AnchorContainer
BR.Display.ContainerAnchor = ContainerAnchor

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
    DisplayFonts.Resolve()
    if not mainFrame then
        InitializeFrames()
        BR.SecureButtons.RefreshOverlaySpells()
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
    -- The client can still move frames and load spells and items after the loading screen.
    C_Timer.After(1, BR.SecureButtons.RefreshOverlaySpells)
    C_Timer.After(1.5, BR.Icons.PreFillIconCaches)
end

-- In test mode, the Scheduler computes nothing, so a request re-renders the preview. The render
-- waits one frame, so that a handler of the same event that hides the frames runs first.
local testRenderPending = false
local function RenderTestPreview()
    testRenderPending = false
    if testMode then
        RenderPublished()
    end
end

CallbackRegistry:RegisterCallback("RenderRequested", function(_, _, reason)
    if testMode and not testRenderPending then
        testRenderPending = true
        C_Timer.After(0, RenderTestPreview)
    end
    if reason == "zoneSettled" then
        RefreshRepairAction()
    end
end)

-- A subzone can block mounts on its own, so the repair macro tracks both events.
eventHandlers.ZONE_CHANGED = RefreshRepairAction
eventHandlers.ZONE_CHANGED_INDOORS = RefreshRepairAction

-- The chat-request prefix follows the party, raid and instance transitions. A rebuild in
-- PreClick comes too late: the secure dispatcher can read the old macrotext and send to
-- the wrong channel.
eventHandlers.GROUP_ROSTER_UPDATE = function()
    BR.SecureButtons.RefreshChatRequestMacros()
end
eventHandlers.GROUP_FORMED = eventHandlers.GROUP_ROSTER_UPDATE

eventHandlers.PLAYER_REGEN_ENABLED = function()
    BR.SecureButtons.RefreshOverlaySpells()
end

-- A ghost cannot mount, so a corpse run resolves the repair macro to the item.
eventHandlers.PLAYER_UNGHOST = function()
    RefreshRepairAction()
end

eventHandlers.PLAYER_SPECIALIZATION_CHANGED = function(arg1)
    if arg1 ~= "player" then
        return
    end
    BR.SecureButtons.RefreshOverlaySpells()
    -- Spells can become available shortly after a spec swap.
    C_Timer.After(0.5, function()
        if not InCombatLockdown() then
            BR.SecureButtons.RefreshOverlaySpells()
        end
    end)
end

eventHandlers.TRAIT_CONFIG_UPDATED = function()
    BR.SecureButtons.RefreshOverlaySpells()
end

do
    local overlayRefreshPending = false

    local function RefreshOverlaySpellsSoon()
        overlayRefreshPending = false
        BR.SecureButtons.RefreshOverlaySpells()
    end

    -- A stored click action keeps its spell ID, so a newly learned rank needs a resolve.
    -- The event comes in bursts, so one resolve covers the burst.
    eventHandlers.SPELLS_CHANGED = function()
        if not overlayRefreshPending then
            overlayRefreshPending = true
            C_Timer.After(0.2, RefreshOverlaySpellsSoon)
        end
    end
end

eventHandlers.BAG_UPDATE_DELAYED = function()
    BR.SecureButtons.UpdateActionButtons("consumable")
    BR.SecureButtons.UpdateActionButtons("utility")
end

-- A newly collected repair mount changes the repair reminder's click action.
eventHandlers.NEW_MOUNT_ADDED = function()
    BR.SecureButtons.UpdateActionButtons("utility")
end

-- Icon sizes, borders and gaps snap to the screen pixel grid, which moves with the scale and
-- the resolution. UIParent:SetScale() from another addon fires no event, and a scale slider
-- calls it every frame, so one refresh covers the calls of a short window.
local pixelGridPending = false
local function OnPixelGridChanged()
    if not mainFrame then
        -- No layout yet, but the externals can hold pixel-sized fonts already.
        DisplayFonts.Resolve()
        return
    end
    if pixelGridPending then
        return
    end
    pixelGridPending = true
    C_Timer.After(0.2, function()
        pixelGridPending = false
        CallbackRegistry:TriggerEvent("PixelGridChanged")
        CallbackRegistry:TriggerEvent("VisualsRefresh")
    end)
end
eventHandlers.UI_SCALE_CHANGED = OnPixelGridChanged
eventHandlers.DISPLAY_SIZE_CHANGED = OnPixelGridChanged
hooksecurefunc(UIParent, "SetScale", OnPixelGridChanged)

-- Click overlays sit at screen coordinates, so they do not follow an anchor frame that Edit Mode moves.
eventHandlers.EDIT_MODE_LAYOUTS_UPDATED = function()
    BR.SecureButtons.ScheduleSecureSync("editMode")
end

BR.Scheduler.SetEventListener(eventHandlers)

---The Display internals that the preview strip draws its sample icons with.
BR.Display.Internals = {
    masqueGroup = masqueGroup,
    CreateIconFrame = CreateIconFrame,
    StyleIconFrame = StyleIconFrame,
    RenderVisibleEntry = RenderVisibleEntry,
    UpdatePetLabels = UpdatePetLabels,
    ApplyConsumableDisplayMode = ApplyConsumableDisplayMode,
    ApplyPetDisplayMode = ApplyPetDisplayMode,
    PositionFrames = PositionFrames,
    GetCategorySettings = GetCategorySettings,
    SampleExpiringLead = SampleExpiringLead,
    FillSampleEntry = FillSampleEntry,
    ResolveDefTexture = ResolveDefTexture,
    WipeStyleCaches = WipeStyleCaches,
}
