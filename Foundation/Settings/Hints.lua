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

-- A hint about a new control reaches every account, not only a new one. For such a hint, no saved count
-- means no show.
---@type table<HintId, true>
local FOR_EVERY_ACCOUNT = { hold = true }

---Give the account every hint from the start.
function Hints.Start()
    BR.aceDB.global.hints = { move = 0, unlock = 0, scope = 0 }
end

---@param id HintId
---@return table<HintId, integer>? hints nil: an old account, which gets no such hint
local function Record(id)
    local global = BR.aceDB.global
    if FOR_EVERY_ACCOUNT[id] then
        global.hints = global.hints or {}
        global.hints[id] = global.hints[id] or 0
    end
    return global.hints
end

---Ask to show a hint, and count the show.
---@param id HintId
---@return boolean show false when the hint ended or reached its limit
function Hints.Take(id)
    local hints = Record(id)
    local shows = hints and hints[id]
    if not hints or not shows or shows >= MAX_SHOWS then
        return false
    end
    hints[id] = shows + 1
    return true
end

---@param id HintId
function Hints.End(id)
    local hints = Record(id)
    if hints then
        hints[id] = MAX_SHOWS
    end
end

BR.Hints = Hints
