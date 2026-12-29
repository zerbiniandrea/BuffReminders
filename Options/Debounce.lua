local _, ns = ...
---@class BR
local BR = ns

local DELAY = 0.3

---Wrap a function so that a burst of calls runs it one time, a moment after the last call.
---@param fn fun()
---@return fun()
function BR.Options.Debounce(fn)
    local timer ---@type FunctionContainer?
    return function()
        if timer then
            timer:Cancel()
        end
        timer = C_Timer.NewTimer(DELAY, fn)
    end
end
