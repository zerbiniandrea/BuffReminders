local _, ns = ...
---@class BR
local BR = ns

---@param spellIDs SpellID?
---@param add SpellSink
local function AddSpellIDs(spellIDs, add)
    if not spellIDs then
        return
    end
    if type(spellIDs) == "number" then
        add(spellIDs)
        return
    end
    for _, id in ipairs(spellIDs) do
        add(id)
    end
end

---@param list GroupBuff[]
---@param add SpellSink
local function AddBuffSpells(list, add)
    for _, buff in ipairs(list) do
        AddSpellIDs(buff.spellID, add)
    end
end

BR.GroupSpells = {
    AddSpellIDs = AddSpellIDs,
    AddBuffSpells = AddBuffSpells,
}
