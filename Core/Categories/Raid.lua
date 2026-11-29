local _, ns = ...
---@class BR
local BR = ns

-- Raid: the coverage buffs. The reminder counts the group members who lack the buff.
-- The exported state comes from the last refresh.

local Reminders = BR.Reminders
local NoteChangeIn = Reminders.CategoryAPI.NoteChangeIn
local GetGroupRank = Reminders.GetGroupRank
local GameContext = BR.GameContext
local KnowsAnySpell = GameContext.Spells.KnowsAny
local Roster = GameContext.Roster
local IncludesNPCs = Roster.IncludesNPCs
local HasCasterForBuff = Roster.HasCasterForBuff
local GetRaidSubgroups = Roster.GetRaidSubgroups
local CastRange = Roster.CastRange
local currentValidUnits = Roster.GetValidUnits()
local IsAlone = GameContext.IsAlone
local Auras = BR.Auras
local UnitHasBuff = Auras.Has
local ForeignAuraCopy = Auras.ForeignCopy
local Lead = Auras.Lead
local CountMissingBuff = Auras.CountMissing
local RecordAuraInstance = Auras.RecordInstance
local TrackingMode = BR.TrackingMode
local SCOPE_HIDDEN = TrackingMode.HIDDEN
local GetTrackingScope = TrackingMode.ScopeFor
local BuffTargets = BR.BuffTargets
local Plain = BR.Secret.Plain
local ClassChoices = BR.ClassChoices
local playerClass = GameContext.PLAYER_CLASS
local UnitIsUnit = UnitIsUnit
local IsInRaid = IsInRaid
local ipairs = ipairs
local pairs = pairs
local tostring = tostring
local wipe = wipe

---@class RaidCategory
local RaidCategory = {}

-- The members who lack a castOnMissing buff, by buff key. The click picks its
-- target from this list, so only a buff that the player can cast fills one.
---@type table<string, string[]>
local missingUnitsByKey = {}
-- The renew targets of a castOnMissing buff without classChoices, by buff key.
-- A classChoices buff keeps its renewals in its choice state.
---@type table<string, RenewTargets>
local renewByKey = {}

---@param buff RaidBuff
---@param isAuraRestricted boolean A restricted aura read returns nil, so every member reads as missing
---@return string[]? list Empty list to fill, or nil when the buff needs none
---@return RenewTargets? renew Empty renew targets to fill, or nil
local function AcquireMissingUnits(buff, isAuraRestricted)
    if not buff.castOnMissing then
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
---@field inRange table<string, boolean> Range of each listed member, read once per pick
---@field selfWanted StanceChoice? The choice that the player lacks
---@field renewUnits string[] Members whose choice from the player is in its warning window. Filled only when sources
---are read
---@field renewChoices table<string, StanceChoice>
---@field renewRemaining table<string, number>
---@field foreign table<string, table<string, table|false>> Foreign copies found by a scan, by unit, then choice key.
---Survives refreshes

-- By buff key. A classChoices buff fills its state with its missing-units list.
---@type table<string, ClassChoiceState>
local classChoiceStates = {}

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
    if not (sourceUnit and Plain(UnitIsUnit(sourceUnit, "player")) == true) then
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

---Count the group members who lack the choice that they want from the player.
---A member of a class with an empty list does not count.
---@param buff RaidBuff
---@param playerOnly boolean Only check the player, not the group
---@param threshold number Input of Lead.Of
---@param floor number Input of Lead.Of
---@param share number Input of Lead.Of
---@param missingUnits? string[] Wiped, then filled with the unit of each counted member who lacks the choice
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
            inRange = {},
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
                        -- In a raid the player is a raidN unit. The range check reads "player" as in range.
                        local listed = data.unit
                        if isSelf or Plain(UnitIsUnit(listed, "player")) == true then
                            listed = "player"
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
                            state.renewUnits[#state.renewUnits + 1] = data.unit
                            state.renewChoices[data.unit] = choice
                            state.renewRemaining[data.unit] = remaining
                        end
                    end
                end
            end
        end
    end
    state.missing = missing
    return missing, total, minRemaining, firstWanted or minChoice, minLead, nextSlack
end

---A member of the largest set of listed members who share a class and want the same
---choice. Members in range come first.
---@param key string
---@return string? unit
---@return StanceChoice? choice
---@return number count Members in the set
local function PickChoiceTarget(key)
    local units = missingUnitsByKey[key]
    local state = classChoiceStates[key]
    if not units or not units[1] or not state then
        return nil, nil, 0
    end
    local wanted, classes, inRange = state.wanted, state.classes, state.inRange
    wipe(inRange)
    local anyInRange = false
    for i = 1, #units do
        local unitInRange = CastRange(units[i]) == true
        inRange[units[i]] = unitInRange
        anyInRange = anyInRange or unitInRange
    end
    local bestUnit, bestCount = nil, 0
    for i = 1, #units do
        local unit = units[i]
        if inRange[unit] or not anyInRange then
            local count = 0
            for j = 1, #units do
                local other = units[j]
                if
                    (inRange[other] or not anyInRange)
                    and wanted[other] == wanted[unit]
                    and classes[other] == classes[unit]
                then
                    count = count + 1
                end
            end
            if count > bestCount then
                bestUnit, bestCount = unit, count
            end
        end
    end
    return bestUnit, bestUnit and wanted[bestUnit], bestCount
end

---Single-target cast of a click on a classChoices buff: the picked choice and its
---target. With no member missing, it renews the expiring choice that ends first on a
---member in range. If the target of a missing choice is unknown, only the choice
---that the player lacks is cast. nil = the click casts nothing.
---@param buff RaidBuff
---@return number? spellID
---@return string? unit
function RaidCategory.GetChoiceCast(buff)
    local state = classChoiceStates[buff.key]
    if not state then
        return nil
    end
    local unit, choice = PickChoiceTarget(buff.key)
    if unit and choice then
        return buff.classChoices.castID(choice), unit
    end
    if state.missing > 0 then
        if not state.selfWanted then
            return nil
        end
        return buff.classChoices.castID(state.selfWanted), "player"
    end
    local renewUnits, renewRemaining = state.renewUnits, state.renewRemaining
    for i = 1, #renewUnits do
        local candidate = renewUnits[i]
        if
            (not unit or renewRemaining[candidate] < renewRemaining[unit])
            and (CastRange(candidate) == true or Plain(UnitIsUnit(candidate, "player")) == true)
        then
            unit = candidate
        end
    end
    if not unit then
        return nil
    end
    return buff.classChoices.castID(state.renewChoices[unit]), unit
end

---Members whose choice from the player expires soon. The list is reused.
---@param key string
---@return string[]?
function RaidCategory.GetChoiceRenewUnits(key)
    local state = classChoiceStates[key]
    return state and state.renewUnits
end

---@type fun(missing: string[], renew: RenewTargets?, spellID: number, minCount: number): string?, number?
local PickGroupTarget
do
    -- Scratch tables by raid subgroup, reused on each pick.
    local counts, targets = {}, {}

    ---The target of a group rank: the player in a party. In a raid, the rank reaches the
    ---subgroup of its target, so the target is a member in range of the subgroup with the
    ---most members in range who lack the buff or need a renewal. The player's subgroup
    ---wins a tie, then the lowest subgroup.
    ---@param missing string[]
    ---@param renew RenewTargets?
    ---@param spellID number The group rank
    ---@param minCount number
    ---@return string? unit nil when no subgroup has minCount such members
    ---@return number? group nil outside a raid
    PickGroupTarget = function(missing, renew, spellID, minCount)
        local renewUnits = renew and renew.units or missing
        local missingCount = #missing
        local total = missingCount + (renew and #renewUnits or 0)
        local subgroups = IsInRaid() and GetRaidSubgroups()
        local playerGroup = subgroups and subgroups.player
        if subgroups and not playerGroup then
            return nil
        end
        wipe(counts)
        wipe(targets)
        for i = 1, total do
            local member = i <= missingCount and missing[i] or renewUnits[i - missingCount]
            -- Outside a raid, every member is in the party of the player: subgroup 0.
            local group = 0 ---@type number?
            if subgroups then
                group = subgroups[member]
            end
            if group and CastRange(member, spellID) == true then
                counts[group] = (counts[group] or 0) + 1
                targets[group] = targets[group] or member
            end
        end
        local best
        for group, count in pairs(counts) do
            local bestCount = best and counts[best]
            if
                count >= minCount
                and (
                    not bestCount
                    or count > bestCount
                    or (count == bestCount and best ~= playerGroup and (group == playerGroup or group < best))
                )
            then
                best = group
            end
        end
        if not best then
            return nil
        end
        if not subgroups then
            return "player"
        end
        return best == playerGroup and "player" or targets[best], best
    end
end

---Highest group rank of the buff that the player knows and has the reagent for, and
---its target, when the user turned on the group cast and enough members in range lack
---the buff or need a renewal. A group rank reaches the party of its target, which in a
---raid is its subgroup. A classChoices buff casts the Greater rank of the picked choice
---on a member of its class, because that rank reaches the whole class. Every counted
---member of the class must want the choice, because the Greater rank replaces the
---choice that the player gives each of them.
---@param buff RaidBuff
---@return number? spellID
---@return string? unit
---@return number? group The raid subgroup that the rank reaches. nil outside a raid and for a classChoices buff
function RaidCategory.GetGroupCastSpellID(buff)
    local enabled = BR.profile.groupCast
    local missingUnits = missingUnitsByKey[buff.key]
    local defaults = BR.profile.defaults
    local minCount = defaults and defaults.groupCastMin or 2
    if not (enabled and enabled[buff.key]) or not missingUnits then
        return nil
    end
    if buff.classChoices then
        if #missingUnits < minCount then
            return nil
        end
        local unit, choice, count = PickChoiceTarget(buff.key)
        local state = classChoiceStates[buff.key]
        if
            not unit
            or not choice
            or count < minCount
            or not state
            or state.classWant[state.classes[unit]] ~= choice
        then
            return nil
        end
        local spellID = choice.groupCast and GetGroupRank(choice.groupCast)
        if not spellID then
            return nil
        end
        return spellID, unit
    end
    local renew = renewByKey[buff.key]
    if #missingUnits + (renew and #renew.units or 0) < minCount then
        return nil
    end
    local spellID = buff.groupCast and GetGroupRank(buff.groupCast)
    if not spellID then
        return nil
    end
    local unit, group = PickGroupTarget(missingUnits, renew, spellID, minCount)
    if not unit then
        return nil
    end
    return spellID, unit, group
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
        local playerOnly = requester or scratch.scope.playerOnly or predicted ~= nil
        local missing, total, choice
        if predicted then
            missing, total = predicted > 0 and 0 or 1, 1
            if predicted > 0 then
                NoteChangeIn(predicted)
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
                local castID = RaidCategory.GetChoiceCast(buff) or buff.classChoices.castID(choice)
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
                buff.renewBlocked
            )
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
