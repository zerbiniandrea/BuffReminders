local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- FIRST-USE HINTS
-- ============================================================================
-- The hints that the account did not finish yet. The module owns the saved record only.
-- Each hint is drawn where its control lives.

local Hints = {}

local MAX_SHOWS = 3

---Give the account every hint from the start.
function Hints.Start()
    BR.aceDB.global.hints = { move = 0, unlock = 0, scope = 0 }
end

---Ask to show a hint, and count the show.
---@param id HintId
---@return boolean show false when the hint ended or reached its limit
function Hints.Take(id)
    local hints = BR.aceDB.global.hints
    local shows = hints and hints[id]
    if not hints or not shows or shows >= MAX_SHOWS then
        return false
    end
    hints[id] = shows + 1
    return true
end

---@param id HintId
function Hints.End(id)
    local hints = BR.aceDB.global.hints
    if hints then
        hints[id] = nil
    end
end

BR.Hints = Hints
