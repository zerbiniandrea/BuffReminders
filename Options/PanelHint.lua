local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- PANEL HINT
-- ============================================================================

---Attach the first-use hint of a control. It shows each time that the host shows, until the player
---clicks the control or closes the hint. The caller places the callout.
---@param host Frame The page or the pane that holds the control
---@param button Button
---@param id HintId
---@param config CalloutConfig
---@param when? fun(): boolean False while the control does not do what the hint says. nil: always true
---@return Frame callout
function BR.Options.AttachHint(host, button, id, config, when)
    local callout ---@type Frame
    local function EndHint()
        BR.Hints.End(id)
        callout:Hide()
    end
    config.onClose = EndHint
    callout = BR.Components.Callout(host, config)
    button:HookScript("OnClick", EndHint)
    host:HookScript("OnShow", function()
        local fits = not BR.GameContext.IsInCombat() and (not when or when())
        -- Take counts a show, so it runs last.
        callout:SetShown(fits and BR.Hints.Take(id))
    end)
    BR.Client.RegisterEvent(callout, "PLAYER_REGEN_DISABLED")
    callout:SetScript("OnEvent", callout.Hide)
    return callout
end
