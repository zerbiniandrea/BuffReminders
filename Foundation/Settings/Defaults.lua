local _, ns = ...
---@class BR
local BR = ns

local Spec = BR.Spec

-- The default profile of the addon, exported as BR.defaults. Read it directly, not
-- through a module alias.
-- enabledBuffs holds only explicit user choices and ships empty. A buff declares its
-- default on its definition (`defaultEnabled = false`), and `BR.Config.IsBuffEnabled`
-- resolves it at read time, so a new off-by-default buff needs no migration.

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

---@alias IconStyle "modern"|"blizzard"
---@alias SubIconReveal "hover"|"always"
---@alias PlacedItemOrder "first"|"last"
---@alias IconDisplayMode "icon_only"|"sub_icons"|"expanded"

---@class IconLookSettings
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
---@field iconZoom number
---@field borderSize number
---@field iconStyle IconStyle Global only. "blizzard" draws the action-button frame and mask
---@field showExpirationGlow boolean
---@field showMissingGlow boolean
---@field showExpirationBounce boolean
---@field showMissingBounce boolean
---@field glowType number
---@field glowSize number
---@field fontFace? string
---@field textOutline "NONE"|"OUTLINE"|"THICKOUTLINE"|"MONOCHROME"|"OUTLINE, MONOCHROME"|"THICKOUTLINE, MONOCHROME"
---@field slugOutline boolean

---@class GlowDetailSettings
---@field glowColor? RGBA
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

---@class ExpirationSettings
---@field expirationThreshold number
---@field expirationShare number Percent of a buff duration
---@field preKeyThreshold number
---@field countdownStyle CountdownStyle Global only
---@field roundMinutesUp boolean Global only. false rounds the minutes of a countdown down
---@field battleShoutSeconds number Seconds before the end of Battle Shout when its reminder warns
---@field sleepingBagSeconds? number Seconds before the end of Well-Rested when the sleeping bag reminder warns

---@class ConsumableSettings
---@field missingItems MissingItemsMode
---@field delveFoodOnly boolean
---@field delveFoodTimer boolean
---@field freeConsumableMode "follow"|"override"
---@field freeConsumableVisibility ContentVisibility
---@field healthstoneVisibility CasterReadyCheckMode
---@field healthstoneThreshold number
---@field manaGemVisibility "readyCheck"|"always"
---@field manaGemMode? ManaGemMode
---@field manaGems? table<ManaGemKey, boolean> The gems that the "each" mode asks for
---@field conjuredWaterVisibility? CasterInstanceMode
---@field conjuredWaterThreshold number
---@field conjuredFoodVisibility? CasterInstanceMode
---@field soulstoneVisibility ReadyCheckMode
---@field soulstoneHideCooldown boolean
---@field soulstonePinnedTarget? string
---@field repairThreshold number Durability percent
---@field repairHideInCombat boolean
---@field lowWaterThreshold number
---@field lowWaterPlace StockReminderPlace
---@field lowWaterSpecs? table<TalentGroupRow, boolean> The talent groups that get the reminder (WoW Forever)
---@field reagentThresholds table<string, number> Reagent key -> count. No entry = the warnBelow of the reagent
---@field reagentRestedOnly boolean
---@field reagentDropWarning boolean
---@field campLightFire boolean
---@field campOfferUpgrade boolean
---@field ammoThresholdStacks number
---@field ammoThresholdShots number
---@field foodMacroBefore string Macro lines that run before a click eats the food
---@field foodMacroAfter string Macro lines that run after a click eats the food
---@field consumableDisplayMode IconDisplayMode
---@field hideLegacyConsumables boolean
---@field preferReusableRunes boolean
---@field placedItemOrder PlacedItemOrder Whether a click uses a feast or a cauldron before or after the other items
---@field ignoredConsumableItems table<number, true> Item ID -> true. The bag scan skips the item

---@class InteractionSettings
---@field groupCastMode? GroupCastMode
---@field placeAtPlayer boolean
---@field clickable boolean
---@field clickableHighlight boolean
---@field showDescriptionTooltips boolean
---@field tooltipModifier? "SHIFT"|"CTRL"|"ALT" Key that hover tooltips wait for. nil: no key
---@field rightClickMenu boolean false: the right click does the left-click action
---@field subIconReveal SubIconReveal

---@class DriveBySettings
---@field driveByGreeting "none"|"whisper"|"emote"
---@field driveByWhisper? string Greeting whisper. nil = the localized default
---@field driveByEmote string Emote token for DoEmote, or "CUSTOM" for driveByEmoteText
---@field driveByEmoteText? string Custom greeting emote. nil = the localized default
---@field driveByAllowPvP boolean Drive-by buffs also offer PvP-flagged targets
---@field driveByOffers? table<ClassName, table<RankedBuffKey, boolean>> Class -> keys of the buffs that the icon offers
---(WoW Forever)

---@class ClassSettings
---@field shamanImbues? table<TalentGroupRow, table<ShamanImbueKey, boolean>> Talent group row -> the imbue that the
---click casts, at most one (WoW Forever)
---@field useFelDomination boolean
---@field warlockDemons table<ContentGridRow, table<WarlockDemonKey, boolean>> Content row -> allowed demon keys
---@field warlockSacrificeDemons? table<TalentGroupRow, table<SacrificeDemonKey, boolean>> Talent group row -> the demon
---to sacrifice, exactly one (WoW Forever)
---@field warlockStones? table<TalentGroupRow, table<WarlockStoneKey, boolean>> Talent group row -> the picked stone, at
---most one (WoW Forever)
---@field warlockWrongDemon boolean
---@field warriorStances? table<TalentGroupRow, table<WarriorStanceKey, boolean>> Talent group row -> allowed stance
---keys (WoW Forever)
---@field druidForms? table<TalentGroupRow, table<DruidFormKey, boolean>> Talent group row -> allowed form keys (WoW
---Forever)
---@field paladinBlessingsByClass? table<ClassName, (string|false)[]> Class token -> blessing keys in priority order
---@field paladinBlessingScope? "group"|"self"
---@field poisonChoiceRow? boolean
---@field trackingSpells? table<TrackingKind, table<TrackingSpellKey, boolean>> Tracking kind -> allowed spell keys (WoW
---Forever)
---@field trackingPvP? TrackingPvPMode
---@field paladinAuraOrder? table<ContentGridRow, (string|false)[]> Content row -> aura keys in priority order. An empty
---row accepts any aura
---@field thornsRequest boolean A tank of another class sees a Thorns request reminder
---@field righteousFuryShow? table<TalentGroupRow, RighteousFuryShow> Talent group row -> when the reminder shows (WoW
---Forever)
---@field battleShoutWithoutRage? BattleShoutWithoutRage
---@field mageArmors? table<ContentGridRow, table<MageArmorKey, boolean>> Content row -> the armor that the icon shows
---and the click casts, at most one (WoW Forever)

---@class PetSettings
---@field petDisplayMode IconDisplayMode
---@field petSpecIconOnHover boolean
---@field petLabelClasses table<ClassName, boolean>

---@class BuffOptionSettings: ConsumableSettings, DriveBySettings, ClassSettings, PetSettings

---@class DefaultSettings: IconLookSettings, GlowDetailSettings, ExpirationSettings, InteractionSettings, BuffOptionSettings
---@field contentVisibility ContentVisibility
---@field showOnlyOnReadyCheck boolean
---@field subIconSide IconSide The side where a row of alternatives opens

---@alias LayoutDirection "CENTER"|"LEFT"|"RIGHT"|"UP"|"DOWN"
---@alias IconsPerRow integer|"off"
---On a horizontal frame, the next row stacks down forward and up backward. On a vertical frame, the next
---column stacks right forward and left backward.
---@alias WrapDirection "forward"|"backward"

---@class CategorySetting: GlowDetailSettings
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
---@field showSubStackCount? boolean
---@field subStackCountTextSize? number
---@field subStackCountZone? TextZone
---@field subStackCountX? number
---@field subStackCountY? number
---@field showSubBadge? boolean
---@field subBadgeTextSize? number
---@field subBadgeZone? TextZone
---@field subBadgeX? number
---@field subBadgeY? number
---@field iconAlpha? number
---@field textAlpha? number
---@field textColor? RGBA
---@field iconZoom? number
---@field borderSize? number
---@field showExpirationGlow? boolean
---@field showMissingGlow? boolean
---@field showExpirationBounce? boolean
---@field showMissingBounce? boolean
---@field expirationThreshold? number
---@field glowType? number
---@field glowSize? number
---@field clickable? boolean
---@field clickableHighlight? boolean
---@field showOnlyOnReadyCheck? boolean
---@field contentVisibility? ContentVisibility The leaves that differ from All categories
---@field showDescriptionTooltips? boolean Loadout ignores it
---@field subIconSide? IconSide

---@class RaidCategorySetting: CategorySetting
---@field captionContent CaptionContent

---@class ConsumableCategorySetting: CategorySetting
---@field showQualityIcon boolean The crafted quality tier icon of an item

---A new category needs a field here and a member of the CategoryName alias.
---@class AllCategorySettings
---@field raid RaidCategorySetting
---@field presence CategorySetting
---@field targeted CategorySetting
---@field self CategorySetting
---@field pet CategorySetting
---@field consumable ConsumableCategorySetting
---@field utility CategorySetting
---@field custom CategorySetting
---@field loadout CategorySetting

---@alias BuffTrackingMode "all"|"my_buffs"|"personal"|"self_only"|"smart"
---@alias TrackingOverride BuffTrackingMode|"default"

---Content that a consumable narrows its category bar to. "instance": dungeons and raids.
---@alias ConsumableContent "instance"|"dungeon"|"raid"

---@class TrackerCustomEntry
---@field spellIDs number[]
---@field name? string
---@field labelSpellID? number
---@field minStacks? number

---@class TrackerSettings
---@field position CategoryPosition
---@field anchorFrame? string Frame name; nil = screen placement, as for the categories
---@field anchorPoint FramePoint
---@field iconSize? number nil = the global default, as for each appearance key below
---@field squareIcon? boolean
---@field iconWidth? number
---@field iconZoom? number
---@field borderSize? number
---@field iconAlpha? number
---@field durationSize number Countdown text, centered on the icon
---@field stackCountSize number
---@field showSwipe boolean Radial sweep that uncovers as the time runs out
---@field growDirection "LEFT"|"RIGHT"|"UP"|"DOWN" The flow layout has no centered growth
---@field spacing number Gap in px
---@field showTooltips boolean
---@field showCasterName boolean
---@field casterNameSize number
---@field casterNamePosition IconSide
---@field casterNameOffsetX number
---@field casterNameOffsetY number
---@field entries table<string, true> Tracked keys. Empty = the display is off
---@field custom table<string, TrackerCustomEntry> The player's own entries, keyed like the curated ones
---@field sounds? table<string, string> Per-entry sound override: nil inherits `sound`. Absent in a scope without sounds

---@class ExternalsSettings: TrackerSettings
---@field sound string BR.Sounds owns the value format
---@field sounds table<string, string>

local SPACING = 4

---The defaults of one aura tracker scope.
---@param y number Vertical offset from the screen center
---@param extra? table Keys only this scope has
---@return table
local function NewTrackerDefaults(y, extra)
    local settings = {
        position = { point = "CENTER", x = 0, y = y },
        anchorPoint = "CENTER",
        durationSize = 20,
        stackCountSize = 16,
        showSwipe = true,
        growDirection = "RIGHT",
        spacing = SPACING, -- px
        -- The game draws the tooltip, so it names the aura the addon cannot read.
        -- Off by default, so the icons do not catch the mouse.
        showTooltips = false,
        showCasterName = false,
        casterNameSize = 12,
        casterNamePosition = "BOTTOM",
        casterNameOffsetX = 0,
        casterNameOffsetY = 0,
        entries = {},
        custom = {},
    }
    for key, value in pairs(extra or {}) do
        settings[key] = value
    end
    return settings
end

---@class CategoryMember
---@field kind "category"
---@field key CategoryName

---@class BuffMember
---@field kind "buff"
---@field key string The setting key of the buff: its groupId, else its key

---@alias GroupMember CategoryMember|BuffMember
---@alias GroupMemberKind "category"|"buff"
---@alias GroupSortMode "fixed"|"missingFirst"|"expiringFirst"

---@class GroupSettings
---@field name? string nil only for Main, which shows a localized name
---@field enabled boolean
---@field sortMode GroupSortMode
---@field members? GroupMember[] No AceDB default, because AceDB would fill a removed index again
---@field position CategoryPosition
---@field anchorFrame? string Frame name; nil = screen placement
---@field anchorPoint FramePoint
---@field layoutDirection LayoutDirection
---@field iconsPerRow IconsPerRow
---@field wrapDirection WrapDirection
---@field lineSpacing number Extra space between wrapped lines
---@field spacing number Gap in px between the icons

---The library type requires each field. LibDBIcon writes the lock and the position only when the player sets them.
---@class MinimapButtonSettings: LibDBIcon.button.DB
---@field lock? boolean
---@field minimapPos? integer

---The saved data of one character.
---@class BRCharDB
---@field trackingSpell? number The tracking spell that the character last chose

---@class WhatsNewRecord
---@field opens integer Panel opens that showed the tag
---@field done boolean

---@alias HintId "move"|"unlock"|"scope"|"hold"

---The settings that every profile of the account shares.
---@class BRGlobal
---@field minimap MinimapButtonSettings
---@field language? string A locale code. nil: the locale of the client
---@field whatsNew? table<string, WhatsNewRecord>
---@field hints? table<HintId, integer> How often each hint showed. nil: no hint showed, and only a hint for every account can
-- Removed keys. The login clears them from old saved data.
---@field snoozeNoticeShown? any
---@field seenVersions? any
---@field casterNameNoticeShown? any
---@field reminderMenuNoticeShown? any
---@field smartModeNoticeShown? any

---@class VisibilitySettings
---@field showOnlyInGroup boolean
---@field hideWhileResting boolean
---@field hideInCombat boolean
---@field hideExpiringInCombat boolean
---@field buffTrackingMode BuffTrackingMode
---@field outsideInstancesMode TrackingOverride
---@field combatMode TrackingOverride
---@field levelingMode TrackingOverride
---@field pvpMatchMode TrackingOverride
---@field hideAllInVehicle boolean
---@field hideWhileMounted boolean
---@field hideOnTaxi boolean
---@field hideInLegacyInstances boolean
---@field hideWhileLeveling boolean

---@class ChatRequestSettings
---@field requestBuffInChat boolean
---@field chatRequestMessages table<string, string>

-- How long a drop warning shows outside rested areas.
BR.DROP_WARNING_SECONDS = 15

---@class BRProfile: VisibilitySettings, ChatRequestSettings
---@field showCastKey boolean Whether the next icon shows the key that casts it
---@field dbVersion? integer
---@field enabledBuffs table<string, boolean> Explicit user choices only
---@field loadoutReminders table<string, LoadoutRule>
---@field customBuffs table<string, CustomBuff>
---@field showMissingCountOnly boolean
---@field petPassiveOnlyInCombat boolean
---@field bronzeHideInCombat boolean
---@field druidIgnoreTravelForm boolean
---@field optionsPanelZoom? number Percent. nil: the default for the screen height
---@field dkRunePreferences table<number, table<string, table<number, boolean>>>
---@field roguePoisonPreferences table<string, PoisonPreference[]>
---@field externals ExternalsSettings
---@field combatBuffs TrackerSettings
---@field defaults DefaultSettings
---@field categorySettings AllCategorySettings
---@field groups table<string, GroupSettings> Keys "main", "g1", "g2", ...
---@field buffSounds? table<string, string>
---@field readyCheckOnlyOverrides? table<string, boolean>
---@field consumableContent? table<string, ConsumableContent>
---@field rememberedConsumables? table<number, table<string, number>> Memory key -> category -> spell ID
---@field rememberedPets? table<number, number> Memory key -> summon spell of the last pet out
---@field customAnchorFrames? string[]
---@field textScalePending? table<string, number> Setting path -> text size that waits for the pixel scale

BR.HAS_FREE_CONSUMABLE_FILTER = BR.ByClient({ retail = true, forever = false })

---@type BRGlobal
BR.globalDefaults = {
    minimap = {
        hide = true,
    },
}

---@type BRProfile
BR.defaults = {
    enabledBuffs = {},
    -- User loadout reminders for a talent, a talent loadout, or an equipment set, by rule key.
    loadoutReminders = {},
    customBuffs = {},
    showOnlyInGroup = false,
    hideWhileResting = false,
    hideInCombat = false,
    hideExpiringInCombat = true,
    buffTrackingMode = BR.ByClient({ retail = "all", forever = "smart" }),
    -- Per-context tracking overrides: each is a tracking mode, or "default" for
    -- no override. When several apply at once, the most restrictive mode wins.
    outsideInstancesMode = BR.ByClient({ retail = "self_only", forever = "default" }),
    combatMode = "default",
    levelingMode = BR.ByClient({ retail = "my_buffs", forever = "default" }),
    pvpMatchMode = "self_only",
    hideAllInVehicle = false,
    hideWhileMounted = false,
    hideOnTaxi = true,
    hideInLegacyInstances = true,
    hideWhileLeveling = false,
    showMissingCountOnly = false,
    petPassiveOnlyInCombat = false,
    bronzeHideInCombat = false,
    druidIgnoreTravelForm = true, -- hide the wrong form reminder in travel form or on a mount
    showCastKey = true,
    requestBuffInChat = true,
    chatRequestMessages = {},

    -- DK runeforge preferences, keyed by spec ID. A spec with no rune selected shows no reminder.
    dkRunePreferences = {
        [Spec.DeathKnightBlood] = { mainhand = { [6241] = true } }, -- Sanguination
        [Spec.DeathKnightFrost] = {
            mainhand = { [3368] = true }, -- 2H: Fallen Crusader
            dw_mainhand = { [3370] = true }, -- DW MH: Razorice
            dw_offhand = { [3368] = true }, -- DW OH: Fallen Crusader
        },
        [Spec.DeathKnightUnholy] = { mainhand = { [6245] = true } }, -- Apocalypse
    },

    -- Rogue poison preferences: ordered list per category, array index = priority (1 = highest).
    -- Shared with the buff tables. Each profile gets its own copy from the AceDB defaults.
    roguePoisonPreferences = BR.BuffData.poisonDefaults,

    -- Externals: a display of present auras, the inverse of the reminder pipeline. The
    -- game renders it through an AuraContainer, so it shows auras that the addon cannot read.
    -- The engine plays the sound when the aura lands, because no Lua code can see that
    -- happen.
    externals = NewTrackerDefaults(-180, { sound = BR.Sounds.NO_SOUND, sounds = {} }),

    combatBuffs = NewTrackerDefaults(-240),

    -- Global defaults. A category inherits them unless it overrides them.
    ---@type DefaultSettings
    defaults = {
        -- Appearance
        iconSize = 64,
        squareIcon = true,
        -- Text sizes count screen pixels.
        timerTextSize = 20,
        statusWordTextSize = 13,
        captionTextSize = 16,
        -- The labels of an icon. CATEGORY_SEED holds the caption of the categories that show one.
        showTimer = true,
        timerZone = "INSIDE_C",
        timerX = 0,
        timerY = 0,
        showStatusWord = true,
        statusWordZone = "INSIDE_C",
        statusWordX = 0,
        statusWordY = 0,
        showCaption = false,
        captionZone = "BELOW_C",
        captionX = 0,
        captionY = 0,
        textOutline = "OUTLINE",
        slugOutline = true,
        iconAlpha = 1,
        textAlpha = 1,
        textColor = { 1, 1, 1 },
        iconZoom = 0, -- percent, on top of the TEXCOORD_INSET crop
        borderSize = 2,
        iconStyle = BR.ByClient({ retail = "modern", forever = "blizzard" }),
        -- Behavior (glow settings)
        showExpirationGlow = false,
        showMissingGlow = false,
        showExpirationBounce = false,
        showMissingBounce = false,
        expirationThreshold = BR.ByClient({ retail = 15, forever = 3 }), -- minutes
        expirationShare = BR.ByClient({ retail = 25, forever = 10 }), -- percent of duration, capped by the threshold
        preKeyThreshold = 0, -- minutes (0 = off), in a Mythic 0 dungeon before a keystone starts
        -- A difficulty that neither a category nor All categories stores is on, so no difficulty has a default.
        contentVisibility = {
            openWorld = true,
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
        },
        showOnlyOnReadyCheck = false,
        countdownStyle = "seconds",
        roundMinutesUp = true,
        glowType = 2, -- BR.Glow.Type: Pixel=1, AutoCast=2, Border=3, Proc=4 (expiring default)
        glowSize = 2,
        missingItems = "readyCheck",
        delveFoodOnly = true,
        delveFoodTimer = false,
        freeConsumableMode = "override",
        freeConsumableVisibility = {
            openWorld = false,
            scenario = true,
            dungeon = true,
            raid = true,
            housing = false,
            pvp = true,
        },
        healthstoneVisibility = BR.ByClient({ retail = "readyCheck", forever = "casterOnly" }),
        healthstoneThreshold = 0,
        manaGemVisibility = BR.ByClient({ retail = "readyCheck", forever = "always" }),
        manaGemMode = BR.ByClient({ retail = BR.NONE, forever = "any" }),
        manaGems = BR.ByClient({
            retail = BR.NONE,
            forever = { ruby = true, citrine = true, jade = true, agate = true },
        }),
        conjuredWaterVisibility = BR.ByClient({ retail = BR.NONE, forever = "casterInstance" }),
        conjuredWaterThreshold = 0, -- WoW Forever
        conjuredFoodVisibility = BR.ByClient({ retail = BR.NONE, forever = "casterInstance" }),
        repairThreshold = 20, -- percent: the repair reminder shows below this durability
        repairHideInCombat = true,
        lowWaterThreshold = 20, -- the reminder shows below this many drinks
        lowWaterPlace = "restedOrDrop",
        lowWaterSpecs = BR.ByClient({ retail = BR.NONE, forever = { spec1 = true, spec2 = true } }),
        reagentThresholds = {}, -- WoW Forever
        reagentRestedOnly = true,
        reagentDropWarning = true, -- WoW Forever
        campLightFire = true, -- WoW Forever: the camp reminder also asks for a campfire kit
        campOfferUpgrade = false, -- WoW Forever: the camp reminder also shows while Camp Benefits is active
        ammoThresholdStacks = 1, -- hunters: the ammo reminder shows below this many stacks
        ammoThresholdShots = 20, -- other classes: the ammo reminder shows below this many shots
        groupCastMode = BR.ByClient({ retail = BR.NONE, forever = "free" }),
        driveByGreeting = "none",
        -- driveByWhisper and driveByEmoteText are absent: nil means the localized default text.
        driveByEmote = "WAVE",
        driveByAllowPvP = false,
        driveByOffers = BR.ByClient({
            retail = BR.NONE,
            forever = {
                DRUID = { versatility = true },
                MAGE = { intellect = true },
                PALADIN = { might = true, wisdom = true, kings = true },
                PRIEST = { stamina = true, spirit = true, shadowProtection = false },
            },
        }),
        soulstoneVisibility = BR.ByClient({ retail = "readyCheck", forever = "readyCheckSolo" }),
        soulstoneHideCooldown = BR.ByClient({ retail = false, forever = true }),
        -- soulstonePinnedTarget is absent: nil means no pin.
        consumableDisplayMode = "sub_icons",
        clickable = true,
        clickableHighlight = true,
        showDescriptionTooltips = false,
        rightClickMenu = true,
        subIconReveal = "hover",
        subIconSide = "BOTTOM",
        hideLegacyConsumables = true,
        preferReusableRunes = false,
        ignoredConsumableItems = {},
        placeAtPlayer = true,
        placedItemOrder = "last",
        foodMacroBefore = "",
        foodMacroAfter = "",
        petDisplayMode = "sub_icons",
        petSpecIconOnHover = true,
        petLabelClasses = {
            HUNTER = true,
            WARLOCK = true,
            DEATHKNIGHT = true,
            MAGE = true,
        },
        useFelDomination = false,
        -- Allowed warlock demons per content row, by WarlockDemon.key. A row with none
        -- allows all demons. Demonology with Felguard talented ignores it.
        -- WoW Forever rows allow a demon below level 30, where Felhunter is not learned.
        warlockDemons = BR.ByClient({
            retail = {
                world = { felhunter = true },
                dungeon = { felhunter = true },
                raid = { imp = true, felhunter = true, sayaad = true },
                pvp = { felhunter = true },
            },
            forever = {
                world = { imp = true, voidwalker = true, succubus = true, incubus = true, felhunter = true },
                dungeon = { imp = true, felhunter = true },
                raid = { imp = true, succubus = true, incubus = true },
                pvp = { succubus = true, incubus = true, felhunter = true },
            },
        }),
        -- The demon to sacrifice in each talent group (WoW Forever), exactly one.
        -- The Imp gives +Shadow damage and costs no Soul Shard. A row saved empty uses the preferred demon.
        warlockSacrificeDemons = BR.ByClient({
            retail = BR.NONE,
            forever = { spec1 = { imp = true }, spec2 = { imp = true } },
        }),
        -- The stone of each talent group (WoW Forever), at most one. An empty row accepts either stone.
        warlockStones = BR.ByClient({
            retail = BR.NONE,
            forever = { spec1 = {}, spec2 = {} },
        }),
        warlockWrongDemon = true,
        -- The imbue that a click casts in each talent group (WoW Forever), at most one. An empty
        -- row casts the first known imbue.
        shamanImbues = BR.ByClient({
            retail = BR.NONE,
            forever = { spec1 = { windfury = true }, spec2 = { windfury = true } },
        }),
        -- The blessings of each class (WoW Forever), in priority order. A member gets the
        -- first one that no other paladin gives them. Every slot holds a value, so that
        -- AceDB cannot fill a slot that the user emptied.
        paladinBlessingsByClass = BR.ByClient({
            retail = BR.NONE,
            forever = {
                WARRIOR = { "might", "kings", false },
                ROGUE = { "might", "kings", false },
                HUNTER = { "kings", "wisdom", "might" },
                MAGE = { "wisdom", "kings", false },
                WARLOCK = { "wisdom", "kings", false },
                PRIEST = { "wisdom", "kings", false },
                DRUID = { "wisdom", "kings", "might" },
                SHAMAN = { "wisdom", "kings", "might" },
                PALADIN = { "wisdom", "kings", "might" },
            },
        }),
        -- WoW Forever: "self" checks and blesses only the player.
        paladinBlessingScope = BR.ByClient({ retail = BR.NONE, forever = "group" }),
        -- WoW Forever: the poison reminder opens a row of the other poisons.
        poisonChoiceRow = BR.ByClient({ retail = BR.NONE, forever = true }),
        -- The tracking spells that the reminder offers (WoW Forever), per kind.
        trackingSpells = BR.ByClient({
            retail = BR.NONE,
            forever = {
                profession = { herbs = true, minerals = true },
                racial = { treasure = true },
                class = {},
            },
        }),
        trackingPvP = BR.ByClient({ retail = BR.NONE, forever = "class" }),
        -- The paladin auras of each content row (WoW Forever): the main aura, then the
        -- backup. An empty row accepts any aura. Every slot holds a value, so that AceDB
        -- cannot fill a slot that the user emptied.
        paladinAuraOrder = BR.ByClient({
            retail = BR.NONE,
            forever = {
                world = { false, false },
                dungeon = { false, false },
                raid = { false, false },
                pvp = { false, false },
            },
        }),
        thornsRequest = false, -- WoW Forever
        battleShoutWithoutRage = BR.ByClient({ retail = BR.NONE, forever = "combat" }),
        battleShoutSeconds = 15, -- WoW Forever: the Battle Shout reminder warns this many seconds before the end
        -- sleepingBagSeconds is absent: nil means the expiration settings decide.
        righteousFuryShow = BR.ByClient({ retail = BR.NONE, forever = { spec1 = "tank", spec2 = "tank" } }),
        -- The armor that the icon shows and a click casts in each content row (WoW Forever), at most one.
        mageArmors = BR.ByClient({
            retail = BR.NONE,
            forever = {
                world = { ice = true },
                dungeon = { mage = true },
                raid = { mage = true },
                pvp = { ice = true },
            },
        }),
    },

    -- A category has no default of a key that cascades from All categories: AceDB would fill it as
    -- an own value of the category, and the category would stop following All categories.
    ---@type AllCategorySettings
    categorySettings = {
        raid = {
            captionContent = "ownBuff",
        },
        presence = {},
        targeted = {},
        self = {},
        pet = {},
        consumable = {
            showQualityIcon = true,
        },
        utility = {},
        custom = {},
        loadout = {},
    },

    -- Only Main has a default. Each other group stores every layout key, so an AceDB default
    -- cannot create a group on a read.
    groups = {
        main = {
            enabled = true,
            sortMode = "fixed",
            position = { point = "CENTER", x = 0, y = 200 },
            anchorPoint = "CENTER",
            layoutDirection = "CENTER",
            iconsPerRow = "off",
            wrapDirection = "forward",
            lineSpacing = 0,
            spacing = SPACING, -- px
        },
    },
}

-- The start look of each label that only some categories draw. Each of those categories gets its own copy.
---@type table<IconLabel, { size: number, zone: TextZone }>
local CATEGORY_LABEL_LOOKS = {
    count = { size = 20, zone = "INSIDE_C" },
    stackCount = { size = 16, zone = "INSIDE_BR" },
    itemDetails = { size = 14, zone = "INSIDE_TL" },
    badge = { size = 16, zone = "INSIDE_L" },
}
for _, category in ipairs(BR.CATEGORY_ORDER) do
    local labels = BR.CATEGORIES[category].labels
    for label in pairs(labels) do
        if not BR.ALL_CATEGORIES_LABELS[label] then
            local keys, look = BR.TextPositions.KEYS[label], CATEGORY_LABEL_LOOKS[label]
            local settings = BR.defaults.categorySettings[category]
            settings[keys.show] = true
            settings[keys.size] = look.size
            settings[keys.zone] = look.zone
            settings[keys.x] = 0
            settings[keys.y] = 0
        end
    end
end

---@type table<SubIconLabel, { shown: boolean, zone: TextZone }>
local SUB_LABEL_LOOKS = {
    stackCount = { shown = true, zone = "INSIDE_BR" },
    badge = { shown = false, zone = "INSIDE_TL" },
}
for _, category in ipairs(BR.CATEGORY_ORDER) do
    if BR.CATEGORIES[category].subIconLabels then
        for label, keys in pairs(BR.TextPositions.SUB_KEYS) do
            local settings, look = BR.defaults.categorySettings[category], SUB_LABEL_LOOKS[label]
            settings[keys.show] = look.shown
            settings[keys.size] = CATEGORY_LABEL_LOOKS[label].size
            settings[keys.zone] = look.zone
            settings[keys.x] = 0
            settings[keys.y] = 0
        end
    end
end

---@class CategorySeed
---@field contentVisibility? ContentVisibility
---@field showCaption? boolean

-- The own values of each category in a new profile, where its start values differ from All categories.
---@type table<CategoryName, CategorySeed>
BR.CATEGORY_SEED = BR.ByClient({
    retail = {
        raid = { contentVisibility = { raidDifficulty = { lfr = false } }, showCaption = true },
        presence = { contentVisibility = { raidDifficulty = { lfr = false } } },
        targeted = { contentVisibility = { openWorld = false } },
        pet = { showCaption = true },
        consumable = {
            contentVisibility = {
                openWorld = false,
                scenarioDifficulty = { others = false },
                dungeonDifficulty = {
                    normal = false,
                    heroic = false,
                    mythicPlus = false,
                    timewalking = false,
                    follower = false,
                },
                raidDifficulty = { lfr = false },
            },
        },
        loadout = { showCaption = true },
    },
    -- Forever players level in the open world with Thorns, food, stones and poisons.
    forever = {
        raid = { showCaption = true },
        pet = { showCaption = true },
        loadout = { showCaption = true },
    },
})

-- The order of the categories that Main holds by default. It differs from CATEGORY_ORDER.
---@type CategoryName[]
BR.MAIN_GROUP_ORDER = { "raid", "presence", "targeted", "self", "pet", "consumable", "custom", "loadout", "utility" }
