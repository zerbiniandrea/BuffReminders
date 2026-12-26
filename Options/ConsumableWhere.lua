local _, ns = ...
---@class BR
local BR = ns

-- The Where setting of a consumable: the content that it narrows to, inside the Show in bar
-- of its category.

local L = BR.L
local Components = BR.Components
local GetCategoryVisibility = BR.Config.GetCategoryVisibility

-- The value of "Same as category" in the dropdown. The setting stores nil for it.
local CATEGORY = "category"

-- In menu order.
---@type DropdownOption[]
local OPTIONS = {
    { label = L["BuffPanel.Where.Category"], value = CATEGORY },
    { label = L["Content.DungeonsAndRaids"], value = "instance" },
    { label = L["BuffPanel.Where.Dungeon"], value = "dungeon" },
    { label = L["BuffPanel.Where.Raid"], value = "raid" },
}

---The content that a consumable narrows to, and whether the Show in bar of Consumables hides all of it.
---@param key string
---@return ConsumableContent? content
---@return boolean empty
local function Get(key)
    local content = BR.NarrowedContent(BR.profile.consumableContent, key)
    if not content then
        return nil, false
    end
    for _, row in ipairs(BR.CONSUMABLE_CONTENT_ROWS[content]) do
        for _, leaf in ipairs(Components.CONTENT_BAR_LEAVES) do
            local inRow = not leaf.diffKey and BR.CONTENT_GRID_ROWS[leaf.key] == row
            if inRow and GetCategoryVisibility("consumable", leaf.key) then
                return content, false
            end
        end
    end
    return content, true
end

BR.Options.ConsumableWhere = {
    CATEGORY = CATEGORY,
    OPTIONS = OPTIONS,
    Get = Get,
}
