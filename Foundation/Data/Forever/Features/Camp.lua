local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Camp reminder: the next camp stage toward Camp Benefits, and the camp features to place.

local L = BR.L
local RankedSpells = BR.RankedSpells
local ARCANE_INTELLECT = RankedSpells.ARCANE_INTELLECT
local MARK_OF_THE_WILD = RankedSpells.MARK_OF_THE_WILD
local POWER_WORD_FORTITUDE = RankedSpells.POWER_WORD_FORTITUDE
local DIVINE_SPIRIT = RankedSpells.DIVINE_SPIRIT
local BLESSING_BY_KEY = RankedSpells.BLESSING_BY_KEY
local CAMP = {
    benefitsID = 1229741, -- Camp Benefits
    nearbyID = 1283391, -- Campfire Nearby
    countdownIDs = { 1229739, 1289723 }, -- Welcoming Campfire, while the player sits or crafts
    -- Best tier first. Each kit needs a Cooking rank, and all kits share one cooldown.
    kits = { 279974, 279961, 279981 }, -- Expert, Journeyman, Basic Campfire Kit
}
---@class CampBlock
---@field buff RankedBuff The class buff that does not stack with the feature buff
---@field auraID number The feature buff, from the "mutually exclusive" spell tooltip
---@field points number Base points of the first effect of the feature buff
---@field stat? ConsumableStackSlot The feature buff also blocks an elixir of this stat

---@class CampFeature
---@field itemIDs number[] Highest tier first. A higher tier also gives the buff of its tier 1 feature
---@field blocks? CampBlock
---@field conflictAuras? number[] Aura IDs of a totem or aura that does not stack with the feature buff

-- The placeable features that give a buff to players who sit nearby. A feature needs
-- a campfire nearby, and all features share one cooldown.
---@type CampFeature[]
local CAMP_FEATURES = {
    -- Alchemy Laboratory, Fermenter, Mana Well
    { itemIDs = { 279990, 279970, 279956 }, blocks = { buff = BLESSING_BY_KEY.wisdom, auraID = 1230587, points = 29 } },
    -- Master Forge, Anvil, Sharpening Wheel. Strength of Earth Totem ranks 5 to 1
    { itemIDs = { 279955, 279988, 279944 }, conflictAuras = { 25362, 10441, 8163, 8162, 8076 } },
    -- Arcane Forge, Arcane Salvager, Enchanted Lute
    { itemIDs = { 279987, 279985, 279976 }, blocks = { buff = MARK_OF_THE_WILD, auraID = 1230653, points = 308 } },
    -- Plague Doctor's Laboratory, Toxin Study, First Aid Kit
    {
        itemIDs = { 279951, 279940, 279968 },
        blocks = { buff = POWER_WORD_FORTITUDE, auraID = 1230124, points = 56, stat = "stamina" },
    },
    -- Fishing Hut, Fishing Rack, Fish Bowl
    { itemIDs = { 279966, 279965, 279967 }, blocks = { buff = BLESSING_BY_KEY.kings, auraID = 1230098, points = 8 } },
    -- Seed Hybridizer, Greenhouse, Incense Candle
    {
        itemIDs = { 279947, 279964, 279962 },
        blocks = { buff = ARCANE_INTELLECT, auraID = 1229513, points = 25, stat = "intellect" },
    },
    -- Molten Foundry, Rock Garden, Lodestone
    { itemIDs = { 279952, 279948, 279960 }, blocks = { buff = BLESSING_BY_KEY.might, auraID = 1230164, points = 90 } },
    -- Field Guide, Camp Chair. Moonkin Aura
    { itemIDs = { 279969, 279979 }, conflictAuras = { 24907 } },
    -- Loom, Spinning Wheel, Faction Banner (Horde, Alliance)
    {
        itemIDs = { 279959, 279943, 279972, 279973 },
        blocks = { buff = DIVINE_SPIRIT, auraID = 1229718, points = 32, stat = "spirit" },
    },
    -- Sewing Machine, Tanning Rack, Camp Tent
    { itemIDs = { 279945, 279941, 279978 } },
}
---@type table<number, ConsumableStackSlot[]> Feature buff -> the elixir slot that it takes
local STACK_SLOTS = {}
for _, feature in ipairs(CAMP_FEATURES) do
    local blocks = feature.blocks
    if blocks then
        BR.AuraPoints.POINTS[blocks.auraID] = blocks.points
        BR.AuraPoints.AddBlocker(blocks.buff, blocks.auraID)
        if blocks.stat then
            STACK_SLOTS[blocks.auraID] = { blocks.stat }
        end
    end
end

local GetTime = GetTime

local CAMP_SIT_TEXT = L["Overlay.CampSit"]
local CAMP_KIT_TEXT = L["Overlay.CampKit"]
-- The emote token works in every client language. The /sit command is localized.
local CAMP_SIT_MACRO = '/run if not IsFlying() then Dismount() end DoEmote("SIT")'
local CAMP_KIT_MACROS = {}
local CAMP_KIT_ICONS = {}
for _, itemID in ipairs(CAMP.kits) do
    CAMP_KIT_MACROS[itemID] = "/use item:" .. itemID
    CAMP_KIT_ICONS[itemID] = C_Item.GetItemIconByID(itemID)
end

---@type table<number, SubChoiceItem>
local CAMP_FEATURE_CHOICES = {}
for _, feature in ipairs(CAMP_FEATURES) do
    for _, itemID in ipairs(feature.itemIDs) do
        CAMP_FEATURE_CHOICES[itemID] = { itemID = itemID }
    end
end

---@alias CampStage "sit"|"camp"

---The next step toward Camp Benefits, also while the buff is present, so that the step renews it.
---@return CampStage? stage
---@return number? kitID The kit that the click uses at the camp stage
local function ComputeCampStage()
    local FindAura = BR.Auras.Find
    if FindAura("player", CAMP.nearbyID) then
        for _, spellID in ipairs(CAMP.countdownIDs) do
            if FindAura("player", spellID) then
                return nil
            end
        end
        return "sit"
    end
    if not BR.profile.defaults.campLightFire then
        return nil
    end
    local kitID = BR.GameContext.Items.FirstUsable(CAMP.kits)
    if not kitID or not BR.GameContext.Items.IsOffCooldown(kitID) then
        return nil
    end
    -- A campfire alone gives no benefit: the benefits come from the features placed near it.
    for itemID in pairs(CAMP_FEATURE_CHOICES) do
        if BR.GameContext.Items.Count(itemID) > 0 then
            return "camp", kitID
        end
    end
    return nil
end

-- GetTime() of the first unrestricted refresh near the current campfire. nil away from a campfire.
local nearbySince

---Call it only while aura reads are unrestricted: a restricted read looks like a departure from the campfire.
local function TrackCampfire()
    if not BR.Auras.Find("player", CAMP.nearbyID) then
        nearbySince = nil
    elseif not nearbySince then
        nearbySince = GetTime()
    end
end

---GetTime()-based end of the Welcoming Campfire countdown while the player sits or crafts.
---Also tracks the campfire, because IsCampUpgradeOffered needs an arrival time from before the benefits.
---@return number? endsAt nil when no countdown runs
---@return number? duration
local function CampCountdownEnd()
    TrackCampfire()
    for _, spellID in ipairs(CAMP.countdownIDs) do
        local aura = BR.Auras.Find("player", spellID)
        if aura and aura.duration and aura.duration > 0 then
            return aura.expirationTime, aura.duration
        end
    end
    return nil
end

-- One refresh asks for the stage from several callbacks in the same frame.
local campStageAt, campStage, campKitID
---@return CampStage? stage
---@return number? kitID
local function CampStage()
    local now = GetTime()
    if campStageAt ~= now then
        campStageAt = now
        campStage, campKitID = ComputeCampStage()
    end
    return campStage, campKitID
end

---@param isAuraRestricted boolean
---@return boolean
local function CanRenewCamp(isAuraRestricted)
    if isAuraRestricted or BR.GameContext.IsResting() then
        return false
    end
    return CampStage() ~= nil
end

local campChoices = {}

---The carried camp features, while the player can place one. A feature whose buff
---the player already has from a class buff goes last.
---@return SubChoiceItem[]
local function CampFeatureChoices()
    wipe(campChoices)
    if CampStage() ~= "sit" then
        return campChoices
    end
    local GetItemCount = BR.GameContext.Items.Count
    local covered = 0
    for _, feature in ipairs(CAMP_FEATURES) do
        local blocks = feature.blocks
        local conflictIDs = blocks and blocks.buff.auraIDs or feature.conflictAuras
        local last = conflictIDs ~= nil and (BR.Auras.Has("player", conflictIDs))
        for _, itemID in ipairs(feature.itemIDs) do
            if GetItemCount(itemID) > 0 then
                local choice = CAMP_FEATURE_CHOICES[itemID]
                if last then
                    covered = covered + 1
                    tinsert(campChoices, choice)
                else
                    tinsert(campChoices, #campChoices - covered + 1, choice)
                end
            end
        end
    end
    if campChoices[1] and not BR.GameContext.Items.IsOffCooldown(campChoices[1].itemID) then
        wipe(campChoices)
    end
    return campChoices
end

---The Camp Benefits aura that the sub-choice row reads, while the player sits at the fire.
---@return number? spellID
---@return string? unit
local function PickBenefits()
    if CampStage() == "sit" then
        return CAMP.benefitsID, "player"
    end
    return nil
end

---@return number?
local function CampIcon()
    local stage, kitID = CampStage()
    -- A nil icon keeps the texture of the previous stage on the frame.
    if stage == "camp" and kitID then
        local icon = CAMP_KIT_ICONS[kitID] or C_Item.GetItemIconByID(kitID)
        CAMP_KIT_ICONS[kitID] = icon
        return icon
    end
    return BR.Icons.GetBuffTexture(CAMP.benefitsID)
end

---@return string?
local function CampClickMacroText()
    local stage, kitID = CampStage()
    if stage == "sit" then
        return CAMP_SIT_MACRO
    end
    return kitID and CAMP_KIT_MACROS[kitID]
end

---@return string
local function CampOverlayText()
    return CampStage() == "camp" and CAMP_KIT_TEXT or CAMP_SIT_TEXT
end

---@param isAuraRestricted boolean
---@return boolean
local function IsCampMissing(isAuraRestricted)
    return CanRenewCamp(isAuraRestricted) and not BR.Auras.Find("player", CAMP.benefitsID)
end

---Whether the player is at a campfire that did not give the active Camp Benefits.
---@return boolean
local function IsCampUpgradeOffered()
    if not BR.profile.defaults.campOfferUpgrade or BR.GameContext.IsResting() or CampStage() ~= "sit" then
        return false
    end
    local benefits = BR.Auras.Find("player", CAMP.benefitsID)
    if not benefits or not nearbySince then
        return false
    end
    return benefits.expirationTime - benefits.duration < nearbySince
end

---@class CampLogic
BR.BuffLogic.Camp = {
    stackSlots = STACK_SLOTS,
    CAMP_BENEFITS_ID = CAMP.benefitsID,
    CampIcon = CampIcon,
    CampOverlayText = CampOverlayText,
    PickBenefits = PickBenefits,
    CampFeatureChoices = CampFeatureChoices,
    CampClickMacroText = CampClickMacroText,
    CampCountdownEnd = CampCountdownEnd,
    IsCampMissing = IsCampMissing,
    CanRenewCamp = CanRenewCamp,
    IsCampUpgradeOffered = IsCampUpgradeOffered,
}
