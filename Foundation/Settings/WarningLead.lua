local _, ns = ...
---@class BR
local BR = ns

-- The warning lead of an aura: the seconds before its end when its warning starts.

local mfloor = math.floor

---A share of the full duration, at most the threshold. An aura of 5 minutes or less shows only when missing.
---The share rounds down to whole minutes (at least 1), so the first timer label that the icon shows matches the lead.
---An unknown duration (nil, 0, or secret) uses the threshold.
---@param duration? number Seconds
---@param thresholdMinutes number
---@param floorMinutes number Ignores the share cap, but stays a minute under the full duration
---@param sharePercent number
---@return number? lead Seconds. nil when the aura never warns
local function Of(duration, thresholdMinutes, floorMinutes, sharePercent)
    local threshold, floor, share = thresholdMinutes * 60, floorMinutes * 60, sharePercent / 100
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
