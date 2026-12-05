local _, ns = ...
---@class BR
local BR = ns

-- Warrior stance and druid form verdicts and clicks of the stance reminders on both clients.

local Stances = BR.GameContext.Stances
local playerClass = BR.GameContext.PLAYER_CLASS

local STANCE_RULES = BR.BuffData.stanceRules
local NO_STANCE = BR.NO_STANCE

local StanceRules = {}

---Whether the active stance is outside the allowed stances of the rule. A form
---set with unresolved spell data is a transient load state and reads as allowed.
---The allowed set reads live, because it can follow the content type.
---@param rule StanceRule
---@return boolean
local function IsOutsideAllowedStances(rule)
    local allowed = rule.allowed()
    if not allowed then
        return false
    end
    local activeSpellID, unstanced = Stances.GetActiveStance()
    if activeSpellID then
        return not allowed[activeSpellID]
    end
    if unstanced then
        return not allowed[NO_STANCE]
    end
    return false
end

---Whether a warrior is unstanced or in a stance that the rule does not allow.
---@return boolean
function StanceRules.IsWrongWarriorStance()
    return playerClass == "WARRIOR" and IsOutsideAllowedStances(STANCE_RULES.WARRIOR)
end

---Stance spell ID that the warrior click casts, or nil for non-warriors.
---@return number?
function StanceRules.GetExpectedWarriorStanceID()
    if playerClass ~= "WARRIOR" then
        return nil
    end
    return STANCE_RULES.WARRIOR.castID()
end

---Whether a druid is in a form that the rule does not allow. With
---druidIgnoreTravelForm, any travel-family form or a mount reads as allowed.
---@return boolean
function StanceRules.IsWrongDruidForm()
    if playerClass ~= "DRUID" then
        return false
    end
    if BR.profile.druidIgnoreTravelForm ~= false and (Stances.IsTravelFamilyForm() or BR.GameContext.IsMounted()) then
        return false
    end
    return IsOutsideAllowedStances(STANCE_RULES.DRUID)
end

---Form spell ID that the druid click casts (0 = cancel the form), or nil.
---@return number?
function StanceRules.GetExpectedDruidFormID()
    if playerClass ~= "DRUID" then
        return nil
    end
    return STANCE_RULES.DRUID.castID()
end

---@param castID number? Stance spell, or NO_STANCE to cancel the current form
---@return string
local function StanceMacro(castID)
    if castID == NO_STANCE then
        return "/cancelform"
    end
    return castID and ("/cast " .. (BR.GetSpellName(castID) or "")) or ""
end

---@return string
function StanceRules.WarriorClickMacro()
    return StanceMacro(StanceRules.GetExpectedWarriorStanceID())
end

---@return string
function StanceRules.DruidClickMacro()
    return StanceMacro(StanceRules.GetExpectedDruidFormID())
end

BR.StanceRules = StanceRules
