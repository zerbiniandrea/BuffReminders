local _, ns = ...
---@class BR
local BR = ns

-- Loadouts: user rules that require a gear set, a talent, or a talent loadout.

local Reminders = BR.Reminders
local GameContext = BR.GameContext
local VisibleForEveryBuff = Reminders.CategoryAPI.VisibleForEveryBuff
local IsLoadoutRuleVisibleForContent = BR.Visibility.IsLoadoutRuleVisibleForContent

-- Short tags on a loadout reminder icon. The rule name renders below the icon.
local LOADOUT_TAGS = {
    gear = BR.L["Loadout.Tag.Gear"],
    talent = BR.L["Loadout.Tag.Talent"],
    loadout = BR.L["Loadout.Tag.Loadout"],
}

-- Keyed by rule.key. An unsettled answer stays uncached, because no event announces
-- when an external loadout addon can answer.
---@type table<string, { satisfied: boolean, icon: number|string? }>
local cachedLoadoutState = {}

-- Shared verdict of every satisfied rule. It holds no icon, because only an unsatisfied
-- rule shows one. Never mutate it.
local SATISFIED_LOADOUT_STATE = { satisfied = true }

---The tag on the icon of an unmet rule.
---@param rule LoadoutRule
---@return string?
local function TagOf(rule)
    return LOADOUT_TAGS[rule.require] or rule.overlayText
end

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.loadout,
    userDefined = true,
    visibility = VisibleForEveryBuff,
    -- Loadout detection reads no aura, but every restricted context blocks a gear or
    -- talent swap, so the reminder cannot be acted on there.
    unrestrictedOnly = true,
    ---@param rule LoadoutRule
    gate = function(rule)
        local Loadouts = BR.Loadouts
        return Loadouts.AppliesToCurrentCharacter(rule)
            and IsLoadoutRuleVisibleForContent(rule)
            and Loadouts.CurrentInstanceMatches(rule.when and rule.when.instances)
    end,
    ---@param rule LoadoutRule
    detect = function(rule, _, out)
        local state = cachedLoadoutState[rule.key]
        if not state then
            local satisfied, known = BR.Loadouts.IsSatisfied(rule)
            state = satisfied and SATISFIED_LOADOUT_STATE
                or { satisfied = false, icon = GameContext.Loadouts.GetRuleIcon(rule) }
            if known then
                cachedLoadoutState[rule.key] = state
            end
        end
        if not state.satisfied then
            out.state, out.text, out.icon = "missing", TagOf(rule), state.icon
        end
    end,
    ---@param rule LoadoutRule
    decorate = function(rule, _, entry)
        entry.subLabel = rule.name
    end,
}

Reminders.RegisterCategory("loadout", handler)

GameContext.RegisterCache("loadout", function()
    cachedLoadoutState = {}
end)

BR.LoadoutTagOf = TagOf
