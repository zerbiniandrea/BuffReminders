local _, ns = ...
---@class BR
local BR = ns

-- Detection helpers shared by the category handlers.

local GameContext = BR.GameContext
local KnowsAnySpell = GameContext.Spells.KnowsAny
local HasWeaponEnchant = GameContext.Weapons.HasEnchant
local UnitHasBuff = BR.Auras.Has
local playerClass = GameContext.PLAYER_CLASS

---Check if the player must cast a self buff or weapon imbue (returns true if missing)
---@param buff SelfBuff|CustomBuff
---@param skipSpellKnownCheck? boolean Skip the "player knows spell" check
---@param isRestricted? boolean Passed to customCheck
---@return boolean? nil when the player cannot use this buff
local function ShouldShowSelfBuff(buff, skipSpellKnownCheck, isRestricted)
    local spellID, requiredClass, enchantID = buff.spellID, buff.class, buff.enchantID
    local buffIdOverride, customCheck = buff.buffIdOverride, buff.customCheck
    local requiresBuffWithEnchant = buff.requiresBuffWithEnchant
    if requiredClass and playerClass ~= requiredClass then
        return nil
    end

    if customCheck then
        return customCheck(isRestricted == true)
    end
    if not spellID then
        return nil
    end

    if not skipSpellKnownCheck and not KnowsAnySpell(spellID) then
        return nil
    end

    if enchantID then
        local hasEnchant = HasWeaponEnchant(enchantID)

        if requiresBuffWithEnchant then
            local hasBuff, _ = UnitHasBuff("player", buffIdOverride or spellID)
            return not (hasEnchant and hasBuff)
        end

        return not hasEnchant
    end

    local hasBuff, _ = UnitHasBuff("player", buffIdOverride or spellID)
    return not hasBuff
end

BR.CategoryShared = {
    ShouldShowSelfBuff = ShouldShowSelfBuff,
}
