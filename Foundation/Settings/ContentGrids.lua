local _, ns = ...
---@class BR
local BR = ns

-- Choice grids: settings that store one row of choices for each content row, talent group,
-- tracking kind or class. Also the grid rows that a narrowed consumable covers.

---@alias ContentGridRow "world"|"dungeon"|"raid"|"pvp"
---@alias TalentGroupRow "spec1"|"spec2"
---@alias GridRow ContentGridRow|TalentGroupRow|TrackingKind|ClassName

-- Content type -> row of a per-content grid setting. Other content uses the world row.
---@type table<ContentType, ContentGridRow>
BR.CONTENT_GRID_ROWS = { dungeon = "dungeon", scenario = "dungeon", raid = "raid", pvp = "pvp" }

-- The grid rows that a narrowed consumable shows in, in the order of the content bar.
---@type table<ConsumableContent, ContentGridRow[]>
BR.CONSUMABLE_CONTENT_ROWS = { instance = { "dungeon", "raid" }, dungeon = { "dungeon" }, raid = { "raid" } }

local CONTENT_GRID_ROWS = BR.CONTENT_GRID_ROWS
local GetContentType = BR.GameContext.GetContentType

---Row of the per-content grid settings for the current content.
---@return ContentGridRow
local function ContentRow()
    return CONTENT_GRID_ROWS[GetContentType()] or "world"
end

---Row of a per-talent-group grid setting for the active talent group.
---@return TalentGroupRow
local function TalentGroupRow()
    return "spec" .. BR.GameContext.Spec.GetPlayerSpecGroup()
end

---Whether a grid allows a choice. An unchecked choice is stored as false.
---@param setting string Key of the grid in profile.defaults
---@param row GridRow
---@param key string
---@return boolean
local function IsChoiceAllowed(setting, row, key)
    local grid = BR.profile.defaults[setting]
    local saved = grid and grid[row]
    return saved ~= nil and saved[key] == true
end

BR.ContentGrids = {
    ContentRow = ContentRow,
    TalentGroupRow = TalentGroupRow,
    IsChoiceAllowed = IsChoiceAllowed,
}
