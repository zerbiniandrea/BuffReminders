local _, ns = ...
---@class BR
local BR = ns

-- Raid: the coverage buffs. The reminder counts the group members who lack the buff.
-- The exported state comes from the last refresh.

local Reminders = BR.Reminders
local FixedLead = Reminders.CategoryAPI.FixedLead
local GameContext = BR.GameContext
local KnowsAnySpell = GameContext.Spells.KnowsAny
local Roster = GameContext.Roster
local IncludesNPCs = Roster.IncludesNPCs
local CountClass = Roster.CountClass
local HasCasterForBuff = Roster.HasCasterForBuff
local currentValidUnits = Roster.GetValidUnits()
local allySpecCache = Roster.GetAllySpecs()
local GetPlayerSpecId = GameContext.Spec.GetPlayerSpecId
local IsAlone = GameContext.Roster.IsAlone
local Auras = BR.Auras
local UnitHasBuff = Auras.Has
local IsPlayerSource = Auras.IsPlayerSource
local ForeignAuraCopy = Auras.ForeignCopy
local LeadOf = BR.WarningLead.Of
local PickWarningCopy = BR.WarningCopy.Pick
local RecordAuraInstance = Auras.RecordInstance
local TrackingMode = BR.TrackingMode
local SCOPE_HIDDEN = TrackingMode.HIDDEN
local GetTrackingScope = TrackingMode.ScopeFor
local BuffTargets = BR.BuffTargets
local Unreachable = BR.Reach.Unreachable
local Watch = BR.Reach.Watch
local IsWatched = BR.Reach.IsWatched
local Plain = BR.Secret.Plain
local GroupCountText = BR.GroupCountText
local ClassChoices = BR.ClassChoices
local BuffBeneficiaries = BR.BuffBeneficiaries
local SpecBeneficiaries = BR.SpecBeneficiaries
local playerClass = GameContext.PLAYER_CLASS
local UnitIsUnit = UnitIsUnit
local ipairs = ipairs
local pairs = pairs
local wipe = wipe

---@class RaidCategory
local RaidCategory = {}

---Copies in their warning window that a cast can renew.
---@class RenewTargets
---@field units string[] The player, if listed, is "player", also in a raid
---@field remaining table<string, number> Remaining time of the copy of each unit

---What the counts of one refresh found. It keeps the members that the reach check left out, because the
---reach watch reads them.
---@class ClassChoiceState
---@field wanted table<string, RankedChoice> The choice that each listed member lacks or needs renewed
---@field classes table<string, string> The class of each listed member
---@field classWant table<string, RankedChoice|false> The choice that every member of a class wants. false when they
---differ
---@field selfWanted RankedChoice? The choice that the player lacks, also when the member lists stay empty
---@field foreign table<string, table<string, table|false>> Foreign copies found by a scan, by unit, then choice key.
---Survives refreshes

---What the last refresh found about one raid buff on the group. Read only outside this file.
---@class RaidCoverage
---@field buff RaidBuff
---@field listsMembers boolean A click can cast the buff on a member, and auras are readable. false: the lists stay empty
---@field missing string[] Members who lack the buff. The player, if listed, is "player", also in a raid
---@field renew RenewTargets
---@field unreachable table<string, true> Members that a click cannot reach
---@field reachMissing string[] missing before the reach check left the unreachable members out
---@field reachRenew string[] The units of renew before the reach check
---@field choices? ClassChoiceState nil without classChoices

---@type table<string, RaidCoverage>
local coverageByKey = {}
for _, buff in ipairs(BR.BuffData.buffTables.raid) do
    coverageByKey[buff.key] = {
        buff = buff,
        listsMembers = false,
        missing = {},
        renew = { units = {}, remaining = {} },
        unreachable = {},
        reachMissing = {},
        reachRenew = {},
        choices = buff.classChoices and {
            wanted = {},
            classes = {},
            classWant = {},
            foreign = {},
        } or nil,
    }
end
---@type table<string, true>
local reachScratch = {}

---@param key string
---@return RaidCoverage? coverage nil for a buff outside the raid category
function RaidCategory.GetCoverage(key)
    return coverageByKey[key]
end

---@param coverage RaidCoverage
local function ClearMembers(coverage)
    wipe(coverage.missing)
    wipe(coverage.renew.units)
    wipe(coverage.renew.remaining)
end

---@param from string[]
---@param to string[]
local function CopyUnits(from, to)
    wipe(to)
    for i = 1, #from do
        to[i] = from[i]
    end
end

---Copy the reach input of the buff, before the second count rewrites it.
---@param coverage RaidCoverage
local function RecordReach(coverage)
    CopyUnits(coverage.missing, coverage.reachMissing)
    CopyUnits(coverage.renew.units, coverage.reachRenew)
    if #coverage.reachMissing > 0 or #coverage.reachRenew > 0 then
        Watch(coverage.buff.key)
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

---@param state ClassChoiceState
local function ClearChoices(state)
    state.selfWanted = nil
    wipe(state.wanted)
    wipe(state.classes)
    wipe(state.classWant)
end

---@param coverage RaidCoverage
---@param isAuraRestricted boolean A restricted aura read returns nil, so every member reads as missing
local function BeginCoverage(coverage, isAuraRestricted)
    local buff, choices = coverage.buff, coverage.choices
    ClearMembers(coverage)
    wipe(coverage.unreachable)
    if choices then
        ClearChoices(choices)
    end
    coverage.listsMembers = (buff.castOnMissing == true or buff.rangeCheck ~= nil)
        and not isAuraRestricted
        and buff.class == playerClass
        and KnowsAnySpell(buff.spellID)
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
---@param choice RankedChoice
---@return ChoiceCopy
local function AbsentChoiceCopy(unit, choice)
    return choice.castBlocked(unit) and ClassChoices.Copy.Blocked or ClassChoices.Copy.None
end

---A ChoiceRead with a source read. The same choice from two casters does not stack,
---so a foreign instance covers the unit, also when the player's own instance is present.
---@param unit string
---@param choice RankedChoice
---@param memo? table<string, table<string, AuraData|false>> Scan results by unit, then choice key. nil = no scan,
---because no other caster is in the group
---@return ChoiceCopy
---@return number? remaining
---@return number? duration
local function ReadChoiceCopy(unit, choice, memo)
    local auraIDs = choice.auraIDs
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
---@param choice RankedChoice
---@return ChoiceCopy
---@return number? remaining
---@return number? duration
local function ReadChoicePresence(unit, choice)
    local has, remaining, _, duration = UnitHasBuff(unit, choice.auraIDs)
    if has then
        return ClassChoices.Copy.Own, remaining, duration
    end
    return AbsentChoiceCopy(unit, choice)
end

---Resolve the specific spell ID(s) the addon queries for this unit.
---@param buff RaidBuff
---@param class string?
---@return SpellID
local function UnitSpellIDs(buff, class)
    local perClass = buff.classSpellIDs
    if perClass and class then
        return perClass[class] or buff.spellID
    end
    return buff.spellID
end

-- A spec outside every SpecBeneficiaries table, for example a starter or a future spec, falls back to its class.
local knownSpecIds = {}
for _, specTable in pairs(SpecBeneficiaries) do
    for specId in pairs(specTable) do
        knownSpecIds[specId] = true
    end
end

---Check if a unit benefits from a buff using spec (preferred) or class (fallback)
---@param specBeneficiaries table<SpecId, boolean>?
---@param beneficiaries table<ClassName, boolean?>?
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

---@param coverage RaidCoverage
---@param listed string
---@param remaining number
local function ListRenewal(coverage, listed, remaining)
    local renew = coverage.renew
    renew.units[#renew.units + 1] = listed
    renew.remaining[listed] = remaining
end

---Add a copy in its warning window to the renew targets, unless a cast cannot renew it.
---@param coverage RaidCoverage
---@param unit string
---@param remaining number
---@return boolean added
local function AddRenewTarget(coverage, unit, remaining)
    local ranked = coverage.buff.rankedSpell
    if ranked and ranked.renewBlocked(unit) then
        return false
    end
    ListRenewal(coverage, ListedUnit(unit), remaining)
    return true
end

---@param buff RaidBuff
---@param unit string
---@param class string?
---@return boolean covered The unit has the buff, or cannot take it
---@return number? remaining
---@return number? duration
local function ReadMember(buff, unit, class)
    local hasBuff, remaining, _, duration = UnitHasBuff(unit, UnitSpellIDs(buff, class))
    local ranked = buff.rankedSpell
    if not hasBuff and ranked and ranked.castBlocked(unit) then
        return true
    end
    return hasBuff, remaining, duration
end

---The warning lead of the copy on a unit. Lists the copy as a renewal inside its warning window.
---@param coverage RaidCoverage
---@param unit string
---@param remaining number
---@param duration number?
---@param leadRule LeadRule
---@return number? lead nil when the copy gives no warning
local function LeadOfCopy(coverage, unit, remaining, duration, leadRule)
    local lead = FixedLead(coverage.buff) or LeadOf(duration, leadRule)
    if coverage.listsMembers and lead and remaining < lead and not AddRenewTarget(coverage, unit, remaining) then
        return nil
    end
    return lead
end

---Count the group members who lack the buff, and fill the member lists of the coverage. A member in
---coverage.unreachable counts only with the buff, and gives no lead.
---@param coverage RaidCoverage
---@param playerOnly boolean Only check the player, not the group
---@param leadRule LeadRule
---@param out EmitRecord Gets the copy that WarningCopy.Pick chose
---@return number missing
---@return number total
local function CountMissingBuff(coverage, playerOnly, leadRule, out)
    local buff, listsMembers = coverage.buff, coverage.listsMembers
    local missingUnits, unreachable = coverage.missing, coverage.unreachable
    local missing = 0
    local total = 0
    local minRemaining, minLead, nextSlack = nil, nil, nil
    local beneficiaries = BuffBeneficiaries[buff.key]
    local specBeneficiaries = SpecBeneficiaries[buff.key]

    if playerOnly or #currentValidUnits <= 1 then
        if not UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, GetPlayerSpecId(), playerClass) then
            return 0, 0
        end
        total = 1
        local covered, remaining, duration = ReadMember(buff, "player", playerClass)
        if not covered then
            missing = 1
            if listsMembers then
                missingUnits[1] = "player"
            end
        elseif remaining then
            local lead = LeadOfCopy(coverage, "player", remaining, duration, leadRule)
            out.remaining, out.lead = lead and remaining, lead
        end
        return missing, total
    end

    local countNPCs = IncludesNPCs() and not GameContext.IsInCombat() and not buff.playersOnly
    local partyOnly = buff.reach == "party"
    for _, data in ipairs(currentValidUnits) do
        -- In combat, NPCs do not count: NPC-cast raid buff IDs, for example 432661, are
        -- secret, so UnitHasBuff reads nil.
        if (data.isPlayer or countNPCs) and (data.inPlayerParty or not partyOnly) then
            if UnitBenefitsFromBuff(specBeneficiaries, beneficiaries, allySpecCache[data.name], data.class) then
                local covered, remaining, duration = ReadMember(buff, data.unit, data.class)
                -- A phased ally counts only when it has the buff, because nobody can cast on it.
                local outOfReach = unreachable[data.unit] == true
                if not ((data.isPhased or outOfReach) and not covered) then
                    total = total + 1
                    if not covered then
                        missing = missing + 1
                        if listsMembers then
                            missingUnits[missing] = ListedUnit(data.unit)
                        end
                    elseif remaining and not outOfReach and not (listsMembers and data.isPhased) then
                        local lead = LeadOfCopy(coverage, data.unit, remaining, duration, leadRule)
                        if lead then
                            minRemaining, minLead, nextSlack =
                                PickWarningCopy(remaining, lead, minRemaining, minLead, nextSlack)
                        end
                    end
                end
            end
        end
    end

    out.remaining, out.lead, out.nextSlack = minRemaining, minLead, nextSlack
    return missing, total
end

-- Known choices of each class list, read once per count.
---@type table<string, RankedChoice[]>
local choicesByClass = {}
-- Known choices of the grid, read once per count.
---@type RankedChoice[]
local knownChoices = {}

---Count the group members who lack the choice that they want from the player.
---A member of a class with an empty list does not count. coverage.unreachable applies as in CountMissingBuff.
---@param coverage RaidCoverage
---@param state ClassChoiceState The choices of the coverage
---@param grid ClassChoiceGrid
---@param playerOnly boolean Only check the player, not the group
---@param leadRule LeadRule
---@param readSources boolean Tell the choices of the player from the choices of other casters
---@param out EmitRecord Gets the copy that WarningCopy.Pick chose
---@return number missing
---@return number total
---@return RankedChoice? choice Wanted by the first missing member, else the choice closest to its warning
local function CountMissingClassChoice(coverage, state, grid, playerOnly, leadRule, readSources, out)
    local buff, listsMembers = coverage.buff, coverage.listsMembers
    local missingUnits, unreachable = coverage.missing, coverage.unreachable
    local forClass = grid.forClass
    wipe(choicesByClass)
    wipe(knownChoices)
    local selfOnly = playerOnly or #currentValidUnits <= 1
    local partyOnly = buff.reach == "party"
    local countNPCs = IncludesNPCs() and not GameContext.IsInCombat() and not buff.playersOnly
    local missing, total, minRemaining, firstWanted, minChoice, minLead, nextSlack = 0, 0, nil, nil, nil, nil, nil
    -- The roster includes the player, so a second member of the class is another caster.
    local memo = readSources and CountClass(buff.class) > 1 and state.foreign or nil
    local read = readSources and ReadChoiceCopy or ReadChoicePresence
    for _, choice in ipairs(grid.choices) do
        if grid.castID(choice) then
            knownChoices[#knownChoices + 1] = choice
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
            local choices = choicesByClass[class]
            if not choices then
                choices = forClass(class)
                choicesByClass[class] = choices
            end
            if #choices > 0 then
                local choice, has, remaining, duration =
                    ClassChoices.Wanted(data.unit, choices, knownChoices, read, memo)
                -- A phased member cannot receive a cast, so a gap on them does not count.
                local outOfReach = unreachable[data.unit] == true
                if not ((data.isPhased or outOfReach) and choice and not has) then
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
                        local listed = ListedUnit(data.unit)
                        if listed == "player" then
                            state.selfWanted = choice
                        end
                        if listsMembers then
                            missingUnits[missing] = listed
                            state.wanted[listed] = choice
                            state.classes[listed] = class
                        end
                    elseif has and remaining and not data.isPhased and not outOfReach then
                        local lead = LeadOf(duration, leadRule)
                        if lead then
                            minRemaining, minLead, nextSlack =
                                PickWarningCopy(remaining, lead, minRemaining, minLead, nextSlack)
                            if minRemaining == remaining and minLead == lead then
                                minChoice = choice
                            end
                        end
                        -- Without a source read, the copy can come from another caster.
                        if listsMembers and lead and readSources and remaining < lead then
                            local listed = ListedUnit(data.unit)
                            ListRenewal(coverage, listed, remaining)
                            state.wanted[listed] = choice
                            state.classes[listed] = class
                        end
                    end
                end
            end
        end
    end
    out.remaining, out.lead, out.nextSlack = minRemaining, minLead, nextSlack
    return missing, total, firstWanted or minChoice
end

---Count the members who lack the buff, or the choice that they want.
---@param coverage RaidCoverage
---@param playerOnly boolean Only check the player, not the group
---@param leadRule LeadRule
---@param readSources boolean Tell the choices of the player from the choices of other casters
---@param out EmitRecord Gets the copy that WarningCopy.Pick chose
---@return number missing
---@return number total
---@return RankedChoice? choice The choice that the icon shows. nil without classChoices
local function CountMissing(coverage, playerOnly, leadRule, readSources, out)
    local state, grid = coverage.choices, coverage.buff.classChoices
    if state and grid then
        return CountMissingClassChoice(coverage, state, grid, playerOnly, leadRule, readSources, out)
    end
    return CountMissingBuff(coverage, playerOnly, leadRule, out)
end

---@class RaidRefresh
---@field readSources boolean
---@field missingCountOnly boolean

---@type RaidRefresh
local refresh = { readSources = false, missingCountOnly = false }

---@class RaidScratch
---@field scope TrackingScope
---@field requester boolean

---@type RaidScratch
local scratch = { scope = SCOPE_HIDDEN, requester = false }

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.raid,
    groupSpells = function(add)
        local list = BR.BuffData.buffTables.raid
        BR.GroupSpells.AddBuffSpells(list, add)
        for _, buff in ipairs(list) do
            for _, ranked in ipairs(BR.RankedSpellsOf(buff)) do
                ranked.blockerAuras(add)
            end
        end
    end,
    prepare = function(ctx)
        refresh.readSources = not ctx.restricted and not GameContext.IsInCombat()
        refresh.missingCountOnly = ctx.db.showMissingCountOnly
    end,
    reachChanged = function()
        for key, coverage in pairs(coverageByKey) do
            if IsWatched(key) then
                Unreachable(coverage.buff, coverage.choices, coverage.reachMissing, coverage.reachRenew, reachScratch)
                if not SameUnits(reachScratch, coverage.unreachable) then
                    return true
                end
            end
        end
        return false
    end,
    onGroupAura = function(unit)
        -- Any aura change can add or remove a foreign copy, so the scan result of the unit is stale.
        for _, coverage in pairs(coverageByKey) do
            local choices = coverage.choices
            if choices then
                choices.foreign[unit] = nil
            end
        end
    end,
    resetScratch = function()
        scratch.scope, scratch.requester = SCOPE_HIDDEN, false
    end,
    ---@param buff RaidBuff
    preGate = function(buff, ctx)
        BeginCoverage(coverageByKey[buff.key], ctx.restricted)
    end,
    ---@param buff RaidBuff
    gate = function(buff, ctx)
        local scope = GetTrackingScope(
            ctx.trackingMode,
            buff.class,
            BuffTargets.Resolve(buff, "raid"),
            HasCasterForBuff(buff.class, buff.levelRequired, buff.reach)
        )
        local requester = buff.chatRequestChoices ~= nil and playerClass ~= buff.class
        scratch.scope, scratch.requester = scope, requester
        return scope.show
            and (not requester or (refresh.readSources and ctx.db.requestBuffInChat == true))
            and (not buff.requiresKnownSpell or requester or KnowsAnySpell(buff.castSpellID or buff.spellID))
            -- A caster who did not learn the buff yet cannot cast it.
            and (buff.class ~= playerClass or requester or KnowsAnySpell(buff.castSpellID or buff.spellID))
    end,
    ---@param buff RaidBuff
    detect = function(buff, ctx, out)
        local coverage = coverageByKey[buff.key]
        local requester = scratch.requester
        local playerOnly = requester or scratch.scope.playerOnly
        local missing, total
        if requester then
            local wanted = buff.chatRequestChoices.pending()[1]
            missing, total = wanted and 1 or 0, 1
            if wanted then
                out.icon = BR.Icons.GetBuffTexture(wanted.spellIDs[1])
            end
        else
            local choice
            missing, total, choice = CountMissing(coverage, playerOnly, ctx.leadRule, refresh.readSources, out)
            if scratch.scope.reachOnly and buff.rangeCheck == "spell" and not playerOnly and coverage.listsMembers then
                RecordReach(coverage)
                if
                    Unreachable(buff, coverage.choices, coverage.missing, coverage.renew.units, coverage.unreachable)
                then
                    ClearMembers(coverage)
                    missing, total, choice = CountMissing(coverage, playerOnly, ctx.leadRule, refresh.readSources, out)
                end
            end
            local castID = choice and buff.classChoices.castID(choice)
            if castID then
                out.icon = BR.Icons.GetBuffTexture(castID)
            end
        end

        if missing > 0 then
            out.state = "count"
            out.text = (playerOnly or IsAlone()) and "" or GroupCountText(missing, total, refresh.missingCountOnly)
        else
            out.state = "present"
        end
    end,
}

Reminders.RegisterCategory("raid", handler)

GameContext.RegisterCache("foreignAura", function()
    for _, coverage in pairs(coverageByKey) do
        if coverage.choices then
            wipe(coverage.choices.foreign)
        end
    end
end)

BR.RaidCategory = RaidCategory
