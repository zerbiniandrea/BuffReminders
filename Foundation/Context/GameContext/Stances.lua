local _, ns = ...
---@class BR
local BR = ns

-- Cached stance and shapeshift facts of the player.

local playerClass = BR.GameContext.PLAYER_CLASS

local Stances = {}

-- Voidform is a temporary form that takes the stance bar slot of Shadowform.
local SHADOWFORM = BR.SHADOWFORM_SPELL_ID
local VOIDFORM = 194249

-- GetShapeshiftFormID values of the travel family. The table keys on the form ID,
-- because Mount Form (210053) has its own spell and every other variant shares 783.
local DRUID_TRAVEL_FORM_IDS = {
    [3] = true, -- ground Travel Form + Mount Form
    [4] = true, -- Aquatic Form
    [27] = true, -- Flight Form
}

-- `false` on a field = computed and absent, nil = not yet computed.
---@class StanceCache
---@field currentStanceIcon number|false|nil  -- false = unstanced
---@field shadowFormActive boolean|nil
---@field activeSpellID number|false|nil        -- false = unstanced, nil = not computed or transient
---@field barSpells table<number, true>|nil      -- spell IDs of the stance bar slots
---@field formID number|false|nil              -- GetShapeshiftFormID, false = no form
---@type StanceCache
local stanceCache = {}

---Spell ID of the active stance, or nil if unstanced or unresolved. A form with
---unresolved spell data is a transient load state and stays uncached.
---@return number?
local function GetActiveStanceSpellID()
    if stanceCache.activeSpellID ~= nil then
        return stanceCache.activeSpellID or nil
    end
    local active = GetShapeshiftForm()
    if not active or active == 0 then
        stanceCache.activeSpellID = false
        return nil
    end
    local _, _, _, spellID = GetShapeshiftFormInfo(active)
    if type(spellID) == "number" then
        stanceCache.activeSpellID = spellID
        return spellID
    end
    return nil
end

---Active stance spell ID, and true as second value when the stance bar has no active
---form. Both values are nil while the spell data of an active form is unresolved.
---@return number? spellID
---@return boolean? unstanced
function Stances.GetActiveStance()
    local spellID = GetActiveStanceSpellID()
    return spellID, stanceCache.activeSpellID == false or nil
end

---Set of the spell IDs on the stance bar. Cached. A slot with unresolved spell data is
---a transient load state, so that set stays uncached to retry.
---@return table<number, true>
function Stances.GetStanceBarSpells()
    local spells = stanceCache.barSpells
    if spells then
        return spells
    end
    spells = {}
    local resolved = true
    for i = 1, GetNumShapeshiftForms() do
        local _, _, _, spellID = GetShapeshiftFormInfo(i)
        if type(spellID) == "number" then
            spells[spellID] = true
        else
            resolved = false
        end
    end
    if resolved then
        stanceCache.barSpells = spells
    end
    return spells
end

---Texture of the active stance or form, or nil if unstanced. Cached.
---@return number?
function Stances.GetCurrentStanceIcon()
    if stanceCache.currentStanceIcon ~= nil then
        return stanceCache.currentStanceIcon or nil
    end
    local activeSpellID = GetActiveStanceSpellID()
    if not activeSpellID then
        stanceCache.currentStanceIcon = false
        return nil
    end
    stanceCache.currentStanceIcon = C_Spell.GetSpellTexture(activeSpellID) or false
    return stanceCache.currentStanceIcon or nil
end

---Whether the priest is in Shadowform or Voidform. Safe to call in restricted
---contexts, because the aura restrictions do not apply to the stance API.
---@return boolean
function Stances.IsShadowFormActive()
    if stanceCache.shadowFormActive ~= nil then
        return stanceCache.shadowFormActive
    end
    if playerClass ~= "PRIEST" then
        stanceCache.shadowFormActive = false
        return false
    end
    local activeSpellID = GetActiveStanceSpellID()
    if not activeSpellID then
        -- A form with unresolved spell data reads as Shadowform until it resolves.
        if GetShapeshiftForm() == 0 then
            stanceCache.shadowFormActive = false
            return false
        end
        return true
    end
    stanceCache.shadowFormActive = activeSpellID == SHADOWFORM or activeSpellID == VOIDFORM
    return stanceCache.shadowFormActive
end

---Whether the active form is in the druid travel family. Cached.
---@return boolean
function Stances.IsTravelFamilyForm()
    local formID = stanceCache.formID
    if formID == nil then
        formID = GetShapeshiftFormID() or false
        stanceCache.formID = formID
    end
    return DRUID_TRAVEL_FORM_IDS[formID] == true
end

local function InvalidateStanceCache()
    wipe(stanceCache)
end

BR.GameContext.Stances = Stances

BR.GameContext.RegisterCache("stance", InvalidateStanceCache)
