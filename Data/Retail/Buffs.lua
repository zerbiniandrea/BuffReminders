local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

local L = BR.L
local Spec = BR.Spec

local min = math.min
local floor = math.floor

-- The locale translates only the word. Code appends the number and "%", so a locale
-- cannot break the icon text with a bad format specifier.
local REPAIR_LABEL = L["Overlay.RepairLabel"]

local _, playerClass = UnitClass("player")

-- Reminders and Icons load after this file, so these helpers resolve their target at call time.
local function GetSpellTextureCached(spellID)
    return BR.Icons.GetBuffTexture(spellID)
end

local function IsPlayerSpellCached(spellID)
    return BR.StateHelpers.IsPlayerSpellCached(spellID)
end

local AuraField = BR.Secret.AuraField
local Plain = BR.Secret.Plain

local CooldownsRestricted = BR.Restrictions.CooldownsRestricted
-- The global cooldown reads as a cooldown of up to 1.5 s.
local GLOBAL_COOLDOWN = 1.5
local GetTime = GetTime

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

---@type PetSpells
local PET_SPELLS = {
    callPet = { 883, 83242, 83243, 83244, 83245 },
    stableSlots = true,
    demonFlyout = 10,
    demonChoices = { "imp", "voidwalker", "felhunter", "sayaad" },
    -- Felhunter first for its interrupt.
    demonPreference = { "felhunter", "imp", "voidwalker", "sayaad" },
    felguard = 30146,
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
            return WARRIOR_EXPECTED_STANCES[BR.GameContext.GetPlayerSpecId()]
        end,
        castID = function()
            local specId = BR.GameContext.GetPlayerSpecId()
            if specId == Spec.WarriorProtection then
                return STANCE_DEFENSIVE
            end
            if specId == Spec.WarriorFury and IsPlayerSpellCached(STANCE_BERSERKER) then
                return STANCE_BERSERKER
            end
            return STANCE_BATTLE
        end,
    },
    DRUID = {
        allowed = function()
            return DRUID_ALLOWED_FORMS[BR.GameContext.GetPlayerSpecId()]
        end,
        castID = function()
            return DRUID_EXPECTED_FORMS[BR.GameContext.GetPlayerSpecId()]
        end,
    },
}

-- BR.profile.roguePoisonPreferences overrides this order, with an enabled flag per entry.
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

---@type PoisonColumn[]
local POISON_COLUMNS = {
    { key = "lethal", label = L["Options.PoisonLethal"] },
    { key = "nonLethal", label = L["Options.PoisonNonLethal"] },
}

local poisonCache = {
    time = -1,
    activeL = 0,
    activeNL = 0,
    requiredL = 0,
    requiredNL = 0,
    knownL = 0,
    knownNL = 0,
    missingL = nil, ---@type number|nil First missing lethal spell ID by priority
    missingNL = nil, ---@type number|nil First missing non-lethal spell ID by priority
    minRemaining = nil, ---@type number|nil Seconds until the soonest-expiring poison ends
    expiringID = nil, ---@type number|nil Spell ID of the soonest-expiring poison
    nextCastID = nil, ---@type number|nil Spell ID of the next poison to apply
}

local poisonScratch = { lethal = {}, nonLethal = {} }

---Ordered enabled spell IDs of a category. Empty preferences fall back to the default order.
---The result is a shared scratch list: it is valid only until the next call.
---@param category "lethal"|"nonLethal"
---@return number[] orderedSpellIDs
local function GetEnabledPoisons(category)
    local out = poisonScratch[category]
    local prefs = BR.profile and BR.profile.roguePoisonPreferences
    local list = prefs and prefs[category]
    if not list or #list == 0 then
        list = DEFAULT_POISON_PREFERENCES[category]
    end
    local count = 0
    for _, entry in ipairs(list) do
        if entry and entry.enabled and entry.spellID then
            count = count + 1
            out[count] = entry.spellID
        end
    end
    for i = #out, count + 1, -1 do
        out[i] = nil
    end
    return out
end

---@param poisons number[] Enabled spell IDs in priority order
---@param now number
---@return number active, number known, number|nil missing, number|nil minRemaining, number|nil expiringID
local function ScanPoisonCategory(poisons, now)
    local active, known, missing = 0, 0, nil
    local minRem, expID = nil, nil
    for _, id in ipairs(poisons) do
        local isKnown = IsPlayerSpellCached(id)
        if isKnown then
            known = known + 1
        end
        local auraData = C_UnitAuras.GetUnitAuraBySpellID("player", id)
        if auraData then
            -- A secret struct still means that the poison is applied. AuraField gives
            -- the timer only when the struct and its field are plain.
            active = active + 1
            local exp = AuraField(auraData, "expirationTime")
            if exp and exp > 0 then
                local rem = exp - now
                if not minRem or rem < minRem then
                    minRem = rem
                    expID = id
                end
            end
        elseif isKnown and not missing then
            missing = id
        end
    end
    return active, known, missing, minRem, expID
end

---Safe to call many times per frame: the scan runs once per frame.
local function RefreshPoisonCache()
    local now = GetTime()
    if poisonCache.time == now then
        return
    end
    poisonCache.time = now

    local activeL, knownL, missingL, minRemL, expIDL = ScanPoisonCategory(GetEnabledPoisons("lethal"), now)
    local activeNL, knownNL, missingNL, minRemNL, expIDNL = ScanPoisonCategory(GetEnabledPoisons("nonLethal"), now)

    poisonCache.activeL = activeL
    poisonCache.activeNL = activeNL
    poisonCache.knownL = knownL
    poisonCache.knownNL = knownNL
    poisonCache.missingL = missingL
    poisonCache.missingNL = missingNL

    -- Dragon-Tempered Blades (381801) allows 2 poisons of each kind.
    local hasDTB = IsPlayerSpellCached(381801)
    poisonCache.requiredL = min(knownL, hasDTB and 2 or 1)
    poisonCache.requiredNL = min(knownNL, hasDTB and 2 or 1)

    if minRemL and minRemNL then
        if minRemL <= minRemNL then
            poisonCache.minRemaining = minRemL
            poisonCache.expiringID = expIDL
        else
            poisonCache.minRemaining = minRemNL
            poisonCache.expiringID = expIDNL
        end
    elseif minRemL then
        poisonCache.minRemaining = minRemL
        poisonCache.expiringID = expIDL
    elseif minRemNL then
        poisonCache.minRemaining = minRemNL
        poisonCache.expiringID = expIDNL
    else
        poisonCache.minRemaining = nil
        poisonCache.expiringID = nil
    end

    local needL = missingL and activeL < poisonCache.requiredL
    local needNL = missingNL and activeNL < poisonCache.requiredNL

    if needL and activeL <= activeNL then
        poisonCache.nextCastID = missingL
    elseif needNL then
        poisonCache.nextCastID = missingNL
    elseif needL then
        poisonCache.nextCastID = missingL
    else
        poisonCache.nextCastID = nil
    end
end

---@return number|nil castID Spell ID of the next poison to apply, or nil if none needed
local function GetNextPoisonCastID()
    RefreshPoisonCache()
    return poisonCache.nextCastID
end

---@return number|nil remaining Seconds until the soonest-expiring poison expires
---@return number|nil expiringID Spell ID of the soonest-expiring poison
local function GetPoisonExpirationInfo()
    RefreshPoisonCache()
    return poisonCache.minRemaining, poisonCache.expiringID
end

---Call after a change to the poison preferences.
function BR.InvalidatePoisonCache()
    poisonCache.time = -1
end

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
            spellID = {
                381732,
                381741,
                381746,
                381748,
                381749,
                381750,
                381751,
                381752,
                381753,
                381754,
                381756,
                381757,
                381758,
            },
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
            readyCheckMode = BR.BuffGateSettings.SoulstoneReadyCheck,
            target = "ally",
            copies = "own",
            noExpirationGlow = true,
            castReady = function()
                if playerClass ~= "WARLOCK" then
                    return nil
                end
                local db = BR.profile
                if not (db.defaults and db.defaults.soulstoneHideCooldown) then
                    return nil -- The setting is off: the aura alone decides.
                end
                -- C_Spell.GetSpellCooldown returns secret values when cooldowns are restricted
                if CooldownsRestricted() then
                    return false
                end
                local info = C_Spell.GetSpellCooldown(20707)
                if not info then
                    return true
                end
                local duration = Plain(info.duration)
                local startTime = Plain(info.startTime)
                if not (duration and startTime) or duration <= GLOBAL_COOLDOWN then
                    return true
                end
                local readyIn = startTime + duration - GetTime()
                if readyIn <= 0 then
                    return true
                end
                return false, readyIn
            end,
            pinnedTarget = function()
                local db = BR.profile
                local pinned = db.defaults and db.defaults.soulstonePinnedTarget
                if pinned and pinned ~= "" then
                    return pinned
                end
                return nil
            end,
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
            buffIdOverride = 210126,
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
            noClickToCast = true,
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
                    local expected = BR.GameContext.Stances.GetExpectedDruidFormID()
                    return expected and GetSpellTextureCached(expected)
                end,
            },
            castSpellID = 768, -- Cat Form, known by every druid. clickMacro casts the right form.
            customCheck = function()
                return BR.GameContext.Stances.IsWrongDruidForm()
            end,
            clickMacro = function()
                local expected = BR.GameContext.Stances.GetExpectedDruidFormID()
                local name = expected and BR.GetSpellName(expected) or ""
                return "/cast " .. name
            end,
        },
        {
            spellID = 108503,
            buffIdOverride = 196099,
            key = "grimoireOfSacrifice",
            name = L["Buff.GrimoireOfSacrifice"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoGrim"],
        },
        -- Paladin weapon rites, in alphabetical order.
        -- A Blizzard bug drops the buff but keeps the enchant when the player changes talents.
        -- The effect does not work without the buff, so requiresBuffWithEnchant checks both.
        {
            spellID = 433583,
            key = "riteOfAdjuration",
            name = L["Buff.RiteOfAdjuration"],
            class = "PALADIN",
            overlayText = L["Overlay.NoRite"],
            enchantID = 7144,
            buffIdOverride = 433584, -- The buff on the player
            requiresBuffWithEnchant = true,
            clickMacro = function(spellID)
                return "/cast " .. (BR.GetSpellName(spellID) or "") .. "\n/use 16"
            end,
            groupId = "paladinRites",
        },
        {
            spellID = 433568,
            key = "riteOfSanctification",
            name = L["Buff.RiteOfSanctification"],
            class = "PALADIN",
            overlayText = L["Overlay.NoRite"],
            enchantID = 7143,
            buffIdOverride = 433550, -- The buff on the player
            requiresBuffWithEnchant = true,
            clickMacro = function(spellID)
                return "/cast " .. (BR.GetSpellName(spellID) or "") .. "\n/use 16"
            end,
            groupId = "paladinRites",
        },
        {
            icons = {
                textures = { 136242 }, -- Deadly Poison (menu fallback)
                dynamic = function()
                    local castID = GetNextPoisonCastID()
                    return castID and GetSpellTextureCached(castID)
                end,
            },
            castSpellID = 315584, -- Instant Poison, baseline, so the click-to-cast overlay exists
            key = "roguePoisons",
            name = L["Buff.RoguePoisons"],
            class = "ROGUE",
            overlayText = L["Overlay.ApplyPoison"],
            customCheck = function()
                RefreshPoisonCache()
                -- A low-level rogue knows no poison yet.
                if poisonCache.knownL == 0 and poisonCache.knownNL == 0 then
                    return nil
                end
                return poisonCache.activeL < poisonCache.requiredL or poisonCache.activeNL < poisonCache.requiredNL
            end,
            getExpirationInfo = GetPoisonExpirationInfo,
            clickMacro = function()
                local castID = GetNextPoisonCastID()
                if not castID then
                    -- Nothing is missing: renew the soonest-expiring poison.
                    local _, expiringID = GetPoisonExpirationInfo()
                    castID = expiringID
                end
                if castID then
                    return "/cast " .. (BR.GetSpellName(castID) or "")
                end
                return ""
            end,
        },
        -- DK Runeforge, main hand
        {
            icons = {
                textures = { 237523 }, -- Runeforging icon (menu fallback)
                dynamic = function()
                    local specId = BR.GameContext.GetPlayerSpecId()
                    local prefs = BR.profile.dkRunePreferences
                    local specPrefs = prefs and prefs[specId]
                    if not specPrefs then
                        return nil
                    end
                    local isDW = BR.GameContext.Equipment.HasOffHandWeapon()
                    local accepted = specPrefs[isDW and "dw_mainhand" or "mainhand"]
                    if accepted then
                        for _, rune in ipairs(DK_RUNEFORGES) do
                            if accepted[rune.enchantID] then
                                return GetSpellTextureCached(rune.spellID)
                            end
                        end
                    end
                end,
            },
            key = "dkRuneMH",
            name = L["Buff.RuneforgeMH"],
            class = "DEATHKNIGHT",
            overlayText = L["Overlay.DKWrongRune"],
            noExpirationGlow = true,
            groupId = "dkRunes",
            customCheck = function(isAuraRestricted)
                if isAuraRestricted then
                    return nil
                end
                local specId = BR.GameContext.GetPlayerSpecId()
                local prefs = BR.profile.dkRunePreferences
                local specPrefs = prefs and prefs[specId]
                if not specPrefs then
                    return nil
                end
                local isDW = BR.GameContext.Equipment.HasOffHandWeapon()
                local accepted = specPrefs[isDW and "dw_mainhand" or "mainhand"]
                if not accepted or not next(accepted) then
                    return nil
                end
                local current = BR.GameContext.Weapons.GetPermanentEnchantID(INVSLOT_MAINHAND)
                return not accepted[current]
            end,
        },
        -- DK Runeforge, off hand, for dual-wield only
        {
            icons = {
                textures = { 237523 }, -- Runeforging icon. The options show it once for both hands.
                dynamic = function()
                    local specId = BR.GameContext.GetPlayerSpecId()
                    local prefs = BR.profile.dkRunePreferences
                    local specPrefs = prefs and prefs[specId]
                    local accepted = specPrefs and specPrefs.dw_offhand
                    if accepted then
                        for _, rune in ipairs(DK_RUNEFORGES) do
                            if accepted[rune.enchantID] then
                                return GetSpellTextureCached(rune.spellID)
                            end
                        end
                    end
                end,
            },
            key = "dkRuneOH",
            name = L["Buff.RuneforgeOH"],
            class = "DEATHKNIGHT",
            overlayText = L["Overlay.DKWrongRuneOH"],
            noExpirationGlow = true,
            groupId = "dkRunes",
            customCheck = function(isAuraRestricted)
                if isAuraRestricted or not BR.GameContext.Equipment.HasOffHandWeapon() then
                    return nil
                end
                local specId = BR.GameContext.GetPlayerSpecId()
                local prefs = BR.profile.dkRunePreferences
                local specPrefs = prefs and prefs[specId]
                if not specPrefs then
                    return nil
                end
                local accepted = specPrefs.dw_offhand
                if not accepted or not next(accepted) then
                    return nil
                end
                local current = BR.GameContext.Weapons.GetPermanentEnchantID(INVSLOT_OFFHAND)
                return not accepted[current]
            end,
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
            noExpirationGlow = true, -- The short Voidform replaces Shadowform.
            customCheck = function()
                return not BR.GameContext.Stances.IsShadowFormActive()
            end,
        },
        -- Shaman weapon imbues, in alphabetical order.
        {
            spellID = 382021,
            key = "earthlivingWeapon",
            name = L["Buff.EarthlivingWeapon"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoEL"],
            enchantID = 6498,
            groupId = "shamanImbues",
        },
        {
            spellID = 318038,
            key = "flametongueWeapon",
            name = L["Buff.FlametongueWeapon"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoFT"],
            enchantID = 5400,
            groupId = "shamanImbues",
        },
        {
            spellID = 457481,
            key = "tidecallersGuard",
            name = L["Buff.TidecallersGuard"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoTG"],
            enchantID = 7528,
            requireSpecId = Spec.ShamanRestoration,
            groupId = "shamanImbues",
            customCheck = function()
                if not IsPlayerSpellCached(457481) then
                    return nil
                end
                if not BR.GameContext.Equipment.HasShield() then
                    return nil
                end
                return BR.GameContext.Weapons.GetOffHandEnchantID() ~= 7528
            end,
        },
        {
            spellID = 33757,
            key = "windfuryWeapon",
            name = L["Buff.WindfuryWeapon"],
            class = "SHAMAN",
            overlayText = L["Overlay.NoWF"],
            enchantID = 5401,
            groupId = "shamanImbues",
        },
        -- Shaman shields, in alphabetical order.
        -- With Elemental Orbit: Earth Shield, as a passive self buff
        {
            spellID = 974, -- Earth Shield
            buffIdOverride = 383648, -- The passive buff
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
                    local expected = BR.GameContext.Stances.GetExpectedWarriorStanceID()
                    return expected and GetSpellTextureCached(expected)
                end,
            },
            castSpellID = 386208, -- Defensive Stance, known by every warrior. clickMacro casts the right stance.
            customCheck = function()
                return BR.GameContext.Stances.IsWrongWarriorStance()
            end,
            clickMacro = function()
                local expected = BR.GameContext.Stances.GetExpectedWarriorStanceID()
                local name = expected and BR.GetSpellName(expected) or ""
                return "/cast " .. name
            end,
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
            customCheck = function()
                return BR.PetHelpers.IsPetOnPassive()
            end,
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
            customCheck = function()
                -- A Marksmanship hunter uses a pet only with Unbreakable Bond.
                if
                    BR.GameContext.GetPlayerSpecId() == Spec.HunterMarksmanship
                    and not IsPlayerSpellCached(PET_SPELLS.unbreakableBond)
                then
                    return nil
                end
                return not UnitExists("pet") or UnitIsDead("pet") or nil
            end,
        },
        {
            icons = { textures = { 1100170 } }, -- Raise Dead
            key = "unholyPet",
            name = L["Buff.UnholyGhoul"],
            class = "DEATHKNIGHT",
            overlayText = L["Overlay.NoPet"],
            requireSpecId = Spec.DeathKnightUnholy,
            groupId = "pets",
            customCheck = function()
                return not UnitExists("pet")
            end,
        },
        {
            key = "warlockPet",
            name = L["Buff.WarlockDemon"],
            class = "WARLOCK",
            overlayText = L["Overlay.NoPet"],
            icons = { textures = { 136082 } }, -- Summon Demon flyout icon
            excludeSpellIDs = 108503, -- Grimoire of Sacrifice consumes the pet
            groupId = "pets",
            customCheck = function()
                return not UnitExists("pet")
            end,
        },
        {
            icons = { textures = { 135862 } }, -- Summon Water Elemental
            key = "frostMagePet",
            name = L["Buff.WaterElemental"],
            class = "MAGE",
            overlayText = L["Overlay.NoPet"],
            requireSpecId = Spec.MageFrost,
            requiresSpellID = 31687,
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
            icons = { textures = { 136216 } }, -- Felguard icon
            excludeSpellIDs = 108503, -- Grimoire of Sacrifice consumes the pet
            groupId = "pets",
            customCheck = function()
                local defaults = BR.profile.defaults
                if defaults and defaults.warlockWrongDemon == false then
                    return false
                end
                return BR.GameContext.Pets.IsWrongDemonPet()
            end,
            getPetActions = function()
                return BR.PetHelpers.GetDesiredWarlockDemonList()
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
            disabledInCompetitivePvP = true,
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
        -- Delve food, from Brann or Valeera inside a delve
        {
            spellID = 442522,
            key = "delveFood",
            name = L["Buff.DelveFood"],
            overlayText = L["Overlay.NoFood"],
            groupId = "delveFood",
            entryMode = function()
                local defaults = BR.profile.defaults
                return defaults and defaults.delveFoodTimer and "only" or nil
            end,
            entryWindow = "delve",
            noExpirationGlow = true, -- The 10-minute buff is too short for the expiration thresholds.
            visibilityCondition = function()
                return BR.GameContext.IsInDelve()
            end,
            disabledInCompetitivePvP = true,
            ignoresReadyCheckFilter = true, -- Shows in a delve also when consumables are ready-check-only.
        },
        -- Food of every expansion
        {
            buffIconID = 136000,
            icons = { textures = { 136000 } },
            key = "food",
            name = L["Buff.Food"],
            overlayText = L["Overlay.NoFood"],
            groupId = "food",
            consumableCategory = "food",
            -- Reminders.lua loads after this file.
            countdown = function()
                return BR.StateHelpers.EatingCountdown()
            end,
            visibilityCondition = IsNotEarthen,
            disabledInCompetitivePvP = true,
        },
        -- Healthstone, a free consumable from a warlock
        {
            itemID = { 5512, 224464 }, -- Healthstone, Demonic Healthstone
            -- Both stones hold 3 charges and are unique: a new cast refills the
            -- stone in place, so the tracked number is charges, not stones.
            itemHasCharges = true,
            itemMaxCharges = 3,
            castSpellID = 29893, -- Create Soulwell
            key = "healthstone",
            name = L["Buff.Healthstone"],
            casterClass = "WARLOCK",
            overlayText = L["Overlay.NoStone"],
            groupId = "healthstone",
            icons = { textures = { 538745 } }, -- Healthstone icon
            freeConsumable = true,
            readyCheckMode = BR.BuffGateSettings.HealthstoneReadyCheck,
            chatRequestable = true,
            clickMacro = function()
                local spellID = (GetNumGroupMembers() > 0 and IsInInstance()) and 29893 or 6201
                local name = BR.GetSpellName(spellID)
                return "/cast " .. (name or "")
            end,
        },
        -- Mage food for healers: a mage can conjure it, a healer cannot. The click asks the mage in chat.
        -- The Show toggle of the drawer controls the ready-check gate, so the entry ignores the shared
        -- ready-check filter of the consumables.
        {
            itemID = { 113509 }, -- Conjured Mana Bun
            key = "mageFood",
            defaultEnabled = false,
            addedIn = "6.3.0",
            name = L["Buff.MageFood"],
            casterClass = "MAGE",
            overlayText = L["Overlay.NoMageFood"],
            icons = { spells = { 190336 } }, -- Conjure Refreshment icon (the bun)
            infoTooltip = {
                title = L["Tooltip.MageFood"],
                desc = L["Tooltip.MageFood.Desc"],
            },
            chatRequestable = true,
            readyCheckMode = "readyCheck",
            ignoresReadyCheckFilter = true,
            visibilityCondition = function()
                local ct = BR.GameContext.GetContentType()
                if ct == "openWorld" or ct == "housing" then
                    return false
                end
                local filter = BR.Config.Get("defaults.mageFoodContent", "all")
                if filter == "dungeon" and ct ~= "dungeon" then
                    return false
                elseif filter == "raid" and ct ~= "raid" then
                    return false
                end
                return BR.GameContext.GetPlayerRole() == "HEALER"
            end,
        },
        -- Oils and stones, not for a class with imbues
        {
            checkWeaponEnchant = true,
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
            checkWeaponEnchantOH = true,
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
            spellID = 29893, -- Create Soulwell
            castSpellID = 29893,
            key = "soulwell",
            name = L["Buff.CreateSoulwell"],
            class = "WARLOCK",
            overlayText = L["Overlay.DropWell"],
            entryMode = "only",
            entryWindow = "dungeon",
            infoTooltip = {
                title = L["Tooltip.InstanceEntryReminder"],
                desc = L["Tooltip.InstanceEntryReminder.Desc"],
                atlas = "auctionhouse-icon-clock", -- clock reads "timed reminder", not the generic "!" info icon
            },
            customCheck = function()
                -- C_Spell.GetSpellCooldown returns secret values when cooldowns are restricted
                if CooldownsRestricted() then
                    return false
                end
                local info = C_Spell.GetSpellCooldown(29893)
                if not info then
                    return true
                end
                local duration = Plain(info.duration)
                return duration == nil or duration == 0
            end,
        },
        -- Conjure Refreshment drops a table in a group and conjures a personal stack when solo.
        {
            spellID = 190336, -- Conjure Refreshment
            castSpellID = 190336,
            key = "refreshmentTable",
            addedIn = "6.3.0",
            name = L["Buff.RefreshmentTable"],
            class = "MAGE",
            overlayText = L["Overlay.DropTable"],
            entryMode = "only",
            entryWindow = "dungeon",
            infoTooltip = {
                title = L["Tooltip.InstanceEntryReminder"],
                desc = L["Tooltip.InstanceEntryReminder.Desc"],
                atlas = "auctionhouse-icon-clock", -- clock reads "timed reminder", not the generic "!" info icon
            },
            customCheck = function(isRestricted)
                -- Role reads stay plain only outside aura-restricted contexts, so
                -- this gate must come before HasHealerInGroup.
                if isRestricted then
                    return false
                end
                -- Only mana users drink from the table, so the reminder needs a healer
                -- in the party.
                if not BR.GameContext.HasHealerInGroup() then
                    return false
                end
                -- C_Spell.GetSpellCooldown returns secret values when cooldowns are restricted
                if CooldownsRestricted() then
                    return false
                end
                local info = C_Spell.GetSpellCooldown(190336)
                if not info then
                    return true
                end
                local duration = Plain(info.duration)
                return duration == nil or duration == 0
            end,
        },
        -- Durability is never secret, so the repair reminder needs no restriction gate.
        {
            key = "repairGear",
            defaultEnabled = false,
            addedIn = "6.3.0",
            name = L["Buff.RepairGear"],
            icons = { textures = { 1405803 } },
            overlayText = L["Overlay.Repair"],
            -- floor, not round: 84.9% must never read as the 85% threshold that it crossed.
            overlayTextFn = function()
                return REPAIR_LABEL .. "\n" .. floor(BR.GameContext.Equipment.GetLowestDurability() * 100) .. "%"
            end,
            customCheck = function()
                return BR.GameContext.Equipment.GetLowestDurability()
                    < (BR.Config.Get("defaults.repairThreshold", 20) / 100)
            end,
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
    isRestingInBag = function()
        return false
    end,
}
