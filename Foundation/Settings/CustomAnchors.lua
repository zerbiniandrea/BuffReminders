local _, ns = ...
---@class BR
local BR = ns

-- The frame names that the user adds to the anchor menus.

local CustomAnchors = {}

---@return string[]
function CustomAnchors.Names()
    return BR.profile.customAnchorFrames or {}
end

---Add a name that the list does not hold yet.
---@param name string
function CustomAnchors.Add(name)
    local names = CustomAnchors.Names()
    for _, other in ipairs(names) do
        if other == name then
            return
        end
    end
    names[#names + 1] = name
    BR.profile.customAnchorFrames = names
    BR.CallbackRegistry:TriggerEvent("CustomAnchorsChanged")
end

---@param index integer
function CustomAnchors.Remove(index)
    local names = CustomAnchors.Names()
    table.remove(names, index)
    if #names == 0 then
        BR.profile.customAnchorFrames = nil
    end
    BR.CallbackRegistry:TriggerEvent("CustomAnchorsChanged")
end

BR.CustomAnchors = CustomAnchors
