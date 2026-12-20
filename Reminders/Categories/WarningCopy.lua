local _, ns = ...
---@class BR
local BR = ns

-- The aura copy whose warning a scan of several members reports.

---Fold one copy into the best copy of a scan. A copy in its window beats one outside
---it. Among copies in their window, the one that ends first wins. Among the others,
---the one that enters its window first wins. nextSlack is the earliest entry into a
---window, so a render can follow it.
---@param remaining number
---@param lead number
---@param bestRemaining? number
---@param bestLead? number
---@param nextSlack? number
---@return number bestRemaining
---@return number bestLead
---@return number? nextSlack
local function Pick(remaining, lead, bestRemaining, bestLead, nextSlack)
    local slack = remaining - lead
    if slack >= 0 and (not nextSlack or slack < nextSlack) then
        nextSlack = slack
    end
    if not bestRemaining or not bestLead then
        return remaining, lead, nextSlack
    end
    local inWindow = slack < 0
    local better
    if inWindow ~= (bestRemaining < bestLead) then
        better = inWindow
    elseif inWindow then
        better = remaining < bestRemaining
    else
        better = slack < bestRemaining - bestLead
    end
    if better then
        return remaining, lead, nextSlack
    end
    return bestRemaining, bestLead, nextSlack
end

BR.WarningCopy = {
    Pick = Pick,
}
