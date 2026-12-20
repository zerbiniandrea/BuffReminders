local _, ns = ...
---@class BR
local BR = ns

-- The poison order and toggles that the rogue saves for each poison column.

local PoisonPreferences = {}

---The saved list of the column. An empty saved list means the defaults of the client.
---@param column PoisonColumnKey
---@return PoisonPreference[]
function PoisonPreferences.List(column)
    local list = BR.profile.roguePoisonPreferences[column]
    if #list == 0 then
        list = BR.BuffData.poisonDefaults[column]
    end
    return list
end

BR.PoisonPreferences = PoisonPreferences
