local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- Whether a loadout rule applies to the current character and whether the player meets it.
-- A rule stores the character and the spec whose IDs its detection reads, so a shared profile
-- cannot show the rules of one character as false reminders on another. A rule with no stored
-- specID or character applies everywhere.

local Loadouts = {}

local LoadoutFacts = BR.GameContext.Loadouts
local TalentLoadoutEx = BR.GameContext.TalentLoadoutEx
local IsTLXRule = TalentLoadoutEx.IsTLXRule
local GetPlayerSpecId = BR.GameContext.Spec.GetPlayerSpecId

---@param rule LoadoutRule.Gear|LoadoutRule.Loadout
---@return boolean
local function MatchesCharacter(rule)
    return not rule.character or rule.character == LoadoutFacts.CharacterKey()
end

---@param rule LoadoutRule.Talent|LoadoutRule.Loadout
---@return boolean
local function MatchesSpec(rule)
    return not rule.specID or rule.specID == GetPlayerSpecId()
end

---@class LoadoutRuleHandlers
---@field appliesToCurrentCharacter fun(rule: LoadoutRule): boolean
---@field isSatisfied fun(rule: LoadoutRule): satisfied: boolean, known: boolean

---@param rule LoadoutRule.Gear
---@return boolean, boolean
local function GearIsSatisfied(rule)
    return LoadoutFacts.IsSetEquipped(rule.gear and rule.gear.setID), true
end

---@param rule LoadoutRule.Talent
---@return boolean, boolean
local function TalentIsSatisfied(rule)
    return LoadoutFacts.IsTalentKnown(rule.spellID), true
end

---@param rule LoadoutRule.Loadout
---@return boolean
local function LoadoutAppliesToCurrentCharacter(rule)
    return MatchesCharacter(rule) and MatchesSpec(rule)
end

---@param rule LoadoutRule.Loadout
---@return boolean, boolean
local function LoadoutIsSatisfied(rule)
    -- Loadouts are per-spec: a rule for another spec does not apply now.
    if not MatchesSpec(rule) then
        return true, true
    end
    if IsTLXRule(rule) then
        return TalentLoadoutEx.IsLoadoutActive(rule.loadout.name)
    end
    return LoadoutFacts.IsLoadoutActive(rule.specID, rule.loadout and rule.loadout.name), true
end

---@type table<LoadoutRequire, LoadoutRuleHandlers>
local HANDLERS = {
    gear = {
        appliesToCurrentCharacter = MatchesCharacter,
        isSatisfied = GearIsSatisfied,
    },
    talent = {
        appliesToCurrentCharacter = MatchesSpec,
        isSatisfied = TalentIsSatisfied,
    },
    loadout = {
        appliesToCurrentCharacter = LoadoutAppliesToCurrentCharacter,
        isSatisfied = LoadoutIsSatisfied,
    },
}

---True when the spec and character binding of a rule matches the current character.
---@param rule LoadoutRule
---@return boolean
function Loadouts.AppliesToCurrentCharacter(rule)
    local handlers = HANDLERS[rule.require]
    return not handlers or handlers.appliesToCurrentCharacter(rule)
end

---True when the player meets the rule and no reminder shows.
---The second return value reports whether the answer is settled. Callers must not
---cache an unsettled answer, because no event announces the moment it settles.
---@param rule LoadoutRule
---@return boolean satisfied
---@return boolean known
function Loadouts.IsSatisfied(rule)
    local handlers = HANDLERS[rule.require]
    if not handlers then
        return true, true
    end
    return handlers.isSatisfied(rule)
end

---True when the current instance is in the list. An empty list matches any instance.
---@param instances LoadoutInstance[]?
---@return boolean
function Loadouts.CurrentInstanceMatches(instances)
    if not instances or #instances == 0 then
        return true
    end
    -- Only the name matches GetInstanceInfo for both dungeons (GetMapUIInfo) and raids
    -- (Encounter Journal), so it is the primary key. The challenge map ID matches
    -- exactly inside a keystone, and mapID is the last resort.
    local name, instanceID, activeChallenge = BR.GameContext.GetInstanceContext()
    for _, inst in ipairs(instances) do
        if inst.name and inst.name == name then
            return true
        end
        if activeChallenge and inst.id == activeChallenge then
            return true
        end
        if inst.mapID and inst.mapID == instanceID then
            return true
        end
    end
    return false
end

---Prepare the addon for a rule set that asks it a question. The load that it needs is
---client-wide, so a profile with no such rule must not pay for it.
---@param rules LoadoutRule[]
local function EnsureReadyForRules(rules)
    for _, rule in ipairs(rules) do
        if IsTLXRule(rule) then
            TalentLoadoutEx.EnsureReady()
            return
        end
    end
end

BR.Loadouts = Loadouts

local readyFrame = CreateFrame("Frame")
BR.Client.RegisterEvent(readyFrame, "PLAYER_ENTERING_WORLD")
readyFrame:SetScript("OnEvent", function()
    EnsureReadyForRules(BR.BuffData.buffTables.loadout)
end)
