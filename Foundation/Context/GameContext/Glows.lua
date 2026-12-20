local _, ns = ...
---@class BR
local BR = ns

-- The action-bar overlay glows, and the registry of the buffs that a glow tracks.

local GameContext = BR.GameContext

local PLAYER_CLASS = GameContext.PLAYER_CLASS
local IsSpellOverlayed = C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed

local Glows = {}

-- Spell IDs whose action-bar overlay glow is up. The overlay events set any spell ID,
-- so this set does not depend on the registry.
---@type table<number, true>
local glowingSpells = {}
---@type table<number, BuffDef>
local glowSpellToBuff = {}

---The refresh path calls this for each tracked spell, so it stays a plain table read.
---@param spellID number
---@return boolean
function Glows.IsSpellGlowing(spellID)
    return glowingSpells[spellID] == true
end

---@param spellID number
function Glows.Show(spellID)
    glowingSpells[spellID] = true
end

---@param spellID number
function Glows.Hide(spellID)
    glowingSpells[spellID] = nil
end

-- Catches glows that were up before the overlay events were registered.
function Glows.Seed()
    if not IsSpellOverlayed then
        return
    end
    for spellID, buff in pairs(glowSpellToBuff) do
        if (not buff.class or buff.class == PLAYER_CLASS) and IsSpellOverlayed(spellID) then
            glowingSpells[spellID] = true
        end
    end
end

-- A talent swap can drop a spell while its glow is up. The matching
-- SPELL_ACTIVATION_OVERLAY_GLOW_HIDE never arrives, so the flag outlives the
-- spell and fires again when the talent returns.
function Glows.Prune()
    for spellID in pairs(glowingSpells) do
        if not C_SpellBook.IsSpellKnown(spellID) then
            glowingSpells[spellID] = nil
        end
    end
end

---@param buff BuffDef
---@return boolean
local function IsGlowTracked(buff)
    return not (buff.enchantID or buff.customCheck or not buff.glowMode)
end

---Add the spell IDs of the buff to the glow registry, if the buff qualifies.
---@param buff BuffDef
local function RegisterGlowBuff(buff)
    if not IsGlowTracked(buff) then
        return
    end
    for _, id in ipairs(GameContext.Spells.AsList(buff.spellID)) do
        if id and id ~= 0 then
            glowSpellToBuff[id] = buff
        end
    end
end

---Wipe the glow registry and fill it from the buff tables and the active profile.
function Glows.RebuildRegistry()
    wipe(glowSpellToBuff)
    local buffTables = BR.BuffData.buffTables
    -- A loadout rule checks a talent, not an aura, so it never joins.
    for _, category in ipairs(BR.STATIC_CATEGORIES) do
        for _, buff in ipairs(buffTables[category]) do
            RegisterGlowBuff(buff)
        end
    end
    -- Custom buffs register last, so a custom buff keeps a spell ID that a built-in buff also uses.
    for _, buff in ipairs(buffTables.custom) do
        RegisterGlowBuff(buff)
    end
end

BR.GameContext.Glows = Glows
