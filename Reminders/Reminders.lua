local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- REMINDERS MODULE
-- ============================================================================
-- Computes the missing buffs and holds no UI code.
-- The display render loop calls Reminders.Refresh, then reads the entries.

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@class ReminderEntry
---@field key string                         -- for example "intellect"
---@field category CategoryName
---@field sortOrder number                   -- Position within category for display ordering
---@field visible boolean
---@field displayType "count"|"text"|"expiring"
---@field countText string?                  -- for example "17/20", or "5m" for an expiring buff
---@field overlayText string?                -- for example "NO\nAURA"
---@field shouldGlow boolean
---@field countdownIcon number?            -- Icon that replaces the reminder icon while the countdown runs
---@field countdownExpirationTime number?   -- GetTime()-based end of a live countdown
---@field countdownDuration number?         -- Length of the progress sweep that ends with the countdown
---@field progressText string?              -- Progress toward the goal of the countdown, for example "1/3"
---@field stackText string?                 -- Bag count of the click item, shown above 1
---@field petActions PetActionList?           -- Expanded pet summon actions
---@field dynamicIcon number|string|nil      -- Dynamic icon texture override, for example the next poison to cast
---@field glowKindOverride GlowKind?
---@field subLabel string?                    -- Wrapping label rendered below the icon
---@field noClick boolean?                    -- The click casts nothing

local ceil = math.ceil
local format = string.format
local tinsert = table.insert
local tostring = tostring

local FMT_MINUTES = BR.L["Overlay.MinutesFormat"]
local FMT_LESS_THAN_ONE = BR.L["Overlay.LessThanOneMinute"]
local FMT_SECONDS = BR.L["Overlay.SecondsFormat"]

local BUFF_TABLES = BR.BuffData.buffTables

local TargetMemory = BR.TargetMemory
local GameContext = BR.GameContext
local AsSpellList = GameContext.Spells.AsList
local IsPlayerSpellCached = GameContext.Spells.IsKnown
local KnowsAnySpell = GameContext.Spells.KnowsAny
local FirstOwnedItem = GameContext.Items.FirstOwned
local GetItemCountCached = GameContext.Items.Count
local Roster = GameContext.Roster
local RosterSnapshot = Roster.Snapshot
local currentValidUnits = Roster.GetValidUnits()
local activeNames = Roster.GetActiveNames()
local GetCurrentContentType = GameContext.GetContentType
local GetCurrentDifficultyKey = GameContext.GetDifficultyKey
local GetDifficultyIDCached = GameContext.GetDifficultyID
local Difficulty = BR.Difficulty
local IsInCompetitivePvP = GameContext.IsInCompetitivePvP
local IsAlone = GameContext.IsAlone
local GetPlayerSpecId = GameContext.GetPlayerSpecId
local IsCategoryVisibleForContent = BR.Visibility.IsCategoryVisibleForContent

-- ============================================================================
-- MODULE STATE
-- ============================================================================

---@class Reminders
---@field entries table<string, ReminderEntry>
---@field lastUpdate number
local Reminders = {
    entries = {},
    lastUpdate = 0,
}

-- Player class is constant for the session
local _, playerClass = UnitClass("player")

---@alias SnoozeScope "reminder"|"category"|"all"

---@class SnoozeRecord
---@field rest? boolean The snooze started in a rest area and ends when the player leaves it

-- A snooze ends at the next loading screen. A reload clears it.
---@type table<SnoozeScope, table<string, SnoozeRecord>> Id: the reminder key, the category, or "all"
local snoozes = { reminder = {}, category = {}, all = {} }

do
    ---@param record SnoozeRecord
    ---@return boolean
    local function HasEnded(record)
        return record.rest == true and not GameContext.IsResting()
    end

    ---@param which "ended"|"all" "ended": the snoozes whose rest area the player left
    ---@return number remaining
    function Reminders.EndSnoozes(which)
        local remaining = 0
        for _, records in pairs(snoozes) do
            for id, record in pairs(records) do
                if which == "all" or HasEnded(record) then
                    records[id] = nil
                else
                    remaining = remaining + 1
                end
            end
        end
        return remaining
    end

    ---@return number count The active snoozes. Changes no state
    function Reminders.CountSnoozes()
        local count = 0
        for _, records in pairs(snoozes) do
            for _, record in pairs(records) do
                if not HasEnded(record) then
                    count = count + 1
                end
            end
        end
        return count
    end

    -- The buff data is static, so the group of each key is read once.
    ---@type table<string, string>?
    local groupOfKey

    ---A reminder snooze of a grouped buff is stored under its groupId.
    ---@param entry ReminderEntry
    ---@return boolean
    function Reminders.IsEntrySnoozed(entry)
        if snoozes.all.all or snoozes.category[entry.category] or snoozes.reminder[entry.key] then
            return true
        end
        if not groupOfKey then
            groupOfKey = {}
            for _, buffs in pairs(BR.BuffData.buffTables) do
                for _, buff in ipairs(buffs) do
                    if buff.groupId then
                        groupOfKey[buff.key] = buff.groupId
                    end
                end
            end
        end
        local groupId = groupOfKey[entry.key]
        return groupId ~= nil and snoozes.reminder[groupId] ~= nil
    end
end

local Auras = BR.Auras
local IsAuraTrackable = Auras.IsTrackable
local TrackingMode = BR.TrackingMode

-- Gates that a buff definition declares.
local BuffGates = {}

---@param value any A value, or a function that reads it from a user setting
---@return any
function BuffGates.Resolve(value)
    if type(value) == "function" then
        return value()
    end
    return value
end

---@param buff BuffDef
---@return boolean
function BuffGates.PassesCombat(buff)
    local mode = BuffGates.Resolve(buff.combatVisibility)
    if mode == "hideInCombat" then
        return not GameContext.IsInCombat()
    elseif mode == "onlyInCombat" then
        return GameContext.IsInCombat()
    end
    return true
end

---@param buff BuffDef
---@param db BRProfile
---@return boolean
function BuffGates.PassesReadyCheck(buff, db)
    local mode = buff.readyCheckMode
    if not mode or GameContext.IsInReadyCheck() then
        return true
    end
    mode = BuffGates.Resolve(mode)
    if mode == "always" then
        return true
    end
    local casterClass = buff.casterClass or buff.class
    if mode == "casterOnly" and (not casterClass or casterClass == playerClass) then
        return true
    end
    if mode == "readyCheckSolo" and IsAlone() then
        return true
    end
    if BuffGates.Resolve(buff.entryMode) == "also" and GameContext.IsInEntryWindow(buff.entryWindow) then
        return true
    end
    -- A free consumable takes its mode only from its own setting, never from the per-buff override.
    if buff.freeConsumable then
        return false
    end
    local overrides = db.readyCheckOnlyOverrides
    return overrides ~= nil and overrides[buff.groupId or buff.key] == false
end

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

---Format remaining time in seconds to a short string, for example "5m" or "<1m"
---@param seconds number
---@return string
local function FormatRemainingTime(seconds)
    local mins = ceil(seconds / 60)
    if mins > 1 then
        return format(FMT_MINUTES, mins)
    else
        return FMT_LESS_THAN_ONE
    end
end

---Format the remaining time of a live countdown, always the real value, for example "5m" or "23s"
---@param seconds number
---@return string
local function FormatCountdownTime(seconds)
    local mins = ceil(seconds / 60)
    if mins > 1 then
        return format(FMT_MINUTES, mins)
    else
        return format(FMT_SECONDS, ceil(seconds))
    end
end

---Get the effective setting key for a buff (groupId if present, otherwise individual key)
---@param buff BuffDef
---@return string
local function GetBuffSettingKey(buff)
    return buff.groupId or buff.key
end

-- Ship defaults of opt-in buffs, keyed by setting key. A buff absent here ships enabled.
-- The default resolves at read time, because a profile created after install never
-- runs migrations.
---@type table<string, boolean>|nil
local defaultEnabledByKey = nil
local function GetDefaultEnabledLookup()
    local lookup = defaultEnabledByKey
    if not lookup then
        lookup = {}
        for _, category in pairs(BUFF_TABLES) do
            for _, buff in ipairs(category) do
                if buff.defaultEnabled == false then
                    lookup[buff.groupId or buff.key] = false
                end
            end
        end
        defaultEnabledByKey = lookup
    end
    return lookup
end

---Whether a buff is enabled. An explicit user choice wins over the defaultEnabled of the buff def.
---@param key string setting key (groupId or individual key)
---@return boolean
local function IsBuffEnabled(key)
    local stored = BR.profile.enabledBuffs[key]
    if stored ~= nil then
        return stored
    end
    return GetDefaultEnabledLookup()[key] ~= false
end

---How the caller detects the buff. glow: the action bar glow stands in for an unreadable aura.
---untracked: the buff fails the gate only because its aura is unreadable.
---@alias GatePath "detect"|"glow"|"untracked"

---The values that the driver and the category handlers share in one refresh.
---@class RefreshContext
---@field db BRProfile
---@field restricted boolean
---@field competitivePvP boolean
---@field hideExpiring boolean
---@field trackingMode BuffTrackingMode
---@field visible boolean Content visibility of the category. true when the category checks it per buff
---@field expiringGlow boolean
---@field missingGlow boolean
---@field threshold number Input of Lead.Of
---@field floor number Input of Lead.Of
---@field share number Input of Lead.Of

---@type RefreshContext
local refreshCtx = {
    db = BR.profile,
    restricted = false,
    competitivePvP = false,
    hideExpiring = false,
    trackingMode = "all",
    visible = false,
    expiringGlow = true,
    missingGlow = true,
    threshold = 0,
    floor = 0,
    share = 0.25,
}

---The checks that every buff of every category passes. The caller adds the checks of its category.
---@param buff BuffDef
---@param handler CategoryHandler
---@param ctx RefreshContext
---@return boolean passes
---@return GatePath? path
function BuffGates.PassesGate(buff, handler, ctx)
    if not IsBuffEnabled(GetBuffSettingKey(buff)) or not ctx.visible then
        return false
    end
    local specId = buff.requireSpecId
    if specId and GetPlayerSpecId() ~= specId then
        return false
    end
    if not BuffGates.PassesCombat(buff) or not BuffGates.PassesReadyCheck(buff, ctx.db) then
        return false
    end
    if BuffGates.Resolve(buff.entryMode) == "only" and not GameContext.IsInEntryWindow(buff.entryWindow) then
        return false
    end
    -- The roster always holds the player.
    if buff.groupOnly and #currentValidUnits <= 1 then
        return false
    end
    if buff.disabledInCompetitivePvP and ctx.competitivePvP then
        return false
    end
    local requires, excludes = buff.requiresSpellID, buff.excludeSpellIDs
    if (requires and not KnowsAnySpell(requires)) or (excludes and KnowsAnySpell(excludes)) then
        return false
    end
    local condition = buff.visibilityCondition
    if condition and not condition(ctx.restricted) then
        return false
    end

    local skipsTrackability = handler.skipsTrackability
    if not ctx.restricted or (skipsTrackability and skipsTrackability(buff)) then
        return true, "detect"
    end
    if IsAuraTrackable(buff) then
        return true, "detect"
    end
    if buff.glowMode then
        return true, "glow"
    end
    return false, "untracked"
end

-- ============================================================================
-- BUFF STATE API
-- ============================================================================

---Get a single entry by key
---@param key string
---@return ReminderEntry?
function Reminders.GetEntry(key)
    return Reminders.entries[key]
end

---@class VisibleEntryList: { [integer]: ReminderEntry }
---@field _sorted? boolean True when the entries are already in sortOrder

---Pre-built per-category lists of visible entries (populated by Refresh)
---@type table<CategoryName, VisibleEntryList>
Reminders.visibleByCategory = {}

---Create or update an entry
---@param key string
---@param category CategoryName
---@param sortOrder? number Position within category for display ordering
---@return ReminderEntry
local function GetOrCreateEntry(key, category, sortOrder)
    if not Reminders.entries[key] then
        ---@type ReminderEntry
        Reminders.entries[key] = {
            key = key,
            category = category,
            sortOrder = sortOrder or 0,
            visible = false,
            displayType = "text",
            shouldGlow = false,
        }
    end
    return Reminders.entries[key]
end

---Mark an entry as visible with overlay text and optional glow
---@param entry ReminderEntry
---@param overlayText? string
---@param glowEnabled boolean
local function SetEntryText(entry, overlayText, glowEnabled)
    entry.visible = true
    entry.displayType = "text"
    entry.overlayText = overlayText
    entry.shouldGlow = glowEnabled
end

---Load the glow settings and the warning lead inputs of a category into refreshCtx.
---@param cat CategoryName
local function LoadCategoryGlow(cat)
    refreshCtx.expiringGlow = BR.Config.GetCategorySetting(cat, "showExpirationGlow") ~= false
    refreshCtx.missingGlow = BR.Config.GetCategorySetting(cat, "showMissingGlow") ~= false
    refreshCtx.threshold = (BR.Config.GetCategorySetting(cat, "expirationThreshold") or 15) * 60
    -- In an M0 dungeon (before a keystone goes in), the pre-key threshold forces a refresh.
    local defs = BR.profile and BR.profile.defaults
    refreshCtx.share = (defs and defs.expirationShare or 25) / 100
    local preKey = defs and defs.preKeyThreshold or 0
    local floor = 0
    if preKey > 0 and GetCurrentContentType() == "dungeon" and GetCurrentDifficultyKey() == "mythic" then
        floor = preKey * 60
    end
    refreshCtx.floor = floor
end

-- Seconds until the earliest display change that no event announces, for example a
-- minute tick of the countdown text or a crossing of the warning lead. Each refresh
-- accumulates it, and Display arms one timer for it.
local nextTimedChangeIn = nil

---@param seconds number
local function NoteChangeIn(seconds)
    if not nextTimedChangeIn or seconds < nextTimedChangeIn then
        nextTimedChangeIn = seconds
    end
end

---@param remaining? number
---@param lead number
---@param nextSlack? number Seconds until another copy enters its window
local function NoteTimedChange(remaining, lead, nextSlack)
    if nextSlack and nextSlack > 0 then
        NoteChangeIn(nextSlack)
    end
    if not remaining or remaining <= 0 then
        return
    end
    local candidate
    if remaining >= lead then
        candidate = remaining - lead -- future crossing into "expiring"
    elseif remaining > 60 then
        candidate = remaining % 60 -- next minute tick of the countdown text
        if candidate == 0 then
            candidate = 60
        end
    else
        candidate = remaining -- "<1m": the expiry itself is the next change
    end
    NoteChangeIn(candidate)
end

-- Item charges change with no event of their own, so the low-stock warning looks
-- again on this cadence while it shows.
local CHARGE_RECHECK = 3

---Seconds until the earliest time-driven display change found by the last
---refresh, or nil when nothing tracked expires.
---@return number?
function Reminders.GetNextTimedChange()
    return nextTimedChangeIn
end

---If remaining time is below the lead, mark entry as visible+expiring with glow.
---@param entry ReminderEntry
---@param remaining? number
---@param lead? number Lead.Of of the aura, nil when it never warns
---@param shouldGlow boolean
---@param nextSlack? number Seconds until another copy enters its window
---@return boolean wasSet true if the entry was marked as expiring
local function TrySetEntryExpiring(entry, remaining, lead, shouldGlow, nextSlack)
    if not lead then
        -- A weapon enchant ends with no event, so the expiry needs its own render.
        if remaining and remaining > 0 then
            NoteChangeIn(remaining)
        end
        return false
    end
    NoteTimedChange(remaining, lead, nextSlack)
    if remaining and remaining < lead then
        entry.visible = true
        entry.displayType = "expiring"
        entry.countText = FormatRemainingTime(remaining)
        entry.shouldGlow = shouldGlow
        return true
    end
    return false
end

---Whether the action bar glow shows the reminder of a buff on the "glow" gate path. Only a spell
---that the player knows can glow, so a buff without one never shows, in either mode.
---@param buff BuffDef
---@return boolean
function BuffGates.GlowShows(buff)
    local spellID = buff.spellID
    if not spellID or (buff.class and buff.class ~= playerClass) then
        return false
    end
    local anyKnown, anyGlowing = false, false
    for _, id in ipairs(AsSpellList(spellID)) do
        if IsPlayerSpellCached(id) then
            anyKnown = true
            if GameContext.IsSpellGlowing(id) then
                anyGlowing = true
                break
            end
        end
    end
    if not anyKnown then
        return false
    end
    local mode = buff.glowMode
    return (mode == "whenGlowing" and anyGlowing) or (mode == "whenNotGlowing" and not anyGlowing)
end

---@alias EmitState "missing"|"count"|"lowStock"|"present"|"glow"

---The detected state of one buff. Detection fills it, and EmitEntry writes it to the entry and clears it.
---@class EmitRecord
---@field state? EmitState nil: the reminder does not show
---@field remaining? number
---@field lead? number Lead.Of of the copy that remaining reads
---@field nextSlack? number
---@field text? string Count text of a count state, else the overlay text in place of the text of the buff
---@field icon? number|string Texture of a visible entry
---@field countdownEnd? number
---@field countdownDuration? number
---@field progressText? string
---@field countdownIcon? number

---@type EmitRecord
local emitRecord = {}

---Whether the expiring state of a present buff can show in this refresh.
---@param buff BuffDef
---@return boolean
local function ExpiryWanted(buff)
    return not buff.noExpirationGlow and not buff.showWhenPresent and not refreshCtx.hideExpiring
end

local function ClearEmitRecord()
    local out = emitRecord
    out.state, out.remaining, out.lead, out.nextSlack, out.text, out.icon = nil, nil, nil, nil, nil, nil
    out.countdownEnd, out.countdownDuration, out.progressText, out.countdownIcon = nil, nil, nil, nil
end

---Write emitRecord to the entry with the glow settings in refreshCtx, then clear the record.
---@param entry ReminderEntry
---@param buff BuffDef
---@return boolean shown
local function EmitEntry(entry, buff)
    local out, ctx = emitRecord, refreshCtx
    local state, lead = out.state, out.lead
    if buff.showWhenPresent and state ~= "glow" then
        state, lead = state == "present" and "missing" or nil, nil
    end
    if state == "glow" then
        if BuffGates.GlowShows(buff) then
            SetEntryText(entry, buff.overlayTextFn and buff.overlayTextFn() or buff.overlayText, ctx.missingGlow)
        end
    elseif state == "missing" then
        local ready, readyIn
        if buff.castReady then
            ready, readyIn = buff.castReady(ctx.restricted)
            if readyIn and readyIn > 0 then
                NoteChangeIn(readyIn)
            end
        end
        if ready ~= false then
            local text = out.text or (buff.overlayTextFn and buff.overlayTextFn() or buff.overlayText)
            SetEntryText(entry, text, ctx.missingGlow)
            if lead then
                NoteTimedChange(out.remaining, lead, out.nextSlack)
            end
        end
    elseif state == "count" or state == "lowStock" then
        entry.visible = true
        entry.displayType = "count"
        entry.countText = out.text
        entry.shouldGlow = ctx.missingGlow
        if state == "lowStock" then
            entry.glowKindOverride = "expiring"
            -- A refill keeps the stone in its slot, so no bag event fires.
            NoteChangeIn(CHARGE_RECHECK)
        elseif lead then
            NoteTimedChange(out.remaining, lead, out.nextSlack)
        end
    elseif state == "present" and ExpiryWanted(buff) then
        TrySetEntryExpiring(entry, out.remaining, lead, ctx.expiringGlow, out.nextSlack)
    end
    local shown = entry.visible
    if shown then
        if out.icon then
            entry.dynamicIcon = out.icon
        end
        entry.countdownExpirationTime, entry.countdownDuration = out.countdownEnd, out.countdownDuration
        entry.progressText, entry.countdownIcon = out.progressText, out.countdownIcon
    end
    ClearEmitRecord()
    return shown
end

---Highest rank in the list that the player knows and has the reagent for.
---@param ranks GroupCastRank[]
---@return number? spellID nil when no known rank has its reagent in the bags
---@return boolean known The player knows a rank of the list
function Reminders.GetGroupRank(ranks)
    -- The spellbook reports only the highest learned rank as known. A lower rank is
    -- known when a higher one is.
    local known = false
    for i = 1, #ranks do
        local rank = ranks[i]
        known = known or IsPlayerSpellCached(rank.spellID)
        if known and GetItemCountCached(rank.reagent) > 0 then
            return rank.spellID, true
        end
    end
    return nil, known
end

---The steps of one category in the refresh. A buff on the "glow" gate path skips detect.
---@class CategoryHandler
---@field list BuffDef[]
---@field userDefined? true The list holds user data, which a profile change rebuilds
---@field groupRefresh? true A "group" refresh runs the category
---@field unrestrictedOnly? true
---@field visibility? fun(): boolean nil: IsCategoryVisibleForContent of the category
---@field prepare? fun(ctx: RefreshContext)
---@field resetScratch? fun() Clears the per-buff record of the handler before each buff
---@field preGate? fun(buff: BuffDef, ctx: RefreshContext) Runs whatever the gate answers
---@field skipsTrackability? fun(buff: BuffDef): boolean true: the gate skips the aura trackability check
---@field gateUntracked? true The gate also runs on an "untracked" failure, and its answer replaces the failure
---@field gate? fun(buff: BuffDef, ctx: RefreshContext, path: GatePath?): boolean Checks of the category after PassesGate
---@field detect fun(buff: BuffDef, ctx: RefreshContext, out: EmitRecord)
---@field decorate? fun(buff: BuffDef, ctx: RefreshContext, entry: ReminderEntry) Runs after a shown emit
---@field onGroupAura? fun(unit: string) Runs on each UNIT_AURA of a group unit, before the payload check
---@field groupSpells? fun(add: SpellSink) Passes add each spell ID that the category reads on group members. Runs
---once, at registration

---@type table<CategoryName, CategoryHandler>
local CategoryHandlers = {}

-- A category that checks the content visibility per buff, in its gate.
local function VisibleForEveryBuff()
    return true
end

---@type CategoryName[]
local REFRESH_ORDER = { "raid", "self", "utility", "presence", "targeted", "pet", "consumable", "custom", "loadout" }

---Register the handler of a category. A category file calls it once, at load.
---@param category CategoryName
---@param handler CategoryHandler
function Reminders.RegisterCategory(category, handler)
    if CategoryHandlers[category] then
        error("Reminders: category '" .. tostring(category) .. "' is already registered", 2)
    end
    for _, known in ipairs(REFRESH_ORDER) do
        if known == category then
            CategoryHandlers[category] = handler
            if handler.groupSpells then
                handler.groupSpells(Auras.TrackGroupSpell)
            end
            return
        end
    end
    error("Reminders: unknown category '" .. tostring(category) .. "'", 2)
end

---Raise an error that names each category without a handler.
---Call it after every file loads: Refresh indexes the handler of each category.
function Reminders.AssertCategoriesRegistered()
    local missing
    for _, category in ipairs(REFRESH_ORDER) do
        if not CategoryHandlers[category] then
            missing = (missing and missing .. ", " or "") .. category
        end
    end
    if missing then
        error("Reminders: no handler registered for " .. missing)
    end
end

-- Built at the first refresh, when every category has registered.
---@type BuffDef[]?
local dynamicIconBuffs

-- Built with dynamicIconBuffs. Key of a reminder -> key of the reminder that hides it.
---@type table<string, string>
local suppressorByKey

---@return BuffDef[] dynamicIconBuffs
---@return table<string, string> suppressorByKey
local function BuildStaticIndexes()
    local list, suppressors = {}, {}
    for _, category in ipairs(REFRESH_ORDER) do
        local handler = CategoryHandlers[category]
        if not handler.userDefined then
            for _, buff in ipairs(handler.list) do
                if buff.icons and buff.icons.dynamic then
                    list[#list + 1] = buff
                end
                if buff.suppressedByEntry then
                    suppressors[buff.key] = buff.suppressedByEntry
                end
            end
        end
    end
    -- The filter reads the visible flag of the suppressor, which a suppression keeps, so a chain does not resolve.
    for key, suppressor in pairs(suppressors) do
        if suppressors[suppressor] then
            error(("Reminders: %s is suppressed by %s, which is itself suppressed"):format(key, suppressor))
        end
    end
    return list, suppressors
end

---The engine helpers that a category handler calls.
---@class CategoryAPI
Reminders.CategoryAPI = {
    ExpiryWanted = ExpiryWanted,
    NoteChangeIn = NoteChangeIn,
    VisibleForEveryBuff = VisibleForEveryBuff,
}

---@param category CategoryName
---@param handler CategoryHandler
local function RefreshCategory(category, handler)
    local ctx, out = refreshCtx, emitRecord
    local visibility = handler.visibility
    if visibility then
        ctx.visible = visibility()
    else
        ctx.visible = IsCategoryVisibleForContent(category)
    end
    LoadCategoryGlow(category)
    if handler.prepare then
        handler.prepare(ctx)
    end
    local preGate, gate, detect, decorate = handler.preGate, handler.gate, handler.detect, handler.decorate
    local resetScratch, gateUntracked = handler.resetScratch, handler.gateUntracked
    for i, buff in ipairs(handler.list) do
        local entry = GetOrCreateEntry(buff.key, category, i)
        if resetScratch then
            resetScratch()
        end
        if preGate then
            preGate(buff, ctx)
        end
        local passes, path = BuffGates.PassesGate(buff, handler, ctx)
        if gate and (passes or (gateUntracked and path == "untracked")) then
            passes = gate(buff, ctx, path)
        end
        if passes then
            if path == "glow" then
                out.state = "glow"
            else
                detect(buff, ctx, out)
            end
        end
        if EmitEntry(entry, buff) and decorate then
            decorate(buff, ctx, entry)
        end
    end
end

---@param refreshMode? RefreshMode
function Reminders.Refresh(refreshMode)
    local db = BR.profile
    if not db then
        return
    end
    refreshMode = refreshMode or "full"
    local groupOnly = refreshMode == "group"
    nextTimedChangeIn = nil
    -- A callback that threw in the previous refresh can leave the record filled.
    ClearEmitRecord()

    -- Reset entries that will be recomputed this cycle.
    for _, entry in pairs(Reminders.entries) do
        if not groupOnly or CategoryHandlers[entry.category].groupRefresh then
            entry.visible = false
            entry.shouldGlow = false
            entry.countText = nil
            entry.overlayText = nil
            entry.countdownIcon = nil
            entry.countdownExpirationTime = nil
            entry.countdownDuration = nil
            entry.progressText = nil
            entry.stackText = nil
            entry.petActions = nil
            entry.dynamicIcon = nil
            entry.glowKindOverride = nil
            entry.subLabel = nil
            entry.noClick = nil
        end
    end

    RosterSnapshot()
    TargetMemory.PruneToRoster(activeNames)
    Auras.BeginScan()

    local isAuraRestricted = Reminders.IsRestricted()
    local ctx = refreshCtx
    ctx.db = db
    ctx.restricted = isAuraRestricted
    ctx.hideExpiring = isAuraRestricted and db.hideExpiringInCombat ~= false
    ctx.competitivePvP = IsInCompetitivePvP()
    ctx.trackingMode = TrackingMode.Effective(db)

    for _, category in ipairs(REFRESH_ORDER) do
        local handler = CategoryHandlers[category]
        if (not groupOnly or handler.groupRefresh) and not (isAuraRestricted and handler.unrestrictedOnly) then
            RefreshCategory(category, handler)
        end
    end

    -- One pass for every visible state, so the icon always shows what the click casts.
    if not dynamicIconBuffs then
        dynamicIconBuffs, suppressorByKey = BuildStaticIndexes()
    end
    for _, buff in ipairs(dynamicIconBuffs) do
        local entry = Reminders.entries[buff.key]
        if entry and entry.visible and not entry.dynamicIcon then
            entry.dynamicIcon = buff.icons.dynamic()
        end
    end

    for _, list in pairs(Reminders.visibleByCategory) do
        wipe(list)
    end
    -- A snooze and a suppression filter only this list. entry.visible stays true, because a
    -- "group" refresh does not recompute every entry, and a later pass must show it again.
    -- A suppressor hides its entry while its own entry.visible is true, also when snoozed.
    local entries = Reminders.entries
    local anySnoozed = Reminders.EndSnoozes("ended") > 0
    for _, entry in pairs(entries) do
        local suppressorKey = suppressorByKey[entry.key]
        local suppressor = suppressorKey and entries[suppressorKey]
        if
            entry.visible
            and not (suppressor and suppressor.visible)
            and not (anySnoozed and Reminders.IsEntrySnoozed(entry))
        then
            local cat = entry.category
            if not Reminders.visibleByCategory[cat] then
                Reminders.visibleByCategory[cat] = {}
            end
            tinsert(Reminders.visibleByCategory[cat], entry)
        end
    end

    for _, list in pairs(Reminders.visibleByCategory) do
        local sorted = true
        for j = 2, #list do
            if list[j].sortOrder < list[j - 1].sortOrder then
                sorted = false
                break
            end
        end
        ---@diagnostic disable-next-line: inject-field
        list._sorted = sorted
    end

    Reminders.lastUpdate = GetTime()
end

---Start a snooze. A new snooze replaces the snooze of the same scope and id.
---@param scope SnoozeScope
---@param id? string The reminder key or the category. Ignored for "all"
---@return SnoozeRecord? record nil when a "reminder" or "category" snooze has no id
function Reminders.Snooze(scope, id)
    if scope == "all" then
        id = "all"
    elseif not id then
        return nil
    end
    ---@type SnoozeRecord
    local record = { rest = GameContext.IsResting() or nil }
    snoozes[scope][id] = record
    return record
end

---Whether aura queries return secret values in the current context.
---@type fun(): boolean
Reminders.IsRestricted = BR.Restrictions.AurasRestricted

---@alias HideAllReason "dead"|"decorDuel"|"solo"|"resting"|"combat"|"vehicle"|"mounted"|"legacyInstance"|"leveling"

---The reason to hide every display frame, or nil to show them. Safe to call every render pass.
---@param db BRProfile
---@return HideAllReason?
function Reminders.GetHideAllReason(db)
    if GameContext.IsDeadOrGhost() then
        return "dead"
    end
    if GetDifficultyIDCached() == Difficulty.DecorDuel then
        return "decorDuel"
    end
    if db.showOnlyInGroup and IsAlone() then
        return "solo"
    end
    -- A sleeping bag makes the player rest, but its countdown must stay visible.
    if db.hideWhileResting and GameContext.IsResting() and not BR.BuffData.isRestingInBag() then
        return "resting"
    end
    if db.hideInCombat and GameContext.IsInCombat() then
        return "combat"
    end
    if db.hideAllInVehicle and GameContext.IsInVehicle() then
        return "vehicle"
    end
    if db.hideWhileMounted and GameContext.IsMounted() then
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

---Whether the UNIT_AURA payload of a group unit can change tracked buff state.
---@param unit string
---@param updateInfo table?
---@return boolean
function Reminders.GroupAuraUpdateMatters(unit, updateInfo)
    for _, handler in pairs(CategoryHandlers) do
        local onGroupAura = handler.onGroupAura
        if onGroupAura then
            onGroupAura(unit)
        end
    end
    return Auras.GroupPayloadMatters(unit, updateInfo)
end

Reminders.InvalidateItemCache = GameContext.Items.Invalidate

Reminders.IsTrackingActive = GameContext.Spells.IsTrackingActive
Reminders.IsSpellUsable = GameContext.Spells.IsUsable

Reminders.IsItemOffCooldown = GameContext.Items.IsOffCooldown

-- Utility functions the display layer uses.
BR.StateHelpers = {
    FormatRemainingTime = FormatRemainingTime,
    FormatCountdownTime = FormatCountdownTime,
    ---A countdown entry only reports progress toward a goal, so its click has nothing to do.
    ---@param entry ReminderEntry
    ---@return boolean
    IsCountdownEntry = function(entry)
        return entry.countdownExpirationTime ~= nil
    end,
    GetBuffSettingKey = GetBuffSettingKey,
    IsBuffEnabled = IsBuffEnabled,
    IsPlayerSpellCached = IsPlayerSpellCached,
    GetItemCountCached = GetItemCountCached,
    FirstOwnedItem = FirstOwnedItem,
    AsSpellList = AsSpellList,
}

BR.Reminders = Reminders
