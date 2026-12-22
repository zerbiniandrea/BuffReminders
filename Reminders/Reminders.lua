local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- REMINDERS MODULE
-- ============================================================================
-- Computes the missing buffs and holds no UI code.
-- Reminders.Compute refreshes the state and fires StateChanged.

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

---@class ReminderEntry
---@field key string                         -- for example "intellect"
---@field category CategoryName
---@field sortOrder number                   -- Position within category for display ordering
---@field visible boolean
---@field displayType "count"|"text"|"expiring"
---@field countText string?                  -- for example "17/20"
---@field expiresAt number?                  -- GetTime()-based end of the buff of an expiring entry
---@field overlayText string?                -- for example "NO\nAURA"
---@field countdownIcon number?            -- Icon that replaces the reminder icon while the countdown runs
---@field countdownExpirationTime number?   -- GetTime()-based end of a live countdown
---@field countdownDuration number?         -- Length of the progress sweep that ends with the countdown
---@field progressText string?              -- Progress toward the goal of the countdown, for example "1/3"
---@field stackText string?                 -- Bag count of the click item, shown above 1
---@field petActions PetActionList?           -- Expanded pet summon actions
---@field dynamicIcon number|string|nil      -- Dynamic icon texture override, for example the next poison to cast
---@field alertKindOverride AlertKind?
---@field subLabel string?                    -- Wrapping label rendered below the icon
---@field noClick boolean?                    -- The click casts nothing

local tinsert = table.insert
local GetTime = GetTime
local OverlayTextOf = BR.OverlayTextOf
local CanBuffExpire = BR.CanBuffExpire

local TargetMemory = BR.TargetMemory
local GameContext = BR.GameContext
local AsSpellList = GameContext.Spells.AsList
local IsPlayerSpellCached = GameContext.Spells.IsKnown
local KnowsAnySpell = GameContext.Spells.KnowsAny
local Roster = GameContext.Roster
local RosterSnapshot = Roster.Snapshot
local currentValidUnits = Roster.GetValidUnits()
local activeNames = Roster.GetActiveNames()
local GetCurrentContentType = GameContext.GetContentType
local GetCurrentDifficultyKey = GameContext.GetDifficultyKey
local IsInCompetitivePvP = GameContext.IsInCompetitivePvP
local IsAlone = GameContext.Roster.IsAlone
local GetPlayerSpecId = GameContext.Spec.GetPlayerSpecId
local Visibility = BR.Visibility
local IsCategoryVisibleForContent = Visibility.IsCategoryVisibleForContent
local Snoozes = BR.Snoozes
local SettingKeyOf = BR.BuffIndex.SettingKeyOf
local IsBuffEnabled = BR.Config.IsBuffEnabled

-- ============================================================================
-- MODULE STATE
-- ============================================================================

---@class Reminders
---@field entries table<string, ReminderEntry>
---@field hideReason HideAllReason? Why the last Compute hid every frame
local Reminders = {
    entries = {},
}

local playerClass = GameContext.PLAYER_CLASS

local Auras = BR.Auras
local IsAuraTrackable = Auras.IsTrackable
local ReadCastMemory = BR.CastMemory.Read
local LeadOf = BR.WarningLead.Of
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

---@type table<ContentType, true>
local INSTANCE_CONTENT = {}
for _, row in ipairs(BR.CONSUMABLE_CONTENT_ROWS.instance) do
    INSTANCE_CONTENT[row] = true
end

---@param buff BuffDef
---@param db BRProfile
---@return boolean
function BuffGates.PassesReadyCheck(buff, db)
    local settingKey = buff.readyCheckSetting
    local mode = settingKey and db.defaults[settingKey] or buff.readyCheckMode
    if not mode or GameContext.IsInReadyCheck() then
        return true
    end
    if mode == "always" then
        return true
    end
    local casterClass = buff.casterClass or buff.class
    if (mode == "casterOnly" or mode == "casterInstance") and (not casterClass or casterClass == playerClass) then
        return true
    end
    if mode == "casterInstance" and INSTANCE_CONTENT[GetCurrentContentType()] then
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
    return overrides ~= nil and overrides[SettingKeyOf(buff.key)] == false
end

---How the caller detects the buff. glow: the action bar glow stands in for an unreadable aura.
---recorded: the cast memory stands in for an unreadable aura.
---@alias GatePath "detect"|"recorded"|"glow"

---The values that the driver and the category handlers share in one refresh.
---@class RefreshContext
---@field db BRProfile
---@field restricted boolean
---@field competitivePvP boolean
---@field hideExpiring boolean
---@field trackingMode BuffTrackingMode
---@field visible boolean Content visibility of the category. true when the category checks it per buff
---@field threshold number Input of WarningLead.Of
---@field floor number Input of WarningLead.Of
---@field share number Input of WarningLead.Of

---@type RefreshContext
local refreshCtx = {
    db = BR.profile,
    restricted = false,
    competitivePvP = false,
    hideExpiring = false,
    trackingMode = "all",
    visible = false,
    threshold = 0,
    floor = 0,
    share = 0,
}

---The checks that every buff of every category passes. The caller adds the checks of its category.
---@param buff BuffDef
---@param handler CategoryHandler
---@param ctx RefreshContext
---@return boolean passes
---@return GatePath? path
function BuffGates.PassesGate(buff, handler, ctx)
    if not IsBuffEnabled(SettingKeyOf(buff.key)) or not ctx.visible then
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
    if ReadCastMemory(buff) ~= "unknown" then
        return true, "recorded"
    end
    if buff.glowMode then
        return true, "glow"
    end
    return false
end

-- ============================================================================
-- BUFF STATE API
-- ============================================================================

---@class VisibleEntryList: { [integer]: ReminderEntry }
---@field _sorted? boolean True when the entries are already in sortOrder

---Pre-built per-category lists of visible entries (populated by Refresh)
---@type table<CategoryName, VisibleEntryList>
Reminders.visibleByCategory = {}

---Create or update an entry
---@param key string
---@param category CategoryName
---@param sortOrder number Position within category for display ordering
---@return ReminderEntry
local function GetOrCreateEntry(key, category, sortOrder)
    local entry = Reminders.entries[key]
    if not entry then
        ---@type ReminderEntry
        entry = {
            key = key,
            category = category,
            sortOrder = sortOrder,
            visible = false,
            displayType = "text",
        }
        Reminders.entries[key] = entry
    end
    -- A user buff list rebuild can shift the index of an existing key.
    entry.sortOrder = sortOrder
    return entry
end

---Mark an entry as visible with overlay text
---@param entry ReminderEntry
---@param overlayText? string
local function SetEntryText(entry, overlayText)
    entry.visible = true
    entry.displayType = "text"
    entry.overlayText = overlayText
end

---Load the warning lead inputs of a category into refreshCtx.
---@param cat CategoryName
local function LoadCategoryLead(cat)
    local defs = BR.profile.defaults
    refreshCtx.threshold = BR.Config.GetCategorySetting(cat, "expirationThreshold")
    refreshCtx.share = defs.expirationShare
    -- In an M0 dungeon (before a keystone goes in), the pre-key threshold forces a refresh.
    local floor = 0
    if GetCurrentContentType() == "dungeon" and GetCurrentDifficultyKey() == "mythic" then
        floor = defs.preKeyThreshold
    end
    refreshCtx.floor = floor
end

-- Seconds until the earliest display change that no event announces, for example a
-- crossing of the warning lead. Each refresh accumulates it, and Display arms one timer for it.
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
    -- The crossing of the lead and the expiry are the only timed changes of the state.
    NoteChangeIn(remaining >= lead and remaining - lead or remaining)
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
---@param lead? number WarningLead.Of of the aura, nil when it never warns
---@param nextSlack? number Seconds until another copy enters its window
---@return boolean wasSet true if the entry was marked as expiring
local function TrySetEntryExpiring(entry, remaining, lead, nextSlack)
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
        entry.expiresAt = GetTime() + remaining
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
            if GameContext.Glows.IsSpellGlowing(id) then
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
---@field lead? number WarningLead.Of of the copy that remaining reads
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
---@param category CategoryName
---@param buff BuffDef
---@return boolean
local function ExpiryWanted(category, buff)
    return CanBuffExpire(category, buff) and (buff.expiryWarning == "inCombat" or not refreshCtx.hideExpiring)
end

local function ClearEmitRecord()
    local out = emitRecord
    out.state, out.remaining, out.lead, out.nextSlack, out.text, out.icon = nil, nil, nil, nil, nil, nil
    out.countdownEnd, out.countdownDuration, out.progressText, out.countdownIcon = nil, nil, nil, nil
end

---Write emitRecord to the entry, then clear the record.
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
            SetEntryText(entry, OverlayTextOf(buff))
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
            local text = out.text or OverlayTextOf(buff)
            SetEntryText(entry, text)
            if lead then
                NoteTimedChange(out.remaining, lead, out.nextSlack)
            end
        end
    elseif state == "count" or state == "lowStock" then
        entry.visible = true
        entry.displayType = "count"
        entry.countText = out.text
        if state == "lowStock" then
            entry.alertKindOverride = BR.LOW_STOCK_ALERT
            -- A refill keeps the stone in its slot, so no bag event fires.
            NoteChangeIn(CHARGE_RECHECK)
        elseif lead then
            NoteTimedChange(out.remaining, lead, out.nextSlack)
        end
    elseif state == "present" and ExpiryWanted(entry.category, buff) then
        TrySetEntryExpiring(entry, out.remaining, lead, out.nextSlack)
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

---The lead that a setting of the buff gives, in place of WarningLead.Of.
---@param buff BuffDef
---@return number? seconds
local function FixedLead(buff)
    local key = buff.expiryLead
    return key and refreshCtx.db.defaults[key]
end

---Fill the record from the cast memory. Call it only on the "recorded" gate path.
---@param buff BuffDef
---@param ctx RefreshContext
---@param out EmitRecord
local function DetectRecorded(buff, ctx, out)
    local presence, remaining, duration = ReadCastMemory(buff)
    if presence == "absent" then
        out.state = "missing"
        return
    end
    out.state = "present"
    if remaining then
        NoteChangeIn(remaining)
        out.remaining = remaining
        out.lead = FixedLead(buff) or LeadOf(duration, ctx.threshold, ctx.floor, ctx.share)
    end
end

---The steps of one category in the refresh. Only a buff on the "detect" gate path runs detect.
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
---@field gate? fun(buff: BuffDef, ctx: RefreshContext): boolean Checks of the category after PassesGate
---@field detect fun(buff: BuffDef, ctx: RefreshContext, out: EmitRecord)
---@field decorate? fun(buff: BuffDef, ctx: RefreshContext, entry: ReminderEntry) Runs after a shown emit
---@field onGroupAura? fun(unit: string) Runs on each UNIT_AURA of a group unit, before the payload check
---@field reachChanged? fun(): boolean Whether a recorded cast-range answer differs now. Reads no aura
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
    FixedLead = FixedLead,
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
    LoadCategoryLead(category)
    if handler.prepare then
        handler.prepare(ctx)
    end
    local preGate, gate, detect, decorate = handler.preGate, handler.gate, handler.detect, handler.decorate
    local resetScratch = handler.resetScratch
    for i, buff in ipairs(handler.list) do
        local entry = GetOrCreateEntry(buff.key, category, i)
        if resetScratch then
            resetScratch()
        end
        if preGate then
            preGate(buff, ctx)
        end
        local passes, path = BuffGates.PassesGate(buff, handler, ctx)
        if gate and passes then
            passes = gate(buff, ctx)
        end
        if passes then
            if path == "glow" then
                out.state = "glow"
            elseif path == "recorded" then
                DetectRecorded(buff, ctx, out)
            else
                detect(buff, ctx, out)
            end
        end
        if EmitEntry(entry, buff) and decorate then
            decorate(buff, ctx, entry)
        end
    end
end

-- A snooze and a suppression filter only the published lists. entry.visible stays true, because a
-- "group" refresh does not recompute every entry, and a later pass must show it again.
local anySnoozed = false

---Whether a visible entry stays off the published lists. A suppressor hides its entry while its
---own entry.visible is true, also when snoozed.
---@param entry ReminderEntry
---@return boolean
local function IsWithheld(entry)
    local suppressorKey = suppressorByKey[entry.key]
    local suppressor = suppressorKey and Reminders.entries[suppressorKey]
    if suppressor and suppressor.visible then
        return true
    end
    return anySnoozed and Snoozes.IsEntrySnoozed(entry)
end

---Publish the visible entries in visibleByCategory. Each list records whether it is in sortOrder.
---@param entries table<string, ReminderEntry>
---@param withheld? fun(entry: ReminderEntry): boolean Keeps a visible entry off the lists
local function PublishVisible(entries, withheld)
    local visibleByCategory = Reminders.visibleByCategory
    for _, list in pairs(visibleByCategory) do
        wipe(list)
    end
    for _, entry in pairs(entries) do
        if entry.visible and not (withheld and withheld(entry)) then
            local cat = entry.category
            if not visibleByCategory[cat] then
                visibleByCategory[cat] = {}
            end
            tinsert(visibleByCategory[cat], entry)
        end
    end
    for _, list in pairs(visibleByCategory) do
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
end

---Clears the fields that a compute pass sets, so that no value survives into the next pass.
---@param entry ReminderEntry
local function ResetEntry(entry)
    entry.visible = false
    entry.countText = nil
    entry.overlayText = nil
    entry.countdownIcon = nil
    entry.countdownExpirationTime = nil
    entry.countdownDuration = nil
    entry.expiresAt = nil
    entry.progressText = nil
    entry.stackText = nil
    entry.petActions = nil
    entry.dynamicIcon = nil
    entry.alertKindOverride = nil
    entry.subLabel = nil
    entry.noClick = nil
end

---@param refreshMode? RefreshMode
local function Refresh(refreshMode)
    local db = BR.profile
    if not db then
        return
    end
    refreshMode = refreshMode or "full"
    local groupOnly = refreshMode == "group"
    BR.Reach.ClearWatched()
    nextTimedChangeIn = nil
    -- A callback that threw in the previous refresh can leave the record filled.
    ClearEmitRecord()

    -- Reset entries that will be recomputed this cycle.
    for _, entry in pairs(Reminders.entries) do
        if not groupOnly or CategoryHandlers[entry.category].groupRefresh then
            ResetEntry(entry)
        end
    end

    RosterSnapshot()
    TargetMemory.PruneToRoster(activeNames)
    Auras.BeginScan()

    local isAuraRestricted = Reminders.IsRestricted()
    if isAuraRestricted then
        BR.CastMemory.DropUntrusted()
    end
    local ctx = refreshCtx
    ctx.db = db
    ctx.restricted = isAuraRestricted
    ctx.hideExpiring = GameContext.IsInCombat() and db.hideExpiringInCombat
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

    anySnoozed = Snoozes.PruneEnded() > 0
    PublishVisible(Reminders.entries, IsWithheld)
end

---Whether aura queries return secret values in the current context.
---@type fun(): boolean
Reminders.IsRestricted = BR.Restrictions.AurasRestricted

---@param refreshMode? RefreshMode
function Reminders.Compute(refreshMode)
    refreshMode = refreshMode or "full"
    -- The record must stay current under a hidden display, because auras can turn secret before it shows again.
    if not Reminders.IsRestricted() then
        BR.CastMemory.Seed()
    end
    Reminders.hideReason = Visibility.HideAllReason(BR.profile)
    if not Reminders.hideReason then
        Refresh(refreshMode)
    end
    BR.CallbackRegistry:TriggerEvent("StateChanged", refreshMode)
end

---Publish sample entries as the state, in place of a compute.
---@param entries table<string, ReminderEntry>
function Reminders.PublishSamples(entries)
    Reminders.hideReason = nil
    PublishVisible(entries)
    BR.CallbackRegistry:TriggerEvent("StateChanged", "full")
end

---Whether the UNIT_AURA payload of a group unit can change tracked buff state.
---@param unit string
---@param updateInfo UnitAuraUpdateInfo?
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

---Whether a cast-range answer of the last refresh differs now. Safe to call each second.
---@return boolean
function Reminders.ReachChanged()
    for _, handler in pairs(CategoryHandlers) do
        local reachChanged = handler.reachChanged
        if reachChanged and reachChanged() then
            return true
        end
    end
    return false
end

---A countdown entry only reports progress toward a goal, so its click has nothing to do.
---@param entry ReminderEntry
---@return boolean
function Reminders.IsCountdownEntry(entry)
    return entry.countdownExpirationTime ~= nil
end

Reminders.ResetEntry = ResetEntry

BR.Reminders = Reminders
