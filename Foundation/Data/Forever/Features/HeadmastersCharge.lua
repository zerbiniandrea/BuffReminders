local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Headmaster's Charge reminder. The aura drops when the staff is unequipped, so the reminder needs it equipped.

local L = BR.L
local Define = BR.BuffCatalog.Define

local AURA_ID = 18264
local STAFF_ITEMS = { 13937, 228022 }

---@return number? itemID
local function EquippedStaff()
    return BR.GameContext.Items.FirstOwned(STAFF_ITEMS, "equipped")
end

---@type SelfBuff
local HEADMASTERS_CHARGE = {
    spellID = AURA_ID,
    key = "headmastersCharge",
    name = L["Buff.HeadmastersCharge"],
    overlayText = L["Overlay.UseStaff"],
    icons = { spells = { AURA_ID } },
    customCheck = function()
        local itemID = EquippedStaff()
        if not itemID then
            return nil
        end
        if BR.Auras.Has("player", AURA_ID) then
            return false
        end
        if not BR.GameContext.Items.IsOffCooldown(itemID) then
            return nil
        end
        return true
    end,
    clickItem = EquippedStaff,
}
Define(HEADMASTERS_CHARGE)
