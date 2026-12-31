local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

local L = BR.L
local RankedSpells = BR.RankedSpells
local ARCANE_INTELLECT = RankedSpells.ARCANE_INTELLECT
local MARK_OF_THE_WILD = RankedSpells.MARK_OF_THE_WILD
local POWER_WORD_FORTITUDE = RankedSpells.POWER_WORD_FORTITUDE
local DIVINE_SPIRIT = RankedSpells.DIVINE_SPIRIT
local SHADOW_PROTECTION = RankedSpells.SHADOW_PROTECTION
local SINGLE_TARGET_RANKS = RankedSpells.SINGLE_TARGET_RANKS
local Logic = BR.BuffLogic
local DEMONIC_SACRIFICE = Logic.DemonSetup.DEMONIC_SACRIFICE

local floor = math.floor
local AuraField = BR.Secret.AuraField
local GetTime = GetTime

local REPAIR_LABEL = L["Overlay.RepairLabel"]
local REAGENT_LABEL = L["Overlay.ReagentLabel"]
local REAGENTS_TEXT = L["Overlay.Reagents"]

-- Forever has no housing, scenarios or arenas. Each of its dungeons and raids has one difficulty.
---@type InstanceContent
local INSTANCE_CONTENT = {
    contentTypes = { "openWorld", "dungeon", "raid", "pvp" },
    difficulties = {},
    difficultyIDs = {},
    titles = {
        dungeon = L["Content.AnyDungeon"],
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
    { key = "mainHand", label = L["Common.MainHand"] },
    { key = "offHand", label = L["Common.OffHand"] },
}

local DEMONS = BR.WarlockDemons

---@type PetSpells
local PET_SPELLS = {
    callPet = { 883 },
    demonSummons = { 688, 697, 712, 713, 691 }, -- Imp, Voidwalker, Succubus, Incubus, Felhunter
    -- Voidwalker first for solo play. Felhunter is learned at level 30, Imp at level 1.
    demonPreference = { DEMONS.voidwalker, DEMONS.felhunter, DEMONS.imp, DEMONS.succubus, DEMONS.incubus },
    felDomination = 18708,
    isSacrificeFodderOut = Logic.DemonSetup.IsSacrificeFodderOut,
}

---@type ManaGem[] Best gem first
local MANA_GEMS = {
    { key = "ruby", itemID = 8008, spellID = 10054 },
    { key = "citrine", itemID = 8007, spellID = 10053 },
    { key = "jade", itemID = 5513, spellID = 3552 },
    { key = "agate", itemID = 5514, spellID = 759 },
}

-- IsSpellKnown answers true only for the highest rank, so each list holds every rank.
local CREATE_HEALTHSTONE = { 11730, 11729, 5699, 6202, 6201 }
local CREATE_SOULSTONE = { 20757, 20756, 20755, 20752, 693 }
local SOULSTONE_ITEMS = { 16896, 16895, 16893, 16892, 5232 } -- Major to Minor
local CONJURE_WATER = { 10140, 10139, 10138, 6127, 5506, 5505, 5504 }
local CONJURE_FOOD = { 28612, 10145, 10144, 6129, 990, 597, 587 }
local SKYBORNE_RACIALS = { 1259705, 1259686 } -- Read Leyline (High Order), Skysight (Windshaper)
-- Water Shield, the restoration talent, comes first, so that the click and the icon prefer it.
local SHAMAN_SHIELDS = { 408510, 10432, 10431, 8134, 945, 905, 325, 324 } -- Water Shield, Lightning Shield

---@param spells number[] Conjure spells, highest rank first
---@param beneficiaries? BeneficiaryKey The classes besides the mage that use the item. nil: every class
---@return boolean
local function UsesConjure(spells, beneficiaries)
    local class = BR.GameContext.PLAYER_CLASS
    if class == "MAGE" then
        return BR.GameContext.Spells.FirstKnown(spells) ~= nil
    end
    return not beneficiaries or BR.ClassBenefits(beneficiaries, class)
end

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

local FEAR_WARD = 6346
local THORNS = { 9910, 9756, 8914, 1075, 782, 467 } -- one per rank
local FIRE_SHIELD = { 11771, 11770, 8317, 8316, 2947 } -- of the Imp, one per rank

---@return boolean ready
---@return number? readyIn
local function FearWardReady()
    local state, readyIn = BR.GameContext.Spells.CooldownState(FEAR_WARD, true)
    return state == "ready", readyIn
end

local BATTLE_SHOUT = { 25289, 11551, 11550, 11549, 6192, 5242, 6673 }

-- The usable check includes talents that change the rage cost.
---@return boolean
local function BattleShoutReady()
    local castID = BR.GameContext.Spells.FirstKnown(BATTLE_SHOUT)
    if castID == nil then
        return false
    end
    local withoutRage = BR.profile.defaults.battleShoutWithoutRage
    if withoutRage == "show" or (withoutRage == "combat" and BR.GameContext.IsInCombat()) then
        return true
    end
    return BR.GameContext.Spells.IsUsable(castID)
end

local HEADMASTERS_CHARGE = 18264
local HEADMASTERS_CHARGE_STAFFS = { 13937, 228022 }

---@return number? itemID
local function EquippedStaff()
    return BR.GameContext.Items.FirstOwned(HEADMASTERS_CHARGE_STAFFS, "equipped")
end

---@alias RighteousFuryShow "tank"|"group"|"always"|"never"

---@return boolean
local function IsRighteousFuryWanted()
    local show = BR.profile.defaults.righteousFuryShow[BR.ContentGrids.TalentGroupRow()]
    if show == "never" then
        return false
    end
    if show == "tank" then
        return BR.GameContext.Roster.IsPlayerTank()
    end
    return show == "always" or not BR.GameContext.Roster.IsAlone()
end

local NO_STANCE = BR.NO_STANCE

---@alias MageArmorKey "mage"|"ice"

-- Ice Armor is the higher rank line of Frost Armor, so both are one choice. Highest rank first.
local ICE_ARMOR_IDS = { 10220, 10219, 7320, 7302, 7301, 7300, 168 }
local MAGE_ARMOR_IDS = { 22783, 22782, 6117 }
local ALL_MAGE_ARMOR_IDS = {}
for _, list in ipairs({ ICE_ARMOR_IDS, MAGE_ARMOR_IDS }) do
    for _, id in ipairs(list) do
        ALL_MAGE_ARMOR_IDS[#ALL_MAGE_ARMOR_IDS + 1] = id
    end
end

---@type PickGrid
local MAGE_ARMOR_GRID = {
    setting = "mageArmors",
    hint = L["BuffPanel.MageArmor.Hint"],
    choices = {
        { key = "mage", label = L["BuffPanel.MageArmor.Mage"], iconSpellID = MAGE_ARMOR_IDS[1] },
        { key = "ice", label = L["BuffPanel.MageArmor.Ice"], iconSpellID = ICE_ARMOR_IDS[1] },
    },
    rows = "content",
    pick = "exactlyOne",
}

---Highest known rank of the armor that the content row picks, else of the other armor.
---@return number?
local function PreferredMageArmor()
    local preferIce = BR.profile.defaults.mageArmors[BR.ContentGrids.ContentRow()].ice
    local first, second = MAGE_ARMOR_IDS, ICE_ARMOR_IDS
    if preferIce then
        first, second = ICE_ARMOR_IDS, MAGE_ARMOR_IDS
    end
    return BR.GameContext.Spells.FirstKnown(first) or BR.GameContext.Spells.FirstKnown(second)
end

local WEAPON = Enum.ItemWeaponSubclass

-- Weapon subclass -> scroll items, best first.
---@type table<number, number[]>
local IMBUE_SCROLLS = {
    [WEAPON.Staff] = {
        277502, -- Precision
        277500, -- Greater Flame
        277501, -- Greater Frost
        277494, -- Accuracy
        277497, -- Flame
        277485, -- Frost
        277486, -- Striking
        274947, -- Lesser Flame
        277503, -- Spellbreak
        277496, -- Balefrost
        277487, -- Baleflame
        277495, -- Quickening
    },
    [WEAPON.Dagger] = {
        277498, -- Manablade
        277488, -- Iceknife
        275067, -- Chillknife
    },
    [WEAPON.Sword1H] = {
        277489, -- Spark
    },
}

---@return number? itemID
local function PickImbueScroll()
    local scrolls = IMBUE_SCROLLS[BR.GameContext.Equipment.GetWeaponSubclass(BR.HandSlot.MainHand)]
    return scrolls and BR.GameContext.Items.FirstUsable(scrolls)
end

---@type number[]
local MISC_AURAS = {}
---@type table<number, ConsumableStackSlot[]>
local MISC_STACK_SLOTS = {}
-- Aura spell ID and the stack slot of each consumable. The item use spell is the aura.
---@type { [1]: number, [2]: ConsumableStackSlot }[]
local MISC_CONSUMABLES = {
    { 24382, "zanza" }, -- Spirit of Zanza
    { 16323, "jujuPower" }, -- Juju Power
    { 16329, "firewater" }, -- Juju Might
    { 17038, "firewater" }, -- Winterfall Firewater
    { 11371, "giftOfArthas" }, -- Gift of Arthas
    { 25804, "alcohol" }, -- Rumsey Rum Black Label
    { 25722, "alcohol" }, -- Rumsey Rum Dark
    { 20875, "alcohol" }, -- Rumsey Rum
    { 22789, "alcohol" }, -- Gordok Green Grog
    { 25037, "alcohol" }, -- Rumsey Rum Light
}
for _, entry in ipairs(MISC_CONSUMABLES) do
    MISC_AURAS[#MISC_AURAS + 1] = entry[1]
    MISC_STACK_SLOTS[entry[1]] = { entry[2] }
end
-- Auras that block a consumable but have no item in the list.
MISC_STACK_SLOTS[24383] = { "zanza" } -- Swiftness of Zanza
MISC_STACK_SLOTS[24417] = { "zanza" } -- Sheen of Zanza
MISC_STACK_SLOTS[11405] = { "jujuPower" } -- Elixir of Greater Strength

---The icon of the first reagent of the class, else Arcane Powder.
---@return number
local function DefaultReagentIcon()
    -- Runs at file load, before GameContext.
    local _, playerClass = UnitClass("player")
    for _, reagent in ipairs(BR.REAGENTS) do
        for _, class in ipairs(reagent.classes) do
            if class == playerClass then
                return reagent.ranks[1].icon
            end
        end
    end
    return 133848
end

---The gems that the settings let the reminder ask for, best gem first.
---@return ManaGem[] gems
---@return boolean each The reminder asks for every gem of the list, not for one of them
local function SelectedManaGems()
    local defaults = BR.profile.defaults
    if defaults.manaGemMode ~= "each" then
        return MANA_GEMS, false
    end
    local gems = {}
    for _, gem in ipairs(MANA_GEMS) do
        if defaults.manaGems[gem.key] then
            gems[#gems + 1] = gem
        end
    end
    return gems, true
end

---The known gems that the reminder asks for, best gem first.
---@return ManaGem[]
local function MissingManaGems()
    local gems, each = SelectedManaGems()
    local missing = {}
    for _, gem in ipairs(gems) do
        local owned = BR.GameContext.Items.Count(gem.itemID) > 0
        if owned and not each then
            return {}
        end
        if not owned and BR.GameContext.Spells.IsKnown(gem.spellID) then
            missing[#missing + 1] = gem
        end
    end
    return each and missing or { missing[1] }
end

---@return ManaGem[]
local function SampleManaGems()
    local gems, each = SelectedManaGems()
    return each and gems or { gems[1] }
end

---The gem that a click conjures.
---@return ManaGem?
local function NextManaGem()
    return MissingManaGems()[1]
end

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

-- Spells have ranks, and every rank ID counts as the buff. The first ID in spellID that
-- the player knows is the default cast, so each list starts with the highest rank.
-- A raid buff lists its single-target ranks before its reagent group version.
-- A single-target raid buff sets castOnMissing, so that the click casts on a member
-- who lacks the buff.
---@type BuffTables
local BUFF_TABLES = {
    ---@type RaidBuff[]
    raid = {
        {
            spellID = ARCANE_INTELLECT.auraIDs,
            rankedSpell = ARCANE_INTELLECT,
            key = "intellect",
            name = L["Buff.ArcaneIntellect"],
            class = "MAGE",
            reach = "raid",
            icons = { spells = { 10157 } },
            castOnMissing = true,
            rangeCheck = "spell",
            castMemory = "soleCaster",
            assumedDuration = 3600,
            chatRequestable = true,
        },
        {
            spellID = BATTLE_SHOUT,
            key = "attackPower",
            name = L["Buff.BattleShout"],
            class = "WARRIOR",
            reach = "raid",
            requiresKnownSpell = true,
            visibilityCondition = BattleShoutReady,
            castMemory = "soleCaster",
            assumedDuration = 120,
            expiryWarning = "inCombat",
            expiryLead = "battleShoutSeconds",
        },
        {
            spellID = DIVINE_SPIRIT.auraIDs,
            rankedSpell = DIVINE_SPIRIT,
            key = "spirit",
            name = L["Buff.DivineSpirit"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 27841 } },
            castOnMissing = true,
            rangeCheck = "spell",
            castMemory = "soleCaster",
            assumedDuration = 3600,
            -- A talent: only a priest who knows it sees the reminder.
            requiresKnownSpell = true,
        },
        {
            spellID = MARK_OF_THE_WILD.auraIDs,
            rankedSpell = MARK_OF_THE_WILD,
            key = "versatility",
            name = L["Buff.MarkOfTheWild"],
            class = "DRUID",
            reach = "raid",
            icons = { spells = { 9885 } },
            castOnMissing = true,
            rangeCheck = "spell",
            castMemory = "soleCaster",
            assumedDuration = 3600,
            chatRequestable = true,
        },
        -- A member wants the blessing of their class list, unless they have one from the player.
        {
            spellID = Logic.Blessings.ALL_BLESSING_IDS,
            key = "paladinBlessing",
            name = L["Buff.PaladinBlessing"],
            class = "PALADIN",
            reach = "raid",
            icons = { spells = { 25291 } },
            castOnMissing = true,
            rangeCheck = "spell",
            requiresKnownSpell = true,
            classChoices = Logic.Blessings.PALADIN_BLESSING_GRID,
            subChoices = {
                pick = Logic.Blessings.BlessingPick,
                others = Logic.Blessings.OtherBlessings,
            },
            levelRequired = 4, -- Blessing of Might rank 1
            chatRequestable = true,
            chatRequestChoices = Logic.Blessings.REQUEST,
            tooltipLines = Logic.Blessings.AddPendingLine,
            target = function()
                return BR.profile.defaults.paladinBlessingScope == "self" and "self" or "group"
            end,
        },
        {
            spellID = POWER_WORD_FORTITUDE.auraIDs,
            rankedSpell = POWER_WORD_FORTITUDE,
            key = "stamina",
            name = L["Buff.PowerWordFortitude"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 10938 } },
            castOnMissing = true,
            rangeCheck = "spell",
            castMemory = "soleCaster",
            assumedDuration = 3600,
            chatRequestable = true,
        },
        {
            spellID = SHADOW_PROTECTION.auraIDs,
            rankedSpell = SHADOW_PROTECTION,
            key = "shadowProtection",
            name = L["Buff.ShadowProtection"],
            class = "PRIEST",
            reach = "raid",
            icons = { spells = { 10958 } },
            castOnMissing = true,
            rangeCheck = "spell",
            defaultEnabled = false, -- Only fights with shadow damage need it.
            chatRequestable = true,
        },
    },
    ---@type PresenceBuff[]
    presence = {
        {
            spellID = Logic.PaladinAuras.ALL_PALADIN_AURA_IDS,
            key = "paladinAura",
            name = L["Buff.PaladinAura"],
            class = "PALADIN",
            reach = "party",
            icons = {
                spells = { 10293 },
                dynamic = function()
                    local _, castID = Logic.PaladinAuras.WantedPaladinAura()
                    return castID and BR.Icons.GetBuffTexture(castID)
                end,
            },
            overlayText = L["Overlay.NoAura"],
            expiryWarning = "never", -- A paladin aura has no duration.
            casterCheck = Logic.PaladinAuras.CheckOwnPaladinAura,
            choiceOrder = Logic.PaladinAuras.PALADIN_AURA_GRID,
            chatRequestable = true,
            click = {
                kind = "spell",
                spell = function()
                    local _, castID = Logic.PaladinAuras.WantedPaladinAura()
                    return castID or BR.GameContext.Spells.FirstKnown(Logic.PaladinAuras.ALL_PALADIN_AURA_IDS)
                end,
            },
            infoTooltip = { title = L["Tooltip.PaladinDuplicate"], desc = L["Tooltip.PaladinAuraDuplicate.Desc"] },
        },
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
            readyCheckSetting = "soulstoneVisibility",
            target = "allyOrSelf", -- solo, a warlock stones itself
            copies = "own",
            castSpellID = CREATE_SOULSTONE,
            castReady = function()
                if BR.GameContext.PLAYER_CLASS ~= "WARLOCK" then
                    return nil
                end
                if not BR.profile.defaults.soulstoneHideCooldown then
                    return nil
                end
                -- All Soulstone ranks share one cooldown. A stone outside the bags still reports it.
                local state, readyIn = BR.GameContext.Items.CooldownState(SOULSTONE_ITEMS[1], true)
                return state == "ready", readyIn
            end,
            pinnedTarget = "soulstonePinnedTarget",
            fallbackRole = "HEALER",
            click = {
                kind = "item",
                item = function()
                    return BR.GameContext.Items.FirstOwned(SOULSTONE_ITEMS)
                end,
            },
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
            spellID = THORNS,
            key = "thorns",
            name = L["Buff.Thorns"],
            class = "DRUID",
            overlayText = L["Overlay.NoThorns"],
            levelRequired = 6, -- Thorns rank 1
            target = "tankOrSelf",
            copies = "any",
            coveredBy = FIRE_SHIELD,
            rangeCheck = "spell",
            targetHint = L["Tooltip.TankHint"],
            chatRequestable = true,
            -- A tank of another class sees the request only when the user turns it on.
            visibilityCondition = function()
                return BR.GameContext.PLAYER_CLASS == "DRUID" or BR.profile.defaults.thornsRequest
            end,
            infoTooltip = { title = L["Tooltip.TankTarget"], desc = L["Tooltip.ThornsTank.Desc"] },
        },
        {
            spellID = FIRE_SHIELD,
            key = "fireShield",
            name = L["Buff.FireShield"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoFireShield"],
            target = "tankOrSelf",
            castBy = "pet",
            copies = "any",
            coveredBy = THORNS,
            targetHint = L["Tooltip.TankHint"],
            infoTooltip = { title = L["Tooltip.TankTarget"], desc = L["Tooltip.FireShieldTank.Desc"] },
        },
    },
    ---@type SelfBuff[]
    self = {
        -- spellID holds the racials for the known-spell gate. Each Skyborne race knows one of them.
        {
            spellID = SKYBORNE_RACIALS,
            detect = { kind = "aura", auraIDs = SKYBORNE_AURAS, expiry = SkyborneAuraExpiration },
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
            spellID = HEADMASTERS_CHARGE,
            key = "headmastersCharge",
            name = L["Buff.HeadmastersCharge"],
            overlayText = L["Overlay.UseStaff"],
            icons = { spells = { HEADMASTERS_CHARGE } },
            -- The aura drops when the staff is unequipped, so the reminder needs it equipped.
            detect = {
                kind = "custom",
                isMissing = function()
                    local itemID = EquippedStaff()
                    if not itemID then
                        return nil
                    end
                    if BR.Auras.Has("player", HEADMASTERS_CHARGE) then
                        return false
                    end
                    if not BR.GameContext.Items.IsOffCooldown(itemID) then
                        return nil
                    end
                    return true
                end,
                auraIDs = HEADMASTERS_CHARGE,
            },
            click = { kind = "item", item = EquippedStaff },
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
            castMemory = "always",
            assumedDuration = 1800,
        },
        -- One reminder for the whole setup, because the order of the steps matters: a
        -- sacrifice kills the linked demon. The link ends with its demon, so each summon needs a new cast.
        {
            spellID = DEMONIC_SACRIFICE.spellID,
            pickGrid = Logic.DemonSetup.SACRIFICE_GRID,
            key = "demonicSacrifice",
            name = L["Buff.DemonicSacrificeSoulLink"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoSacrifice"],
            overlayTextFn = Logic.DemonSetup.DemonSetupOverlayText,
            icons = {
                spells = { DEMONIC_SACRIFICE.spellID, Logic.DemonSetup.SOUL_LINK },
                dynamic = Logic.DemonSetup.DemonSetupIcon,
            },
            requiresSpellID = DEMONIC_SACRIFICE.spellID,
            detect = {
                kind = "custom",
                isMissing = function()
                    return Logic.DemonSetup.DemonSetupStep() ~= nil
                end,
                auraIDs = Logic.DemonSetup.SETUP_AURAS,
            },
            click = {
                kind = "macroAtClick",
                text = Logic.DemonSetup.DemonSetupMacro,
                subject = Logic.DemonSetup.DemonSetupSubject,
            },
            infoTooltip = { title = L["Tooltip.DemonSetup"], desc = L["Tooltip.DemonSetup.Desc"] },
        },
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
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.StanceRules.IsWrongDruidForm()
                end,
            },
            click = {
                kind = "macroAtClick",
                text = function()
                    local castID = BR.StanceRules.GetExpectedDruidFormID()
                    if castID == NO_STANCE then
                        return "/cancelform"
                    end
                    local name = castID and BR.GetSpellName(castID)
                    return name and ("/cast " .. name)
                end,
                subject = function()
                    local castID = BR.StanceRules.GetExpectedDruidFormID()
                    if castID and castID ~= NO_STANCE then
                        return "spell", castID
                    end
                    return nil
                end,
            },
        },
        {
            spellID = ALL_MAGE_ARMOR_IDS,
            pickGrid = MAGE_ARMOR_GRID,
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
            click = { kind = "spell", spell = PreferredMageArmor },
            castMemory = "always",
            assumedDuration = 1800,
        },
        {
            key = "mageImbueScroll",
            name = L["Buff.MageImbueScroll"],
            class = "MAGE",
            overlayText = L["Overlay.NoImbue"],
            icons = {
                textures = { 134938 },
                dynamic = function()
                    local itemID = PickImbueScroll()
                    return itemID and BR.GameContext.Items.Icon(itemID)
                end,
            },
            combatVisibility = "hideInCombat",
            detect = {
                kind = "custom",
                isMissing = function()
                    if not PickImbueScroll() then
                        return nil
                    end
                    return BR.GameContext.Weapons.GetImbue(BR.HandSlot.MainHand) == nil
                end,
                expiry = function()
                    local _, remaining = BR.GameContext.Weapons.GetImbue(BR.HandSlot.MainHand)
                    return remaining
                end,
                duration = 3600, -- seconds
            },
            click = { kind = "item", item = PickImbueScroll, slot = BR.HandSlot.MainHand },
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
            castMemory = "always",
        },
        {
            spellID = { 10952, 10951, 1006, 602, 7128, 588 },
            key = "innerFire",
            name = L["Buff.InnerFire"],
            class = "PRIEST",
            overlayText = L["Overlay.NoInnerFire"],
            castMemory = "always",
            assumedDuration = 600,
        },
        {
            spellID = 25780,
            key = "righteousFury",
            name = L["Buff.RighteousFury"],
            class = "PALADIN",
            overlayText = L["Overlay.NoRighteousFury"],
            visibilityCondition = IsRighteousFuryWanted,
            castMemory = "always",
            assumedDuration = 1800,
        },
        {
            icons = {
                spells = { 8679, 2823 }, -- Instant Poison, Deadly Poison
                dynamic = Logic.Poisons.PoisonIcon,
            },
            key = "roguePoisons",
            name = L["Buff.RoguePoisons"],
            class = "ROGUE",
            overlayText = L["Overlay.ApplyPoison"],
            requiresSpellID = Logic.Poisons.POISONS_SKILL,
            combatVisibility = "hideInCombat",
            detect = {
                kind = "custom",
                isMissing = function()
                    return Logic.Poisons.HandMissingPoison() ~= nil
                end,
                expiry = Logic.Poisons.PoisonExpiry,
                duration = 1800, -- seconds
            },
            click = {
                kind = "macroAtClick",
                text = Logic.Poisons.PoisonMacro,
                subject = function()
                    local itemID = Logic.Poisons.NextPoison()
                    return itemID and "item", itemID
                end,
            },
            subChoices = {
                pick = Logic.Poisons.PickPoisonType,
                others = Logic.Poisons.OtherPoisons,
                pickItem = Logic.Poisons.NextPoison,
            },
        },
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
            detect = {
                kind = "custom",
                isMissing = function()
                    return not BR.GameContext.Stances.IsShadowFormActive()
                end,
            },
        },
        {
            spellID = { 19312, 19311, 19310, 19309, 19308, 18137 },
            key = "shadowguard",
            name = L["Buff.Shadowguard"],
            class = "PRIEST",
            overlayText = L["Overlay.NoShadowguard"],
            defaultEnabled = false,
        },
        -- Vanilla shamans do not dual-wield, so any imbue on the weapon counts.
        {
            spellID = Logic.ShamanImbue.SHAMAN_IMBUE_IDS,
            pickGrid = Logic.ShamanImbue.SHAMAN_IMBUE_GRID,
            key = "shamanImbue",
            name = L["Buff.ShamanImbue"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoImbue"],
            detect = {
                kind = "enchant",
                enchantID = Logic.ShamanImbue.SHAMAN_IMBUE_ENCHANTS,
                duration = 3600, -- seconds
            },
            visibilityCondition = function()
                return BR.GameContext.Equipment.HoldsWeapon(BR.HandSlot.MainHand)
            end,
            icons = {
                spells = { 16362, 16342, 16316, 16356 }, -- Windfury, Flametongue, Rockbiter, Frostbrand
                dynamic = function()
                    local id = Logic.ShamanImbue.ShamanImbueCastID()
                    return id and BR.Icons.GetBuffTexture(id)
                end,
            },
            click = { kind = "spell", spell = Logic.ShamanImbue.ShamanImbueCastID },
        },
        {
            spellID = Logic.WarlockStones.WARLOCK_STONE_CREATE,
            pickGrid = Logic.WarlockStones.WARLOCK_STONE_GRID,
            key = "warlockStone",
            name = L["Buff.WarlockStone"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoStone"],
            visibilityCondition = function()
                return BR.GameContext.Equipment.HoldsWeapon(BR.HandSlot.MainHand)
            end,
            detect = {
                kind = "custom",
                isMissing = Logic.WarlockStones.IsStoneMissing,
                expiry = Logic.WarlockStones.StoneExpiry,
                duration = 7200, -- seconds
            },
            icons = {
                textures = { Logic.WarlockStones.WARLOCK_STONES[1].icon, Logic.WarlockStones.WARLOCK_STONES[2].icon },
                dynamic = function()
                    return (Logic.WarlockStones.ClickStone()).icon
                end,
            },
            click = {
                kind = "macroAtClick",
                text = Logic.WarlockStones.WarlockStoneMacro,
                subject = Logic.WarlockStones.WarlockStoneSubject,
            },
        },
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
            castMemory = "soleCaster",
            assumedDuration = 1800,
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
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.StanceRules.IsWrongWarriorStance()
                end,
            },
            click = {
                kind = "spell",
                spell = function()
                    return BR.StanceRules.GetExpectedWarriorStanceID()
                end,
            },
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
            key = "petHappiness",
            name = L["Buff.PetHappiness"],
            class = "HUNTER",
            overlayText = L["Overlay.FeedPet"],
            icons = { textures = { 132165 } }, -- Feed Pet
            defaultEnabled = false, -- A content pet still fights at full damage.
            requiresSpellID = Logic.PetFeeding.FEED_PET,
            detect = {
                kind = "custom",
                isMissing = function()
                    local happiness = BR.GameContext.Pets.GetPetHappiness()
                    return happiness ~= nil and happiness < 3 and BR.GameContext.Pets.IsAlive()
                end,
            },
            click = {
                kind = "macroAtClick",
                text = Logic.PetFeeding.FeedPetMacro,
                subject = function()
                    return "spell", Logic.PetFeeding.FEED_PET
                end,
            },
        },
        {
            key = "petPassive",
            name = L["Buff.PetPassive"],
            overlayText = L["Overlay.PassivePet"],
            icons = { textures = { 132311 } },
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.GameContext.Pets.IsPassive()
                end,
            },
            click = {
                kind = "macro",
                text = function()
                    return "/petassist"
                end,
            },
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
            excludeSpellIDs = 415370, -- Lone Wolf lowers damage while a pet is out
            groupId = "pets",
            detect = {
                kind = "custom",
                isMissing = function()
                    return not BR.GameContext.Pets.IsAlive()
                end,
            },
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
            detect = {
                kind = "custom",
                isMissing = function()
                    return not BR.GameContext.Pets.Exists()
                end,
            },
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
            detect = {
                kind = "custom",
                isMissing = function()
                    if not BR.profile.defaults.warlockWrongDemon then
                        return false
                    end
                    return BR.PetSummons.IsWrongDemonPet()
                end,
            },
            getPetActions = function()
                return BR.PetSummons.GetDesiredWarlockDemonList()
            end,
        },
    },
    custom = {},
    loadout = {},
    ---@type ConsumableBuff[]
    consumable = {
        {
            detect = {
                kind = "item",
                itemIDs = {
                    22895, -- Conjured Cinnamon Roll
                    8076, -- Conjured Sweet Roll
                    8075, -- Conjured Sourdough
                    1487, -- Conjured Pumpernickel
                    1114, -- Conjured Rye
                    1113, -- Conjured Bread
                    5349, -- Conjured Muffin
                },
            },
            key = "conjuredFood",
            name = L["Buff.ConjuredFood"],
            overlayText = L["Overlay.NoFood"],
            readyCheckSetting = "conjuredFoodVisibility",
            newTagExpires = "2027-01-31",
            defaultEnabled = false,
            casterClass = "MAGE",
            icons = { spells = { 28612 } },
            freeConsumable = true,
            chatRequestable = true,
            visibilityCondition = function()
                return UsesConjure(CONJURE_FOOD)
            end,
            castSpellID = CONJURE_FOOD,
        },
        {
            detect = {
                kind = "item",
                itemIDs = {
                    8079, -- Conjured Crystal Water
                    8078, -- Conjured Sparkling Water
                    8077, -- Conjured Mineral Water
                    3772, -- Conjured Spring Water
                    2136, -- Conjured Purified Water
                    2288, -- Conjured Fresh Water
                    5350, -- Conjured Water
                },
            },
            key = "conjuredWater",
            name = L["Buff.ConjuredWater"],
            overlayText = L["Overlay.NoWater"],
            readyCheckSetting = "conjuredWaterVisibility",
            lowStock = { threshold = "conjuredWaterThreshold" },
            newTagExpires = "2027-01-31",
            casterClass = "MAGE",
            icons = { spells = { 10140 } },
            freeConsumable = true,
            chatRequestable = true,
            visibilityCondition = function()
                return UsesConjure(CONJURE_WATER, "spirit")
            end,
            castSpellID = CONJURE_WATER,
        },
        {
            spellID = Logic.Elixirs.auras,
            icons = { spells = { 17539, 17538 } }, -- Greater Arcane Elixir, Elixir of the Mongoose
            key = "elixir",
            name = L["Buff.Elixir"],
            overlayText = L["Overlay.NoElixir"],
            consumableCategory = "elixir",
            stackSlots = Logic.Elixirs.stackSlots,
            outrankedBy = Logic.Elixirs.outrankedBy,
            disabledInCompetitivePvP = true,
        },
        {
            spellID = {
                17626, -- Flask of the Titans
                17627, -- Distilled Wisdom
                17628, -- Supreme Power
                17629, -- Chromatic Resistance
                1293740, -- Natural Accuracy
                1293741, -- Natural Aggression
                1293742, -- Natural Precision
                1293743, -- Natural Swiftness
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
                1225778, -- Well Fed (Strength and Stamina)
                1225779, -- Well Fed (Agility and Stamina)
                1225780, -- Well Fed (Spell Damage, Healing Power and Stamina)
                1248688, -- Well Fed (movement speed in Westfall)
                1294007, -- Well Fed (movement speed in Hyjal)
                1249907, -- Well Fed (Herbalism, Goldthorn Tea)
                1249926, -- Well Fed (Spirit, smoothies)
                1249927, -- Well Fed (Healing Power, teas)
                19705, -- Well Fed (Stamina and Spirit)
                24870, -- Well Fed (Stamina and Spirit, holiday food)
                19706,
                19708,
                19709,
                19710,
                19711,
                470361, -- Increased Spell Damage (Darkclaw Bisque)
                470367, -- Increased Healing Power (Smoked Redgill)
                25661, -- Increased Stamina (Dirge's Kickin' Chimaerok Chops)
                18191, -- Increased Stamina (Windblossom Berries)
                18125, -- Blessed Sunfruit
                18141, -- Blessed Sunfruit Juice
            },
            detect = { kind = "icon", iconID = 136000 },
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
            detect = {
                kind = "item",
                itemIDs = {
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
            },
            key = "healthstone",
            name = L["Buff.Healthstone"],
            casterClass = "WARLOCK",
            overlayText = L["Overlay.NoStone"],
            groupId = "healthstone",
            icons = { textures = { 135230 } },
            freeConsumable = true,
            readyCheckSetting = "healthstoneVisibility",
            chatRequestable = true,
            castSpellID = CREATE_HEALTHSTONE,
        },
        {
            detect = {
                kind = "custom",
                isMissing = function()
                    return NextManaGem() ~= nil
                end,
            },
            key = "manaGem",
            name = L["Buff.ManaGem"],
            casterClass = "MAGE",
            overlayText = L["Overlay.NoGem"],
            icons = {
                textures = { 134128 },
                dynamic = function()
                    local gem = NextManaGem()
                    return gem and BR.GameContext.Items.Icon(gem.itemID)
                end,
            },
            freeConsumable = true,
            readyCheckSetting = "manaGemVisibility",
            visibilityCondition = function()
                return BR.GameContext.PLAYER_CLASS == "MAGE"
            end,
            click = {
                kind = "spell",
                spell = function()
                    local gem = NextManaGem()
                    return gem and gem.spellID
                end,
            },
            conjures = { choices = MANA_GEMS, missing = MissingManaGems, sample = SampleManaGems },
        },
        {
            spellID = MISC_AURAS,
            icons = { spells = { 17038, 16323 } }, -- Winterfall Firewater, Juju Power
            key = "misc",
            name = L["Buff.MiscConsumable"],
            overlayText = L["Overlay.NoMiscConsumable"],
            consumableCategory = "misc",
            stackSlots = MISC_STACK_SLOTS,
            disabledInCompetitivePvP = true,
        },
        {
            key = "scroll",
            name = L["Buff.Scroll"],
            overlayText = L["Overlay.UseScroll"],
            icons = {
                textures = { 134938 },
                dynamic = function()
                    local itemID = Logic.Scrolls.PickScroll()
                    return itemID and BR.GameContext.Items.Icon(itemID)
                end,
            },
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted
            end,
            detect = {
                kind = "custom",
                isMissing = function()
                    return Logic.Scrolls.PickScroll() ~= nil
                end,
            },
            click = { kind = "item", item = Logic.Scrolls.PickScroll },
        },
        -- Create Soulstone has no cooldown, so a stone can wait in the bags while the last one is on a target.
        {
            detect = { kind = "item", itemIDs = SOULSTONE_ITEMS },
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
            castSpellID = CREATE_SOULSTONE,
        },
        {
            detect = { kind = "weaponSlot", slot = BR.HandSlot.MainHand, duration = 1800 },
            key = "weaponBuff",
            name = L["Buff.Weapon"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 134727, 135252 } }, -- Brilliant Wizard Oil, Dense Sharpening Stone
            consumableCategory = "weapon",
            combatVisibility = "hideInCombat",
            disabledInCompetitivePvP = true,
        },
        {
            detect = { kind = "weaponSlot", slot = BR.HandSlot.OffHand, duration = 1800 },
            key = "weaponBuffOH",
            name = L["Buff.WeaponOH"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 134727, 135252 } }, -- Brilliant Wizard Oil, Dense Sharpening Stone
            consumableCategory = "weapon",
            combatVisibility = "hideInCombat",
            visibilityCondition = function()
                return BR.GameContext.Equipment.HasOffHandWeapon()
            end,
            disabledInCompetitivePvP = true,
        },
    },
    ---@type UtilityBuff[]
    utility = {
        {
            key = "camp",
            name = L["Buff.Camp"],
            icons = {
                spells = { Logic.Camp.CAMP_BENEFITS_ID },
                dynamic = Logic.Camp.CampIcon,
            },
            overlayText = L["Overlay.CampSit"],
            overlayTextFn = Logic.Camp.CampOverlayText,
            subChoices = {
                pick = Logic.Camp.PickBenefits,
                others = Logic.Camp.CampFeatureChoices,
            },
            click = { kind = "macro", text = Logic.Camp.CampClickMacroText },
            countdown = Logic.Camp.CampCountdownEnd,
            detect = { kind = "custom", isMissing = Logic.Camp.IsCampMissing },
            renew = { auraID = Logic.Camp.CAMP_BENEFITS_ID, isPossible = Logic.Camp.CanRenewCamp },
            upgrade = { text = L["Overlay.CampUpgrade"], isOffered = Logic.Camp.IsCampUpgradeOffered },
        },
        {
            key = "sleepingBag",
            name = L["Buff.SleepingBag"],
            icons = { textures = { C_Item.GetItemIconByID(Logic.SleepingBag.SLEEPING_BAG.itemID) or 134400 } }, -- else a question mark
            overlayText = L["Overlay.SleepingBag"],
            infoTooltip = { title = L["Buff.SleepingBag"], desc = L["Tooltip.SleepingBag.Desc"] },
            click = {
                kind = "placeItem",
                item = function()
                    return Logic.SleepingBag.SLEEPING_BAG.itemID
                end,
            },
            countdown = Logic.SleepingBag.SleepingBagRestEnd,
            detect = { kind = "custom", isMissing = Logic.SleepingBag.IsSleepingBagMissing },
            renew = {
                auraID = Logic.SleepingBag.SLEEPING_BAG.auraID,
                isPossible = Logic.SleepingBag.CanPlaceSleepingBag,
            },
            expiryLead = "sleepingBagSeconds",
        },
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
            subChoices = DRIVE_BY_ROW,
            click = {
                kind = "spell",
                spell = function()
                    return BR.DriveBy.Pick()
                end,
                unit = "target",
            },
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.DriveBy.Pick() ~= nil
                end,
            },
        },
        {
            key = "lowAmmo",
            name = L["Buff.LowAmmo"],
            icons = {
                textures = { Logic.Ammo.AMMO_ICON_ARROW },
                dynamic = Logic.Ammo.AmmoIcon,
            },
            overlayText = Logic.Ammo.AMMO_TEXT,
            overlayTextFn = Logic.Ammo.AmmoOverlayText,
            detect = { kind = "custom", isMissing = Logic.Ammo.IsAmmoLow },
            combatVisibility = "hideInCombat",
        },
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
            detect = {
                kind = "custom",
                isMissing = function()
                    local defaults = BR.profile.defaults
                    if
                        defaults.reagentRestedOnly
                        and not BR.GameContext.IsResting()
                        and not (defaults.reagentDropWarning and BR.Reagents.IsWindowOpen())
                    then
                        return false
                    end
                    return BR.Reagents.Low() ~= nil
                end,
            },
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
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.GameContext.Equipment.GetLowestDurability() < (BR.profile.defaults.repairThreshold / 100)
                end,
            },
            click = {
                kind = "macro",
                text = function()
                    return BR.RepairClick.MacroText()
                end,
                subject = function()
                    return BR.RepairClick.Subject()
                end,
                pausesCastNext = true, -- A second press of a repair mount dismounts the player.
            },
            combatVisibility = BR.BuffGateSettings.RepairCombat,
        },
        {
            key = "tracking",
            name = L["Buff.Tracking"],
            spellID = Logic.Tracking.TRACKING_SPELL_IDS,
            icons = {
                spells = { 2383, 2580, 1494 },
                dynamic = function()
                    local spellID = Logic.Tracking.Pick()
                    return spellID and BR.Icons.GetBuffTexture(spellID)
                end,
            },
            overlayText = L["Overlay.NoTracking"],
            subChoices = Logic.Tracking.TRACKING_ROW,
            click = { kind = "spell", spell = Logic.Tracking.Pick },
            detect = {
                kind = "custom",
                isMissing = function()
                    return Logic.Tracking.Pick() ~= nil and not BR.GameContext.Spells.IsTrackingActive()
                end,
            },
            combatVisibility = "hideInCombat",
        },
    },
}

-- The happiness reminder exists only on a client with pet happiness.
if not BR.Client.HasPetHappiness() then
    for i, buff in ipairs(BUFF_TABLES.pet) do
        if buff.key == "petHappiness" then
            table.remove(BUFF_TABLES.pet, i)
            break
        end
    end
end

---@type BuffData
BR.BuffData = {
    buffTables = BUFF_TABLES,
    dkRuneforges = {},
    instanceContent = INSTANCE_CONTENT,
    petSpells = PET_SPELLS,
    stanceRules = BR.ForeverStanceRules,
    poisonDefaults = DEFAULT_POISON_PREFERENCES,
    poisonColumns = POISON_COLUMNS,
    repairSources = { mounts = {}, items = {} },
    healthstoneCasts = CREATE_HEALTHSTONE,
}
