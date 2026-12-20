local _, ns = ...
---@class BR
local BR = ns

-- The localized name and the color of a class token.

local Classes = {}

---@param classToken string
---@return string
function Classes.Name(classToken)
    return LOCALIZED_CLASS_NAMES_MALE[classToken] or classToken
end

---@param classToken string
---@return colorRGB?
function Classes.Color(classToken)
    return RAID_CLASS_COLORS[classToken]
end

BR.Classes = Classes
