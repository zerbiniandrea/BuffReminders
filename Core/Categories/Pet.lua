local _, ns = ...
---@class BR
local BR = ns

-- Pet summon reminders. A summon has no duration, so nothing tracks expiration.

local Reminders = BR.Reminders
local GameContext = BR.GameContext
local ShouldShowSelfBuff = BR.CategoryShared.ShouldShowSelfBuff
local IsCategoryVisibleForContent = BR.Visibility.IsCategoryVisibleForContent
local IsPlayerSpellCached = GameContext.Spells.IsKnown
local IsPlayerMounted = GameContext.IsMounted
local IsPetDismountSuppressed = GameContext.IsPetDismountSuppressed
local IsAuraSpellTrackable = BR.Restrictions.IsAuraSpellTrackable
local UnitHasBuff = BR.Auras.Has
local entries = Reminders.entries
local playerClass = GameContext.PLAYER_CLASS
local ipairs = ipairs

---@param sacrifice PetSacrifice
---@param isAuraRestricted boolean
---@return boolean
local function IsPetSacrificed(sacrifice, isAuraRestricted)
    if not IsPlayerSpellCached(sacrifice.spellID) then
        return false
    end
    local reminder = sacrifice.reminderKey and entries[sacrifice.reminderKey]
    if reminder and reminder.visible then
        return true
    end
    if isAuraRestricted then
        for _, id in ipairs(sacrifice.auraIDs) do
            if not IsAuraSpellTrackable(id) then
                return true
            end
        end
    end
    return (UnitHasBuff("player", sacrifice.auraIDs))
end

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.pet,
    -- petSacrifice.reminderKey
    runsAfter = { "self" },
    visibility = function()
        return IsCategoryVisibleForContent("pet") and not (IsPlayerMounted() or IsPetDismountSuppressed())
    end,
    ---@param buff SelfBuff
    gate = function(buff, ctx)
        return not (buff.petSacrifice and IsPetSacrificed(buff.petSacrifice, ctx.restricted))
    end,
    ---@param buff SelfBuff
    detect = function(buff, ctx, out)
        if ShouldShowSelfBuff(buff, false, ctx.restricted) then
            out.state = "missing"
        end
    end,
    ---@param buff SelfBuff
    decorate = function(buff, _, entry)
        local actions
        if buff.getPetActions then
            actions = buff.getPetActions()
        elseif buff.groupId == "pets" and BR.PetHelpers then
            actions = BR.PetHelpers.GetPetActions(playerClass)
        end
        if actions and #actions > 0 then
            entry.petActions = actions
        end
    end,
}

Reminders.RegisterCategory("pet", handler)
