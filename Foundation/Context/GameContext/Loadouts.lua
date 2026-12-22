local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- The facts that loadout rules read (spec, talents, named loadouts, equipment sets, instances of
-- the season), and the icon and binding label of a rule. None of them reads the aura API, so
-- they stay accurate in combat, in encounters, and in Mythic+.

local Loadouts = {}

local TalentLoadoutEx = BR.GameContext.TalentLoadoutEx
local IsTLXRule = TalentLoadoutEx.IsTLXRule

local IsSpellInSpellBook = C_SpellBook.IsSpellInSpellBook
local IsSpellKnown = C_SpellBook.IsSpellKnown
local GetSpecializationInfoByID = GetSpecializationInfoByID
local ClassName = BR.Classes.Name
local C_ClassTalents = C_ClassTalents
local C_Traits = C_Traits
local C_EquipmentSet = C_EquipmentSet

local DEFAULT_TALENT_ICON = 133741 -- inv_misc_book_09: generic talent/loadout book icon, last resort
local DEFAULT_GEAR_ICON = 7539422 -- ui-transmog-showequippedgear: fallback for sets with no icon
local QUESTION_MARK_ICON = 134400

-- The key is memoized only after the name and the realm resolve, so an early call
-- cannot cache a "?".
local cachedCharacterKey

---The "Name - Realm" key of the current character. Gear and loadout rules bind to it,
---because setID and configID are per character.
---@return string
function Loadouts.CharacterKey()
    if cachedCharacterKey then
        return cachedCharacterKey
    end
    local name, realm = UnitName("player"), GetRealmName()
    local key = (name or "?") .. " - " .. (realm or "?")
    if name and realm then
        cachedCharacterKey = key
    end
    return key
end

---@param specID number?
---@return string? name, number? icon
local function SpecInfo(specID)
    if not specID then
        return nil, nil
    end
    -- GetSpecializationInfoByID -> id, name, description, icon, ...
    local ok, _, name, _, icon = pcall(GetSpecializationInfoByID, specID)
    if not ok then
        return nil, nil
    end
    return name, icon
end

---Localized spec name for a spec ID, or nil if unavailable.
---@param specID number?
---@return string?
local function SpecName(specID)
    local name = SpecInfo(specID)
    return name
end

---@param specID number?
---@return number?
function Loadouts.SpecIcon(specID)
    local _, icon = SpecInfo(specID)
    return icon
end

-- Bodies stay at file scope, not inline `pcall(function() ... end)`, so the
-- refresh-path callers do not allocate a closure per rule per refresh.
local function ResolveTalentKnown(spellID)
    return IsSpellInSpellBook(spellID, nil, true) or IsSpellKnown(spellID)
end

---@param spellID number?
---@return boolean
function Loadouts.IsTalentKnown(spellID)
    if not spellID then
        return true
    end
    local ok, known = pcall(ResolveTalentKnown, spellID)
    return ok and known or false
end

local function ResolveLoadoutActive(specID, name)
    local cfgID = C_ClassTalents.GetLastSelectedSavedConfigID(specID)
    if not cfgID then
        return false -- A starter or unsaved build has no named loadout.
    end
    local info = C_Traits.GetConfigInfo(cfgID)
    return info ~= nil and info.name == name
end

---@param specID number?
---@param name string?
---@return boolean
function Loadouts.IsLoadoutActive(specID, name)
    if not name then
        return true
    end
    local ok, active = pcall(ResolveLoadoutActive, specID, name)
    return ok and active or false
end

local function ResolveSetEquipped(setID)
    -- GetEquipmentSetInfo -> name, iconFileID, setID, isEquipped, ...
    local _, _, _, isEquipped = C_EquipmentSet.GetEquipmentSetInfo(setID)
    return isEquipped == true
end

---@param setID number?
---@return boolean
function Loadouts.IsSetEquipped(setID)
    if not setID then
        return true
    end
    local ok, equipped = pcall(ResolveSetEquipped, setID)
    return ok and equipped or false
end

---List the saved talent loadouts for a spec.
---@param specID number?
---@return { name: string, configID: number }[]
function Loadouts.ListLoadouts(specID)
    local out = {}
    -- An API error ends the list early. Callers handle a short or empty list.
    pcall(function()
        local ids = C_ClassTalents.GetConfigIDsBySpecID(specID)
        if not ids then
            return
        end
        for _, cfgID in ipairs(ids) do
            local info = C_Traits.GetConfigInfo(cfgID)
            if info and info.name then
                out[#out + 1] = { name = info.name, configID = cfgID }
            end
        end
    end)
    return out
end

---List the player's saved equipment sets.
---@return { setID: number, name: string, icon: number }[]
function Loadouts.ListEquipmentSets()
    local out = {}
    -- An API error ends the list early. Callers handle a short or empty list.
    pcall(function()
        local ids = C_EquipmentSet.GetEquipmentSetIDs()
        if not ids then
            return
        end
        for _, setID in ipairs(ids) do
            local name, icon = C_EquipmentSet.GetEquipmentSetInfo(setID)
            out[#out + 1] = { setID = setID, name = name, icon = icon }
        end
    end)
    return out
end

---@class CurrentInstance: LoadoutInstance
---@field icon? number

---List the instances of the current season: the Mythic+ dungeons and the current raid tier.
---@return CurrentInstance[]
function Loadouts.ListCurrentInstances()
    local out = {}
    -- An API error ends only the dungeon list early, so the raid list below still loads.
    pcall(function()
        if C_ChallengeMode and C_ChallengeMode.GetMapTable then
            local maps = C_ChallengeMode.GetMapTable()
            if maps then
                for _, id in ipairs(maps) do
                    local name, _, _, texture, _, mapID = C_ChallengeMode.GetMapUIInfo(id)
                    if name then
                        out[#out + 1] = { id = id, mapID = mapID, name = name, icon = texture, kind = "dungeon" }
                    end
                end
            end
        end
    end)
    -- The Encounter Journal can be unloaded, so the raid list stays optional.
    pcall(function()
        if not (EJ_GetCurrentTier and EJ_GetNumTiers and EJ_SelectTier and EJ_GetInstanceByIndex) then
            return
        end
        -- EJ_GetInstanceByIndex reads the tier that the player browses. The last tier is the current season.
        local browsedTier = EJ_GetCurrentTier()
        EJ_SelectTier(EJ_GetNumTiers())
        local i = 1
        while true do
            -- shouldDisplayDifficulty is false for a world boss group and true for a raid.
            local instanceID, name, _, _, buttonImage, _, _, _, _, shouldDisplayDifficulty =
                EJ_GetInstanceByIndex(i, true)
            if not instanceID then
                break
            end
            if shouldDisplayDifficulty ~= false then
                out[#out + 1] = { id = instanceID, name = name, icon = buttonImage, kind = "raid" }
            end
            i = i + 1
        end
        EJ_SelectTier(browsedTier)
    end)
    return out
end

---Display-only character name with the realm stripped off. Matching uses the
---full "Name - Realm" stored on the rule.
---@param character string?
---@return string?
local function CharacterDisplayName(character)
    if not character then
        return nil
    end
    return character:match("^(.-) %- ") or character
end

---@class LoadoutRuleDescriber
---@field bindingLabel fun(rule: LoadoutRule): string?
---@field icon fun(rule: LoadoutRule): (number|string)? nil: the stored icon or the default applies

---@param rule LoadoutRule.Gear
---@return string?
local function GearBindingLabel(rule)
    return CharacterDisplayName(rule.character)
end

---@param rule LoadoutRule.Gear
---@return (number|string)?
local function GearIcon(rule)
    if not (rule.gear and rule.gear.setID) then
        return nil
    end
    -- GetEquipmentSetInfo -> name, iconFileID, ...
    local ok, _, icon = pcall(C_EquipmentSet.GetEquipmentSetInfo, rule.gear.setID)
    if ok and icon and icon ~= QUESTION_MARK_ICON then
        return icon
    end
    return DEFAULT_GEAR_ICON
end

---@param rule LoadoutRule.Talent
---@return string?
local function TalentBindingLabel(rule)
    local specName = SpecName(rule.specID)
    if not specName then
        return nil
    end
    local className = rule.class and ClassName(rule.class)
    if className then
        return BR.L["Loadout.SpecClass"]:format(specName, className)
    end
    return specName
end

---@param rule LoadoutRule.Talent
---@return (number|string)?
local function TalentIcon(rule)
    return rule.spellID and BR.Icons.GetBuffTexture(rule.spellID) or nil
end

---@param rule LoadoutRule.Loadout
---@return string?
local function LoadoutBindingLabel(rule)
    local specName = SpecName(rule.specID)
    local charName = CharacterDisplayName(rule.character)
    if charName and specName then
        return specName .. " \194\183 " .. charName
    end
    return charName or specName
end

---@param rule LoadoutRule.Loadout
---@return (number|string)?
local function LoadoutIcon(rule)
    -- A Talent Loadout Ex loadout carries its own icon, read live by name. The stored
    -- icon applies when the addon is absent or the loadout is deleted.
    if IsTLXRule(rule) then
        local live = TalentLoadoutEx.GetLoadoutIcon(rule.loadout.name)
        if live and live ~= QUESTION_MARK_ICON then
            return live
        end
        if rule.icon and rule.icon ~= QUESTION_MARK_ICON then
            return rule.icon
        end
    end
    return Loadouts.SpecIcon(rule.specID)
end

---@type table<LoadoutRequire, LoadoutRuleDescriber>
local DESCRIBERS = {
    gear = { bindingLabel = GearBindingLabel, icon = GearIcon },
    talent = { bindingLabel = TalentBindingLabel, icon = TalentIcon },
    loadout = { bindingLabel = LoadoutBindingLabel, icon = LoadoutIcon },
}

---The binding label of a rule for the list page, and the class token for the class color.
---The label omits the realm. Returns nil text when the rule stores no binding.
---@param rule LoadoutRule
---@return string? text, string? classToken
function Loadouts.GetBindingLabel(rule)
    local describer = DESCRIBERS[rule.require]
    return describer and describer.bindingLabel(rule), rule.class
end

---The icon of a rule. A set or spec icon can change after the save, so the icon resolves
---live. Falls back to the stored icon of the rule, then to a default for the rule type.
---@param rule LoadoutRule
---@return number|string
function Loadouts.GetRuleIcon(rule)
    local describer = DESCRIBERS[rule.require]
    local icon = describer and describer.icon(rule)
    if icon then
        return icon
    end
    if rule.icon and rule.icon ~= QUESTION_MARK_ICON then
        return rule.icon
    end
    return DEFAULT_TALENT_ICON
end

BR.GameContext.Loadouts = Loadouts
