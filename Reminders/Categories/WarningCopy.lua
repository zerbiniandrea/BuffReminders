local _, ns = ...
---@class BR
local BR = ns

-- The aura copy whose warning a scan of several members reports, and the first member
-- other than the player who holds a copy.

local LeadOf = BR.WarningLead.Of
local Plain = BR.Secret.Plain
local UnitIsUnit = UnitIsUnit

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

---@class WarningScan
---@field threshold number
---@field floor number
---@field share number
---@field found boolean
---@field endless boolean A copy never expires, so the scan has its answer
---@field targetEntry? RosterUnit
---@field bestRemaining? number
---@field bestLead? number
---@field nextSlack? number

-- Scans do not nest, so one state serves every scan.
---@type WarningScan
local scan = { threshold = 0, floor = 0, share = 0, found = false, endless = false }

---Start a scan of member copies.
---@param threshold number Input of WarningLead.Of
---@param floor number Input of WarningLead.Of
---@param share number Input of WarningLead.Of
local function BeginScan(threshold, floor, share)
    scan.threshold, scan.floor, scan.share = threshold, floor, share
    scan.found, scan.endless, scan.targetEntry = false, false, nil
    scan.bestRemaining, scan.bestLead, scan.nextSlack = nil, nil, nil
end

---Add the copy of a member to the scan.
---@param data RosterUnit
---@param remaining? number
---@param duration? number
---@return boolean endless true when the copy never expires. The caller then ends the scan.
local function AddCopy(data, remaining, duration)
    scan.found = true
    if not scan.targetEntry and not Plain(UnitIsUnit(data.unit, "player")) then
        scan.targetEntry = data
    end
    if not remaining then
        scan.endless = true
        return true
    end
    local lead = LeadOf(duration, scan.threshold, scan.floor, scan.share)
    if lead then
        scan.bestRemaining, scan.bestLead, scan.nextSlack =
            Pick(remaining, lead, scan.bestRemaining, scan.bestLead, scan.nextSlack)
    end
    return false
end

---@return boolean found
---@return number? bestRemaining Remaining time of the copy that Pick chose
---@return RosterUnit? targetEntry First member other than the player with a copy
---@return number? bestLead Lead of that copy
---@return number? nextSlack Seconds until the next copy enters its window
local function ScanResult()
    if scan.endless then
        return true, nil, scan.targetEntry
    end
    return scan.found, scan.bestRemaining, scan.targetEntry, scan.bestLead, scan.nextSlack
end

BR.WarningCopy = {
    Pick = Pick,
    BeginScan = BeginScan,
    AddCopy = AddCopy,
    ScanResult = ScanResult,
}
