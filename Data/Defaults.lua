local _, ns = ...
---@class BR
local BR = ns

local Spec = BR.Spec

-- The default profile of the addon, exported as BR.defaults. Read it directly, not
-- through a module alias.
-- enabledBuffs holds only explicit user choices and ships empty. A buff declares its
-- default on its definition (`defaultEnabled = false`), and `BR.Config.IsBuffEnabled`
-- resolves it at read time, so a new off-by-default buff needs no migration.

---@alias BuffTrackingMode "all"|"my_buffs"|"personal"|"self_only"|"smart"

---@class TrackerSettings
---@field useCustomAppearance boolean False = the appearance keys inherit from the global `defaults`
---@field position CategoryPosition
---@field anchorFrame? string Frame name; nil = screen placement, as for the categories
---@field anchorPoint? string
---@field iconSize number
---@field iconWidth? number nil = same as iconSize (square)
---@field iconZoom number
---@field borderSize number
---@field iconAlpha number
---@field spacing number Gap in px
---@field durationSize number Countdown text, centered on the icon
---@field showSwipe boolean Radial sweep that uncovers as the time runs out
---@field growDirection "LEFT"|"RIGHT"|"UP"|"DOWN" The flow layout has no centered growth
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
---@field sound? string nil = no sound. BR.Sounds owns the value format
---@field sounds table<string, string>

---The defaults of one aura tracker scope.
---@param y number Vertical offset from the screen center
---@param extra? table Keys only this scope has
---@return table
local function NewTrackerDefaults(y, extra)
    local settings = {
        -- Countdown size and direction have no `defaults` counterpart, so they
        -- always come from this table, even while the appearance inherits.
        useCustomAppearance = false,
        position = { point = "CENTER", x = 0, y = y },
        iconSize = 40,
        iconZoom = 0,
        borderSize = 2,
        iconAlpha = 1,
        spacing = 4,
        durationSize = 16,
        showSwipe = true,
        growDirection = "RIGHT",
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

---@class BRProfile
---@field dbVersion? integer
---@field enabledBuffs table<string, boolean> Explicit user choices only
---@field loadoutReminders table<string, LoadoutRule>
---@field customBuffs? table<string, CustomBuff>
---@field showOnlyInGroup boolean
---@field hideWhileResting boolean
---@field hideInCombat boolean
---@field hideExpiringInCombat boolean
---@field buffTrackingMode BuffTrackingMode
---@field outsideInstancesMode BuffTrackingMode|"default"
---@field combatMode BuffTrackingMode|"default"
---@field levelingMode BuffTrackingMode|"default"
---@field hideAllInVehicle boolean
---@field hideWhileMounted boolean
---@field hideOnTaxi boolean
---@field hideInLegacyInstances boolean
---@field hideWhileLeveling boolean
---@field showMissingCountOnly boolean
---@field petPassiveOnlyInCombat boolean
---@field bronzeHideInCombat boolean
---@field druidIgnoreTravelForm boolean
---@field optionsPanelZoom? number Percent. nil: the default for the screen height
---@field showLoginMessages boolean
---@field requestBuffInChat boolean
---@field chatRequestCooldown boolean
---@field chatRequestMessages table<string, string>
---@field dkRunePreferences table<number, table<string, table<number, boolean>>>
---@field roguePoisonPreferences table
---@field minimap table
---@field externals ExternalsSettings
---@field combatBuffs TrackerSettings
---@field defaults DefaultSettings
---@field categoryVisibility CategoryVisibility
---@field categorySettings AllCategorySettings
---@field detachedIcons? DetachedIcons
---@field buffSounds? table<string, string>
---@field readyCheckOnlyOverrides? table<string, boolean>
---@field groupCast? table<string, boolean> Buff key -> cast the group rank that uses a reagent
---@field rememberedConsumables? table<number, table<string, number>> Memory key -> category -> spell ID
---@field rememberedPets? table<number, number> Memory key -> summon spell of the last pet out
---@field customAnchorFrames? string[]
---@field position? CategoryPosition

---@type BRProfile
BR.defaults = {
    enabledBuffs = {},
    -- User loadout reminders for a talent, a talent loadout, or an equipment set, by rule key.
    loadoutReminders = {},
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
    hideAllInVehicle = false,
    hideWhileMounted = false,
    hideOnTaxi = true,
    hideInLegacyInstances = true,
    hideWhileLeveling = false,
    showMissingCountOnly = false,
    petPassiveOnlyInCombat = false,
    bronzeHideInCombat = false,
    druidIgnoreTravelForm = true, -- hide the wrong form reminder in travel form or on a mount
    showLoginMessages = true,
    requestBuffInChat = true,
    chatRequestCooldown = true,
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

    minimap = {
        hide = true,
    },

    -- Externals: a display of present auras, the inverse of the reminder pipeline. The
    -- game renders it through an AuraContainer, so it shows auras that the addon cannot read.
    -- The engine plays the sound when the aura lands, because no Lua code can see that
    -- happen. The no-sound sentinel in `sounds` silences one entry.
    externals = NewTrackerDefaults(-180, { sounds = {} }),

    combatBuffs = NewTrackerDefaults(-240),

    -- Global defaults. A category inherits them unless it overrides them.
    ---@type DefaultSettings
    defaults = {
        -- Appearance
        iconSize = 64,
        -- iconWidth is absent: nil means the same as iconSize.
        -- Text sizes count screen pixels.
        countTextSize = BR.ByClient({ retail = 20, forever = 20 }),
        missingTextSize = BR.ByClient({ retail = 12, forever = 13 }), -- "NO X" labels
        captionTextSize = BR.ByClient({ retail = 16, forever = 16 }), -- BUFF! and loadout names below the icon
        textOutline = "OUTLINE",
        slugOutline = true,
        iconAlpha = 1,
        textAlpha = 1,
        textColor = { 1, 1, 1 },
        spacing = BR.ByClient({ retail = 8, forever = 4 }), -- px
        iconZoom = 0, -- percent, on top of the TEXCOORD_INSET crop
        borderSize = 2,
        growDirection = "CENTER", -- "LEFT", "CENTER", "RIGHT", "UP", "DOWN"
        iconsPerRow = 0, -- 0 = unlimited (single line)
        wrapDirection = "DOWN", -- "DOWN"|"UP" for horizontal growth, "RIGHT"|"LEFT" for vertical growth
        iconStyle = BR.ByClient({ retail = "modern", forever = "blizzard" }),
        -- Behavior (glow settings)
        showExpirationGlow = false,
        showMissingGlow = false,
        expirationThreshold = BR.ByClient({ retail = 15, forever = 5 }), -- minutes
        expirationShare = 25, -- percent of a buff duration, capped by expirationThreshold
        preKeyThreshold = 0, -- minutes (0 = off), in a Mythic 0 dungeon before a keystone starts
        countdownStyle = "seconds",
        roundMinutesUp = true,
        glowType = 2, -- BR.Glow.Type: Pixel=1, AutoCast=2, Border=3, Proc=4 (expiring default)
        glowSize = 2,
        showConsumablesWithoutItems = true,
        showWithoutItemsOnlyOnReadyCheck = true,
        delveFoodOnly = true,
        delveFoodTimer = false,
        mageFoodContent = "all", -- "all" | "dungeon" | "raid"
        freeConsumableMode = "override",
        freeConsumableVisibility = {
            openWorld = false,
            scenario = true,
            dungeon = true,
            raid = true,
            housing = false,
            pvp = true,
        },
        healthstoneVisibility = "readyCheck",
        healthstoneThreshold = 1,
        healthstoneLowStock = false,
        repairThreshold = 20, -- percent: the repair reminder shows below this durability
        repairHideInCombat = true,
        reagentThresholds = {}, -- WoW Forever
        reagentRestedOnly = true,
        reagentDropWarning = true, -- WoW Forever
        campLightFire = true, -- WoW Forever: the camp reminder also asks for a campfire kit
        ammoThresholdStacks = 1, -- hunters: the ammo reminder shows below this many stacks
        ammoThresholdShots = 20, -- other classes: the ammo reminder shows below this many shots
        groupCastMin = 2, -- group members who lack a buff before the click casts its group version
        driveByGreeting = "none",
        -- driveByWhisper and driveByEmoteText are absent: nil means the localized default text.
        driveByEmote = "WAVE",
        driveByAllowPvP = false,
        soulstoneVisibility = BR.SOULSTONE_DEFAULT_VISIBILITY,
        soulstoneHideCooldown = BR.ByClient({ retail = false, forever = true }),
        -- soulstonePinnedTarget is absent: nil means no pin.
        consumableDisplayMode = "sub_icons",
        itemTextSize = BR.ByClient({ retail = 15, forever = 16 }),
        consumableBadgeOnSubIcons = false,
        hideConsumableLabels = false,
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
        foodMacroBefore = "",
        foodMacroAfter = "",
        petDisplayMode = "sub_icons",
        petLabels = true,
        petLabelSize = 11,
        petSpecIconOnHover = true,
        petLabelClasses = {
            HUNTER = true,
            WARLOCK = true,
            DEATHKNIGHT = true,
            MAGE = true,
        },
        useFelDomination = false,
        -- Allowed warlock demons per content row (WARLOCK_DEMON_CHOICES keys). A row
        -- with none allows all demons. Demonology with Felguard talented ignores it.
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
        -- The demon to sacrifice in each talent group (WoW Forever), at most one.
        -- The Imp gives +Shadow damage and costs no Soul Shard. An empty row uses the preferred demon.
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
        -- The tracking spells that the reminder offers (WoW Forever), per kind.
        trackingSpells = BR.ByClient({
            retail = BR.NONE,
            forever = {
                profession = { herbs = true, minerals = true },
                racial = { treasure = true },
                class = {},
            },
        }),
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
        -- thornsRequest is absent: nil means off.
        battleShoutWithoutRage = BR.ByClient({ retail = BR.NONE, forever = "combat" }),
        battleShoutSeconds = 15, -- WoW Forever: the Battle Shout reminder warns this many seconds before the end
        -- sleepingBagSeconds is absent: nil means the expiration settings decide.
        righteousFuryShow = BR.ByClient({ retail = BR.NONE, forever = "tank" }),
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
        -- Size override of each text item in screen pixels. An absent key follows itemTextSize.
        textSizes = {},
        -- Placement of each text item: a zone plus a pixel nudge.
        textPositions = {
            count = { zone = "INSIDE_C", offsetX = 0, offsetY = 0 },
            stackCount = { zone = "INSIDE_BR", offsetX = 0, offsetY = 0 },
            statLabel = { zone = "INSIDE_TL", offsetX = 0, offsetY = 0 },
            badge = { zone = "INSIDE_L", offsetX = 0, offsetY = 0 },
            buffReminder = { zone = "BELOW_C", offsetX = 0, offsetY = 0 },
            petLabel = { zone = "BELOW_C", offsetX = 0, offsetY = 2 },
        },
    },

    ---@type CategoryVisibility
    categoryVisibility = { -- Which content types each category shows in
        raid = {
            openWorld = true,
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = true,
            raidDifficulty = {
                lfr = false,
            },
        },
        presence = {
            openWorld = true,
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = true,
            raidDifficulty = {
                lfr = false,
            },
        },
        targeted = {
            -- Forever druids keep Thorns on themselves while leveling in the open world.
            openWorld = BR.ByClient({ retail = false, forever = true }),
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = true,
        },
        self = {
            openWorld = true,
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = true,
        },
        utility = {
            openWorld = true,
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = true,
        },
        pet = {
            openWorld = true,
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = false,
        },
        loadout = {
            openWorld = true,
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = false,
        },
        consumable = {
            -- Forever players use food, stones and poisons while leveling in the open world.
            openWorld = BR.ByClient({ retail = false, forever = true }),
            dungeon = true,
            scenario = true,
            raid = true,
            housing = false,
            pvp = true,
            hideInPvPMatch = true,
            pvpType = { arena = true, bg = true },
            scenarioDifficulty = {
                delves = true,
                others = false,
            },
            dungeonDifficulty = {
                normal = false,
                heroic = false,
                mythic = true,
                mythicPlus = false,
                timewalking = false,
                follower = false,
            },
            raidDifficulty = {
                lfr = false,
                normal = true,
                heroic = true,
                mythic = true,
                raid40 = true,
                raid20 = true,
            },
        },
    },

    ---@type AllCategorySettings
    categorySettings = {
        main = {
            position = { point = "CENTER", x = 0, y = 200 },
            -- The main frame always uses the global defaults for appearance and behavior.
        },
        raid = {
            position = { point = "CENTER", x = 0, y = 260 },
            useCustomAppearance = false,
            showBuffReminder = true,
            split = false,
            priority = 1,
        },
        presence = {
            position = { point = "CENTER", x = 0, y = 220 },
            useCustomAppearance = false,
            split = false,
            priority = 2,
        },
        targeted = {
            position = { point = "CENTER", x = 0, y = 180 },
            useCustomAppearance = false,
            split = false,
            priority = 3,
        },
        self = {
            position = { point = "CENTER", x = 0, y = 140 },
            useCustomAppearance = false,
            split = false,
            priority = 4,
        },
        pet = {
            position = { point = "CENTER", x = 0, y = 100 },
            useCustomAppearance = false,
            split = false,
            priority = 5,
        },
        consumable = {
            position = { point = "CENTER", x = 0, y = 60 },
            useCustomAppearance = false,
            split = false,
            priority = 6,
        },
        utility = {
            position = { point = "CENTER", x = 0, y = -60 },
            useCustomAppearance = false,
            split = false,
            priority = 9,
        },
        custom = {
            position = { point = "CENTER", x = 0, y = 20 },
            useCustomAppearance = false,
            split = false,
            priority = 7,
        },
        loadout = {
            position = { point = "CENTER", x = 0, y = -20 },
            useCustomAppearance = false,
            split = false,
            priority = 8,
        },
    },
}
