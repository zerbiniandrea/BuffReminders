local _, ns = ...
---@class BR
local BR = ns

local L = BR.L
local IsMissingPetReminder = BR.IsMissingPetReminder
local ChargeCountText = BR.ChargeCountText

-- ============================================================================
-- PREVIEW SAMPLES
-- ============================================================================
-- The sample buffs and values that the preview strip and the options show for a category.

BR.PreviewSamples = {}

-- The members of the sample group, and those that miss the buff.
local SAMPLE_TOTAL, SAMPLE_MISSING = 20, 3

-- The keys of the sample buffs of a category that does not show its first buff.
---@type table<CategoryName, string[]>
local SAMPLE_KEYS = {
    pet = { "warlockPet", "petPassive" },
    consumable = { "flask", BR.ByClient({ retail = "food", forever = "weaponBuff" }) },
    self = BR.ByClient({ retail = BR.NONE, forever = { "roguePoisons" } }),
    targeted = BR.ByClient({ retail = BR.NONE, forever = { "thorns" } }),
}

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

-- The key of the missing sample buff that other players give. Both clients have these buffs.
---@type table<CategoryName, string>
local OTHERS_KEYS = { raid = "stamina" }

-- The key of the expiring sample buff of a category that does not show its main sample buff.
---@type table<CategoryName, string>
local EXPIRING_KEYS = {
    raid = "versatility",
    presence = BR.ByClient({ retail = BR.NONE, forever = "soulstone" }),
}
-- The categories whose expiring sample buff other players give.
---@type table<CategoryName, true>
local EXPIRING_OTHERS = { raid = true }

---@type WarlockDemon
local SAMPLE_PET = BR.WarlockDemons.imp

---@param category CategoryName
---@param key string
---@return BuffDef? nil when the client lacks the buff
local function FindBuff(category, key)
    local entry = BR.BuffIndex.ByKey(key)
    if entry and entry.category == category then
        return entry.def
    end
    return nil
end

---Whether a category shows its count on a sample icon of its own, not on its other samples.
---@param category? CategoryName nil is All categories
---@return boolean
function BR.PreviewSamples.HasOwnCountSample(category)
    return category == "consumable" and BR.CHARGED_CONSUMABLE ~= nil
end

---The buff of the own count sample icon of a category.
---@param category CategoryName
---@return BuffDef? nil when the category has no own count sample, or its count never shows
function BR.PreviewSamples.CountBuff(category)
    if not BR.PreviewSamples.HasOwnCountSample(category) or not BR.profile.defaults.healthstoneLowStock then
        return nil
    end
    return BR.CHARGED_CONSUMABLE
end

---The count that a sample icon of a category shows, in the preview and in the options.
---@param category? CategoryName nil is All categories
---@return string? nil when the count of the category never shows
function BR.PreviewSamples.Count(category)
    if category and BR.PreviewSamples.HasOwnCountSample(category) then
        local def = BR.PreviewSamples.CountBuff(category)
        local charges = def and def.itemMaxCharges
        if not charges then
            return nil
        end
        return ChargeCountText(BR.profile.defaults.healthstoneThreshold, charges)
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
    return EXPIRING_OTHERS[category] == true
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
    if not BR.CATEGORIES[category].canExpire then
        return nil
    end
    local key = EXPIRING_KEYS[category]
    if key then
        return FindBuff(category, key)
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
    list.main = actions[1]
    list.pick = actions[1]
    list.choices = choices
    return list
end
