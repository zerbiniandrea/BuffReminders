local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Allowed warrior stances and druid forms: the choices of each talent group.

local L = BR.L
local NO_STANCE = BR.NO_STANCE

---@alias WarriorStanceKey "battle"|"defensive"|"berserker"
---@alias DruidFormKey "bear"|"cat"|"moonkin"|"caster"

---@type StanceGrid
local WARRIOR_STANCE_GRID = {
    setting = "warriorStances",
    hint = L["BuffPanel.WarriorStance.Hint"],
    rows = "talentGroup",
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
    rows = "talentGroup",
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
            local row = BR.ContentGrids.TalentGroupRow()
            local any = false
            for _, choice in ipairs(grid.choices) do
                local known = KnownChoiceSpell(choice)
                if known and BR.ContentGrids.IsChoiceAllowed(grid.setting, row, choice.key) then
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
            local row = BR.ContentGrids.TalentGroupRow()
            for _, choice in ipairs(grid.choices) do
                local known = KnownChoiceSpell(choice)
                if known and BR.ContentGrids.IsChoiceAllowed(grid.setting, row, choice.key) then
                    return known
                end
            end
            return nil
        end,
    }
end

---@type table<string, StanceRule>
BR.ForeverStanceRules = {
    WARRIOR = GridStanceRule(WARRIOR_STANCE_GRID),
    DRUID = GridStanceRule(DRUID_FORM_GRID),
}
