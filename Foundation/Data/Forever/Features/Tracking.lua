local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Tracking reminder: the spell to offer is the last tracking spell that the player
-- cast, kept per character, else the first known spell of the list.
-- Only the spells that defaults.trackingSpells allows count. While defaults.trackingPvP
-- limits PvP, a cast there counts only there, so the choice for the world stays.

local L = BR.L
local Define = BR.BuffCatalog.Define
local Plain = BR.Secret.Plain

---@alias TrackingKind "profession"|"racial"|"class"
---@alias TrackingSpellKey "herbs"|"minerals"|"treasure"|"beasts"|"humanoids"|"undead"|"demons"|"elementals"|"giants"|"dragonkin"|"hidden"|"humanoidsCat"|"senseUndead"|"senseDemons"

---@class TrackingSpell
---@field key TrackingSpellKey Choice key in defaults.trackingSpells[kind]
---@field spellID number
---@field kind TrackingKind
---@field form? number Stance spell that the cast needs. The game ends the tracking when the form ends
---@field pvpFirst? boolean Offered first while trackingPvP limits PvP to the class spells

-- Minimap tracking spells, in the order of the fallback pick. The game allows one active tracking.
---@type TrackingSpell[]
BR.TRACKING_SPELLS = {
    { key = "herbs", spellID = 2383, kind = "profession" }, -- Find Herbs
    { key = "minerals", spellID = 2580, kind = "profession" }, -- Find Minerals
    { key = "treasure", spellID = 2481, kind = "racial" }, -- Find Treasure
    { key = "beasts", spellID = 1494, kind = "class" }, -- Track Beasts
    { key = "humanoids", spellID = 19883, kind = "class", pvpFirst = true }, -- Track Humanoids
    { key = "undead", spellID = 19884, kind = "class" }, -- Track Undead
    { key = "demons", spellID = 19878, kind = "class" }, -- Track Demons
    { key = "elementals", spellID = 19880, kind = "class" }, -- Track Elementals
    { key = "giants", spellID = 19882, kind = "class" }, -- Track Giants
    { key = "dragonkin", spellID = 19879, kind = "class" }, -- Track Dragonkin
    { key = "hidden", spellID = 19885, kind = "class" }, -- Track Hidden
    { key = "humanoidsCat", spellID = 5225, kind = "class", form = 768, pvpFirst = true }, -- Track Humanoids (Druid), Cat Form
    { key = "senseUndead", spellID = 5502, kind = "class" }, -- Sense Undead
    { key = "senseDemons", spellID = 5500, kind = "class" }, -- Sense Demons
}

---@type number[]
local TRACKING_SPELL_IDS = {}
for i, spell in ipairs(BR.TRACKING_SPELLS) do
    TRACKING_SPELL_IDS[i] = spell.spellID
end

---@type number? The class tracking spell that the player last cast in limited PvP
local pvpSpell

---@type table<number, TrackingSpell>
local BY_ID = {}
-- The choice row takes rank lists, so each spell gets a list of one.
---@type table<number, number[]>
local RANK_LIST = {}
for _, spell in ipairs(BR.TRACKING_SPELLS) do
    BY_ID[spell.spellID] = spell
    RANK_LIST[spell.spellID] = { spell.spellID }
end

---@return BRCharDB? charDB nil before AceDB loads
local function CharDB()
    return BR.aceDB and BR.aceDB.char
end

---@return TrackingPvPMode mode "always" outside PvP
local function PvPMode()
    return BR.GameContext.GetContentType() == "pvp" and BR.profile.defaults.trackingPvP or "always"
end

---@param spell TrackingSpell
---@param mode TrackingPvPMode
---@return boolean
local function InScope(spell, mode)
    return (mode == "always" or (mode == "class" and spell.kind == "class"))
        and BR.ContentGrids.IsChoiceAllowed("trackingSpells", spell.kind, spell.key)
end

---@param spell TrackingSpell
---@return boolean
local function Castable(spell)
    if not BR.GameContext.Spells.IsKnown(spell.spellID) then
        return false
    end
    return not spell.form or BR.GameContext.Stances.GetActiveStance() == spell.form
end

---The spell that the reminder shows and the click casts. nil when none is castable or allowed.
---@return number?
local function Pick()
    local charDB = CharDB()
    if not charDB then
        return nil
    end
    local mode = PvPMode()
    local remembered
    if mode == "always" then
        remembered = BY_ID[charDB.trackingSpell]
    else
        remembered = BY_ID[pvpSpell]
    end
    if remembered and InScope(remembered, mode) and BR.GameContext.Spells.IsKnown(remembered.spellID) then
        -- Outside its form, the remembered spell cannot be cast, so no reminder shows.
        return Castable(remembered) and remembered.spellID or nil
    end
    local first
    for _, spell in ipairs(BR.TRACKING_SPELLS) do
        if InScope(spell, mode) and Castable(spell) then
            if mode == "always" or spell.pvpFirst then
                return spell.spellID
            end
            first = first or spell.spellID
        end
    end
    return first
end

local others = {}

---The other castable tracking spells, as rank lists. The list is reused.
---@param mainSpellID number
---@return number[][]
local function Others(mainSpellID)
    wipe(others)
    local mode = PvPMode()
    for _, spell in ipairs(BR.TRACKING_SPELLS) do
        if spell.spellID ~= mainSpellID and InScope(spell, mode) and Castable(spell) then
            others[#others + 1] = RANK_LIST[spell.spellID]
        end
    end
    return others
end

local eventFrame = CreateFrame("Frame")
BR.Client.RegisterEvent(eventFrame, "UNIT_SPELLCAST_SUCCEEDED", "player")
eventFrame:SetScript("OnEvent", function(_, _, _, _, spellID)
    spellID = Plain(spellID)
    local charDB = CharDB()
    local spell = spellID and BY_ID[spellID]
    if not charDB or not spell then
        return
    end
    local mode = PvPMode()
    -- A short swap to a spell outside the scope keeps the remembered choice.
    if not InScope(spell, mode) then
        return
    end
    if mode == "always" then
        charDB.trackingSpell = spellID
    else
        pvpSpell = spellID
    end
end)

---@type SubChoiceRow
local TRACKING_ROW = {
    pick = function()
        local spellID = Pick()
        if spellID then
            return spellID, "player"
        end
        return nil
    end,
    others = function(_, _, spellID)
        return Others(spellID)
    end,
}

---@type UtilityBuff
local TRACKING = {
    key = "tracking",
    name = L["Buff.Tracking"],
    spellID = TRACKING_SPELL_IDS,
    icons = {
        spells = { 2383, 2580, 1494 },
        dynamic = function()
            local spellID = Pick()
            return spellID and BR.Icons.GetBuffTexture(spellID)
        end,
    },
    overlayText = L["Overlay.NoTracking"],
    subChoices = TRACKING_ROW,
    clickSpell = Pick,
    customCheck = function()
        return Pick() ~= nil and not BR.GameContext.Spells.IsTrackingActive()
    end,
    combatVisibility = "hideInCombat",
}
Define(TRACKING)
