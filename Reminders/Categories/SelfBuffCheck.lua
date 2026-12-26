local _, ns = ...
---@class BR
local BR = ns

local GameContext = BR.GameContext
local HasWeaponEnchant = GameContext.Weapons.HasEnchant
local UnitHasBuff = BR.Auras.Has
local playerClass = GameContext.PLAYER_CLASS

---Check if the player must cast a self buff or weapon imbue (returns true if missing)
---@param buff SelfBuff|CustomBuff
---@param isRestricted boolean
---@return boolean? nil when the player cannot use this buff
local function ShouldShowSelfBuff(buff, isRestricted)
    if buff.class and playerClass ~= buff.class then
        return nil
    end
    local detect = buff.detect
    if not detect then
        return buff.spellID and not UnitHasBuff("player", buff.spellID)
    end
    if detect.kind == "custom" then
        return detect.isMissing(isRestricted)
    elseif detect.kind == "enchant" then
        return not HasWeaponEnchant(detect.enchantID)
    elseif detect.kind == "enchantAndAura" then
        return not (HasWeaponEnchant(detect.enchantID) and UnitHasBuff("player", detect.auraID))
    end
    return not UnitHasBuff("player", detect.auraIDs)
end

BR.SelfBuffCheck = {
    ShouldShowSelfBuff = ShouldShowSelfBuff,
}
