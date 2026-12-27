local _, ns = ...
---@class BR
local BR = ns

-- The warning lead of an aura: the seconds before its end when its warning starts.

local mfloor = math.floor

---@class LeadRule
---@field threshold number Minutes
---@field floor number Minutes. Ignores the share cap, but stays a minute under the full duration
---@field share number Percent of the full duration

---A share of the full duration, at most the threshold. An aura of 5 minutes or less shows only when missing.
---The share rounds down to whole minutes (at least 1), so the first timer label that the icon shows matches the lead.
---An unknown duration (nil, 0, or secret) uses the threshold.
---@param duration? number Seconds
---@param rule LeadRule
---@return number? lead Seconds. nil when the aura never warns
local function Of(duration, rule)
    local threshold, floor, share = rule.threshold * 60, rule.floor * 60, rule.share / 100
    if not duration or duration <= 0 then
        return threshold > floor and threshold or floor
    end
    if duration <= 300 then
        return nil
    end
    local lead = mfloor(duration * share / 60) * 60
    if lead < 60 then
        lead = 60
    end
    if lead > threshold then
        lead = threshold
    end
    if floor > lead then
        lead = floor < duration - 60 and floor or duration - 60
    end
    return lead
end

BR.WarningLead = {
    Of = Of,
}
