local _, ns = ...
---@class BR
local BR = ns

local L = BR.L
local IsMissingPetReminder = BR.IsMissingPetReminder

-- ============================================================================
-- PREVIEW SAMPLES
-- ============================================================================
-- The sample buffs and values that the preview strip and the options show for a category.

BR.PreviewSamples = {}

-- The members of the sample group, and those that miss the buff.
local SAMPLE_TOTAL, SAMPLE_MISSING = 20, 3
---@type table<CategoryName, string>
local SAMPLE_COUNTS = { consumable = "2/3" }

-- The keys of the sample buffs of a category that does not show its first buff. Both clients
-- have these buffs.
---@type table<CategoryName, string[]>
local SAMPLE_KEYS = { pet = { "warlockPet", "petPassive" }, consumable = { "flask", "food" } }

-- The samples of the categories whose buffs the user defines, so that the preview stays the same
-- whatever the user adds.
---@type table<CategoryName, BuffDef>
local FIXED_SAMPLES = {
    custom = {
        key = "previewCustom",
        name = L["Options.Preview.Sample.Custom"],
        overlayText = L["Overlay.NoBuff"],
        icons = { textures = { 134327 } }, -- inv_misc_note_01
    },
    loadout = BR.ByClient({
        retail = {
            key = "previewLoadout",
            name = L["Options.Preview.Sample.Loadout"],
            require = "gear",
            overlayText = L["Loadout.Tag.Gear"],
            icon = 132644, -- inv_chest_cloth
        },
        forever = BR.NONE,
    }),
}

-- The keys of the sample buffs that other players give, first the missing one, then the expiring
-- one. Both clients have these buffs.
---@type table<CategoryName, string>
local OTHERS_KEYS = { raid = "stamina" }
---@type table<CategoryName, string>
local OTHERS_EXPIRING_KEYS = { raid = "versatility" }

---@type WarlockDemon
local SAMPLE_PET = BR.WarlockDemons.imp

---@param category CategoryName
---@param key string
---@return BuffDef? nil when the client lacks the buff
local function FindBuff(category, key)
    for _, def in ipairs(BR.BuffData.buffTables[category]) do
        if def.key == key then
            return def
        end
    end
    return nil
end

---The count that a sample icon of a category shows, in the preview and in the options.
---@param category? CategoryName nil is All categories
---@return string
function BR.PreviewSamples.Count(category)
    local fixed = SAMPLE_COUNTS[category]
    if fixed then
        return fixed
    end
    return BR.GroupCountText(SAMPLE_MISSING, SAMPLE_TOTAL, category == "raid" and BR.profile.showMissingCountOnly)
end

---The buffs that the sample icons of a category show in the preview, main sample first.
---@param category CategoryName
---@return BuffDef[] empty when the category has no buff
function BR.PreviewSamples.Buffs(category)
    local fixed = FIXED_SAMPLES[category]
    if fixed then
        return { fixed }
    end
    local buffs = BR.BuffData.buffTables[category]
    local keys = SAMPLE_KEYS[category]
    if not keys then
        return { buffs[1] }
    end
    local samples = {}
    for _, key in ipairs(keys) do
        samples[#samples + 1] = FindBuff(category, key)
    end
    return samples
end

---The buff of the main sample icon of a category, in the preview and in the options.
---@param category CategoryName
---@return BuffDef? nil when the category has no buff
function BR.PreviewSamples.Buff(category)
    return BR.PreviewSamples.Buffs(category)[1]
end

---The buff of the missing sample icon that another player gives.
---@param category CategoryName
---@return BuffDef? nil when the category has no such sample
function BR.PreviewSamples.OthersBuff(category)
    local key = OTHERS_KEYS[category]
    if not key then
        return nil
    end
    return FindBuff(category, key)
end

---Whether another player gives the buff of the expiring sample icon of a category.
---@param category CategoryName
---@return boolean
function BR.PreviewSamples.IsExpiringOthers(category)
    return OTHERS_EXPIRING_KEYS[category] ~= nil
end

---The pet that the caption of a sample icon names.
---@param def BuffDef
---@return WarlockDemon? nil when the buff is not a missing-pet reminder
function BR.PreviewSamples.PetOf(def)
    if IsMissingPetReminder(def) then
        return SAMPLE_PET
    end
    return nil
end

---The buff of the expiring sample icon of a category. A pet is present or missing, and a loadout is
---met or not.
---@param category CategoryName
---@return BuffDef? nil when the icons of the category never warn that a buff runs out
function BR.PreviewSamples.ExpiringBuff(category)
    if category == "pet" or category == "loadout" then
        return nil
    end
    local othersKey = OTHERS_EXPIRING_KEYS[category]
    if othersKey then
        return FindBuff(category, othersKey)
    end
    if category ~= "utility" then
        return BR.PreviewSamples.Buff(category)
    end
    -- A utility chore expires only if it gives a timed aura.
    for _, def in ipairs(BR.BuffData.buffTables.utility) do
        if def.renewAuraID then
            return def
        end
    end
    return nil
end

---The bag items that a sample icon of a consumable shows, in click order.
---@param def BuffDef
---@return BagItem[]? nil when the client has no sample items for the buff
function BR.PreviewSamples.Items(def)
    local category = def.consumableCategory
    return category and BR.ConsumableData.previewItems[category] or nil
end

---The summons of a sample icon of a missing pet: the sample pet as the suggested one, then the other
---demons as its choices.
---@param def BuffDef
---@return PetActionList? nil when the buff is not a missing-pet reminder
function BR.PreviewSamples.PetActions(def)
    if not IsMissingPetReminder(def) then
        return nil
    end
    local demons = { SAMPLE_PET }
    for _, demon in ipairs(BR.BuffData.petSpells.demonChoices) do
        if demon ~= SAMPLE_PET then
            demons[#demons + 1] = demon
        end
    end
    local actions, choices = {}, {} ---@type PetAction[], PetAction[]
    for i, demon in ipairs(demons) do
        actions[i] = {
            key = demon.key,
            label = demon.label,
            spellID = demon.spellID,
            spellName = C_Spell.GetSpellName(demon.spellID) or demon.label,
            icon = C_Spell.GetSpellTexture(demon.spellID),
            sortOrder = i,
        }
        if i > 1 then
            choices[#choices + 1] = actions[i]
        end
    end
    local list = actions --[[@as PetActionList]]
    list.choices = choices
    list.genericIndex = 1
    return list
end
