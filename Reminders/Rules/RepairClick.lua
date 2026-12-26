local _, ns = ...
---@class BR
local BR = ns

-- The click of the repair reminder on both clients.

local Equipment = BR.GameContext.Equipment

local RepairClick = {}

---The macro that summons the vendor mount where it can be summoned, and uses the
---repair item everywhere else. The conditions exclude each other, so one click never
---spends both.
---@return string? macrotext nil when the player owns neither
function RepairClick.MacroText()
    local sources = Equipment.GetRepairSources()
    local mountName = sources.mountSpellID and BR.GetSpellName(sources.mountSpellID)
    local itemID = sources.itemID
    if mountName and itemID then
        -- Where the mount is blocked, the item takes the whole macro: an area
        -- can block mounts and still read as outdoors, and the conditional
        -- would send the click to a cast that fails.
        if Equipment.IsRepairMountUsable() then
            return "/use [indoors] item:" .. itemID .. "\n/cast [outdoors] " .. mountName
        end
        return "/use item:" .. itemID
    end
    if mountName then
        return "/cast " .. mountName
    end
    if itemID then
        return "/use item:" .. itemID
    end
    return nil
end

---The mount or the item that the macro uses where the player stands.
---@return TooltipSubjectKind? kind
---@return number? id
function RepairClick.Subject()
    local sources = Equipment.GetRepairSources()
    if sources.itemID and (IsIndoors() or not Equipment.IsRepairMountUsable()) then
        return "item", sources.itemID
    end
    if sources.mountSpellID then
        return "spell", sources.mountSpellID
    end
    return nil
end

BR.RepairClick = RepairClick
