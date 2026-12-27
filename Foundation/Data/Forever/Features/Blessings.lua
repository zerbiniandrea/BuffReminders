local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Paladin blessing reminder: the blessings that the player can give each class, the
-- click that casts the right rank on the right member, and the blessings that a
-- non-paladin asks for in chat.

local Plain = BR.Secret.Plain
local Lib = BR.ForeverLib
local PALADIN_BLESSINGS = Lib.PALADIN_BLESSINGS
local BLESSING_BY_KEY = Lib.BLESSING_BY_KEY
local UnitIsUnit = UnitIsUnit
local ipairs = ipairs
local tContains = tContains
local tremove = table.remove
local wipe = wipe

---@type table<number, RankedBuff> Every aura ID of a blessing -> the blessing
local BLESSING_BY_SPELL = {}
for _, choice in ipairs(PALADIN_BLESSINGS) do
    for _, id in ipairs(choice.auraIDs) do
        BLESSING_BY_SPELL[id] = choice
    end
end

local otherBlessings = {}

---@type table<string, StanceChoice[]>
local knownBlessingsByClass = {}

---Append each blessing of the class list once, in priority order.
---@param class string
---@param list StanceChoice[]
---@param accepts? fun(choice: RankedBuff): boolean false leaves the blessing out
local function AppendListed(class, list, accepts)
    local order = BR.profile.defaults.paladinBlessingsByClass[class]
    if type(order) ~= "table" then
        return
    end
    for i = 1, #PALADIN_BLESSINGS do
        local choice = BLESSING_BY_KEY[order[i]]
        if choice and not tContains(list, choice) and (not accepts or accepts(choice)) then
            list[#list + 1] = choice
        end
    end
end

---@param choice RankedBuff
---@return boolean
local function IsKnown(choice)
    return BR.GameContext.Spells.FirstKnown(choice.spellIDs) ~= nil
end

---The blessings of the class list that the player knows, in priority order.
---The list is reused, so a caller must read it before the next call for the class.
---@param class string
---@return StanceChoice[]
local function KnownBlessingsForClass(class)
    local list = knownBlessingsByClass[class]
    if list then
        wipe(list)
    else
        list = {}
        knownBlessingsByClass[class] = list
    end
    AppendListed(class, list, IsKnown)
    return list
end

---A single-target blessing rank that the level of the unit accepts.
---@param spellID number
---@param unit string
---@return number
local function FitBlessingRank(spellID, unit)
    local choice = BLESSING_BY_SPELL[spellID]
    if not choice then
        return spellID
    end
    return BR.Reach.FitRank(choice.spellIDs, unit) or spellID
end

---@param def RaidBuff
---@return number? spellID
---@return string? unit
local function BlessingPick(def)
    local spellID, unit = BR.ClickTargets.GetGroupCast(def)
    if spellID then
        return spellID, unit or "player"
    end
    spellID, unit = BR.ClickTargets.GetChoiceCast(def)
    if not spellID then
        return nil
    end
    unit = unit or "player"
    return FitBlessingRank(spellID, unit), unit
end

---A ChoiceRead of a group member, with the unit level as ctx. The row needs only
---the absent blessings, so a copy from any paladin reads as Other. A blessing with
---no rank for the level reads as Blocked.
---@param unit string
---@param choice StanceChoice
---@param level number
---@return ChoiceCopy
local function ReadMemberBlessing(unit, choice, level)
    local Copy = BR.ClassChoices.Copy
    if BR.Auras.Has(unit, choice.auraIDs) then
        return Copy.Other
    end
    if choice.castBlocked(unit) or not BR.Ranks.Fit(choice.spellIDs, level) then
        return Copy.Blocked
    end
    return Copy.None
end

local CASTER_CLASS = "PALADIN"

---@param choice StanceChoice
---@return number
local function FirstRankLevel(choice)
    return BR.SPELL_RANKS.levels[choice.spellIDs[#choice.spellIDs]]
end

---@type StanceChoice[]
local listedBlessings = {}
---@type StanceChoice[]
local pendingBlessings = {}
---@type RosterUnit[] The paladins who gave the player no listed blessing
local freePaladins = {}

---Whether some rank of the blessing lands on the player. The player knows no rank of it, so
---BR.Ranks.Fit cannot answer.
---@param choice StanceChoice
---@param level number
---@return boolean
local function CanReceive(choice, level)
    return level >= FirstRankLevel(choice) - BR.SPELL_RANKS.levelSpan and not choice.castBlocked("player")
end

---@param sourceUnit string? nil for a caster outside the group
local function RemoveGiver(sourceUnit)
    if not sourceUnit then
        return
    end
    for i, data in ipairs(freePaladins) do
        if Plain(UnitIsUnit(data.unit, sourceUnit)) == true then
            tremove(freePaladins, i)
            return
        end
    end
end

---Take the paladin of the lowest sufficient level, so that a higher one stays free for a
---blessing that needs the level.
---@param levelRequired number
---@return boolean taken
local function TakePaladin(levelRequired)
    local best
    for i, data in ipairs(freePaladins) do
        if data.casterLevel >= levelRequired and (not best or data.casterLevel < freePaladins[best].casterLevel) then
            best = i
        end
    end
    if best then
        tremove(freePaladins, best)
    end
    return best ~= nil
end

---The blessings to ask for, in the order of the class list. A paladin gives one blessing,
---so each pending blessing has a paladin of its own who can cast it.
---The list is reused, so a caller must read it before the next call.
---@return StanceChoice[]
local function PendingBlessings()
    wipe(listedBlessings)
    wipe(pendingBlessings)
    wipe(freePaladins)
    AppendListed(BR.GameContext.PLAYER_CLASS, listedBlessings)
    for _, data in ipairs(BR.GameContext.Roster.GetValidUnits()) do
        if data.class == CASTER_CLASS and data.casterLevel then
            freePaladins[#freePaladins + 1] = data
        end
    end
    local level = BR.GameContext.GetPlayerLevel()
    for _, choice in ipairs(listedBlessings) do
        local has, _, sourceUnit = BR.Auras.Has("player", choice.auraIDs)
        if has then
            RemoveGiver(sourceUnit)
        elseif CanReceive(choice, level) then
            pendingBlessings[#pendingBlessings + 1] = choice
        end
    end
    local kept = 0
    for i = 1, #pendingBlessings do
        local choice = pendingBlessings[i]
        pendingBlessings[i] = nil
        if TakePaladin(FirstRankLevel(choice)) then
            kept = kept + 1
            pendingBlessings[kept] = choice
        end
    end
    return pendingBlessings
end

---Name the blessings that a non-paladin asks for after the one of the icon.
---@param tooltip GameTooltip
local function AddPendingLine(tooltip)
    if BR.GameContext.PLAYER_CLASS == CASTER_CLASS then
        return
    end
    local names = {}
    for i, choice in ipairs(PendingBlessings()) do
        if i > 1 then
            names[#names + 1] = BR.GetSpellName(choice.spellIDs[1])
        end
    end
    if #names > 0 then
        tooltip:AddLine(BR.L["Tooltip.Next"] .. " " .. table.concat(names, ", "), 1, 1, 1)
    end
end

---The other version of the blessing of the main click, then the other blessings.
---@param unit string
---@param spellID number
---@return SubChoice[]
local function OtherBlessings(_, unit, spellID)
    wipe(otherBlessings)
    local choice = BLESSING_BY_SPELL[spellID]
    local version = choice
        and choice.groupCast
        and BR.ClickTargets.OtherVersion(choice.groupCast, choice.spellIDs, spellID)
    if version then
        otherBlessings[1] = version
    end
    local level = Plain(UnitLevel(unit)) or -1
    BR.ClassChoices.Others(unit, PALADIN_BLESSINGS, spellID, ReadMemberBlessing, level, otherBlessings)
    return otherBlessings
end

-- Every rank of a blessing covers the member, whoever cast it. The stored click
-- action is the first known ID in spellID, so the single-target ranks come first.
local ALL_BLESSING_IDS = {}
for _, choice in ipairs(PALADIN_BLESSINGS) do
    for _, id in ipairs(choice.spellIDs) do
        ALL_BLESSING_IDS[#ALL_BLESSING_IDS + 1] = id
    end
end
for _, choice in ipairs(PALADIN_BLESSINGS) do
    for _, rank in ipairs(choice.groupCast) do
        ALL_BLESSING_IDS[#ALL_BLESSING_IDS + 1] = rank.spellID
    end
end

---@type ClassChoiceGrid
local PALADIN_BLESSING_GRID = {
    setting = "paladinBlessingsByClass",
    choices = PALADIN_BLESSINGS,
    rows = { "WARRIOR", "ROGUE", "HUNTER", "MAGE", "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN" },
    slots = 3,
    clusterEnds = { ROGUE = true, HUNTER = true },
    forClass = KnownBlessingsForClass,
    castID = function(choice)
        return BR.GameContext.Spells.FirstKnown(choice.spellIDs)
    end,
}

---@type ChatRequestChoices
local REQUEST = {
    choices = PALADIN_BLESSINGS,
    pending = PendingBlessings,
}

---@class BlessingsLogic
BR.BuffLogic.Blessings = {
    ALL_BLESSING_IDS = ALL_BLESSING_IDS,
    PALADIN_BLESSING_GRID = PALADIN_BLESSING_GRID,
    BlessingPick = BlessingPick,
    OtherBlessings = OtherBlessings,
    REQUEST = REQUEST,
    AddPendingLine = AddPendingLine,
}
