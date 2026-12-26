local _, ns = ...
---@class BR
local BR = ns

-- Content visibility: whether the settings allow a category, a custom buff, a loadout rule or a
-- free consumable in the current content. The hide-all reason: whether the settings hide every
-- display frame in the current state of the player.

local GameContext = BR.GameContext
local Auras = BR.Auras
local Difficulty = BR.Difficulty
local CATEGORIES = BR.CATEGORIES
local GetCategoryVisibility = BR.Config.GetCategoryVisibility
local GetCategorySetting = BR.Config.GetCategorySetting
local GetCurrentContentType = GameContext.GetContentType
local GetCurrentDifficultyKey = GameContext.GetDifficultyKey

-- Maps content type to the DB key holding its difficulty sub-filter. A content type
-- without a sub-row on this client ignores a saved filter, because no control can clear it.
---@type table<ContentType, DifficultyTableKey>
local CONTENT_DIFF_DB_KEYS = {}
for contentType, diffDbKey in pairs({
    scenario = "scenarioDifficulty",
    dungeon = "dungeonDifficulty",
    raid = "raidDifficulty",
    pvp = "pvpType",
}) do
    if BR.BuffData.instanceContent.difficulties[contentType] then
        CONTENT_DIFF_DB_KEYS[contentType] = diffDbKey
    end
end

---@return ContentType contentType
---@return DifficultyTableKey? diffDbKey Key of the difficulty filter. nil when no filter applies
---@return string? diffKey
local function CurrentContent()
    local contentType = GetCurrentContentType()
    local diffKey = GetCurrentDifficultyKey()
    local diffDbKey = diffKey and CONTENT_DIFF_DB_KEYS[contentType]
    if not diffDbKey then
        return contentType
    end
    return contentType, diffDbKey, diffKey
end

---Whether a content filter allows the current content. An absent key allows.
---@param filter ContentVisibility|LoadConditions
---@return boolean
local function FilterAllows(filter)
    local contentType, diffDbKey, diffKey = CurrentContent()
    if filter[contentType] == false then
        return false
    end
    local diffTable = diffDbKey and filter[diffDbKey]
    return not (diffTable and diffTable[diffKey] == false)
end

---Whether a category is visible for the current content type
---@param category CategoryName
---@param skipReadyCheck? boolean True for a caller with its own ready check gate
---@return boolean
local function IsCategoryVisibleForContent(category, skipReadyCheck)
    if GameContext.IsInVehicle() and not CATEGORIES[category].showsInVehicle then
        return false
    end
    local contentType, diffDbKey, diffKey = CurrentContent()
    if not GetCategoryVisibility(category, contentType) then
        return false
    end
    if diffDbKey and not GetCategoryVisibility(category, diffDbKey, diffKey) then
        return false
    end
    if
        not skipReadyCheck
        and GetCategorySetting(category, "showOnlyOnReadyCheck")
        and not GameContext.IsInReadyCheck()
    then
        return false
    end
    return true
end

---Whether a custom buff is visible under its per-buff loadConditions
---@param buff CustomBuff
---@return boolean
local function IsCustomBuffVisibleForContent(buff)
    if GameContext.IsInVehicle() then
        return false
    end
    local lc = buff.loadConditions
    if not lc then
        return true
    end

    if not FilterAllows(lc) then
        return false
    end

    if lc.readyCheckOnly and not GameContext.IsInReadyCheck() then
        return false
    end

    if lc.levelFilter then
        if lc.levelFilter == "maxLevel" and GameContext.GetPlayerLevel() < GameContext.GetMaxExpansionLevel() then
            return false
        elseif
            lc.levelFilter == "belowMaxLevel" and GameContext.GetPlayerLevel() >= GameContext.GetMaxExpansionLevel()
        then
            return false
        end
    end

    return true
end

-- Loadout rule scope -> the required content type. Gear and talents lock once a key or
-- a match starts, so a scope has no difficulty filter. Arena and battleground share
-- "pvp", and delve shares "scenario", so these scopes also match the difficulty key.
local LOADOUT_SCOPE_CONTENT = {
    openWorld = "openWorld",
    raid = "raid",
    dungeon = "dungeon",
    delve = "scenario",
    arena = "pvp",
    battleground = "pvp",
}

---Whether the `scope` and the `readyCheckOnly` gate of a loadout rule allow the current content.
---@param rule LoadoutRule
---@return boolean
local function IsLoadoutRuleVisibleForContent(rule)
    if GameContext.IsInVehicle() then
        return false
    end
    local when = rule.when
    if not when then
        return true
    end

    local scope = when.scope
    if scope then
        local needContent = LOADOUT_SCOPE_CONTENT[scope]
        if not needContent then
            -- Unknown or retired scope: hide rather than show in the wrong content.
            return false
        end
        if GetCurrentContentType() ~= needContent then
            return false
        end
        if scope == "arena" then
            if GetCurrentDifficultyKey() ~= "arena" then
                return false
            end
        elseif scope == "battleground" then
            if GetCurrentDifficultyKey() ~= "bg" then
                return false
            end
        elseif scope == "delve" then
            if GetCurrentDifficultyKey() ~= "delves" then
                return false
            end
        end
    end

    if when.readyCheckOnly and not GameContext.IsInReadyCheck() then
        return false
    end

    return true
end

---Whether a free consumable is visible under its override visibility settings
---@param db BRProfile
---@return boolean
local function IsFreeConsumableVisible(db)
    if GameContext.IsInVehicle() then
        return false
    end
    return FilterAllows(db.defaults.freeConsumableVisibility)
end

---@alias HideAllReason "dead"|"decorDuel"|"solo"|"resting"|"combat"|"vehicle"|"taxi"|"mounted"|"legacyInstance"|"leveling"

---The reason to hide every display frame, or nil to show them. Safe to call every render pass.
---@param db BRProfile
---@return HideAllReason?
local function HideAllReason(db)
    if GameContext.IsDeadOrGhost() then
        return "dead"
    end
    if GameContext.GetDifficultyID() == Difficulty.DecorDuel then
        return "decorDuel"
    end
    if db.showOnlyInGroup and GameContext.Roster.IsAlone() then
        return "solo"
    end
    -- A sleeping bag makes the player rest, but its countdown must stay visible.
    if db.hideWhileResting and GameContext.IsResting() and not Auras.SleepingBagRest() then
        return "resting"
    end
    if db.hideInCombat and GameContext.IsInCombat() then
        return "combat"
    end
    if db.hideAllInVehicle and GameContext.IsInVehicle() then
        return "vehicle"
    end
    if db.hideOnTaxi and GameContext.IsOnTaxi() then
        return "taxi"
    end
    if db.hideWhileMounted and GameContext.IsMounted() and not GameContext.IsOnTaxi() then
        return "mounted"
    end
    if db.hideInLegacyInstances and GameContext.IsLegacyInstance() then
        return "legacyInstance"
    end
    if db.hideWhileLeveling and GameContext.GetPlayerLevel() < GameContext.GetMaxExpansionLevel() then
        return "leveling"
    end
    return nil
end

BR.Visibility = {
    IsCategoryVisibleForContent = IsCategoryVisibleForContent,
    IsCustomBuffVisibleForContent = IsCustomBuffVisibleForContent,
    IsLoadoutRuleVisibleForContent = IsLoadoutRuleVisibleForContent,
    IsFreeConsumableVisible = IsFreeConsumableVisible,
    HideAllReason = HideAllReason,
}
