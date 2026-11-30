local _, ns = ...
---@class BR
local BR = ns

-- Class choice rules: which choice of a ClassChoiceGrid a unit wants from the player,
-- and which other choices the player can give it. A unit keeps one choice from each
-- caster. Each caller reads the auras of its unit through a ChoiceRead callback.

local wipe = wipe

---What a unit has of one choice.
---@enum ChoiceCopy
local Copy = {
    None = "none",
    Blocked = "blocked", -- Absent, and the unit cannot take it
    Other = "other", -- Another caster gives it
    Own = "own", -- The player gives it
}

---@alias ChoiceRead fun(unit: string, choice: StanceChoice, ctx: any): copy: ChoiceCopy, remaining: number?, duration: number?

---@type table<StanceChoice, ChoiceCopy>
local copies = {}

---Any choice from the player covers the unit, also one outside its list. Else the
---unit wants the first choice of its list that it lacks and can take.
---@param unit string
---@param list StanceChoice[] The class list. Each entry is also in all
---@param all StanceChoice[] Every choice that the player can give
---@param read ChoiceRead
---@param ctx any Passed to read
---@return StanceChoice? wanted nil when other casters give every choice, or the unit cannot take it
---@return boolean has The unit has the wanted choice from the player
---@return number? remaining
---@return number? duration
local function Wanted(unit, list, all, read, ctx)
    wipe(copies)
    for i = 1, #all do
        local choice = all[i]
        local copy, remaining, duration = read(unit, choice, ctx)
        if copy == Copy.Own then
            return choice, true, remaining, duration
        end
        copies[choice] = copy
    end
    for i = 1, #list do
        if copies[list[i]] == Copy.None then
            return list[i], false
        end
    end
    return nil, false
end

---@param ids number[]
---@param spellID number
---@return boolean
local function Contains(ids, spellID)
    for i = 1, #ids do
        if ids[i] == spellID then
            return true
        end
    end
    return false
end

---Append the rank list of each choice that the unit lacks and can take, except the
---choice of mainSpellID. The class lists do not apply, so a click can override them.
---@param unit string
---@param all StanceChoice[] Every choice of the grid
---@param mainSpellID number
---@param read ChoiceRead
---@param ctx any Passed to read
---@param out number[][]
local function Others(unit, all, mainSpellID, read, ctx, out)
    for i = 1, #all do
        local choice = all[i]
        if not Contains(choice.auraIDs or choice.spellIDs, mainSpellID) and read(unit, choice, ctx) == Copy.None then
            out[#out + 1] = choice.spellIDs
        end
    end
end

BR.ClassChoices = {
    Copy = Copy,
    Wanted = Wanted,
    Others = Others,
}
