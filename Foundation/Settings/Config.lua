local _, ns = ...
---@class BR
local BR = ns

local CallbackRegistry = BR.CallbackRegistry

-- ============================================================================
-- CONFIG SYSTEM
-- ============================================================================
-- Config.Set stores a value and fires the refresh event of its path. In debug
-- mode, a path that the registry below does not know prints a warning.

BR.Config = {}

BR.Config.DebugMode = false

-- ============================================================================
-- SETTINGS REGISTRY (Single Source of Truth)
-- ============================================================================
-- Each valid setting maps to its refresh event, or to false for no automatic refresh.

---@alias RefreshEvent "DisplayRefresh"|"VisualsRefresh"|"LayoutRefresh"|"FramesReparent"|"VisibilityRefresh"|"AuraTrackersRefresh"|"CustomBuffsChanged"|"LoadoutRulesChanged"

-- Root-level settings (path = key directly)
---@type table<string, RefreshEvent|false>
local RootSettings = {
    buffTrackingMode = "VisibilityRefresh",
    outsideInstancesMode = "DisplayRefresh",
    combatMode = "DisplayRefresh",
    levelingMode = "DisplayRefresh",
    pvpMatchMode = "DisplayRefresh",
    showMissingCountOnly = "DisplayRefresh",
    -- Visibility toggles
    hideInCombat = "VisibilityRefresh",
    hideExpiringInCombat = "VisibilityRefresh",
    showOnlyInGroup = "VisibilityRefresh",
    hideAllInVehicle = "VisibilityRefresh",
    hideWhileMounted = "VisibilityRefresh",
    hideOnTaxi = "VisibilityRefresh",
    hideWhileResting = "VisibilityRefresh",
    hideInLegacyInstances = "VisibilityRefresh",
    hideWhileLeveling = "VisibilityRefresh",
    petPassiveOnlyInCombat = "VisibilityRefresh",
    bronzeHideInCombat = "VisibilityRefresh",
    druidIgnoreTravelForm = "DisplayRefresh", -- recompute wrong-form state, then render
    showCastKey = "DisplayRefresh",
    requestBuffInChat = "DisplayRefresh", -- A request reminder shows only while requests are on
}

-- Per-category settings (path = categorySettings.{category}.{key})
---@type table<string, RefreshEvent|false>
local CategorySettingKeys = {
    -- Appearance (visual properties)
    iconSize = "VisualsRefresh",
    squareIcon = "VisualsRefresh",
    iconWidth = "VisualsRefresh",
    iconZoom = "VisualsRefresh",
    borderSize = "VisualsRefresh",
    countTextSize = "VisualsRefresh",
    iconAlpha = "VisualsRefresh",
    textAlpha = "VisualsRefresh",
    textColor = "VisualsRefresh",
    showExpirationGlow = "VisualsRefresh",
    expirationThreshold = "DisplayRefresh",
    -- Icon labels
    showCount = "VisualsRefresh",
    countZone = "VisualsRefresh",
    countX = "VisualsRefresh",
    countY = "VisualsRefresh",
    showTimer = "VisualsRefresh",
    timerTextSize = "VisualsRefresh",
    timerZone = "VisualsRefresh",
    timerX = "VisualsRefresh",
    timerY = "VisualsRefresh",
    showStatusWord = "VisualsRefresh",
    statusWordTextSize = "VisualsRefresh",
    statusWordZone = "VisualsRefresh",
    statusWordX = "VisualsRefresh",
    statusWordY = "VisualsRefresh",
    showCaption = "VisualsRefresh",
    captionContent = "VisualsRefresh",
    captionTextSize = "VisualsRefresh",
    captionZone = "VisualsRefresh",
    captionX = "VisualsRefresh",
    captionY = "VisualsRefresh",
    showStackCount = "VisualsRefresh",
    stackCountTextSize = "VisualsRefresh",
    stackCountZone = "VisualsRefresh",
    stackCountX = "VisualsRefresh",
    stackCountY = "VisualsRefresh",
    showItemDetails = "VisualsRefresh",
    itemDetailsTextSize = "VisualsRefresh",
    itemDetailsZone = "VisualsRefresh",
    itemDetailsX = "VisualsRefresh",
    itemDetailsY = "VisualsRefresh",
    showBadge = "VisualsRefresh",
    badgeTextSize = "VisualsRefresh",
    badgeZone = "VisualsRefresh",
    badgeX = "VisualsRefresh",
    badgeY = "VisualsRefresh",
    showSubStackCount = "VisualsRefresh",
    subStackCountTextSize = "VisualsRefresh",
    subStackCountZone = "VisualsRefresh",
    subStackCountX = "VisualsRefresh",
    subStackCountY = "VisualsRefresh",
    showSubBadge = "VisualsRefresh",
    subBadgeTextSize = "VisualsRefresh",
    subBadgeZone = "VisualsRefresh",
    subBadgeX = "VisualsRefresh",
    subBadgeY = "VisualsRefresh",
    showQualityIcon = "VisualsRefresh",
    -- Behavior
    showDescriptionTooltips = "VisualsRefresh", -- Toggles hover capture vs click-through
    -- Per-category glow style overrides (expiring)
    glowType = "VisualsRefresh",
    glowColor = "VisualsRefresh",
    glowSize = "VisualsRefresh",
    glowPixelLines = "VisualsRefresh",
    glowPixelFrequency = "VisualsRefresh",
    glowPixelLength = "VisualsRefresh",
    glowAutocastParticles = "VisualsRefresh",
    glowAutocastFrequency = "VisualsRefresh",
    glowAutocastScale = "VisualsRefresh",
    glowBorderFrequency = "VisualsRefresh",
    glowProcDuration = "VisualsRefresh",
    glowProcStartAnim = "VisualsRefresh",
    glowProcUseCustomColor = "VisualsRefresh",
    glowXOffset = "VisualsRefresh",
    glowYOffset = "VisualsRefresh",
    -- Per-category missing glow
    showMissingGlow = "VisualsRefresh",
    showExpirationBounce = "VisualsRefresh",
    showMissingBounce = "VisualsRefresh",
    missingGlowType = "VisualsRefresh",
    missingGlowColor = "VisualsRefresh",
    missingGlowSize = "VisualsRefresh",
    missingGlowPixelLines = "VisualsRefresh",
    missingGlowPixelFrequency = "VisualsRefresh",
    missingGlowPixelLength = "VisualsRefresh",
    missingGlowAutocastParticles = "VisualsRefresh",
    missingGlowAutocastFrequency = "VisualsRefresh",
    missingGlowAutocastScale = "VisualsRefresh",
    missingGlowBorderFrequency = "VisualsRefresh",
    missingGlowProcDuration = "VisualsRefresh",
    missingGlowProcStartAnim = "VisualsRefresh",
    missingGlowProcUseCustomColor = "VisualsRefresh",
    missingGlowXOffset = "VisualsRefresh",
    missingGlowYOffset = "VisualsRefresh",
    clickable = "VisualsRefresh",
    clickableHighlight = false,
    showOnlyOnReadyCheck = "DisplayRefresh",
    subIconSide = "LayoutRefresh",
}

-- Defaults settings (path = defaults.{key})
---@type table<string, RefreshEvent|false>
local DefaultSettingKeys = {
    -- Appearance
    iconSize = "VisualsRefresh",
    squareIcon = "VisualsRefresh",
    iconWidth = "VisualsRefresh",
    iconZoom = "VisualsRefresh",
    borderSize = "VisualsRefresh",
    iconStyle = "VisualsRefresh",
    iconAlpha = "VisualsRefresh",
    textAlpha = "VisualsRefresh",
    textColor = "VisualsRefresh",
    -- Icon labels
    showTimer = "VisualsRefresh",
    timerTextSize = "VisualsRefresh",
    timerZone = "VisualsRefresh",
    timerX = "VisualsRefresh",
    timerY = "VisualsRefresh",
    showStatusWord = "VisualsRefresh",
    statusWordTextSize = "VisualsRefresh",
    statusWordZone = "VisualsRefresh",
    statusWordX = "VisualsRefresh",
    statusWordY = "VisualsRefresh",
    showCaption = "VisualsRefresh",
    captionTextSize = "VisualsRefresh",
    captionZone = "VisualsRefresh",
    captionX = "VisualsRefresh",
    captionY = "VisualsRefresh",
    -- Behavior
    showExpirationGlow = "VisualsRefresh",
    expirationThreshold = "DisplayRefresh",
    expirationShare = "DisplayRefresh",
    countdownStyle = "VisualsRefresh",
    roundMinutesUp = "VisualsRefresh",
    showDescriptionTooltips = "VisualsRefresh", -- Toggles hover capture vs click-through
    clickable = "VisualsRefresh",
    clickableHighlight = false,
    preKeyThreshold = "DisplayRefresh",
    glowType = "VisualsRefresh",
    glowColor = "VisualsRefresh",
    glowSize = "VisualsRefresh",
    -- Expiring glow
    glowPixelLines = "VisualsRefresh",
    glowPixelFrequency = "VisualsRefresh",
    glowPixelLength = "VisualsRefresh",
    glowAutocastParticles = "VisualsRefresh",
    glowAutocastFrequency = "VisualsRefresh",
    glowAutocastScale = "VisualsRefresh",
    glowBorderFrequency = "VisualsRefresh",
    glowProcDuration = "VisualsRefresh",
    glowProcStartAnim = "VisualsRefresh",
    glowProcUseCustomColor = "VisualsRefresh",
    glowXOffset = "VisualsRefresh",
    glowYOffset = "VisualsRefresh",
    -- Missing glow
    showMissingGlow = "VisualsRefresh",
    showExpirationBounce = "VisualsRefresh",
    showMissingBounce = "VisualsRefresh",
    missingGlowType = "VisualsRefresh",
    missingGlowColor = "VisualsRefresh",
    missingGlowSize = "VisualsRefresh",
    missingGlowPixelLines = "VisualsRefresh",
    missingGlowPixelFrequency = "VisualsRefresh",
    missingGlowPixelLength = "VisualsRefresh",
    missingGlowAutocastParticles = "VisualsRefresh",
    missingGlowAutocastFrequency = "VisualsRefresh",
    missingGlowAutocastScale = "VisualsRefresh",
    missingGlowBorderFrequency = "VisualsRefresh",
    missingGlowProcDuration = "VisualsRefresh",
    missingGlowProcStartAnim = "VisualsRefresh",
    missingGlowProcUseCustomColor = "VisualsRefresh",
    missingGlowXOffset = "VisualsRefresh",
    missingGlowYOffset = "VisualsRefresh",
    missingItems = "DisplayRefresh",
    showOnlyOnReadyCheck = "DisplayRefresh",
    delveFoodOnly = "DisplayRefresh",
    delveFoodTimer = "DisplayRefresh",
    freeConsumableMode = "DisplayRefresh",
    freeConsumableVisibility = "DisplayRefresh",
    healthstoneVisibility = "DisplayRefresh",
    healthstoneLowStock = "DisplayRefresh",
    healthstoneThreshold = "DisplayRefresh",
    manaGemVisibility = "DisplayRefresh",
    conjuredWaterVisibility = "DisplayRefresh",
    conjuredFoodVisibility = "DisplayRefresh",
    repairThreshold = "DisplayRefresh",
    repairHideInCombat = "VisibilityRefresh",
    reagentRestedOnly = "DisplayRefresh",
    reagentDropWarning = "DisplayRefresh",
    campLightFire = "DisplayRefresh",
    ammoThresholdStacks = "DisplayRefresh",
    ammoThresholdShots = "DisplayRefresh",
    groupCastMode = "DisplayRefresh",
    driveByAllowPvP = "DisplayRefresh",
    driveByGreeting = false, -- read when a drive-by cast succeeds
    driveByWhisper = false,
    driveByEmote = false,
    driveByEmoteText = false,
    soulstoneVisibility = "DisplayRefresh",
    soulstoneHideCooldown = "DisplayRefresh",
    soulstonePinnedTarget = "DisplayRefresh", -- nil when unset (no Defaults entry)

    -- Consumable display mode
    consumableDisplayMode = "DisplayRefresh",
    tooltipModifier = false, -- Read at hover time
    rightClickMenu = "DisplayRefresh", -- Re-wires the type2 attribute of the click overlays
    subIconReveal = "DisplayRefresh",
    subIconSide = "LayoutRefresh",
    hideLegacyConsumables = "DisplayRefresh",
    preferReusableRunes = "DisplayRefresh",
    ignoredConsumableItems = "DisplayRefresh",
    placeAtPlayer = "DisplayRefresh",
    placedItemOrder = "DisplayRefresh",
    foodMacroBefore = "DisplayRefresh",
    foodMacroAfter = "DisplayRefresh",
    -- Pet display mode
    petDisplayMode = "DisplayRefresh",
    petSpecIconOnHover = "DisplayRefresh",
    useFelDomination = "DisplayRefresh",
    warlockWrongDemon = "DisplayRefresh",
    paladinBlessingScope = "DisplayRefresh",
    poisonChoiceRow = "DisplayRefresh",
    trackingPvP = "DisplayRefresh",
    paladinBlessingsByClass = "DisplayRefresh",
    paladinAuraOrder = "DisplayRefresh",
    thornsRequest = "DisplayRefresh",
    battleShoutWithoutRage = "DisplayRefresh",
    battleShoutSeconds = "DisplayRefresh",
    sleepingBagSeconds = "DisplayRefresh",
    -- Font, global only
    fontFace = "VisualsRefresh",
    textOutline = "VisualsRefresh",
    slugOutline = "VisualsRefresh",
}

-- Tables of one value per key (path = defaults.{table}.{key})
local DefaultTableKeys = {
    reagentThresholds = true, -- A nil value restores the reagent default
    petLabelClasses = true, -- A nil value shows the label
    righteousFuryShow = true,
}

-- Choice grids (path = defaults.{grid}.{row}.{choice})
local ContentGridKeys = {
    warlockDemons = true,
    warlockSacrificeDemons = true,
    warlockStones = true,
    mageArmors = true,
    warriorStances = true,
    druidForms = true,
    shamanImbues = true,
    trackingSpells = true,
}

-- Group settings (path = groups.{groupId}.{key}). A path of a whole group adds or removes it.
---@type table<string, RefreshEvent|false>
local GroupSettingKeys = {
    name = "LayoutRefresh",
    enabled = "FramesReparent",
    members = "FramesReparent",
    sortMode = "LayoutRefresh",
    position = false, -- The movers place the frame themselves
    anchorFrame = "LayoutRefresh",
    anchorPoint = "LayoutRefresh",
    layoutDirection = "LayoutRefresh",
    iconsPerRow = "LayoutRefresh",
    wrapDirection = "LayoutRefresh",
    lineSpacing = "LayoutRefresh",
    spacing = "VisualsRefresh", -- The name caption width reads it
}

-- Roots that accept any second-level key: path = {root}.{anyKey}
---@type table<string, RefreshEvent|false>
local DynamicRoots = {
    enabledBuffs = "DisplayRefresh",
    readyCheckOnlyOverrides = "DisplayRefresh",
    consumableContent = "DisplayRefresh",
    loadoutReminders = "LoadoutRulesChanged",
    customBuffs = "CustomBuffsChanged",
    chatRequestMessages = false,
    buffSounds = false,
    -- One event for the whole subtree: AuraButton styling is creation-window-only,
    -- so every tracker change takes the same reconfigure-or-defer path.
    externals = "AuraTrackersRefresh",
    combatBuffs = "AuraTrackersRefresh",
}

---@param segments string[] Path segments
---@return boolean isValid
---@return RefreshEvent|false|nil refreshType
local function ValidatePath(segments)
    if #segments == 0 then
        return false, nil
    end

    local root = segments[1]

    if RootSettings[root] ~= nil then
        if #segments == 1 then
            return true, RootSettings[root]
        end
        return false, nil
    end

    if root == "defaults" then
        if #segments == 1 then
            return true, nil
        end
        if #segments == 2 then
            local setting = segments[2]
            if DefaultSettingKeys[setting] ~= nil then
                return true, DefaultSettingKeys[setting]
            end
            return false, nil
        end
        if DefaultTableKeys[segments[2]] and #segments == 3 then
            return true, "DisplayRefresh"
        end
        -- defaults.<grid>.<row>.<choice>
        if ContentGridKeys[segments[2]] and #segments == 4 then
            return true, "DisplayRefresh"
        end
        -- defaults.<visibility>.<leaf>[.<difficulty>]
        if (segments[2] == "contentVisibility" or segments[2] == "freeConsumableVisibility") and #segments <= 4 then
            return true, "DisplayRefresh"
        end
        return false, nil
    end

    if root == "categorySettings" then
        if #segments < 2 then
            return true, nil
        end
        local category = segments[2]
        if not BR.CATEGORIES[category] then
            return false, nil
        end
        if #segments == 2 then
            return true, nil
        end
        if #segments == 3 then
            local setting = segments[3]
            if CategorySettingKeys[setting] ~= nil then
                return true, CategorySettingKeys[setting]
            end
            return false, nil
        end
        -- categorySettings.<category>.contentVisibility.<leaf>[.<difficulty>]
        if segments[3] == "contentVisibility" and #segments <= 5 then
            return true, "DisplayRefresh"
        end
        return false, nil
    end

    if root == "groups" then
        if #segments <= 2 then
            return true, "FramesReparent"
        end
        local setting = GroupSettingKeys[segments[3]]
        if #segments == 3 and setting ~= nil then
            return true, setting
        end
        return false, nil
    end

    if DynamicRoots[root] ~= nil then
        return true, DynamicRoots[root]
    end

    return false, nil
end

---@param path string Dot-separated path like "categorySettings.raid.iconSize" or "enabledBuffs.intellect"
---@param value any The new value
function BR.Config.Set(path, value)
    local db = BR.profile
    if not db then
        return
    end

    local segments = {}
    for segment in path:gmatch("[^.]+") do
        table.insert(segments, segment)
    end

    if #segments == 0 then
        return
    end

    -- Debug mode only warns; an invalid path still writes.
    local isValid, validatedRefreshType = ValidatePath(segments)
    if not isValid and BR.Config.DebugMode then
        print("|cff00ccffBuffReminders:|r Invalid config path: " .. path)
    end

    -- Level 1 must index the BR.profile proxy: the proxy is an empty table, so
    -- rawget always misses and __newindex then overwrites real data.
    local parent = db
    for i = 1, #segments - 1 do
        local key = segments[i]
        local child = (i == 1) and parent[key] or rawget(parent, key)
        if child == nil then
            child = {}
            parent[key] = child
        end
        parent = child
    end

    local finalKey = segments[#segments]
    local oldValue = parent[finalKey]

    if oldValue == value then
        return
    end

    parent[finalKey] = value

    CallbackRegistry:TriggerEvent("SettingChanged", path, value, oldValue)

    if validatedRefreshType then
        CallbackRegistry:TriggerEvent(validatedRefreshType, path)
    end
end

---The value at a dotted key under t, or nil where a step is not a table.
---@param t any
---@param key string For example "iconSize" or "contentVisibility.raidDifficulty.lfr"
---@return any
function BR.Config.ValueAt(t, key)
    for segment in key:gmatch("[^.]+") do
        if type(t) ~= "table" then
            return nil
        end
        t = t[segment]
    end
    return t
end

---Remove each empty table on the path of a dotted key under t, from the deepest up. t stays.
---@param t table
---@param key string For example "contentVisibility.raidDifficulty.lfr"
function BR.Config.PruneEmptyTables(t, key)
    local tables, segments = { t }, {}
    for segment in key:gmatch("[^.]+") do
        segments[#segments + 1] = segment
    end
    for i = 1, #segments - 1 do
        local child = tables[i][segments[i]]
        if type(child) ~= "table" then
            break
        end
        tables[i + 1] = child
    end
    for i = #tables, 2, -1 do
        if next(tables[i]) ~= nil then
            return
        end
        tables[i - 1][segments[i - 1]] = nil
    end
end

---@param path string Dot-separated path like "defaults.iconSize"
---@return any
function BR.Config.Get(path)
    return BR.Config.ValueAt(BR.profile, path)
end

---Each refresh event fires once for the whole batch.
---@param changes table<string, any> Map of path -> value
function BR.Config.SetMulti(changes)
    local db = BR.profile
    if not db then
        return
    end

    local refreshTypes = {}

    for path, value in pairs(changes) do
        local segments = {}
        for segment in path:gmatch("[^.]+") do
            table.insert(segments, segment)
        end

        if #segments > 0 then
            local isValid, validatedRefreshType = ValidatePath(segments)
            if not isValid and BR.Config.DebugMode then
                print("|cff00ccffBuffReminders:|r Invalid config path: " .. path)
            end

            -- See BR.Config.Set for why level 1 indexes the proxy.
            local parent = db
            for i = 1, #segments - 1 do
                local key = segments[i]
                local child = (i == 1) and parent[key] or rawget(parent, key)
                if child == nil then
                    child = {}
                    parent[key] = child
                end
                parent = child
            end

            local finalKey = segments[#segments]
            local oldValue = parent[finalKey]

            if oldValue ~= value then
                parent[finalKey] = value
                CallbackRegistry:TriggerEvent("SettingChanged", path, value, oldValue)

                if validatedRefreshType then
                    refreshTypes[validatedRefreshType] = true
                end
            end
        end
    end

    for refreshType in pairs(refreshTypes) do
        CallbackRegistry:TriggerEvent(refreshType)
    end
end

---Whether a buff is enabled.
---@param key string setting key (groupId or individual key)
---@return boolean
function BR.Config.IsBuffEnabled(key)
    local stored = BR.profile.enabledBuffs[key]
    if stored ~= nil then
        return stored
    end
    return BR.BuffIndex.IsDefaultEnabled(key)
end

-- ============================================================================
-- CATEGORY SETTING INHERITANCE
-- ============================================================================

local CONTENT_VISIBILITY_LEAVES = {
    openWorld = true,
    dungeon = true,
    scenario = true,
    raid = true,
    housing = true,
    pvp = true,
}
local DIFFICULTY_TABLE_KEYS =
    { pvpType = true, scenarioDifficulty = true, dungeonDifficulty = true, raidDifficulty = true }

---The key of a content visibility leaf under a scope table, for the cascade helpers of the options.
---@param key ContentVisibilityLeaf|DifficultyTableKey
---@param diffKey? string A difficulty of the difficulty table `key`
---@return string
function BR.Config.VisibilityKey(key, diffKey)
    if diffKey then
        return "contentVisibility." .. key .. "." .. diffKey
    end
    return "contentVisibility." .. key
end

---The parts of a key from BR.Config.VisibilityKey, or nil for any other key.
---@param key string
---@return (ContentVisibilityLeaf|DifficultyTableKey)? key
---@return string? diffKey
function BR.Config.ParseVisibilityKey(key)
    local leaf, diffKey = key:match("^contentVisibility%.([^.]+)%.?([^.]*)$")
    if not leaf then
        return nil
    end
    if diffKey == "" then
        if CONTENT_VISIBILITY_LEAVES[leaf] then
            return leaf
        end
    elseif DIFFICULTY_TABLE_KEYS[leaf] then
        return leaf, diffKey
    end
    return nil
end

---The saved path of the value of All categories for a key.
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@return string
function BR.Config.AllSettingPath(key)
    return "defaults." .. key
end

---The key whose value of All categories the path stores, or nil for another path.
---@param path string
---@return string?
function BR.Config.AllSettingKey(path)
    return path:match("^defaults%.(.+)$")
end

---True when a category value of the key falls back to the global default. The custom and loadout
---categories have no content visibility and no ready check choice. A category inherits no key of a
---label that its icons never draw, and no side of alternatives that they never open.
---@param category CategoryName
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@return boolean
function BR.Config.IsInheritedKey(category, key)
    if key == "showOnlyOnReadyCheck" or BR.Config.ParseVisibilityKey(key) then
        return not BR.CATEGORIES[category].userAuthored
    end
    if key == "subIconSide" and not BR.CATEGORIES[category].opensRow then
        return false
    end
    if not BR.TextPositions.UsesKey(category, key) then
        return false
    end
    return CategorySettingKeys[key] ~= nil and DefaultSettingKeys[key] ~= nil
end

---The value of a category, or the global default where the category stores none.
---@param category? string nil reads the global default
---@param key string
---@return any
function BR.Config.GetCategorySetting(category, key)
    local db = BR.profile
    if not db then
        return nil
    end
    local catSettings = category and db.categorySettings[category]
    local value = catSettings and catSettings[key]
    if value ~= nil then
        return value
    end
    return db.defaults[key]
end

---Whether the chosen text outline can draw smooth. The client draws a MONOCHROME outline only rasterized.
---@return boolean
function BR.Config.CanSmoothOutline()
    local outline = BR.profile.defaults.textOutline
    return outline == "OUTLINE" or outline == "THICKOUTLINE"
end

---Whether the click-to-cast setting of a category is on.
---@param category CategoryName
---@return boolean
function BR.Config.IsCategoryClickable(category)
    return BR.Config.GetCategorySetting(category, "clickable") == true
end

---Whether the icons of a category show a tooltip on hover.
---@param category? CategoryName
---@return boolean
function BR.Config.ShowsTooltips(category)
    if not category or BR.CATEGORIES[category].ownsClicks then
        return false
    end
    return BR.Config.GetCategorySetting(category, "showDescriptionTooltips") == true
end

---Whether the display mode of a category shows its items as a row of sub-icons.
---@param category CategoryName
---@return boolean
function BR.Config.ItemRowOpens(category)
    local modeKey = BR.CATEGORIES[category].itemRowModeKey
    return modeKey ~= nil and BR.profile.defaults[modeKey] == "sub_icons"
end

---Whether the settings let the icons of a category open a row of sub-icons. A choice row only
---casts, so it needs click-to-cast.
---@param category CategoryName
---@return boolean
function BR.Config.CanOpenRow(category)
    if BR.Config.ItemRowOpens(category) then
        return true
    end
    return BR.CATEGORIES[category].choiceRow and BR.Config.IsCategoryClickable(category)
end

---@param visibility any A stored content visibility table
---@param key ContentVisibilityLeaf|DifficultyTableKey
---@param diffKey? string
---@return any
local function VisibilityLeaf(visibility, key, diffKey)
    if type(visibility) ~= "table" then
        return nil
    end
    local value = visibility[key]
    if diffKey then
        -- An imported string can hold a value that is not a table.
        if type(value) ~= "table" then
            return nil
        end
        return value[diffKey]
    end
    return value
end

---Only a stored false hides content, so an absent leaf shows it.
---@param stored any
---@return boolean
local function ShowsContent(stored)
    return stored ~= false
end

---A content visibility leaf of a category: its own value, else the value of All categories.
---@param category? CategoryName nil reads All categories
---@param key ContentVisibilityLeaf|DifficultyTableKey
---@param diffKey? string A difficulty of the difficulty table `key`
---@return boolean
function BR.Config.GetCategoryVisibility(category, key, diffKey)
    local db = BR.profile
    local value = nil
    if category then
        local own = db.categorySettings[category]
        value = VisibilityLeaf(own and own.contentVisibility, key, diffKey)
    end
    if value == nil then
        value = VisibilityLeaf(db.defaults.contentVisibility, key, diffKey)
    end
    return ShowsContent(value)
end

---The value that a scope uses for a key: its own value, else the value of All categories.
---@param category? CategoryName nil reads All categories
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@return any
function BR.Config.GetScopeSetting(category, key)
    local leaf, diffKey = BR.Config.ParseVisibilityKey(key)
    if leaf then
        return BR.Config.GetCategoryVisibility(category, leaf, diffKey)
    end
    if category then
        return BR.Config.GetCategorySetting(category, key)
    end
    return BR.profile.defaults[key]
end

---The value that All categories uses for a key, from the value that it stores at its path.
---@param key string A setting key, or a key from BR.Config.VisibilityKey
---@param stored any
---@return any
function BR.Config.AllSettingFromStored(key, stored)
    if BR.Config.ParseVisibilityKey(key) then
        return ShowsContent(stored)
    end
    return stored
end
