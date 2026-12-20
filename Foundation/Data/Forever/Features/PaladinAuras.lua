local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Paladin aura reminder: the aura that the player runs against the wanted aura of the
-- content row, and the auras that other paladins give the player.

local Define = BR.BuffCatalog.Define
-- A unit keeps one aura of each type, whoever casts it. A resistance aura reaches the
-- whole raid. The other auras reach only the party.
---@type ChoiceOrderGrid
local PALADIN_AURA_GRID = {
    setting = "paladinAuraOrder",
    choices = {
        { key = "devotion", spellIDs = { 10293, 10292, 1032, 10291, 643, 10290, 465 } },
        { key = "retribution", spellIDs = { 10301, 10300, 10299, 10298, 7294 } },
        { key = "concentration", spellIDs = { 19746 } },
        { key = "shadowResistance", spellIDs = { 19896, 19895, 19876 }, resistance = true },
        { key = "frostResistance", spellIDs = { 19898, 19897, 19888 }, resistance = true },
        { key = "fireResistance", spellIDs = { 19900, 19899, 19891 }, resistance = true },
        { key = "sanctity", spellIDs = { 20218 } },
    },
    rows = { "world", "dungeon", "raid", "pvp" },
    slots = 2,
    castID = function(choice)
        return BR.GameContext.Spells.FirstKnown(choice.spellIDs)
    end,
}
local ALL_PALADIN_AURA_IDS = {}
for _, choice in ipairs(PALADIN_AURA_GRID.choices) do
    for _, id in ipairs(choice.spellIDs) do
        ALL_PALADIN_AURA_IDS[#ALL_PALADIN_AURA_IDS + 1] = id
    end
end

local L = BR.L
local AuraField = BR.Secret.AuraField
local Plain = BR.Secret.Plain
local UnitGUID = UnitGUID
local IsInRaid = IsInRaid
local IsGUIDInGroup = IsGUIDInGroup
local UnitTokenFromGUID = UnitTokenFromGUID
local UnitInSubgroup = UnitInSubgroup

local GRID = PALADIN_AURA_GRID
local PALADIN_AURA_CHOICES = GRID.choices
---@type table<number, integer>
local PALADIN_AURA_TYPE = {}
---@type table<string, integer>
local PALADIN_AURA_TYPE_BY_KEY = {}
for auraType, choice in ipairs(PALADIN_AURA_CHOICES) do
    PALADIN_AURA_TYPE_BY_KEY[choice.key] = auraType
    for _, id in ipairs(choice.spellIDs) do
        PALADIN_AURA_TYPE[id] = auraType
    end
end

-- The scan reads auras only out of combat. An entry stays while its paladin is out
-- of range or the player is in combat, so a taken aura does not flip back and forth.
---@type table<string, integer> GUID of another paladin -> the aura type that the paladin gives the player
local otherPaladinAuras = {}

---Forget each paladin who left the group. In a raid, a party aura reaches only the
---subgroup of its caster.
local function PruneOtherPaladinAuras()
    local inRaid = IsInRaid()
    for guid, auraType in pairs(otherPaladinAuras) do
        local keep = Plain(IsGUIDInGroup(guid)) ~= false
        if keep and inRaid and not PALADIN_AURA_CHOICES[auraType].resistance then
            local unit = Plain(UnitTokenFromGUID(guid))
            keep = not unit or Plain(UnitInSubgroup(unit)) ~= false
        end
        if not keep then
            otherPaladinAuras[guid] = nil
        end
    end
end

---@param auraType integer
---@return boolean
local function IsAuraTypeTaken(auraType)
    for _, other in pairs(otherPaladinAuras) do
        if other == auraType then
            return true
        end
    end
    return false
end

---The aura that the player runs: the first choice of the content row list that the
---player knows and that no other paladin gives. nil when no choice qualifies.
---@return integer? auraType
---@return number? castID
local function WantedPaladinAura()
    local order = BR.profile.defaults.paladinAuraOrder[BR.ContentGrids.ContentRow()]
    for i = 1, GRID.slots do
        local auraType = PALADIN_AURA_TYPE_BY_KEY[order[i]]
        local castID = auraType and BR.GameContext.Spells.FirstKnown(PALADIN_AURA_CHOICES[auraType].spellIDs)
        if castID and not IsAuraTypeTaken(auraType) then
            return auraType, castID
        end
    end
    return nil
end

local NO_AURA_TEXT = L["Overlay.NoAura"]
local WRONG_AURA_TEXT = L["Overlay.WrongAura"]
local DUPLICATE_TEXT = L["Overlay.Duplicate"]

---@type table<integer, true>
local ownAuraTypes = {}
---@type table<integer, true>
local foreignAuraTypes = {}

-- Only for use out of combat. In a restricted context, the enumeration finds no aura.
local function ScanPlayerAuraTypes()
    wipe(ownAuraTypes)
    wipe(foreignAuraTypes)
    for _, aura in BR.Auras.Each("player", "HELPFUL") do
        local auraType = PALADIN_AURA_TYPE[AuraField(aura, "spellId")]
        if auraType then
            local source = AuraField(aura, "sourceUnit")
            if BR.Auras.IsPlayerSource(source) then
                ownAuraTypes[auraType] = true
            else
                foreignAuraTypes[auraType] = true
                local guid = source and Plain(UnitGUID(source))
                if guid then
                    otherPaladinAuras[guid] = auraType
                end
            end
        end
    end
    PruneOtherPaladinAuras()
end

---@return boolean anyKnown The player knows an aura
---@return boolean allOnBar Each known aura type has a slot on the stance bar
local function KnownAurasOnStanceBar()
    local bar = BR.GameContext.Stances.GetStanceBarSpells()
    local anyKnown, allOnBar = false, true
    for _, choice in ipairs(PALADIN_AURA_CHOICES) do
        if BR.GameContext.Spells.FirstKnown(choice.spellIDs) then
            anyKnown = true
            local onBar = false
            for _, id in ipairs(choice.spellIDs) do
                onBar = onBar or bar[id] == true
            end
            allOnBar = allOnBar and onBar
        end
    end
    return anyKnown, allOnBar
end

---Overlay text for the aura reminder of a paladin, or nil when the own aura is fine
---or unknown. The stance bar shows the active aura also in combat. Out of combat, an
---own aura instance stands in for an aura with no stance bar slot. A running
---resistance aura counts as a choice for the current boss.
---@param isAuraRestricted boolean
---@return string?
---@return boolean? noClick
local function CheckOwnPaladinAura(isAuraRestricted)
    local stanceID, unstanced = BR.GameContext.Stances.GetActiveStance()
    if not stanceID and not unstanced then
        return nil
    end
    local anyKnown, allOnBar = KnownAurasOnStanceBar()
    if not anyKnown then
        return nil
    end
    local runType = stanceID and PALADIN_AURA_TYPE[stanceID]
    local givenByOther = false
    if isAuraRestricted or BR.GameContext.IsInCombat() then
        if not runType then
            return allOnBar and NO_AURA_TEXT or nil
        end
    else
        ScanPlayerAuraTypes()
        runType = runType or next(ownAuraTypes)
        if not runType then
            return NO_AURA_TEXT
        end
        givenByOther = foreignAuraTypes[runType] == true and not ownAuraTypes[runType]
    end
    -- The scan marks each aura of another paladin as taken, so no paladin gives the wanted aura.
    local wantedType = WantedPaladinAura()
    if runType == wantedType then
        return nil
    end
    if givenByOther then
        if wantedType then
            return WRONG_AURA_TEXT
        end
        return DUPLICATE_TEXT, true
    end
    if not wantedType or PALADIN_AURA_CHOICES[runType].resistance then
        return nil
    end
    return WRONG_AURA_TEXT
end

---@type PresenceBuff
local PALADIN_AURA = {
    spellID = ALL_PALADIN_AURA_IDS,
    key = "paladinAura",
    name = L["Buff.PaladinAura"],
    class = "PALADIN",
    reach = "party",
    icons = {
        spells = { 10293 },
        dynamic = function()
            local _, castID = WantedPaladinAura()
            return castID and BR.Icons.GetBuffTexture(castID)
        end,
    },
    overlayText = L["Overlay.NoAura"],
    expiryWarning = "never", -- A paladin aura has no duration.
    casterCheck = CheckOwnPaladinAura,
    choiceOrder = PALADIN_AURA_GRID,
    chatRequestable = true,
    clickMacro = function(spellID)
        local _, castID = WantedPaladinAura()
        return "/cast " .. (BR.GetSpellName(castID or spellID) or "")
    end,
    infoTooltip = { title = L["Tooltip.PaladinDuplicate"], desc = L["Tooltip.PaladinAuraDuplicate.Desc"] },
}
Define(PALADIN_AURA)
