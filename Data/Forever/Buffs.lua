local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

local L = BR.L
local Lib = BR.ForeverLib
local ARCANE_INTELLECT = Lib.ARCANE_INTELLECT
local MARK_OF_THE_WILD = Lib.MARK_OF_THE_WILD
local POWER_WORD_FORTITUDE = Lib.POWER_WORD_FORTITUDE
local DIVINE_SPIRIT = Lib.DIVINE_SPIRIT
local SHADOW_PROTECTION = Lib.SHADOW_PROTECTION
local SINGLE_TARGET_RANKS = Lib.SINGLE_TARGET_RANKS
local DEMONIC_SACRIFICE = Lib.DEMONIC_SACRIFICE
local CastHighestKnownMacro = Lib.CastHighestKnownMacro
local Take = BR.BuffCatalog.Take

local floor = math.floor
local AuraField = BR.Secret.AuraField
local Plain = BR.Secret.Plain
local CooldownsRestricted = BR.Restrictions.CooldownsRestricted
local GetTime = GetTime
local GetSpellCooldown = C_Spell.GetSpellCooldown
-- The global cooldown reads as a cooldown of up to 1.5 s.
local GLOBAL_COOLDOWN = 1.5

local REPAIR_LABEL = L["Overlay.RepairLabel"]
local REAGENT_LABEL = L["Overlay.ReagentLabel"]
local REAGENTS_TEXT = L["Overlay.Reagents"]

-- Forever has no housing, scenarios or arenas, and all its dungeons have one difficulty.
-- The raid map holds the raid difficultyIDs that Forever raids use.
---@type InstanceContent
local INSTANCE_CONTENT = {
    contentTypes = { "openWorld", "dungeon", "raid", "pvp" },
    difficulties = {
        raid = { "raid40", "raid20" },
    },
    difficultyIDs = {
        raid = {
            [9] = "raid40",
            [186] = "raid40",
            [148] = "raid20",
            [185] = "raid20",
            [226] = "raid20",
        },
    },
    titles = {
        dungeon = L["Content.AnyDungeon"],
        pvp = L["Content.Battlegrounds"],
    },
    legacyLoot = false,
    keystones = false,
}

-- One poison column per hand. Each entry is the rank 1 spell of a poison type.
local DEFAULT_POISON_PREFERENCES = {
    mainHand = {
        { spellID = 8679, enabled = true }, -- Instant
        { spellID = 2823, enabled = true }, -- Deadly
        { spellID = 13219, enabled = true }, -- Wound
        { spellID = 3408, enabled = true }, -- Crippling
        { spellID = 5761, enabled = true }, -- Mind-numbing
    },
    offHand = {
        { spellID = 2823, enabled = true }, -- Deadly
        { spellID = 8679, enabled = true }, -- Instant
        { spellID = 13219, enabled = true }, -- Wound
        { spellID = 3408, enabled = true }, -- Crippling
        { spellID = 5761, enabled = true }, -- Mind-numbing
    },
}

---@type PoisonColumn[]
local POISON_COLUMNS = {
    { key = "mainHand", label = L["Options.PoisonMainHand"] },
    { key = "offHand", label = L["Options.PoisonOffHand"] },
}

---@type PetSpells
local PET_SPELLS = {
    callPet = { 883 },
    demonSummons = { 688, 697, 712, 691 }, -- Imp, Voidwalker, Succubus, Felhunter
    demonChoices = { "imp", "voidwalker", "succubus", "felhunter" },
    -- Voidwalker first for solo play. Felhunter is learned at level 30, Imp at level 1.
    demonPreference = { "voidwalker", "felhunter", "imp", "succubus" },
    felDomination = 18708,
}

-- IsSpellKnown answers true only for the highest rank, so each list holds every rank.
local CREATE_HEALTHSTONE = { 11730, 11729, 5699, 6202, 6201 }
local CREATE_SOULSTONE = { 20757, 20756, 20755, 20752, 693 }
local SOULSTONE_ITEMS = { 16896, 16895, 16893, 16892, 5232 } -- Major to Minor
local CONJURE_MANA_GEM = { 10054, 10053, 3552, 759 } -- Ruby, Citrine, Jade, Agate
local SKYBORNE_RACIALS = { 1259705, 1259686 } -- Read Leyline (High Order), Skysight (Windshaper)
-- Water Shield, the restoration talent, comes first, so that the click and the icon prefer it.
local SHAMAN_SHIELDS = { 408510, 10432, 10431, 8134, 945, 905, 325, 324 } -- Water Shield, Lightning Shield

local SKYBORNE_AURAS = { 1259691, 1270893 } -- Attuned, Charged

---The expiration warning shows the aura that expires, not the racial that the missing state shows.
---@return number? remaining
---@return number? auraID
---@return number? duration
local function SkyborneAuraExpiration()
    for _, id in ipairs(SKYBORNE_AURAS) do
        local aura = BR.Auras.Find("player", id)
        if aura then
            local exp = AuraField(aura, "expirationTime")
            if not exp or exp <= 0 then
                return nil
            end
            return exp - GetTime(), id, AuraField(aura, "duration")
        end
    end
    return nil
end

-- All Soulstone ranks share one cooldown. A stone outside the bags still reports it.
---@return boolean ready
---@return number? readyIn
local function SoulstoneReady()
    for _, id in ipairs(SOULSTONE_ITEMS) do
        local startTime, duration = C_Item.GetItemCooldown(id)
        startTime, duration = Plain(startTime), Plain(duration)
        if startTime and duration and duration > GLOBAL_COOLDOWN then
            local readyIn = startTime + duration - GetTime()
            if readyIn > 0 then
                return false, readyIn
            end
        end
    end
    return true
end

local FEAR_WARD = 6346

---@return boolean ready
---@return number? readyIn
local function FearWardReady()
    if CooldownsRestricted() then
        return false
    end
    local info = GetSpellCooldown(FEAR_WARD)
    local duration = info and Plain(info.duration)
    local startTime = info and Plain(info.startTime)
    if not (duration and startTime) or duration <= GLOBAL_COOLDOWN then
        return true
    end
    local readyIn = startTime + duration - GetTime()
    if readyIn <= 0 then
        return true
    end
    return false, readyIn
end

local NO_STANCE = BR.NO_STANCE

---@type StanceGrid
local WARRIOR_STANCE_GRID = {
    setting = "warriorStances",
    hint = L["BuffPanel.WarriorStance.Hint"],
    choices = {
        { key = "battle", spellIDs = { 2457 } },
        { key = "defensive", spellIDs = { 71 } },
        { key = "berserker", spellIDs = { 2458 } },
    },
}

-- Bear Form and Dire Bear Form are one choice, so either known spell counts.
---@type StanceGrid
local DRUID_FORM_GRID = {
    setting = "druidForms",
    hint = L["BuffPanel.DruidForm.Hint"],
    choices = {
        { key = "bear", spellIDs = { 9634, 5487 } },
        { key = "cat", spellIDs = { 768 } },
        { key = "moonkin", spellIDs = { 24858 } },
        { key = "caster", spellIDs = {}, label = L["BuffPanel.DruidForm.Caster"], iconSpellID = 5185 },
    },
}

---Highest known spell of a choice, NO_STANCE for the caster choice, or nil if unknown.
---@param choice StanceChoice
---@return number?
local function KnownChoiceSpell(choice)
    if #choice.spellIDs == 0 then
        return NO_STANCE
    end
    return BR.GameContext.Spells.FirstKnown(choice.spellIDs)
end

---A choice counts only if the active talent group allows it and the player knows it.
---@param grid StanceGrid
---@return StanceRule
local function GridStanceRule(grid)
    local allowedSet = {}
    return {
        grid = grid,
        -- The set is reused, so a caller must read it before the next call.
        allowed = function()
            wipe(allowedSet)
            local row = BR.Visibility.GetTalentGroupRow()
            local any = false
            for _, choice in ipairs(grid.choices) do
                local known = KnownChoiceSpell(choice)
                if known and BR.Visibility.IsContentChoiceAllowed(grid.setting, row, choice.key) then
                    any = true
                    allowedSet[known] = true
                    for _, id in ipairs(choice.spellIDs) do
                        allowedSet[id] = true
                    end
                end
            end
            return any and allowedSet or nil
        end,
        castID = function()
            local row = BR.Visibility.GetTalentGroupRow()
            for _, choice in ipairs(grid.choices) do
                local known = KnownChoiceSpell(choice)
                if known and BR.Visibility.IsContentChoiceAllowed(grid.setting, row, choice.key) then
                    return known
                end
            end
            return nil
        end,
    }
end

---@type table<string, StanceRule>
local STANCE_RULES = {
    WARRIOR = GridStanceRule(WARRIOR_STANCE_GRID),
    DRUID = GridStanceRule(DRUID_FORM_GRID),
}

---@param castID number? Stance spell, or NO_STANCE to cancel the current form
---@return string
local function StanceMacro(castID)
    if castID == NO_STANCE then
        return "/cancelform"
    end
    return castID and ("/cast " .. (BR.GetSpellName(castID) or "")) or ""
end

---@return boolean
local function RighteousFuryWanted()
    local defaults = BR.profile.defaults
    return (defaults ~= nil and defaults.righteousFuryShow == "always") or BR.GameContext.Roster.IsPlayerTank()
end

-- Ice Armor is the higher rank line of Frost Armor, so both are one choice. Highest rank first.
local ICE_ARMOR_IDS = { 10220, 10219, 7320, 7302, 7301, 7300, 168 }
local MAGE_ARMOR_IDS = { 22783, 22782, 6117 }
local ALL_MAGE_ARMOR_IDS = {}
for _, list in ipairs({ ICE_ARMOR_IDS, MAGE_ARMOR_IDS }) do
    for _, id in ipairs(list) do
        ALL_MAGE_ARMOR_IDS[#ALL_MAGE_ARMOR_IDS + 1] = id
    end
end

---Highest known rank of the armor that the content row picks, else of the other armor.
---@return number?
local function PreferredMageArmor()
    local preferIce = BR.Visibility.IsContentChoiceAllowed("mageArmors", BR.Visibility.GetContentRow(), "ice")
    local first, second = MAGE_ARMOR_IDS, ICE_ARMOR_IDS
    if preferIce then
        first, second = ICE_ARMOR_IDS, MAGE_ARMOR_IDS
    end
    return BR.GameContext.Spells.FirstKnown(first) or BR.GameContext.Spells.FirstKnown(second)
end

---@class ForeverReagentRank
---@field item number
---@field icon number
---@field spells number[] Spells that use the item

---@class ForeverReagent
---@field key string Key in defaults.reagentThresholds
---@field classes ClassName[]
---@field warnBelow number Default threshold. 0 turns the warning off
---@field ranks ForeverReagentRank[] Highest first. Only the highest rank that the player knows counts

-- Vendor reagents only. A spell rank can need its own item, and a player keeps the
-- lower ranks, so only the item of the highest known rank counts.
---@type ForeverReagent[]
local REAGENTS = {
    {
        key = "arcanePowder",
        classes = { "MAGE" },
        warnBelow = 20,
        ranks = { { item = 17020, icon = 133848, spells = { 23028 } } },
    },
    {
        key = "teleportRune",
        classes = { "MAGE" },
        warnBelow = 3,
        ranks = {
            { item = 17031, icon = 134419, spells = { 3561, 3562, 3563, 3565, 3566, 3567, 1297659 } },
        },
    },
    {
        key = "portalRune",
        classes = { "MAGE" },
        warnBelow = 3,
        ranks = { { item = 17032, icon = 134421, spells = { 10059, 11416, 11417, 11418, 11419, 11420 } } },
    },
    {
        key = "lightFeather",
        classes = { "MAGE", "PRIEST" },
        warnBelow = 3,
        ranks = { { item = 17056, icon = 132917, spells = { 130, 1706 } } }, -- Slow Fall, Levitate
    },
    {
        key = "prayerCandle",
        classes = { "PRIEST" },
        warnBelow = 20,
        ranks = {
            { item = 17029, icon = 133751, spells = { 21564, 27681, 27683 } }, -- Sacred Candle
            { item = 17028, icon = 133752, spells = { 21562 } }, -- Holy Candle
        },
    },
    {
        key = "wildReagent",
        classes = { "DRUID" },
        warnBelow = 20,
        ranks = {
            { item = 17026, icon = 134412, spells = { 21850 } }, -- Wild Thornroot
            { item = 17021, icon = 133749, spells = { 21849 } }, -- Wild Berries
        },
    },
    {
        key = "rebirthSeed",
        classes = { "DRUID" },
        warnBelow = 3,
        ranks = {
            { item = 17038, icon = 133944, spells = { 20748 } }, -- Ironwood Seed
            { item = 17037, icon = 133944, spells = { 20747 } }, -- Hornbeam Seed
            { item = 17036, icon = 133944, spells = { 20742 } }, -- Ashwood Seed
            { item = 17035, icon = 133944, spells = { 20739 } }, -- Stranglethorn Seed
            { item = 17034, icon = 133944, spells = { 20484 } }, -- Maple Seed
        },
    },
    {
        key = "symbolOfKings",
        classes = { "PALADIN" },
        warnBelow = 20,
        ranks = { { item = 21177, icon = 134471, spells = { 25782, 25916, 25894, 25918, 25898 } } },
    },
    {
        key = "symbolOfDivinity",
        classes = { "PALADIN" },
        warnBelow = 3,
        ranks = { { item = 17033, icon = 135259, spells = { 19752 } } }, -- Divine Intervention
    },
    {
        key = "ankh",
        classes = { "SHAMAN" },
        warnBelow = 3,
        ranks = { { item = 17030, icon = 133439, spells = { 20608 } } },
    },
    {
        key = "fishScales",
        classes = { "SHAMAN" },
        warnBelow = 0,
        ranks = { { item = 17057, icon = 134310, spells = { 131 } } }, -- Water Breathing
    },
    {
        key = "fishOil",
        classes = { "SHAMAN" },
        warnBelow = 0,
        ranks = { { item = 17058, icon = 134844, spells = { 546 } } }, -- Water Walking
    },
    {
        key = "flashPowder",
        classes = { "ROGUE" },
        warnBelow = 10,
        ranks = { { item = 5140, icon = 134387, spells = { 1856, 1857, 27617, 457437, 1285372 } } },
    },
    {
        key = "infernalStone",
        classes = { "WARLOCK" },
        warnBelow = 3,
        ranks = { { item = 5565, icon = 135231, spells = { 1122 } } }, -- Inferno
    },
    {
        key = "demonicFigurine",
        classes = { "WARLOCK" },
        warnBelow = 0,
        ranks = { { item = 16583, icon = 134337, spells = { 18540 } } }, -- Ritual of Doom
    },
}

---The icon of the first reagent of the class, else Arcane Powder.
---@return number
local function DefaultReagentIcon()
    -- Runs at file load, before GameContext.
    local _, playerClass = UnitClass("player")
    for _, reagent in ipairs(REAGENTS) do
        for _, class in ipairs(reagent.classes) do
            if class == playerClass then
                return reagent.ranks[1].icon
            end
        end
    end
    return 133848
end

BR.REAGENTS = REAGENTS

---@type SubChoiceRow
local DRIVE_BY_ROW = {
    pick = function()
        local spellID = BR.DriveBy.Pick()
        if spellID then
            return spellID, "target"
        end
        return nil
    end,
    others = function(_, _, spellID)
        return BR.DriveBy.Others(spellID)
    end,
}

---@alias TrackingKind "profession"|"racial"|"class"

---@class TrackingSpell
---@field key string Choice key in defaults.trackingSpells[kind]
---@field spellID number
---@field kind TrackingKind
---@field form? number Stance spell that the cast needs. The game ends the tracking when the form ends

-- Minimap tracking spells, in the order of the fallback pick. The game allows one active tracking.
---@type TrackingSpell[]
BR.TRACKING_SPELLS = {
    { key = "herbs", spellID = 2383, kind = "profession" }, -- Find Herbs
    { key = "minerals", spellID = 2580, kind = "profession" }, -- Find Minerals
    { key = "treasure", spellID = 2481, kind = "racial" }, -- Find Treasure
    { key = "beasts", spellID = 1494, kind = "class" }, -- Track Beasts
    { key = "humanoids", spellID = 19883, kind = "class" }, -- Track Humanoids
    { key = "undead", spellID = 19884, kind = "class" }, -- Track Undead
    { key = "demons", spellID = 19878, kind = "class" }, -- Track Demons
    { key = "elementals", spellID = 19880, kind = "class" }, -- Track Elementals
    { key = "giants", spellID = 19882, kind = "class" }, -- Track Giants
    { key = "dragonkin", spellID = 19879, kind = "class" }, -- Track Dragonkin
    { key = "hidden", spellID = 19885, kind = "class" }, -- Track Hidden
    { key = "humanoidsCat", spellID = 5225, kind = "class", form = 768 }, -- Track Humanoids (Druid), Cat Form
    { key = "senseUndead", spellID = 5502, kind = "class" }, -- Sense Undead
    { key = "senseDemons", spellID = 5500, kind = "class" }, -- Sense Demons
}

---@type number[]
local TRACKING_SPELL_IDS = {}
for i, spell in ipairs(BR.TRACKING_SPELLS) do
    TRACKING_SPELL_IDS[i] = spell.spellID
end

---@type SubChoiceRow
local TRACKING_ROW = {
    pick = function()
        local spellID = BR.Tracking.Pick()
        if spellID then
            return spellID, "player"
        end
        return nil
    end,
    others = function(_, _, spellID)
        return BR.Tracking.Others(spellID)
    end,
}

-- Spells have ranks, and every rank ID counts as the buff. Click-to-cast casts the
-- first ID in spellID that the player knows, so each list starts with the highest rank.
-- A raid buff lists its single-target ranks before its reagent group version.
-- A single-target raid buff sets castOnMissing, so that the click casts on a member
-- who lacks the buff. groupCast lists its group ranks, highest first.
---@type BuffTables
local BUFF_TABLES = {
    ---@type RaidBuff[]
    raid = {
        {
            spellID = ARCANE_INTELLECT.auraIDs,
            castBlocked = ARCANE_INTELLECT.castBlocked,
            renewBlocked = ARCANE_INTELLECT.renewBlocked,
            blockerAuras = ARCANE_INTELLECT.blockerAuras,
            key = "intellect",
            name = L["Buff.ArcaneIntellect"],
            class = "MAGE",
            reach = "raid",
            icons = { spells = { 10157 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = ARCANE_INTELLECT.groupCast,
            chatRequestable = true,
        },
        Take("attackPower"),
        {
            spellID = DIVINE_SPIRIT.auraIDs,
            castBlocked = DIVINE_SPIRIT.castBlocked,
            renewBlocked = DIVINE_SPIRIT.renewBlocked,
            blockerAuras = DIVINE_SPIRIT.blockerAuras,
            key = "spirit",
            name = L["Buff.DivineSpirit"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 27841 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = DIVINE_SPIRIT.groupCast,
            -- A talent: only a priest who knows it sees the reminder.
            requiresKnownSpell = true,
        },
        {
            spellID = MARK_OF_THE_WILD.auraIDs,
            castBlocked = MARK_OF_THE_WILD.castBlocked,
            renewBlocked = MARK_OF_THE_WILD.renewBlocked,
            blockerAuras = MARK_OF_THE_WILD.blockerAuras,
            key = "versatility",
            name = L["Buff.MarkOfTheWild"],
            class = "DRUID",
            reach = "raid",
            icons = { spells = { 9885 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = MARK_OF_THE_WILD.groupCast,
            chatRequestable = true,
        },
        Take("paladinBlessing"),
        {
            spellID = POWER_WORD_FORTITUDE.auraIDs,
            castBlocked = POWER_WORD_FORTITUDE.castBlocked,
            renewBlocked = POWER_WORD_FORTITUDE.renewBlocked,
            blockerAuras = POWER_WORD_FORTITUDE.blockerAuras,
            key = "stamina",
            name = L["Buff.PowerWordFortitude"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 10938 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = POWER_WORD_FORTITUDE.groupCast,
            chatRequestable = true,
        },
        {
            spellID = SHADOW_PROTECTION,
            key = "shadowProtection",
            name = L["Buff.ShadowProtection"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 10958 } },
            castOnMissing = true,
            rangeCheck = "spell",
            groupCast = { { spellID = 27683, reagent = 17029 } },
            defaultEnabled = false, -- Only fights with shadow damage need it.
            chatRequestable = true,
        },
    },
    ---@type PresenceBuff[]
    presence = {
        Take("paladinAura"),
        -- The target gets the buff from a Soulstone item, so the click uses the stone in
        -- the bags, else creates one.
        {
            spellID = { 20765, 20764, 20763, 20762, 20707 }, -- Soulstone Resurrection, one per rank
            key = "soulstone",
            name = L["Buff.Soulstone"],
            class = "WARLOCK",
            reach = "raid",
            levelRequired = 18, -- Create Soulstone (Minor)
            overlayText = L["Overlay.NoSoulstone"],
            chatRequestable = true,
            readyCheckMode = BR.BuffGateSettings.SoulstoneReadyCheck,
            target = "allyOrSelf", -- solo, a warlock stones itself
            copies = "own",
            castSpellID = CREATE_SOULSTONE,
            castReady = function()
                if BR.GameContext.PLAYER_CLASS ~= "WARLOCK" then
                    return nil
                end
                local defaults = BR.profile.defaults
                if not (defaults and defaults.soulstoneHideCooldown) then
                    return nil
                end
                if CooldownsRestricted() then
                    return false
                end
                return SoulstoneReady()
            end,
            pinnedTarget = function()
                local defaults = BR.profile.defaults
                local pinned = defaults and defaults.soulstonePinnedTarget
                return pinned ~= "" and pinned or nil
            end,
            fallbackRole = "HEALER",
            clickItem = function()
                return BR.GameContext.Items.FirstOwned(SOULSTONE_ITEMS)
            end,
        },
    },
    ---@type TargetedBuff[]
    targeted = {
        {
            spellID = FEAR_WARD,
            key = "fearWard",
            name = L["Buff.FearWard"],
            class = "PRIEST",
            overlayText = L["Overlay.NoFearWard"],
            target = "allyOrSelf",
            rangeCheck = "spell",
            defaultEnabled = false,
            castReady = FearWardReady,
        },
        {
            spellID = 1328548,
            key = "oathOfLight",
            target = "allyOrSelf",
            rangeCheck = "spell",
            name = L["Buff.OathOfLight"],
            class = "PALADIN",
            overlayText = L["Overlay.NoOath"],
        },
        {
            spellID = { 9910, 9756, 8914, 1075, 782, 467 },
            key = "thorns",
            name = L["Buff.Thorns"],
            class = "DRUID",
            overlayText = L["Overlay.NoThorns"],
            levelRequired = 6, -- Thorns rank 1
            target = "tankOrSelf",
            copies = "any",
            rangeCheck = "spell",
            targetHint = L["Tooltip.TankHint"],
            chatRequestable = true,
            -- A tank of another class sees the request only when the user turns it on.
            visibilityCondition = function()
                local defaults = BR.profile.defaults
                return BR.GameContext.PLAYER_CLASS == "DRUID" or (defaults ~= nil and defaults.thornsRequest == true)
            end,
            infoTooltip = { title = L["Tooltip.TankTarget"], desc = L["Tooltip.ThornsTank.Desc"] },
        },
    },
    ---@type SelfBuff[]
    self = {
        -- spellID holds the racials for the known-spell gate. Each Skyborne race knows one of them.
        {
            spellID = SKYBORNE_RACIALS,
            buffIdOverride = SKYBORNE_AURAS,
            getExpirationInfo = SkyborneAuraExpiration,
            key = "skyborneAttunement",
            defaultEnabled = false,
            name = L["Buff.SkyborneAttunement"],
            overlayText = L["Overlay.FindLeyline"],
            icons = {
                spells = SKYBORNE_RACIALS,
                dynamic = function()
                    local id = BR.GameContext.Spells.FirstKnown(SKYBORNE_RACIALS)
                    return id and BR.Icons.GetBuffTexture(id)
                end,
            },
        },
        {
            spellID = {
                11735, -- Demon Armor
                11734,
                11733,
                1086,
                706,
                696, -- Demon Skin
                687,
            },
            key = "warlockArmor",
            icons = { spells = { 11735 } },
            name = L["Buff.WarlockArmor"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoArmor"],
        },
        Take("demonicSacrifice"),
        {
            spellID = { 11743, 2970, 132 }, -- Detect Greater, normal, Lesser Invisibility
            key = "detectInvisibility",
            name = L["Buff.DetectInvisibility"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoDetectInvisibility"],
            defaultEnabled = false, -- Only fights with invisible enemies need it.
        },
        -- The stance bar stays readable in combat, so this reminder works there.
        {
            key = "druidWrongForm",
            defaultEnabled = false,
            name = L["Buff.DruidForm"],
            class = "DRUID",
            overlayText = L["Overlay.WrongForm"],
            icons = {
                spells = { 5487, 768, 24858 }, -- Bear, Cat, Moonkin
                dynamic = function()
                    local expected = BR.StanceRules.GetExpectedDruidFormID()
                    if expected and expected ~= NO_STANCE then
                        return BR.Icons.GetBuffTexture(expected)
                    end
                    return BR.GameContext.Stances.GetCurrentStanceIcon()
                end,
            },
            -- Any known form enables the click. The caster choice cancels a form.
            castSpellID = { 9634, 5487, 768, 24858 },
            customCheck = function()
                return BR.StanceRules.IsWrongDruidForm()
            end,
            clickMacro = function()
                return StanceMacro(BR.StanceRules.GetExpectedDruidFormID())
            end,
        },
        {
            spellID = ALL_MAGE_ARMOR_IDS,
            key = "mageArmor",
            icons = {
                spells = { 10220 },
                dynamic = function()
                    local castID = PreferredMageArmor()
                    return castID and BR.Icons.GetBuffTexture(castID)
                end,
            },
            name = L["Buff.MageArmor"],
            class = "MAGE",
            overlayText = L["Overlay.NoArmor"],
            clickMacro = function(spellID)
                return "/cast " .. (BR.GetSpellName(PreferredMageArmor() or spellID) or "")
            end,
        },
        {
            spellID = {
                25296, -- Aspect of the Hawk
                14322,
                14321,
                14320,
                14319,
                14318,
                13165,
                13163, -- Aspect of the Monkey
                20190, -- Aspect of the Wild
                20043,
                1299447, -- Aspect of the Beast
                1299446,
                1299445,
                13161,
                5118, -- Aspect of the Cheetah
                13159, -- Aspect of the Pack
            },
            key = "hunterAspect",
            icons = { spells = { 25296 } },
            name = L["Buff.HunterAspect"],
            class = "HUNTER",
            overlayText = L["Overlay.NoAspect"],
        },
        {
            spellID = { 10952, 10951, 1006, 602, 7128, 588 },
            key = "innerFire",
            name = L["Buff.InnerFire"],
            class = "PRIEST",
            overlayText = L["Overlay.NoInnerFire"],
        },
        {
            spellID = 25780,
            key = "righteousFury",
            name = L["Buff.RighteousFury"],
            class = "PALADIN",
            overlayText = L["Overlay.NoRighteousFury"],
            visibilityCondition = RighteousFuryWanted,
            infoTooltip = { title = L["Tooltip.TankOnly"], desc = L["Tooltip.RighteousFuryTank.Desc"] },
        },
        Take("roguePoisons"),
        -- The stance bar shows Shadowform, and it stays readable in combat.
        {
            key = "shadowform",
            name = L["Buff.Shadowform"],
            class = "PRIEST",
            overlayText = L["Overlay.NoForm"],
            icons = { textures = { 136200 } }, -- spell_shadow_shadowform
            requiresSpellID = BR.SHADOWFORM_SPELL_ID,
            castSpellID = BR.SHADOWFORM_SPELL_ID,
            expiryWarning = "never",
            customCheck = function()
                return not BR.GameContext.Stances.IsShadowFormActive()
            end,
        },
        {
            spellID = { 19312, 19311, 19310, 19309, 19308, 18137 },
            key = "shadowguard",
            name = L["Buff.Shadowguard"],
            class = "PRIEST",
            overlayText = L["Overlay.NoShadowguard"],
            defaultEnabled = false,
        },
        Take("shamanImbue"),
        Take("warlockStone"),
        {
            spellID = { 19266, 19265, 19264, 19262, 19261, 2652 },
            key = "touchOfWeakness",
            name = L["Buff.TouchOfWeakness"],
            class = "PRIEST",
            overlayText = L["Overlay.NoTouchOfWeakness"],
            defaultEnabled = false,
        },
        {
            spellID = { 20906, 20905, 19506, 1299348, 1299346 },
            key = "trueshotAura",
            name = L["Buff.TrueshotAura"],
            class = "HUNTER",
            overlayText = L["Overlay.NoAura"],
        },
        -- The stance bar stays readable in combat, so this reminder works there.
        {
            key = "warriorWrongStance",
            defaultEnabled = false,
            name = L["Buff.WarriorStance"],
            class = "WARRIOR",
            overlayText = L["Overlay.WrongStance"],
            icons = {
                spells = { 2457, 71, 2458 }, -- Battle, Defensive, Berserker
                dynamic = function()
                    local current = BR.GameContext.Stances.GetCurrentStanceIcon()
                    if current then
                        return current
                    end
                    local expected = BR.StanceRules.GetExpectedWarriorStanceID()
                    return expected and BR.Icons.GetBuffTexture(expected)
                end,
            },
            castSpellID = 2457, -- Battle Stance: known from level 1
            customCheck = function()
                return BR.StanceRules.IsWrongWarriorStance()
            end,
            clickMacro = function()
                return StanceMacro(BR.StanceRules.GetExpectedWarriorStanceID())
            end,
        },
        {
            spellID = SHAMAN_SHIELDS,
            key = "lightningShield",
            name = L["Buff.WaterLightningShield"],
            class = "SHAMAN",
            icons = {
                spells = { 10432 }, -- Lightning Shield
                dynamic = function()
                    local id = BR.GameContext.Spells.FirstKnown(SHAMAN_SHIELDS)
                    return id and BR.Icons.GetBuffTexture(id)
                end,
            },
            overlayText = L["Overlay.NoShield"],
        },
    },
    ---@type SelfBuff[]
    pet = {
        {
            key = "petPassive",
            name = L["Buff.PetPassive"],
            overlayText = L["Overlay.PassivePet"],
            icons = { textures = { 132311 } },
            customCheck = function()
                return BR.PetHelpers.IsPetOnPassive()
            end,
            combatVisibility = BR.BuffGateSettings.PetPassiveCombat,
        },
        -- A hunter tames the first pet at level 10, where Call Pet is learned.
        {
            key = "hunterPet",
            name = L["Buff.HunterPet"],
            class = "HUNTER",
            overlayText = L["Overlay.NoPet"],
            icons = { textures = { 132161 } }, -- Call Pet
            requiresSpellID = 883,
            groupId = "pets",
            customCheck = function()
                return not UnitExists("pet") or UnitIsDead("pet") or nil
            end,
        },
        {
            key = "warlockPet",
            name = L["Buff.WarlockDemon"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoPet"],
            icons = { textures = { 136218 } }, -- Summon Imp
            requiresSpellID = 688, -- Summon Imp
            petSacrifice = DEMONIC_SACRIFICE,
            suppressedByEntry = "demonicSacrifice",
            groupId = "pets",
            customCheck = function()
                return not UnitExists("pet")
            end,
        },
        {
            key = "warlockWrongPet",
            name = L["Buff.WrongDemon"],
            class = "WARLOCK",
            overlayText = L["Overlay.WrongPet"],
            icons = { textures = { 136217 } }, -- Summon Felhunter
            groupId = "pets",
            -- The setup reminder picks the demons, and a summon can cancel the sacrifice.
            petSacrifice = DEMONIC_SACRIFICE,
            suppressedByEntry = "demonicSacrifice",
            customCheck = function()
                local defaults = BR.profile.defaults
                if defaults and defaults.warlockWrongDemon == false then
                    return false
                end
                return BR.PetHelpers.IsWrongDemonPet()
            end,
            getPetActions = function()
                return BR.PetHelpers.GetDesiredWarlockDemonList()
            end,
        },
    },
    custom = {},
    loadout = {},
    ---@type ConsumableBuff[]
    consumable = {
        Take("elixir"),
        {
            spellID = {
                17626, -- Flask of the Titans
                17627, -- Distilled Wisdom
                17628, -- Supreme Power
                17629, -- Chromatic Resistance
                17624, -- Petrification
            },
            icons = { spells = { 17626, 17627, 17628, 17629 } },
            key = "flask",
            name = L["Buff.Flask"],
            overlayText = L["Overlay.NoFlask"],
            groupId = "flask",
            consumableCategory = "flask",
            disabledInCompetitivePvP = true,
        },
        -- The list holds each aura that a food item gives. Icon 136000 also catches the
        -- older Well Fed auras that no item gives.
        {
            spellID = {
                1248406, -- Well Fed (Stamina)
                1248420, -- Well Fed (Agility)
                1248421, -- Well Fed (Intellect)
                1248422, -- Well Fed (Strength)
                1302064, -- Well Fed (Strength)
                1249519, -- Well Fed (Attack Power)
                1249520, -- Well Fed (Spell Damage)
                1249521, -- Well Fed (Fishing)
                1249523, -- Well Fed (Critical Strike)
                1319310, -- Well Fed (Armor)
                1225779, -- Well Fed (Agility and Stamina)
                1248688, -- Well Fed (movement speed in Westfall)
                1294007, -- Well Fed (movement speed in Hyjal)
                1249907, -- Well Fed (Herbalism, Goldthorn Tea)
                1249926, -- Well Fed (Spirit, smoothies)
                1249927, -- Well Fed (Healing Power, teas)
                19705, -- Well Fed (Stamina and Spirit)
                19706,
                19708,
                19709,
                19710,
                19711,
                25661, -- Increased Stamina (Dirge's Kickin' Chimaerok Chops)
                18191, -- Increased Stamina (Windblossom Berries)
                18125, -- Blessed Sunfruit
                18141, -- Blessed Sunfruit Juice
                15852, -- Dragonbreath Chili
            },
            buffIconID = 136000,
            icons = { textures = { 133943 } },
            key = "food",
            name = L["Buff.Food"],
            overlayText = L["Overlay.NoFood"],
            groupId = "food",
            consumableCategory = "food",
            disabledInCompetitivePvP = true,
        },
        -- A healthstone is unique and has one use. No Soulwell exists.
        {
            itemID = {
                9421, -- Major Healthstone
                19012,
                19013,
                5510, -- Greater Healthstone
                19010,
                19011,
                5509, -- Healthstone
                19008,
                19009,
                5511, -- Lesser Healthstone
                19006,
                19007,
                5512, -- Minor Healthstone
                19004,
                19005,
            },
            key = "healthstone",
            name = L["Buff.Healthstone"],
            casterClass = "WARLOCK",
            overlayText = L["Overlay.NoStone"],
            groupId = "healthstone",
            icons = { textures = { 135230 } },
            freeConsumable = true,
            readyCheckMode = BR.BuffGateSettings.HealthstoneReadyCheck,
            chatRequestable = true,
            clickMacro = function()
                return CastHighestKnownMacro(CREATE_HEALTHSTONE)
            end,
        },
        {
            itemID = {
                8008, -- Mana Ruby
                8007, -- Mana Citrine
                5513, -- Mana Jade
                5514, -- Mana Agate
            },
            key = "manaGem",
            name = L["Buff.ManaGem"],
            casterClass = "MAGE",
            overlayText = L["Overlay.NoGem"],
            icons = { textures = { 134128 } },
            freeConsumable = true,
            readyCheckMode = BR.BuffGateSettings.HealthstoneReadyCheck,
            visibilityCondition = function()
                return BR.GameContext.PLAYER_CLASS == "MAGE"
                    and BR.GameContext.Spells.FirstKnown(CONJURE_MANA_GEM) ~= nil
            end,
            clickMacro = function()
                return CastHighestKnownMacro(CONJURE_MANA_GEM)
            end,
        },
        Take("scroll"),
        -- Create Soulstone has no cooldown, so a stone can wait in the bags while the last one is on a target.
        {
            itemID = SOULSTONE_ITEMS,
            key = "soulstoneItem",
            name = L["Buff.SoulstoneItem"],
            casterClass = "WARLOCK",
            overlayText = L["Overlay.NoSoulstoneInBags"],
            icons = { spells = { 693 } }, -- Create Soulstone (Minor)
            defaultEnabled = false,
            suppressedByEntry = "soulstone", -- the Soulstone click creates a stone too
            visibilityCondition = function()
                return BR.GameContext.PLAYER_CLASS == "WARLOCK"
                    and BR.GameContext.Spells.FirstKnown(CREATE_SOULSTONE) ~= nil
            end,
            clickMacro = function()
                return CastHighestKnownMacro(CREATE_SOULSTONE)
            end,
        },
        {
            checkWeaponEnchant = true,
            enchantDuration = 1800, -- seconds
            key = "weaponBuff",
            name = L["Buff.Weapon"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 134727, 135252 } }, -- Brilliant Wizard Oil, Dense Sharpening Stone
            consumableCategory = "weapon",
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted
            end,
            disabledInCompetitivePvP = true,
        },
        {
            checkWeaponEnchantOH = true,
            enchantDuration = 1800, -- seconds
            key = "weaponBuffOH",
            name = L["Buff.WeaponOH"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 134727, 135252 } }, -- Brilliant Wizard Oil, Dense Sharpening Stone
            consumableCategory = "weapon",
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted and BR.GameContext.Equipment.HasOffHandWeapon()
            end,
            disabledInCompetitivePvP = true,
        },
    },
    ---@type UtilityBuff[]
    utility = {
        Take("camp"),
        Take("sleepingBag"),
        -- spellID gives the click overlay a known spell. PreClick replaces it with the pick.
        {
            key = "driveByBuffs",
            defaultEnabled = false, -- The click casts on strangers.
            name = L["Buff.DriveByBuffs"],
            spellID = SINGLE_TARGET_RANKS,
            icons = {
                spells = { 10157, 10938, 9885 },
                dynamic = function()
                    local spellID = BR.DriveBy.Pick()
                    return spellID and BR.Icons.GetBuffTexture(spellID)
                end,
            },
            overlayText = L["Overlay.DriveBy"],
            infoTooltip = { title = L["Buff.DriveByBuffs"], desc = L["Tooltip.DriveBy.Desc"] },
            castUnit = "target",
            subChoices = DRIVE_BY_ROW,
            clickSpell = function()
                return BR.DriveBy.Pick()
            end,
            customCheck = function()
                return BR.DriveBy.Pick() ~= nil
            end,
        },
        Take("lowAmmo"),
        {
            key = "lowReagents",
            name = L["Buff.LowReagents"],
            icons = {
                textures = { DefaultReagentIcon() },
                dynamic = function()
                    local reagent = BR.Reagents.Low()
                    return reagent and reagent.icon
                end,
            },
            overlayText = REAGENTS_TEXT,
            overlayTextFn = function()
                local _, count = BR.Reagents.Low()
                return count and (REAGENT_LABEL .. "\n" .. count) or REAGENTS_TEXT
            end,
            tooltipItemID = function()
                local reagent = BR.Reagents.Low()
                return reagent and reagent.item
            end,
            tooltipLines = function(tooltip)
                BR.Reagents.AddTooltipLines(tooltip)
            end,
            customCheck = function()
                local defaults = BR.profile.defaults
                local restedOnly = not defaults or defaults.reagentRestedOnly ~= false
                local dropWarning = not defaults or defaults.reagentDropWarning ~= false
                if
                    restedOnly
                    and not BR.GameContext.IsResting()
                    and not (dropWarning and BR.Reagents.IsWindowOpen())
                then
                    return false
                end
                return BR.Reagents.Low() ~= nil
            end,
            combatVisibility = "hideInCombat",
        },
        {
            key = "repairGear",
            defaultEnabled = false,
            name = L["Buff.RepairGear"],
            icons = { textures = { 136241 } }, -- Trade_BlackSmithing
            overlayText = L["Overlay.Repair"],
            -- floor, not round: 84.9% must never read as the 85% threshold it crossed.
            overlayTextFn = function()
                return REPAIR_LABEL .. "\n" .. floor(BR.GameContext.Equipment.GetLowestDurability() * 100) .. "%"
            end,
            customCheck = function()
                return BR.GameContext.Equipment.GetLowestDurability()
                    < (BR.Config.Get("defaults.repairThreshold", 20) / 100)
            end,
            combatVisibility = BR.BuffGateSettings.RepairCombat,
        },
        {
            key = "tracking",
            name = L["Buff.Tracking"],
            spellID = TRACKING_SPELL_IDS,
            icons = {
                spells = { 2383, 2580, 1494 },
                dynamic = function()
                    local spellID = BR.Tracking.Pick()
                    return spellID and BR.Icons.GetBuffTexture(spellID)
                end,
            },
            overlayText = L["Overlay.NoTracking"],
            subChoices = TRACKING_ROW,
            clickSpell = function()
                return BR.Tracking.Pick()
            end,
            customCheck = function()
                return BR.Tracking.Pick() ~= nil and not BR.GameContext.Spells.IsTrackingActive()
            end,
            combatVisibility = "hideInCombat",
        },
    },
}

-- The happiness reminder exists only on a client with pet happiness.
local PET_HAPPINESS = Take("petHappiness")
if C_PetInfo and C_PetInfo.GetPetHappiness then
    table.insert(BUFF_TABLES.pet, 1, PET_HAPPINESS)
end

BR.BuffCatalog.AssertAllTaken()

---@type BuffData
BR.BuffData = {
    buffTables = BUFF_TABLES,
    dkRuneforges = {},
    instanceContent = INSTANCE_CONTENT,
    petSpells = PET_SPELLS,
    stanceRules = STANCE_RULES,
    poisonDefaults = DEFAULT_POISON_PREFERENCES,
    poisonColumns = POISON_COLUMNS,
    repairSources = { mounts = {}, items = {} },
}
