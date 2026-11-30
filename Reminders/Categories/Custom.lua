local _, ns = ...
---@class BR
local BR = ns

-- User-defined buffs.

local Reminders = BR.Reminders
local CategoryAPI = Reminders.CategoryAPI
local ExpiryWanted = CategoryAPI.ExpiryWanted
local ShouldShowSelfBuff = BR.CategoryShared.ShouldShowSelfBuff
local Items = BR.GameContext.Items
local FirstOwnedItem = Items.FirstOwned
local GetItemCountCached = Items.Count
local GetItemIconCached = Items.Icon
local AsSpellList = BR.GameContext.Spells.AsList
local KnowsAnySpell = BR.GameContext.Spells.KnowsAny
local IsCustomBuffVisibleForContent = BR.Visibility.IsCustomBuffVisibleForContent
local CooldownsRestricted = BR.Restrictions.CooldownsRestricted
local UnitHasBuff = BR.Auras.Has
local Plain = BR.Secret.Plain
local GetItemCooldown = C_Item.GetItemCooldown
local pcall = pcall
local tostring = tostring

---Where a custom buff looks for its items. With no item check, the click still
---needs an item that the player has.
---@param buff CustomBuff
---@return ItemMode
local function CustomItemMode(buff)
    local gate = buff.itemGate
    if gate == "equipped" then
        return "equipped"
    elseif gate == "bags" then
        return "bags"
    end
    return "owned"
end

---@class CustomScratch
---@field foundItemID? number

---@type CustomScratch
local scratch = {}

---@type CategoryHandler
local handler = {
    list = BR.BuffData.buffTables.custom,
    userDefined = true,
    visibility = CategoryAPI.VisibleForEveryBuff,
    resetScratch = function()
        scratch.foundItemID = nil
    end,
    ---@param buff CustomBuff
    gate = function(buff)
        if not IsCustomBuffVisibleForContent(buff) or (buff.requireSpellKnown and not KnowsAnySpell(buff.spellID)) then
            return false
        end
        local itemIDs = buff.itemIDs
        local foundItemID = itemIDs and FirstOwnedItem(itemIDs, CustomItemMode(buff)) or nil
        scratch.foundItemID = foundItemID
        if itemIDs and buff.itemGate ~= "always" and not foundItemID then
            return false
        end
        if foundItemID and buff.itemCooldownCondition and not CooldownsRestricted() then
            -- pcall: foundItemID is user-entered and an invalid ID can throw.
            local ok, _, duration = pcall(GetItemCooldown, foundItemID)
            duration = ok and Plain(duration) or nil
            if duration then
                local isReady = duration == 0
                if
                    (buff.itemCooldownCondition == "offCooldown" and not isReady)
                    or (buff.itemCooldownCondition == "onCooldown" and isReady)
                then
                    return false
                end
            end
        end
        return true
    end,
    ---@param buff CustomBuff
    detect = function(buff, _, out)
        -- Custom buffs track buffs the player receives, not casts.
        local shouldShow = ShouldShowSelfBuff(buff, true)
        if shouldShow then
            out.state = "missing"
        elseif shouldShow == false then
            out.state = "present"
            local threshold = buff.expirationThreshold
            if threshold and threshold > 0 and buff.spellID and ExpiryWanted(buff) then
                local _, duration
                _, out.remaining, _, duration = UnitHasBuff("player", buff.spellID)
                -- No proportional lead: the per-buff threshold is exact. An aura that
                -- fits in it never warns.
                local lead = threshold * 60
                if not (duration and duration > 0 and duration <= lead) then
                    out.lead = lead
                end
            end
        end
    end,
    ---@param buff CustomBuff
    decorate = function(buff, _, entry)
        local itemIDs = buff.itemIDs
        if itemIDs and buff.clickAction == "item" then
            local foundItemID = scratch.foundItemID
            -- Same pick as the click: the first found item, else the first listed item.
            entry.dynamicIcon = GetItemIconCached(foundItemID or AsSpellList(itemIDs)[1])
            local stack = foundItemID and GetItemCountCached(foundItemID) or 0
            if stack > 1 then
                entry.stackText = tostring(stack)
            end
        end
    end,
}

Reminders.RegisterCategory("custom", handler)

BR.CustomCategory = {
    ItemMode = CustomItemMode,
}
