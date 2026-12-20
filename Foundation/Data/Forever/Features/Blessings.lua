local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Paladin blessing reminder: the blessings that the player can give each class, the
-- click that casts the right rank on the right member, and the blessing that a
-- non-paladin asks for in chat.

local L = BR.L
local Plain = BR.Secret.Plain
local Lib = BR.ForeverLib
local PALADIN_BLESSINGS = Lib.PALADIN_BLESSINGS
local BLESSING_BY_KEY = Lib.BLESSING_BY_KEY
local Define = BR.BuffCatalog.Define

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
    local order = BR.profile.defaults.paladinBlessingsByClass[class]
    if type(order) ~= "table" then
        return list
    end
    for i = 1, #PALADIN_BLESSINGS do
        local choice = BLESSING_BY_KEY[order[i]]
        if choice and BR.GameContext.Spells.FirstKnown(choice.spellIDs) then
            local listed = false
            for j = 1, #list do
                listed = listed or list[j] == choice
            end
            if not listed then
                list[#list + 1] = choice
            end
        end
    end
    return list
end

---@param order any
---@return StanceChoice?
local function FirstBlessing(order)
    if type(order) ~= "table" then
        return nil
    end
    for i = 1, #PALADIN_BLESSINGS do
        local choice = order[i] and BLESSING_BY_KEY[order[i]]
        if choice then
            return choice
        end
    end
    return nil
end

---The blessing that the player asks for: the first one of the class list in the
---options grid. A missing list uses the default list. An empty list asks for none.
---@return number? spellID
local function RequestedBlessing()
    local class = BR.GameContext.PLAYER_CLASS
    local order = BR.profile.defaults.paladinBlessingsByClass[class]
    if order == nil or order == false then
        order = BR.defaults.defaults.paladinBlessingsByClass[class]
    end
    local choice = FirstBlessing(order)
    return choice and choice.spellIDs[1]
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
    local spellID, unit = BR.ClickActions.GetGroupCast(def)
    if spellID then
        return spellID, unit or "player"
    end
    spellID, unit = BR.ClickActions.GetChoiceCast(def)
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

---The other version of the blessing of the main click, then the other blessings.
---@param unit string
---@param spellID number
---@return SubChoice[]
local function OtherBlessings(_, unit, spellID)
    wipe(otherBlessings)
    local choice = BLESSING_BY_SPELL[spellID]
    local version = choice
        and choice.groupCast
        and BR.ClickActions.OtherVersion(choice.groupCast, choice.spellIDs, spellID)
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

-- A member wants the blessing of their class list, unless they have one from the player.
---@type RaidBuff
local PALADIN_BLESSING = {
    spellID = ALL_BLESSING_IDS,
    key = "paladinBlessing",
    name = L["Buff.PaladinBlessing"],
    class = "PALADIN",
    reach = "raid",
    icons = { spells = { 25291 } },
    castOnMissing = true,
    requiresKnownSpell = true,
    classChoices = PALADIN_BLESSING_GRID,
    subChoices = {
        pick = BlessingPick,
        others = OtherBlessings,
    },
    levelRequired = 4, -- Blessing of Might rank 1
    chatRequestable = true,
    chatRequestSpell = RequestedBlessing,
    target = function()
        return BR.profile.defaults.paladinBlessingScope == "self" and "self" or "group"
    end,
}
Define(PALADIN_BLESSING)
