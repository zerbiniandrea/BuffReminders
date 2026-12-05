local _, ns = ...
---@class BR
local BR = ns

-- Raid: the coverage buffs. The reminder counts the group members who lack the buff.
-- The exported state comes from the last refresh.

local Reminders = BR.Reminders
local NoteChangeIn = Reminders.CategoryAPI.NoteChangeIn
local GameContext = BR.GameContext
local KnowsAnySpell = GameContext.Spells.KnowsAny
local Roster = GameContext.Roster
local IncludesNPCs = Roster.IncludesNPCs
local HasCasterForBuff = Roster.HasCasterForBuff
local currentValidUnits = Roster.GetValidUnits()
local allySpecCache = Roster.GetAllySpecs()
local GetPlayerSpecId = GameContext.GetPlayerSpecId
local IsAlone = GameContext.IsAlone
local Auras = BR.Auras
local UnitHasBuff = Auras.Has
local IsPlayerSource = Auras.IsPlayerSource
local ForeignAuraCopy = Auras.ForeignCopy
local Lead = Auras.Lead
local RecordAuraInstance = Auras.RecordInstance
local ClassVariants = Auras.ClassVariants
local TrackingMode = BR.TrackingMode
local SCOPE_HIDDEN = TrackingMode.HIDDEN
local GetTrackingScope = TrackingMode.ScopeFor
local BuffTargets = BR.BuffTargets
local Unreachable = BR.Reach.Unreachable
local Watch = BR.Reach.Watch
local IsWatched = BR.Reach.IsWatched
local Plain = BR.Secret.Plain
local ClassChoices = BR.ClassChoices
local BuffBeneficiaries = BR.BuffBeneficiaries
local SpecBeneficiaries = BR.SpecBeneficiaries
local playerClass = GameContext.PLAYER_CLASS
local UnitIsUnit = UnitIsUnit
local ipairs = ipairs
local pairs = pairs
local tostring = tostring
local wipe = wipe

---@class RaidCategory
local RaidCategory = {}

-- The members who lack a castOnMissing or rangeCheck buff that the player can cast, by buff key.
---@type table<string, string[]>
local missingUnitsByKey = {}
-- The renew targets of a castOnMissing or rangeCheck buff without classChoices, by buff key.
-- A classChoices buff keeps its renewals in its choice state.
---@type table<string, RenewTargets>
local renewByKey = {}
-- The members that a click cannot reach, by buff key.
---@type table<string, table<string, true>>
local unreachableByKey = {}

---@class RaidReachRecord
---@field buff RaidBuff
---@field missing string[] Members who lacked the buff before the reach check left the unreachable ones out
---@field renew RenewTargets Renew targets before the reach check. Only units is filled

-- The reach input of each buff, kept across refreshes so that a record allocates once.
---@type table<string, RaidReachRecord>
local reachRecordByKey = {}
---@type table<string, true>
local reachScratch = {}

---Copy the reach input of the buff, before the second count rewrites it.
---@param buff RaidBuff
---@param missing string[]
---@param renew RenewTargets?
local function RecordReach(buff, missing, renew)
    local record = reachRecordByKey[buff.key]
    if not record then
        record = { buff = buff, missing = {}, renew = { units = {}, remaining = {} } }
        reachRecordByKey[buff.key] = record
    end
    local recordMissing, recordRenew = record.missing, record.renew.units
    wipe(recordMissing)
    wipe(recordRenew)
    for i = 1, #missing do
        recordMissing[i] = missing[i]
    end
    if renew then
        local units = renew.units
        for i = 1, #units do
            recordRenew[i] = units[i]
        end
    end
    if #recordMissing > 0 or #recordRenew > 0 then
        Watch(buff.key)
    end
end

---@param a table<string, true>
---@param b table<string, true>
---@return boolean
local function SameUnits(a, b)
    for unit in pairs(a) do
        if not b[unit] then
            return false
        end
    end
    for unit in pairs(b) do
        if not a[unit] then
            return false
        end
    end
    return true
end

---@param buff RaidBuff
---@param isAuraRestricted boolean A restricted aura read returns nil, so every member reads as missing
---@return string[]? list Empty list to fill, or nil when the buff needs none
---@return RenewTargets? renew Empty renew targets to fill, or nil
local function AcquireMissingUnits(buff, isAuraRestricted)
    if not (buff.castOnMissing or buff.rangeCheck) then
        return nil
    end
    local list, renew = missingUnitsByKey[buff.key], renewByKey[buff.key]
    if list then
        wipe(list)
    end
    if renew then
        wipe(renew.units)
        wipe(renew.remaining)
    end
    local unreachable = unreachableByKey[buff.key]
    if unreachable then
        wipe(unreachable)
    end
    if isAuraRestricted or buff.class ~= playerClass or not KnowsAnySpell(buff.spellID) then
        return nil
    end
    if not list then
        list = {}
        missingUnitsByKey[buff.key] = list
    end
    if not renew and not buff.classChoices then
        renew = { units = {}, remaining = {} }
        renewByKey[buff.key] = renew
    end
    return list, renew
end

---Units that lacked the buff at the last refresh. The player, if listed, is "player".
---@param key string
---@return string[]?
function RaidCategory.GetMissingUnits(key)
    return missingUnitsByKey[key]
end

---Copies that a click can renew, from the last refresh. nil for a classChoices buff.
---@param key string
---@return RenewTargets?
function RaidCategory.GetRenewTargets(key)
    return renewByKey[key]
end

---@class ClassChoiceState
---@field missing number Members who lack their choice at the last refresh
---@field lists table<string, StanceChoice[]> Known choices of each class list, read once per refresh
---@field known StanceChoice[] Known choices of the grid, read once per refresh
---@field wanted table<string, StanceChoice> The choice that each listed member wants
---@field classes table<string, string> The class of each listed member
---@field classWant table<string, StanceChoice|false> The choice that every counted member of a class wants. false when
---they differ
---@field selfWanted StanceChoice? The choice that the player lacks
---@field renewUnits string[] Members whose choice from the player is in its warning window. Filled only when sources
---are read. The player, if listed, is "player", also in a raid
---@field renewChoices table<string, StanceChoice> By unit of renewUnits
---@field renewRemaining table<string, number> By unit of renewUnits
---@field foreign table<string, table<string, table|false>> Foreign copies found by a scan, by unit, then choice key.
---Survives refreshes

-- By buff key. A classChoices buff fills its state with its missing-units list.
---@type table<string, ClassChoiceState>
local classChoiceStates = {}

---The choice state of a classChoices buff from the last refresh. Read only.
---@param key string
---@return ClassChoiceState?
function RaidCategory.GetChoiceState(key)
    return classChoiceStates[key]
end

---@param unit string
---@return string unit "player" for the player's own unit
local function ListedUnit(unit)
    if unit ~= "player" and Plain(UnitIsUnit(unit, "player")) == true then
        return "player"
    end
    return unit
end

---@param unit string
---@param choice StanceChoice
---@return ChoiceCopy
local function AbsentChoiceCopy(unit, choice)
    return (choice.castBlocked and choice.castBlocked(unit)) and ClassChoices.Copy.Blocked or ClassChoices.Copy.None
end

---A ChoiceRead with a source read. The same choice from two casters does not stack,
---so a foreign instance covers the unit, also when the player's own instance is present.
---@param unit string
---@param choice StanceChoice
---@param memo? table<string, table<string, table|false>> Scan results by unit, then choice key. nil = no scan,
---because no other caster is in the group
---@return ChoiceCopy
---@return number? remaining
---@return number? duration
local function ReadChoiceCopy(unit, choice, memo)
    local auraIDs = choice.auraIDs or choice.spellIDs
    local has, remaining, sourceUnit, duration = UnitHasBuff(unit, auraIDs)
    if not has then
        return AbsentChoiceCopy(unit, choice)
    end
    if not IsPlayerSource(sourceUnit) then
        return ClassChoices.Copy.Other
    end
    -- GetUnitAuraBySpellID returns one instance, so only a scan finds a second one.
    -- A caster outside the group reads as a nil source on that one instance.
    local foreign = false ---@type table|false
    local unitMemo = memo and memo[unit]
    local known = unitMemo and unitMemo[choice.key]
    if known ~= nil then
        foreign = known
    elseif memo then
        foreign = ForeignAuraCopy(unit, auraIDs)
        -- The player gets no group UNIT_AURA, which clears an entry, so the
        -- player is scanned on each refresh.
        if unit ~= "player" and Plain(UnitIsUnit(unit, "player")) ~= true then
            if not unitMemo then
                unitMemo = {}
                memo[unit] = unitMemo
            end
            unitMemo[choice.key] = foreign
        end
    end
    if not foreign then
        return ClassChoices.Copy.Own, remaining, duration
    end
    -- The removal of the foreign copy must refresh the group.
    if unit ~= "player" then
        RecordAuraInstance(unit, foreign)
    end
    return ClassChoices.Copy.Other
end

---A ChoiceRead without a source read: a choice on the unit counts as cast by the player.
---@param unit string
---@param choice StanceChoice
---@return ChoiceCopy
---@return number? remaining
---@return number? duration
local function ReadChoicePresence(unit, choice)
    local has, remaining, _, duration = UnitHasBuff(unit, choice.auraIDs or choice.spellIDs)
    if has then
        return ClassChoices.Copy.Own, remaining, duration
    end
    return AbsentChoiceCopy(unit, choice)
end

---Resolve the specific spell ID(s) the addon queries for this unit.
---@param buffKey string?
---@param spellIDs SpellID
---@param class string?
---@return SpellID
local function UnitSpellIDs(buffKey, spellIDs, class)
    local perClass = buffKey and ClassVariants(buffKey)
    if perClass and class then
        return perClass[class] or spellIDs
    end
    return spellIDs
end

-- A spec outside every SpecBeneficiaries table, for example a starter or a future spec, falls back to its class.
local knownSpecIds = {}
for _, specTable in pairs(SpecBeneficiaries) do
    for specId in pairs(specTable) do
        knownSpecIds[specId] = true
    end
end

---Check if a unit benefits from a buff using spec (preferred) or class (fallback)
---@param specBeneficiaries table? Spec-level beneficiary table for this buff key
---@param beneficiaries table? Class-level beneficiary table for this buff key
---@param specId number?
---@param class string?
---@return boolean
local function UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, specId, class)
    if specBeneficiaries and specId and knownSpecIds[specId] then
        return specBeneficiaries[specId] or false
    end
    if beneficiaries then
        return beneficiaries[class] or false
    end
    return true
end

---Copies in their warning window that a cast can renew.
---@class RenewTargets
---@field units string[] The player, if listed, is "player", also in a raid
---@field remaining table<string, number> Remaining time of the copy of each unit

---Add a copy in its warning window to the renew targets, unless a cast cannot renew it.
---@param renew RenewTargets
---@param renewBlocked? fun(unit: string): boolean
---@param unit string
---@param remaining number
---@return boolean added
local function AddRenewTarget(renew, renewBlocked, unit, remaining)
    if renewBlocked and renewBlocked(unit) then
        return false
    end
    if unit ~= "player" and Plain(UnitIsUnit(unit, "player")) == true then
        unit = "player"
    end
    renew.units[#renew.units + 1] = unit
    renew.remaining[unit] = remaining
    return true
end

---Count group members missing a buff
---@param spellIDs SpellID
---@param buffKey? string Used for class benefit filtering
---@param playerOnly? boolean Only check the player, not the group
---@param playersOnly? boolean Exclude NPCs from the count, for example for a buff that NPCs provide themselves
---@param partyOnly? boolean In a raid, count only the player's subgroup
---@param threshold number Input of Lead.Of
---@param floor number Input of Lead.Of
---@param share number Input of Lead.Of
---@param missingUnits? string[] Wiped, then filled with the unit of each counted member who lacks the buff. The
---player is "player", also in a raid
---@param castBlocked? fun(unit: string): boolean
---@param renew? RenewTargets Filled with each copy in its warning window that a cast can renew
---@param renewBlocked? fun(unit: string): boolean A blocked copy does not warn the caster
---@param fixedLead? number Lead in seconds of every copy, in place of Lead.Of
---@param unreachable? table<string, true> Members that count only when they have the buff, and give no lead
---@return number missing
---@return number total
---@return number? minRemaining Remaining time of the copy that Lead.Pick chose
---@return number? minLead Lead of that copy
---@return number? nextSlack Seconds until the next copy enters its window
local function CountMissingBuff(
    spellIDs,
    buffKey,
    playerOnly,
    playersOnly,
    partyOnly,
    threshold,
    floor,
    share,
    missingUnits,
    castBlocked,
    renew,
    renewBlocked,
    fixedLead,
    unreachable
)
    if missingUnits then
        wipe(missingUnits)
    end
    local missing = 0
    local total = 0
    local minRemaining, minLead, nextSlack = nil, nil, nil
    local beneficiaries = BuffBeneficiaries[buffKey]
    local specBeneficiaries = SpecBeneficiaries[buffKey]

    if playerOnly or #currentValidUnits <= 1 then
        if not UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, GetPlayerSpecId(), playerClass) then
            return 0, 0, nil
        end
        total = 1
        local hasBuff, remaining, _, duration = UnitHasBuff("player", UnitSpellIDs(buffKey, spellIDs, playerClass))
        if not hasBuff and castBlocked and castBlocked("player") then
            hasBuff = true
        end
        if not hasBuff then
            missing = 1
            if missingUnits then
                missingUnits[1] = "player"
            end
        elseif remaining then
            minLead = fixedLead or Lead.Of(duration, threshold, floor, share)
            if
                renew
                and minLead
                and remaining < minLead
                and not AddRenewTarget(renew, renewBlocked, "player", remaining)
            then
                minLead = nil
            end
            minRemaining = minLead and remaining
        end
        return missing, total, minRemaining, minLead
    end

    local countNPCs = IncludesNPCs() and not GameContext.IsInCombat() and not playersOnly
    for _, data in ipairs(currentValidUnits) do
        -- In combat, NPCs do not count: NPC-cast raid buff IDs, for example 432661, are
        -- secret, so UnitHasBuff reads nil.
        if (data.isPlayer or countNPCs) and (data.inPlayerParty or not partyOnly) then
            if UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, allySpecCache[data.name], data.class) then
                local hasBuff, remaining, _, duration =
                    UnitHasBuff(data.unit, UnitSpellIDs(buffKey, spellIDs, data.class))
                if not hasBuff and castBlocked and castBlocked(data.unit) then
                    hasBuff = true
                end
                -- A phased ally counts only when it has the buff, because nobody can cast on it.
                local outOfReach = unreachable ~= nil and unreachable[data.unit] == true
                if not ((data.isPhased or outOfReach) and not hasBuff) then
                    total = total + 1
                    if not hasBuff then
                        missing = missing + 1
                        if missingUnits then
                            local isSelf = data.unit == "player" or Plain(UnitIsUnit(data.unit, "player")) == true
                            missingUnits[missing] = isSelf and "player" or data.unit
                        end
                    elseif remaining and not outOfReach and not (renew and data.isPhased) then
                        local lead = fixedLead or Lead.Of(duration, threshold, floor, share)
                        if
                            renew
                            and lead
                            and remaining < lead
                            and not AddRenewTarget(renew, renewBlocked, data.unit, remaining)
                        then
                            lead = nil
                        end
                        if lead then
                            minRemaining, minLead, nextSlack =
                                Lead.Pick(remaining, lead, minRemaining, minLead, nextSlack)
                        end
                    end
                end
            end
        end
    end

    return missing, total, minRemaining, minLead, nextSlack
end

---Count the group members who lack the choice that they want from the player.
---A member of a class with an empty list does not count.
---@param buff RaidBuff
---@param playerOnly boolean Only check the player, not the group
---@param threshold number Input of Lead.Of
---@param floor number Input of Lead.Of
---@param share number Input of Lead.Of
---@param missingUnits? string[] Wiped, then filled with the unit of each counted member who lacks the choice. The
---player is "player", also in a raid
---@param readSources boolean Tell the choices of the player from the choices of other casters
---@return number missing
---@return number total
---@return number? minRemaining Remaining time of the copy that Lead.Pick chose
---@return StanceChoice? choice Wanted by the first missing member, else the choice closest to its warning
---@return number? minLead Lead of that copy
---@return number? nextSlack Seconds until the next copy enters its window
local function CountMissingClassChoice(buff, playerOnly, threshold, floor, share, missingUnits, readSources)
    local state = classChoiceStates[buff.key]
    if state then
        wipe(state.lists)
        wipe(state.wanted)
        wipe(state.classes)
        wipe(state.classWant)
        wipe(state.renewUnits)
        wipe(state.renewChoices)
        wipe(state.renewRemaining)
        wipe(state.known)
        state.selfWanted = nil
    else
        state = {
            missing = 0,
            lists = {},
            known = {},
            wanted = {},
            classes = {},
            classWant = {},
            renewUnits = {},
            renewChoices = {},
            renewRemaining = {},
            foreign = {},
        }
        classChoiceStates[buff.key] = state
    end
    if missingUnits then
        wipe(missingUnits)
    end

    local forClass = buff.classChoices.forClass
    local lists = state.lists
    local selfOnly = playerOnly or #currentValidUnits <= 1
    local partyOnly = buff.reach == "party"
    local countNPCs = IncludesNPCs() and not GameContext.IsInCombat() and not buff.playersOnly
    local missing, total, minRemaining, firstWanted, minChoice, minLead, nextSlack = 0, 0, nil, nil, nil, nil, nil
    -- The roster includes the player, so a second member of the class is another caster.
    local casters = 0
    for _, data in ipairs(currentValidUnits) do
        if data.class == buff.class then
            casters = casters + 1
        end
    end
    local memo = readSources and casters > 1 and state.foreign or nil
    local read = readSources and ReadChoiceCopy or ReadChoicePresence
    local all = state.known
    for _, choice in ipairs(buff.classChoices.choices) do
        if buff.classChoices.castID(choice) then
            all[#all + 1] = choice
        end
    end
    for _, data in ipairs(currentValidUnits) do
        local class = data.class
        local isSelf = data.unit == "player" or (selfOnly and Plain(UnitIsUnit(data.unit, "player")) == true)
        if
            class
            and (isSelf or not selfOnly)
            and (data.isPlayer or countNPCs)
            and (data.inPlayerParty or not partyOnly)
        then
            local choices = lists[class]
            if not choices then
                choices = forClass(class)
                lists[class] = choices
            end
            if #choices > 0 then
                local choice, has, remaining, duration = ClassChoices.Wanted(data.unit, choices, all, read, memo)
                -- A phased member cannot receive a cast, so a gap on them does not count.
                if not (data.isPhased and choice and not has) then
                    total = total + 1
                    if choice then
                        local want = state.classWant[class]
                        if want == nil then
                            state.classWant[class] = choice
                        elseif want ~= choice then
                            state.classWant[class] = false
                        end
                    end
                    if choice and not has then
                        missing = missing + 1
                        firstWanted = firstWanted or choice
                        local listed = isSelf and "player" or ListedUnit(data.unit)
                        if listed == "player" then
                            state.selfWanted = choice
                        end
                        if missingUnits then
                            missingUnits[missing] = listed
                            state.wanted[listed] = choice
                            state.classes[listed] = class
                        end
                    elseif has and remaining and not data.isPhased then
                        local lead = Lead.Of(duration, threshold, floor, share)
                        if lead then
                            minRemaining, minLead, nextSlack =
                                Lead.Pick(remaining, lead, minRemaining, minLead, nextSlack)
                            if minRemaining == remaining and minLead == lead then
                                minChoice = choice
                            end
                        end
                        -- Without a source read, the copy can come from another caster.
                        if lead and readSources and remaining < lead then
                            local listed = ListedUnit(data.unit)
                            state.renewUnits[#state.renewUnits + 1] = listed
                            state.renewChoices[listed] = choice
                            state.renewRemaining[listed] = remaining
                        end
                    end
                end
            end
        end
    end
    state.missing = missing
    return missing, total, minRemaining, firstWanted or minChoice, minLead, nextSlack
end

---@class RaidRefresh
---@field readSources boolean
---@field missingCountOnly boolean

---@type RaidRefresh
local refresh = { readSources = false, missingCountOnly = false }

---@class RaidScratch
---@field missingUnits? string[]
---@field renew? RenewTargets
---@field predicted? number
---@field scope TrackingScope
---@field requester boolean

---@type RaidScratch
local scratch = { scope = SCOPE_HIDDEN, requester = false }

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.raid,
    groupRefresh = true,
    gateUntracked = true,
    groupSpells = function(add)
        local AddSpellIDs = BR.CategoryShared.AddSpellIDs
        local list = BR.BuffData.buffTables.raid
        BR.CategoryShared.AddBuffSpells(list, add)
        for _, buff in ipairs(list) do
            if buff.blockerAuras then
                buff.blockerAuras(add)
            end
            local grid = buff.classChoices
            if grid then
                for _, choice in ipairs(grid.choices) do
                    AddSpellIDs(choice.auraIDs or choice.spellIDs, add)
                    if choice.blockerAuras then
                        choice.blockerAuras(add)
                    end
                end
            end
        end
    end,
    prepare = function(ctx)
        refresh.readSources = not ctx.restricted and not GameContext.IsInCombat()
        refresh.missingCountOnly = ctx.db.showMissingCountOnly
    end,
    reachChanged = function()
        for key, record in pairs(reachRecordByKey) do
            if IsWatched(key) then
                Unreachable(record.buff, record.missing, record.renew, reachScratch)
                if not SameUnits(reachScratch, unreachableByKey[key]) then
                    return true
                end
            end
        end
        return false
    end,
    onGroupAura = function(unit)
        -- Any aura change can add or remove a foreign copy, so the scan result of the unit is stale.
        for _, state in pairs(classChoiceStates) do
            state.foreign[unit] = nil
        end
    end,
    resetScratch = function()
        scratch.missingUnits, scratch.renew, scratch.predicted = nil, nil, nil
        scratch.scope, scratch.requester = SCOPE_HIDDEN, false
    end,
    ---@param buff RaidBuff
    preGate = function(buff, ctx)
        scratch.missingUnits, scratch.renew = AcquireMissingUnits(buff, ctx.restricted)
    end,
    ---@param buff RaidBuff
    gate = function(buff, ctx, path)
        local predict = buff.predictedRemaining
        if ctx.restricted and predict then
            scratch.predicted = predict()
        end
        if path == "untracked" and scratch.predicted == nil then
            return false
        end
        local scope = GetTrackingScope(
            ctx.trackingMode,
            buff.class,
            BuffTargets.Resolve(buff, "raid"),
            HasCasterForBuff(buff.class, buff.levelRequired, buff.reach)
        )
        local requester = buff.chatRequestSpell ~= nil and playerClass ~= buff.class
        scratch.scope, scratch.requester = scope, requester
        return scope.show
            and (not requester or (refresh.readSources and ctx.db.requestBuffInChat == true))
            and (not buff.requiresKnownSpell or requester or KnowsAnySpell(buff.castSpellID or buff.spellID))
            -- A caster who did not learn the buff yet cannot cast it.
            and (buff.class ~= playerClass or requester or KnowsAnySpell(buff.castSpellID or buff.spellID))
    end,
    ---@param buff RaidBuff
    detect = function(buff, ctx, out)
        local predicted, requester, missingUnits = scratch.predicted, scratch.requester, scratch.missingUnits
        local leadKey = buff.expiryLead
        local fixedLead = leadKey and ctx.db.defaults[leadKey]
        local playerOnly = requester or scratch.scope.playerOnly or predicted ~= nil
        local missing, total, choice
        if predicted then
            missing, total = predicted > 0 and 0 or 1, 1
            if predicted > 0 then
                NoteChangeIn(predicted)
                out.remaining, out.lead = predicted, fixedLead
            end
        elseif requester then
            -- Any copy of the buff covers the player, so only a missing buff shows.
            local spellID = buff.chatRequestSpell()
            missing, total = 0, 0
            if spellID then
                missing, total = CountMissingBuff(
                    buff.spellID,
                    buff.key,
                    true,
                    buff.playersOnly,
                    false,
                    ctx.threshold,
                    ctx.floor,
                    ctx.share,
                    missingUnits,
                    buff.castBlocked
                )
            end
            if missing > 0 then
                out.icon = BR.Icons.GetBuffTexture(spellID)
            end
        elseif buff.classChoices then
            missing, total, out.remaining, choice, out.lead, out.nextSlack = CountMissingClassChoice(
                buff,
                playerOnly,
                ctx.threshold,
                ctx.floor,
                ctx.share,
                missingUnits,
                refresh.readSources
            )
            -- If a click casts a choice, the icon shows that choice.
            if choice then
                local castID = BR.ClickActions.GetChoiceCast(buff) or buff.classChoices.castID(choice)
                out.icon = castID and BR.Icons.GetBuffTexture(castID) or nil
            end
        else
            missing, total, out.remaining, out.lead, out.nextSlack = CountMissingBuff(
                buff.spellID,
                buff.key,
                playerOnly,
                buff.playersOnly,
                buff.reach == "party",
                ctx.threshold,
                ctx.floor,
                ctx.share,
                missingUnits,
                buff.castBlocked,
                scratch.renew,
                buff.renewBlocked,
                fixedLead
            )
            if scratch.scope.reachOnly and buff.rangeCheck == "spell" and not playerOnly and missingUnits then
                local unreachable = unreachableByKey[buff.key]
                if not unreachable then
                    unreachable = {}
                    unreachableByKey[buff.key] = unreachable
                end
                local renew = scratch.renew
                RecordReach(buff, missingUnits, renew)
                if Unreachable(buff, missingUnits, renew, unreachable) then
                    if renew then
                        wipe(renew.units)
                        wipe(renew.remaining)
                    end
                    missing, total, out.remaining, out.lead, out.nextSlack = CountMissingBuff(
                        buff.spellID,
                        buff.key,
                        playerOnly,
                        buff.playersOnly,
                        buff.reach == "party",
                        ctx.threshold,
                        ctx.floor,
                        ctx.share,
                        missingUnits,
                        buff.castBlocked,
                        renew,
                        buff.renewBlocked,
                        fixedLead,
                        unreachable
                    )
                end
            end
        end

        if missing > 0 then
            out.state = "count"
            out.text = (playerOnly or IsAlone()) and ""
                or (refresh.missingCountOnly and tostring(missing) or ((total - missing) .. "/" .. total))
        else
            out.state = "present"
        end
    end,
}

Reminders.RegisterCategory("raid", handler)

GameContext.RegisterCache("foreignAura", function()
    for _, state in pairs(classChoiceStates) do
        wipe(state.foreign)
    end
end)

BR.RaidCategory = RaidCategory
