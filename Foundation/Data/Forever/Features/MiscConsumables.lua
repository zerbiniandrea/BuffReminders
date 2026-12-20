local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Forever then
    return
end

-- Reminder for the stat consumables that are not elixirs: the stack slot of each aura.

local L = BR.L
local Define = BR.BuffCatalog.Define

---@type number[]
local auras = {}
---@type table<number, ConsumableStackSlot[]>
local stackSlots = {}
-- Aura spell ID and the stack slot of each consumable. The item use spell is the aura.
---@type { [1]: number, [2]: ConsumableStackSlot }[]
local CONSUMABLES = {
    { 24382, "zanza" }, -- Spirit of Zanza
    { 16323, "jujuPower" }, -- Juju Power
    { 16329, "firewater" }, -- Juju Might
    { 17038, "firewater" }, -- Winterfall Firewater
    { 11371, "giftOfArthas" }, -- Gift of Arthas
    { 25804, "alcohol" }, -- Rumsey Rum Black Label
    { 25722, "alcohol" }, -- Rumsey Rum Dark
    { 20875, "alcohol" }, -- Rumsey Rum
    { 22789, "alcohol" }, -- Gordok Green Grog
    { 25037, "alcohol" }, -- Rumsey Rum Light
}
for _, entry in ipairs(CONSUMABLES) do
    auras[#auras + 1] = entry[1]
    stackSlots[entry[1]] = { entry[2] }
end
-- Auras that block a consumable but have no item in the list.
stackSlots[24383] = { "zanza" } -- Swiftness of Zanza
stackSlots[24417] = { "zanza" } -- Sheen of Zanza
stackSlots[11405] = { "jujuPower" } -- Elixir of Greater Strength

---@type ConsumableBuff
local MISC_BUFF = {
    spellID = auras,
    icons = { spells = { 17038, 16323 } }, -- Winterfall Firewater, Juju Power
    key = "misc",
    name = L["Buff.MiscConsumable"],
    overlayText = L["Overlay.NoMiscConsumable"],
    consumableCategory = "misc",
    stackSlots = stackSlots,
    disabledInCompetitivePvP = true,
}
Define(MISC_BUFF)
