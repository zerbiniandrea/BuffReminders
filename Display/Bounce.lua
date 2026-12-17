local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BOUNCE
-- ============================================================================
-- The up and down hop of a reminder icon and of its sub-icons. The animation runs in the
-- engine, so no Lua runs while a target bounces.

local GetTime = GetTime

BR.Bounce = {}

local BOUNCE_KEY = "_brBounce"
local BOUNCE_HEIGHT = 8
local BOUNCE_HALF = 0.35
local BOUNCE_CYCLE = 2 * BOUNCE_HALF

---@param anim AnimationGroup
---@param offset number
---@param order number
local function AddHop(anim, offset, order)
    local hop = anim:CreateAnimation("Translation")
    hop:SetOffset(0, offset)
    hop:SetDuration(BOUNCE_HALF)
    hop:SetSmoothing("IN_OUT")
    hop:SetOrder(order)
end

---Start or stop the bounce of a frame or a region. Every start takes its phase from one clock,
---so all bouncing targets hop together. Safe to call on every render pass.
---@param target Frame|Region
---@param on boolean
function BR.Bounce.Set(target, on)
    local anim = target[BOUNCE_KEY]
    if not on then
        if anim and anim:IsPlaying() then
            anim:Stop()
        end
        return
    end
    if not anim then
        anim = target:CreateAnimationGroup()
        anim:SetLooping("REPEAT")
        AddHop(anim, BOUNCE_HEIGHT, 1)
        AddHop(anim, -BOUNCE_HEIGHT, 2)
        target[BOUNCE_KEY] = anim
    end
    if not anim:IsPlaying() then
        anim:Play(false, GetTime() % BOUNCE_CYCLE)
    end
end

---@param target Frame|Region
---@return boolean
function BR.Bounce.IsBouncing(target)
    local anim = target[BOUNCE_KEY]
    return anim ~= nil and anim:IsPlaying()
end
