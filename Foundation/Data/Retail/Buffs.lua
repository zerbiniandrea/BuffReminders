local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

local L = BR.L
local Spec = BR.Spec

local floor = math.floor

-- The locale translates only the word. Code appends the number and "%", so a locale
-- cannot break the icon text with a bad format specifier.
local REPAIR_LABEL = L["Overlay.RepairLabel"]

local Logic = BR.BuffLogic

-- ============================================================================
-- DK RUNEFORGE DATA
-- ============================================================================

---@type DKRuneforge[]
local DK_RUNEFORGES = {
    { enchantID = 3368, spellID = 53344, key = "fallenCrusader" },
    { enchantID = 3370, spellID = 53343, key = "razorice" },
    { enchantID = 3847, spellID = 62158, key = "stoneskinGargoyle" },
    { enchantID = 6241, spellID = 326805, key = "sanguination" },
    { enchantID = 6242, spellID = 326855, key = "spellwarding" },
    { enchantID = 6244, spellID = 326977, key = "unendingThirst" },
    { enchantID = 6245, spellID = 327082, key = "apocalypse" },
}

---An Earthen dwarf has a permanent Well Fed buff from Ingest Minerals.
---@return boolean
local function IsNotEarthen()
    if not BR.playerRace then
        local _, raceToken = UnitRace("player")
        BR.playerRace = raceToken
    end
    return BR.playerRace ~= "EarthenDwarf"
end

---@type InstanceContent
local INSTANCE_CONTENT = {
    contentTypes = { "openWorld", "housing", "scenario", "dungeon", "raid", "pvp" },
    difficulties = {
        scenario = { "delves", "others" },
        dungeon = { "normal", "heroic", "mythic", "mythicPlus", "timewalking", "follower" },
        raid = { "lfr", "normal", "heroic", "mythic" },
        pvp = { "arena", "bg" },
    },
    difficultyIDs = {
        dungeon = {
            [1] = "normal",
            [2] = "heroic",
            [23] = "mythic",
            [8] = "mythicPlus", -- Mythic Keystone
            [24] = "timewalking",
            [205] = "follower",
        },
        raid = {
            [17] = "lfr",
            [14] = "normal",
            [15] = "heroic",
            [16] = "mythic",
        },
    },
    legacyLoot = true,
    keystones = true,
}

local DEMONS = BR.WarlockDemons

---@type PetSpells
local PET_SPELLS = {
    callPet = { 883, 83242, 83243, 83244, 83245 },
    stableSlots = true,
    demonFlyout = 10,
    -- Felhunter first for its interrupt.
    demonPreference = { DEMONS.felhunter, DEMONS.imp, DEMONS.voidwalker, DEMONS.sayaad },
    felguard = DEMONS.felguard.spellID,
    unbreakableBond = 1223323,
    felDomination = 333889,
}

local STANCE_BATTLE = 386164
local STANCE_BERSERKER = 386196
local STANCE_DEFENSIVE = 386208

-- Arms: Battle. Fury: Battle or Berserker (the Berserker talent replaces Battle).
-- Protection: Defensive.
local WARRIOR_EXPECTED_STANCES = {
    [Spec.WarriorArms] = { [STANCE_BATTLE] = true },
    [Spec.WarriorFury] = { [STANCE_BATTLE] = true, [STANCE_BERSERKER] = true },
    [Spec.WarriorProtection] = { [STANCE_DEFENSIVE] = true },
}

-- Only Feral and Balance need a form. Incarnation talents empower the existing
-- form and keep its stance bar slot, so the base form ID still matches.
local DRUID_EXPECTED_FORMS = {
    [Spec.DruidBalance] = 24858, -- Moonkin Form
    [Spec.DruidFeral] = 768, -- Cat Form
}
local DRUID_ALLOWED_FORMS = {}
for specId, formID in pairs(DRUID_EXPECTED_FORMS) do
    DRUID_ALLOWED_FORMS[specId] = { [formID] = true }
end

---@type table<string, StanceRule>
local STANCE_RULES = {
    WARRIOR = {
        allowed = function()
            return WARRIOR_EXPECTED_STANCES[BR.GameContext.Spec.GetPlayerSpecId()]
        end,
        castID = function()
            local specId = BR.GameContext.Spec.GetPlayerSpecId()
            if specId == Spec.WarriorProtection then
                return STANCE_DEFENSIVE
            end
            if specId == Spec.WarriorFury and BR.GameContext.Spells.IsKnown(STANCE_BERSERKER) then
                return STANCE_BERSERKER
            end
            return STANCE_BATTLE
        end,
    },
    DRUID = {
        allowed = function()
            return DRUID_ALLOWED_FORMS[BR.GameContext.Spec.GetPlayerSpecId()]
        end,
        castID = function()
            return DRUID_EXPECTED_FORMS[BR.GameContext.Spec.GetPlayerSpecId()]
        end,
    },
}

-- The saved poison preferences override this order, with an enabled flag per entry.
---@type table<ClassName, number>
local BRONZE_SPELL_OF_CLASS = {
    DEATHKNIGHT = 381732,
    DEMONHUNTER = 381741,
    DRUID = 381746,
    EVOKER = 381748,
    HUNTER = 381749,
    MAGE = 381750,
    MONK = 381751,
    PALADIN = 381752,
    PRIEST = 381753,
    ROGUE = 381754,
    SHAMAN = 381756,
    WARLOCK = 381757,
    WARRIOR = 381758,
}
local BRONZE_SPELL_IDS = {}
for _, spellID in pairs(BRONZE_SPELL_OF_CLASS) do
    BRONZE_SPELL_IDS[#BRONZE_SPELL_IDS + 1] = spellID
end
table.sort(BRONZE_SPELL_IDS)

local DEFAULT_POISON_PREFERENCES = {
    lethal = {
        { spellID = 381664, enabled = true }, -- Amplifying
        { spellID = 2823, enabled = true }, -- Deadly
        { spellID = 315584, enabled = true }, -- Instant
        { spellID = 8679, enabled = true }, -- Wound
    },
    nonLethal = {
        { spellID = 381637, enabled = true }, -- Atrophic
        { spellID = 5761, enabled = true }, -- Numbing
        { spellID = 3408, enabled = true }, -- Crippling
    },
}

---@type number[]
local POISON_AURAS = {}
for _, poisons in pairs(DEFAULT_POISON_PREFERENCES) do
    for _, poison in ipairs(poisons) do
        POISON_AURAS[#POISON_AURAS + 1] = poison.spellID
    end
end

---@type PoisonColumn[]
local POISON_COLUMNS = {
    { key = "lethal", label = L["Options.PoisonLethal"] },
    { key = "nonLethal", label = L["Options.PoisonNonLethal"] },
}

-- Repair sources of the click, in preference order. The vendors of the Tundra Mammoth
-- do not repair, so it is absent. Items repair where mounting is blocked. An old
-- engineering item can lose its use effect, so the click needs a usable item.
local REPAIR_SOURCES = {
    mounts = {
        122708, -- Grand Expedition Yak (Cousin Slowhands)
        264058, -- Mighty Caravan Brutosaur (Merchant Maku)
    },
    items = {
        132514, -- Auto-Hammer
        49040, -- Jeeves
    },
}

---@alias RuneforgeHand "mainhand"|"dw_mainhand"|"dw_offhand"

---@param hand RuneforgeHand
---@return table<number, boolean>? accepted Enchant ID -> true, nil when the spec has no runes set
local function AcceptedRunes(hand)
    local specPrefs = BR.profile.dkRunePreferences[BR.GameContext.Spec.GetPlayerSpecId()]
    return specPrefs and specPrefs[hand]
end

---@return RuneforgeHand
local function MainRuneHand()
    return BR.GameContext.Equipment.HasOffHandWeapon() and "dw_mainhand" or "mainhand"
end

---@param hand RuneforgeHand
---@return number? texture The first accepted rune
local function RuneIcon(hand)
    local accepted = AcceptedRunes(hand)
    if accepted then
        for _, rune in ipairs(DK_RUNEFORGES) do
            if accepted[rune.enchantID] then
                return BR.Icons.GetBuffTexture(rune.spellID)
            end
        end
    end
    return nil
end

---@param hand RuneforgeHand
---@param slot HandSlot
---@return boolean? wrong nil when the spec accepts no rune on the hand
local function HoldsWrongRune(hand, slot)
    local accepted = AcceptedRunes(hand)
    if not accepted or not next(accepted) then
        return nil
    end
    return not accepted[BR.GameContext.Weapons.GetPermanentEnchantID(slot)]
end

local TIDECALLERS_GUARD_ENCHANT = 7528
local CREATE_SOULWELL = 29893
local CREATE_HEALTHSTONE = 6201
local CONJURE_REFRESHMENT = 190336

---@param spellID number Weapon rite of a paladin
---@return fun(): string?
local function RiteMacro(spellID)
    return function()
        local name = BR.GetSpellName(spellID)
        return name and ("/cast " .. name .. "\n/use 16")
    end
end

---@type BuffTables
local BUFF_TABLES = {
    ---@type RaidBuff[]
    raid = {
        {
            spellID = { 1459, 432778 },
            npcSpellID = 432778,
            key = "intellect",
            name = L["Buff.ArcaneIntellect"],
            class = "MAGE",
            reach = "raid",
            levelRequired = 8,
            chatRequestable = true,
        },
        {
            spellID = 6673,
            key = "attackPower",
            name = L["Buff.BattleShout"],
            class = "WARRIOR",
            reach = "raid",
            levelRequired = 10,
            chatRequestable = true,
        },
        {
            spellID = BRONZE_SPELL_IDS,
            classSpellIDs = BRONZE_SPELL_OF_CLASS,
            castSpellID = 364342,
            key = "bronze",
            name = L["Buff.BlessingOfTheBronze"],
            class = "EVOKER",
            reach = "raid",
            levelRequired = 30,
            playersOnly = true, -- NPCs have their own bronze variant, for example 432658
            chatRequestable = true,
            combatVisibility = function()
                return BR.profile.bronzeHideInCombat and "hideInCombat" or nil
            end,
        },
        {
            spellID = { 1126, 432661 },
            npcSpellID = 432661,
            key = "versatility",
            name = L["Buff.MarkOfTheWild"],
            class = "DRUID",
            reach = "raid",
            levelRequired = 10,
            chatRequestable = true,
        },
        {
            spellID = 21562,
            key = "stamina",
            name = L["Buff.PowerWordFortitude"],
            class = "PRIEST",
            reach = "raid",
            levelRequired = 10,
            chatRequestable = true,
        },
        {
            spellID = 462854,
            key = "skyfury",
            name = L["Buff.Skyfury"],
            class = "SHAMAN",
            reach = "raid",
            levelRequired = 16,
            chatRequestable = true,
        },
    },
    ---@type PresenceBuff[]
    presence = {
        {
            -- A group-wide slow check, so it ignores the poison preferences of the rogue.
            spellID = { 381637, 5761 },
            key = "atrophicNumbingPoison",
            name = L["Buff.AtrophicNumbingPoison"],
            class = "ROGUE",
            reach = "raid",
            levelRequired = 80,
            overlayText = L["Overlay.NoDrPoison"],
            groupOnly = true, -- The "roguePoisons" self buff covers solo play.
            suppressedByEntry = "roguePoisons",
            chatRequestable = true,
        },
        {
            spellID = 465,
            key = "devotionAura",
            name = L["Buff.DevotionAura"],
            class = "PALADIN",
            reach = "raid",
            levelRequired = 10,
            overlayText = L["Overlay.NoAura"],
            chatRequestable = true,
        },
        {
            spellID = 20707,
            key = "soulstone",
            name = L["Buff.Soulstone"],
            class = "WARLOCK",
            reach = "raid",
            levelRequired = 13,
            overlayText = L["Overlay.NoSoulstone"],
            chatRequestable = true,
            readyCheckSetting = "soulstoneVisibility",
            target = "allyOrSelf",
            copies = "own",
            expiryWarning = "never",
            castReady = function()
                if BR.GameContext.PLAYER_CLASS ~= "WARLOCK" then
                    return nil
                end
                if not BR.profile.defaults.soulstoneHideCooldown then
                    return nil -- The setting is off: the aura alone decides.
                end
                local state, readyIn = BR.GameContext.Spells.CooldownState(20707, true)
                return state == "ready", readyIn
            end,
            pinnedTarget = "soulstonePinnedTarget",
            fallbackRole = "HEALER",
        },
    },
    ---@type TargetedBuff[]
    targeted = {
        {
            spellID = 53563,
            key = "beaconOfLight",
            name = L["Buff.BeaconOfLight"],
            class = "PALADIN",
            overlayText = L["Overlay.NoLight"],
            groupId = "beacons",
            requireSpecId = Spec.PaladinHoly,
            glowMode = "whenGlowing",
            excludeSpellIDs = 200025, -- Hide when Beacon of Virtue is known
            icons = { textures = { 236247 } }, -- Talents replace the spell texture.
        },
        {
            spellID = 156910,
            key = "beaconOfFaith",
            name = L["Buff.BeaconOfFaith"],
            class = "PALADIN",
            overlayText = L["Overlay.NoFaith"],
            groupId = "beacons",
            requireSpecId = Spec.PaladinHoly,
            glowMode = "whenGlowing",
            excludeSpellIDs = 200025, -- Hide when Beacon of Virtue is known
        },
        {
            spellID = 360827,
            key = "blisteringScales",
            name = L["Buff.BlisteringScales"],
            class = "EVOKER",
            overlayText = L["Overlay.NoScales"],
            requireSpecId = Spec.EvokerAugmentation,
        },
        {
            spellID = 974,
            key = "earthShieldOthers",
            name = L["Buff.EarthShield"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoES"],
            infoTooltip = {
                title = L["Tooltip.MayShowExtraIcon"],
                desc = L["Tooltip.MayShowExtraIcon.Desc"],
            },
        },
        {
            spellID = 369459,
            key = "sourceOfMagic",
            name = L["Buff.SourceOfMagic"],
            class = "EVOKER",
            beneficiaryRole = "HEALER",
            overlayText = L["Overlay.NoSource"],
            fallbackRole = "HEALER",
        },
        {
            spellID = 474750,
            casterBuffId = 474754, -- A NeverSecret buff, readable in combat
            key = "symbioticRelationship",
            name = L["Buff.SymbioticRelationship"],
            class = "DRUID",
            overlayText = L["Overlay.NoLink"],
        },
        {
            spellID = 412710,
            key = "timelessness",
            name = L["Buff.Timelessness"],
            class = "EVOKER",
            overlayText = L["Overlay.NoTimeless"],
            requireSpecId = Spec.EvokerAugmentation,
        },
        {
            -- 408233 is the cast spell. It gates the known-spell check and click-to-cast.
            -- 410318 is the link aura on the caster and the recipient. The last-target scan finds it.
            spellID = { 408233, 410318 },
            casterBuffId = 410318,
            key = "weyrnstone",
            name = L["Buff.Weyrnstone"],
            class = "EVOKER",
            overlayText = L["Overlay.NoWeyrnstone"],
            icons = { spells = { 408233 } }, -- One icon, not one per spellID entry
        },
    },
    ---@type SelfBuff[]
    self = {
        {
            spellID = 205022,
            detect = { kind = "aura", auraIDs = 210126 },
            castSpellID = 1459,
            key = "arcaneFamiliar",
            name = L["Buff.ArcaneFamiliar"],
            class = "MAGE",
            overlayText = L["Overlay.NoFamiliar"],
        },
        -- The player picks Black (403264) or Bronze (403265) attunement.
        {
            spellID = { 403264, 403265 },
            key = "evokerAttunement",
            name = L["Buff.Attunement"],
            class = "EVOKER",
            overlayText = L["Overlay.NoAttune"],
            requireSpecId = Spec.EvokerAugmentation,
            requiresSpellID = 403208, -- Attunements talent
        },
        {
            spellID = 111400,
            key = "burningRush",
            defaultEnabled = false,
            name = L["Buff.BurningRush"],
            class = "WARLOCK",
            overlayText = L["Overlay.BurningRush"],
            showWhenPresent = true,
            click = { kind = "none" },
            glowMode = "whenGlowing",
        },
        -- The stance bar stays readable where aura reads are restricted.
        {
            key = "druidWrongForm",
            defaultEnabled = false,
            name = L["Buff.DruidForm"],
            class = "DRUID",
            overlayText = L["Overlay.WrongForm"],
            -- icons.spells feeds the options row. On the frame, icons.dynamic always wins.
            icons = {
                spells = { 768, 5487, 24858 }, -- Cat, Bear, Moonkin
                dynamic = function()
                    local expected = BR.StanceRules.GetExpectedDruidFormID()
                    return expected and BR.Icons.GetBuffTexture(expected)
                end,
            },
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.StanceRules.IsWrongDruidForm()
                end,
            },
            click = {
                kind = "spell",
                spell = function()
                    return BR.StanceRules.GetExpectedDruidFormID()
                end,
            },
        },
        {
            spellID = 108503,
            detect = { kind = "aura", auraIDs = 196099 },
            key = "grimoireOfSacrifice",
            name = L["Buff.GrimoireOfSacrifice"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoGrim"],
        },
        -- Paladin weapon rites, in alphabetical order.
        -- A Blizzard bug drops the buff but keeps the enchant when the player changes talents.
        -- The effect does not work without the buff, so the check needs both.
        {
            spellID = 433583,
            key = "riteOfAdjuration",
            name = L["Buff.RiteOfAdjuration"],
            class = "PALADIN",
            overlayText = L["Overlay.NoRite"],
            detect = {
                kind = "enchantAndAura",
                enchantID = 7144,
                auraID = 433584, -- The buff on the player
            },
            click = { kind = "macroAtClick", text = RiteMacro(433583) },
            groupId = "paladinRites",
        },
        {
            spellID = 433568,
            key = "riteOfSanctification",
            name = L["Buff.RiteOfSanctification"],
            class = "PALADIN",
            overlayText = L["Overlay.NoRite"],
            detect = {
                kind = "enchantAndAura",
                enchantID = 7143,
                auraID = 433550, -- The buff on the player
            },
            click = { kind = "macroAtClick", text = RiteMacro(433568) },
            groupId = "paladinRites",
        },
        {
            icons = {
                textures = { 136242 }, -- Deadly Poison (menu fallback)
                dynamic = function()
                    local castID = Logic.PoisonAuras.GetNextPoisonCastID()
                    return castID and BR.Icons.GetBuffTexture(castID)
                end,
            },
            key = "roguePoisons",
            name = L["Buff.RoguePoisons"],
            class = "ROGUE",
            overlayText = L["Overlay.ApplyPoison"],
            detect = {
                kind = "custom",
                isMissing = Logic.PoisonAuras.IsPoisonMissing,
                auraIDs = POISON_AURAS,
                expiry = Logic.PoisonAuras.GetPoisonExpirationInfo,
            },
            click = { kind = "spell", spell = Logic.PoisonAuras.PoisonCastID },
        },
        {
            icons = {
                textures = { 237523 }, -- Runeforging icon (menu fallback)
                dynamic = function()
                    return RuneIcon(MainRuneHand())
                end,
            },
            key = "dkRuneMH",
            name = L["Buff.RuneforgeMH"],
            class = "DEATHKNIGHT",
            overlayText = L["Overlay.DKWrongRune"],
            expiryWarning = "never",
            groupId = "dkRunes",
            detect = {
                kind = "custom",
                isMissing = function(isAuraRestricted)
                    if isAuraRestricted then
                        return nil
                    end
                    return HoldsWrongRune(MainRuneHand(), BR.HandSlot.MainHand)
                end,
            },
        },
        -- Dual-wield only.
        {
            icons = {
                textures = { 237523 }, -- Runeforging icon. The options show it once for both hands.
                dynamic = function()
                    return RuneIcon("dw_offhand")
                end,
            },
            key = "dkRuneOH",
            name = L["Buff.RuneforgeOH"],
            class = "DEATHKNIGHT",
            overlayText = L["Overlay.DKWrongRuneOH"],
            expiryWarning = "never",
            groupId = "dkRunes",
            detect = {
                kind = "custom",
                isMissing = function(isAuraRestricted)
                    if isAuraRestricted or not BR.GameContext.Equipment.HasOffHandWeapon() then
                        return nil
                    end
                    return HoldsWrongRune("dw_offhand", BR.HandSlot.OffHand)
                end,
            },
        },
        -- The stance bar stays readable where aura reads are restricted. Voidform
        -- shares the stance slot of Shadowform, so the check covers both forms.
        {
            key = "shadowform",
            name = L["Buff.Shadowform"],
            class = "PRIEST",
            overlayText = L["Overlay.NoForm"],
            icons = { textures = { 136200 } }, -- spell_shadow_shadowform
            requiresSpellID = BR.SHADOWFORM_SPELL_ID,
            castSpellID = BR.SHADOWFORM_SPELL_ID,
            expiryWarning = "never", -- The short Voidform replaces Shadowform.
            detect = {
                kind = "custom",
                isMissing = function()
                    return not BR.GameContext.Stances.IsShadowFormActive()
                end,
            },
        },
        -- Shaman weapon imbues, in alphabetical order.
        {
            spellID = 382021,
            key = "earthlivingWeapon",
            name = L["Buff.EarthlivingWeapon"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoEL"],
            detect = { kind = "enchant", enchantID = 6498 },
            groupId = "shamanImbues",
        },
        {
            spellID = 318038,
            key = "flametongueWeapon",
            name = L["Buff.FlametongueWeapon"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoFT"],
            detect = { kind = "enchant", enchantID = 5400 },
            groupId = "shamanImbues",
        },
        {
            spellID = 457481,
            key = "tidecallersGuard",
            name = L["Buff.TidecallersGuard"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoTG"],
            requireSpecId = Spec.ShamanRestoration,
            groupId = "shamanImbues",
            detect = {
                kind = "custom",
                isMissing = function()
                    if not BR.GameContext.Spells.IsKnown(457481) then
                        return nil
                    end
                    if not BR.GameContext.Equipment.HasShield() then
                        return nil
                    end
                    return BR.GameContext.Weapons.GetOffHandEnchantID() ~= TIDECALLERS_GUARD_ENCHANT
                end,
                expiry = function()
                    return BR.GameContext.Weapons.GetEnchantRemaining(TIDECALLERS_GUARD_ENCHANT)
                end,
            },
        },
        {
            spellID = 33757,
            key = "windfuryWeapon",
            name = L["Buff.WindfuryWeapon"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoWF"],
            detect = { kind = "enchant", enchantID = 5401 },
            groupId = "shamanImbues",
        },
        -- Shaman shields, in alphabetical order.
        -- With Elemental Orbit: Earth Shield, as a passive self buff
        {
            spellID = 974, -- Earth Shield
            detect = {
                kind = "aura",
                auraIDs = 383648, -- The passive buff
            },
            key = "earthShieldSelfEO",
            name = L["Buff.EarthShieldSelf"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoSelfES"],
            requiresSpellID = 383010,
            groupId = "shamanShields",
        },
        -- With Elemental Orbit: Lightning Shield or Water Shield
        {
            spellID = { 192106, 52127 },
            key = "waterLightningShieldEO",
            name = L["Buff.WaterLightningShield"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoShield"],
            requiresSpellID = 383010,
            groupId = "shamanShields",
            icons = {
                spells = { 192106 }, -- Lightning Shield (menu fallback)
                byRole = { HEALER = 52127, DAMAGER = 192106, TANK = 192106 },
            },
        },
        -- Without Elemental Orbit: Earth Shield, Lightning Shield, or Water Shield on self
        {
            spellID = { 974, 192106, 52127 },
            key = "shamanShieldBasic",
            name = L["Buff.ShieldNoTalent"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoShield"],
            excludeSpellIDs = 383010,
            groupId = "shamanShields",
            icons = {
                spells = { 52127 }, -- Water Shield (menu fallback)
                byRole = { HEALER = 52127, DAMAGER = 192106, TANK = 192106 },
            },
        },
        {
            key = "warriorWrongStance",
            defaultEnabled = false,
            name = L["Buff.WarriorStance"],
            class = "WARRIOR",
            overlayText = L["Overlay.WrongStance"],
            -- icons.spells feeds the options row. On the frame, icons.dynamic always wins.
            icons = {
                spells = { 386164, 386208, 386196 }, -- Battle, Defensive, Berserker
                dynamic = function()
                    -- The current wrong stance. Without a stance, the expected stance is the hint.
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
    },
    ---@type SelfBuff[]
    pet = {
        {
            key = "petPassive",
            name = L["Buff.PetPassive"],
            -- No class: any class with a pet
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
        -- Pet reminders, in alphabetical order.
        {
            key = "hunterPet",
            name = L["Buff.HunterPet"],
            class = "HUNTER",
            overlayText = L["Overlay.NoPet"],
            icons = { textures = { 132161 } },
            groupId = "pets",
            detect = {
                kind = "custom",
                isMissing = function()
                    if BR.PetSummons.IsPetlessHunter() then
                        return nil
                    end
                    return not BR.GameContext.Pets.IsAlive()
                end,
            },
        },
        {
            icons = { textures = { 1100170 } }, -- Raise Dead
            key = "unholyPet",
            name = L["Buff.UnholyGhoul"],
            class = "DEATHKNIGHT",
            overlayText = L["Overlay.NoPet"],
            requireSpecId = Spec.DeathKnightUnholy,
            groupId = "pets",
            detect = {
                kind = "custom",
                isMissing = function()
                    return not BR.GameContext.Pets.Exists()
                end,
            },
        },
        {
            key = "warlockPet",
            name = L["Buff.WarlockDemon"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoPet"],
            icons = { textures = { 136082 } }, -- Summon Demon flyout icon
            excludeSpellIDs = 108503, -- Grimoire of Sacrifice consumes the pet
            groupId = "pets",
            detect = {
                kind = "custom",
                isMissing = function()
                    return not BR.GameContext.Pets.Exists()
                end,
            },
        },
        {
            icons = { textures = { 135862 } }, -- Summon Water Elemental
            key = "frostMagePet",
            name = L["Pet.WaterElemental"],
            class = "MAGE",
            overlayText = L["Overlay.NoPet"],
            requireSpecId = Spec.MageFrost,
            requiresSpellID = 31687,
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
            icons = { textures = { 136216 } }, -- Felguard icon
            excludeSpellIDs = 108503, -- Grimoire of Sacrifice consumes the pet
            groupId = "pets",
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
    ---@type CustomBuff[]
    custom = {},
    ---@type LoadoutRule[]
    loadout = {},
    ---@type ConsumableBuff[]
    consumable = {
        {
            spellID = {
                1234969, -- Ethereal Augment Rune (TWW, permanent)
                1242347, -- Soulgorged Augment Rune (TWW raid drop, persists through death)
                453250, -- Crystallized Augment Rune (TWW, single use)
                393438, -- Draconic Augment Rune (Dragonflight)
                1264426, -- Void-Touched Augment Rune (Midnight)
                1295329, -- Tidesworn Augment Rune (Midnight, CN-only mount vendor reward)
                347901, -- Veiled Augment Rune (Shadowlands)
            },
            icons = { spells = { 1264426, 1234969 } }, -- Void-Touched (Midnight), Ethereal (TWW permanent)
            key = "rune",
            name = L["Buff.AugmentRune"],
            overlayText = L["Overlay.NoRune"],
            groupId = "rune",
            consumableCategory = "rune",
            ownContentGate = "reusable",
            disabledInCompetitivePvP = true,
        },
        -- Delve food, from Brann or Valeera inside a delve
        {
            spellID = 442522,
            key = "delveFood",
            name = L["Buff.DelveFood"],
            overlayText = L["Overlay.NoFood"],
            groupId = "delveFood",
            entryWindow = function()
                return BR.profile.defaults.delveFoodTimer and "delve" or nil
            end,
            ownContentGate = "delve",
            expiryWarning = "never", -- The 10-minute buff is too short for the expiration thresholds.
            visibilityCondition = function()
                return BR.GameContext.IsInDelve()
            end,
            disabledInCompetitivePvP = true,
            ignoresReadyCheckFilter = true, -- Shows in a delve also when consumables are ready-check-only.
        },
        {
            spellID = {
                -- The War Within
                432021, -- Flask of Alchemical Chaos
                431971, -- Flask of Tempered Aggression
                431972, -- Flask of Tempered Swiftness
                431973, -- Flask of Tempered Versatility
                431974, -- Flask of Tempered Mastery
                432473, -- Flask of Saving Graces
                -- Midnight
                1235057, -- Flask of Thalassian Resistance (Versatility)
                1235108, -- Flask of the Magisters (Mastery)
                1235110, -- Flask of the Blood Knights (Haste)
                1235111, -- Flask of the Shattered Sun (Critical Strike)
                1239355, -- Vicious Thalassian Flask of Honor
            },
            icons = {
                spells = {
                    -- Midnight flasks only
                    1235111, -- Flask of the Shattered Sun (Critical Strike)
                    1235110, -- Flask of the Blood Knights (Haste)
                    1235108, -- Flask of the Magisters (Mastery)
                    1235057, -- Flask of Thalassian Resistance (Versatility)
                    1239355, -- Vicious Thalassian Flask of Honor
                },
            },
            key = "flask",
            name = L["Buff.Flask"],
            overlayText = L["Overlay.NoFlask"],
            groupId = "flask",
            consumableCategory = "flask",
            disabledInCompetitivePvP = true,
        },
        -- Food of every expansion
        {
            detect = { kind = "icon", iconID = 136000 },
            icons = { textures = { 136000 } },
            key = "food",
            name = L["Buff.Food"],
            overlayText = L["Overlay.NoFood"],
            groupId = "food",
            consumableCategory = "food",
            visibilityCondition = IsNotEarthen,
            disabledInCompetitivePvP = true,
        },
        -- Healthstone, a free consumable from a warlock
        {
            detect = {
                kind = "item",
                itemIDs = { 5512, 224464 }, -- Healthstone, Demonic Healthstone
                hasCharges = true,
            },
            -- Both stones hold 3 charges and are unique: a new cast refills the
            -- stone in place, so the tracked number is charges, not stones.
            itemMaxCharges = 3,
            lowStockSetting = "healthstoneThreshold",
            key = "healthstone",
            name = L["Buff.Healthstone"],
            casterClass = "WARLOCK",
            overlayText = L["Overlay.NoStone"],
            groupId = "healthstone",
            icons = { textures = { 538745 } }, -- Healthstone icon
            freeConsumable = true,
            readyCheckSetting = "healthstoneVisibility",
            chatRequestable = true,
            click = {
                kind = "spell",
                spell = function()
                    if
                        GetNumGroupMembers() > 0
                        and IsInInstance()
                        and BR.GameContext.Spells.IsKnown(CREATE_SOULWELL)
                    then
                        return CREATE_SOULWELL
                    end
                    return CREATE_HEALTHSTONE
                end,
            },
        },
        -- Mage food for healers: a mage can conjure it, a healer cannot. The click asks the mage in chat.
        -- The Show toggle of the drawer controls the ready-check gate, so the entry ignores the shared
        -- ready-check filter of the consumables.
        {
            detect = { kind = "item", itemIDs = BR.CONJURED_DRINKS },
            key = "mageFood",
            defaultEnabled = false,
            name = L["Buff.MageFood"],
            casterClass = "MAGE",
            overlayText = L["Overlay.NoMageFood"],
            icons = { spells = { CONJURE_REFRESHMENT } }, -- the bun
            infoTooltip = {
                title = L["Tooltip.HealersOnly"],
                desc = L["Tooltip.HealersOnly.Desc"],
            },
            chatRequestable = true,
            readyCheckMode = "readyCheck",
            ignoresReadyCheckFilter = true,
            visibilityCondition = function()
                local ct = BR.GameContext.GetContentType()
                if ct == "openWorld" or ct == "housing" then
                    return false
                end
                return BR.GameContext.Spec.GetPlayerRole() == "HEALER"
            end,
        },
        {
            key = "lowWater",
            defaultEnabled = false,
            name = L["Buff.LowWater"],
            newTagExpires = "2027-02-28",
            icons = { textures = { 132807 } }, -- Springrunner Sparkling
            infoTooltip = {
                title = L["Tooltip.HealersOnly"],
                desc = L["Tooltip.HealersOnly.Desc"],
            },
            overlayText = L["Overlay.LowWater"],
            overlayTextFn = function()
                return BR.Water.OverlayText()
            end,
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.Water.IsLow()
                end,
            },
            ownContentGate = "restock",
            suppressedByEntry = "mageFood",
            combatVisibility = "hideInCombat",
        },
        -- Oils and stones, not for a class with imbues
        {
            detect = { kind = "weaponSlot", slot = BR.HandSlot.MainHand },
            key = "weaponBuff",
            name = L["Buff.Weapon"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 7548987, 7548941, 7548938 } }, -- Thalassian Phoenix Oil, Refulgent Whetstone, Refulgent Weightstone
            consumableCategory = "weapon",
            excludeSpellIDs = {
                -- Shaman imbues
                382021, -- Earthliving Weapon
                318038, -- Flametongue Weapon
                33757, -- Windfury Weapon
                -- Paladin rites
                433583, -- Rite of Adjuration
                433568, -- Rite of Sanctification
            },
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted
            end,
            disabledInCompetitivePvP = true,
        },
        -- Off-hand oils and stones, only with an off-hand weapon
        {
            detect = { kind = "weaponSlot", slot = BR.HandSlot.OffHand },
            key = "weaponBuffOH",
            name = L["Buff.WeaponOH"],
            overlayText = L["Overlay.NoWeaponBuff"],
            groupId = "weaponBuff",
            icons = { textures = { 7548987, 7548941, 7548938 } }, -- Thalassian Phoenix Oil, Refulgent Whetstone, Refulgent Weightstone
            consumableCategory = "weapon",
            excludeSpellIDs = {
                -- Shaman imbues
                382021, -- Earthliving Weapon
                318038, -- Flametongue Weapon
                33757, -- Windfury Weapon
                -- Paladin rites
                433583, -- Rite of Adjuration
                433568, -- Rite of Sanctification
            },
            visibilityCondition = function(isAuraRestricted)
                return not isAuraRestricted and BR.GameContext.Equipment.HasOffHandWeapon()
            end,
            disabledInCompetitivePvP = true,
        },
    },
    ---@type UtilityBuff[]
    utility = {
        {
            spellID = CREATE_SOULWELL,
            castSpellID = CREATE_SOULWELL,
            key = "soulwell",
            name = L["Buff.CreateSoulwell"],
            class = "WARLOCK",
            overlayText = L["Overlay.DropWell"],
            entryWindow = "dungeon",
            infoTooltip = {
                title = L["Tooltip.InstanceEntryReminder"],
                desc = L["Tooltip.InstanceEntryReminder.Desc"],
                atlas = "auctionhouse-icon-clock", -- clock reads "timed reminder", not the generic "!" info icon
            },
            detect = {
                kind = "custom",
                isMissing = function()
                    return BR.GameContext.Spells.CooldownState(CREATE_SOULWELL) == "ready"
                end,
            },
        },
        -- Conjure Refreshment drops a table in a group and conjures a personal stack when solo.
        {
            spellID = CONJURE_REFRESHMENT,
            castSpellID = CONJURE_REFRESHMENT,
            key = "refreshmentTable",
            name = L["Buff.RefreshmentTable"],
            class = "MAGE",
            overlayText = L["Overlay.DropTable"],
            entryWindow = "dungeon",
            infoTooltip = {
                title = L["Tooltip.InstanceEntryReminder"],
                desc = L["Tooltip.InstanceEntryReminder.Desc"],
                atlas = "auctionhouse-icon-clock", -- clock reads "timed reminder", not the generic "!" info icon
            },
            detect = {
                kind = "custom",
                isMissing = function(isRestricted)
                    -- Role reads stay plain only outside aura-restricted contexts, so
                    -- this gate must come before HasHealerInGroup.
                    if isRestricted then
                        return false
                    end
                    -- Only mana users drink from the table, so the reminder needs a healer
                    -- in the party.
                    if not BR.GameContext.Roster.HasHealerInGroup() then
                        return false
                    end
                    return BR.GameContext.Spells.CooldownState(CONJURE_REFRESHMENT) == "ready"
                end,
            },
        },
        -- Durability is never secret, so the repair reminder needs no restriction gate.
        {
            key = "repairGear",
            defaultEnabled = false,
            name = L["Buff.RepairGear"],
            icons = { textures = { 1405803 } },
            overlayText = L["Overlay.Repair"],
            -- floor, not round: 84.9% must never read as the 85% threshold that it crossed.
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
    },
}

---@type BuffData
BR.BuffData = {
    buffTables = BUFF_TABLES,
    dkRuneforges = DK_RUNEFORGES,
    instanceContent = INSTANCE_CONTENT,
    petSpells = PET_SPELLS,
    stanceRules = STANCE_RULES,
    poisonDefaults = DEFAULT_POISON_PREFERENCES,
    poisonColumns = POISON_COLUMNS,
    repairSources = REPAIR_SOURCES,
    healthstoneCasts = { CREATE_SOULWELL, CREATE_HEALTHSTONE },
}
