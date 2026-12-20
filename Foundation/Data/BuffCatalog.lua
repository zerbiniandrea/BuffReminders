local _, ns = ...
---@class BR
local BR = ns

-- Registry of buff definitions that live in feature files. A feature file defines its
-- buffs, and the buff table file of the client takes each one at its place in the list.

---@type table<string, { key: string }>
local defined = {}
---@type table<string, true>
local taken = {}

BR.BuffCatalog = {
    ---@generic T : { key: string }
    ---@param def T
    ---@return T
    Define = function(def)
        local key = def.key
        if defined[key] then
            error("BuffCatalog: buff defined twice: " .. key)
        end
        defined[key] = def
        return def
    end,
    ---@param key string
    ---@return any
    Take = function(key)
        local def = defined[key]
        if not def then
            error("BuffCatalog: no buff defined with key " .. key)
        end
        taken[key] = true
        return def
    end,
    ---Raises an error for a defined buff that no buff table took.
    AssertAllTaken = function()
        for key in pairs(defined) do
            if not taken[key] then
                error("BuffCatalog: buff defined but not taken: " .. key)
            end
        end
    end,
}
