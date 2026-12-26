local _, ns = ...
---@class BR
local BR = ns
local L = BR.L

-- ============================================================================
-- SECURE BUTTONS & CLICK-TO-CAST OVERLAYS
-- Consumable action buttons, click-to-cast overlays, and the position sync for
-- both. Kept out of the display layer to isolate the code that combat lockdown
-- restricts.
-- ============================================================================

local wipe = wipe

local playerClass = BR.GameContext.PLAYER_CLASS
local GetCategorySettings = BR.Display.Internals.GetCategorySettings
local GroupOfFrame = BR.Display.GroupOfFrame
local ClassColor = BR.Classes.Color
local GetCategorySetting = BR.Config.GetCategorySetting

local ChatRequest = BR.ChatRequest
local REQUEST_LOCKOUT_SECONDS = 5

local GetTime = GetTime
local Plain = BR.Secret.Plain
local ClickActions = BR.ClickActions
local ClickTargets = BR.ClickTargets
local KeepsClickWhenCastOff = ClickActions.KeepsClickWhenCastOff
local IsCategoryClickable = BR.Config.IsCategoryClickable
local SubIcons = BR.SubIcons
local Pixels = BR.Pixels

-- ============================================================================
-- INFO TOOLTIPS
-- ============================================================================
-- Addon info about a cast: the last target of a targeted buff and the next pick.
-- The description tooltip setting never gates them. A theme with a native tooltip
-- uses GameTooltip, which that client skins.

local TARGET_TIP = BR.Theme.targetTooltip
local CHOICE_SPELL_FMT = L["Tooltip.ChoiceSpell"]

local SPELL_ESCAPE = BR.ColorCode(TARGET_TIP.spell)

---@class TargetTooltip : Frame, BackdropTemplate
---@field name FontString

local lastTargetTooltip
local nativeOwner

---@param anchor Frame
---@param name string Character name
---@param class? string English class token
---@param hint? string Gray text shown after the name, such as "(not in group)"
---@param lead? string Gray text shown before the name
---@param above? boolean Place the tooltip above the anchor
---@param spellID? number Spell shown after the name
local function ShowLastTargetTooltip(anchor, name, class, hint, lead, above, spellID)
    local c = class and ClassColor(class)
    local spellName = spellID and BR.GetSpellName(spellID)
    if TARGET_TIP.native then
        local line = (lead and (lead .. " ") or "") .. (c and ("|c" .. c.colorStr) or "|cffffffff") .. name .. "|r"
        if spellName then
            local icon = BR.Icons.GetBuffTexture(spellID)
            local spell = (icon and ("|T" .. icon .. ":0|t ") or "") .. SPELL_ESCAPE .. spellName .. "|r"
            line = line .. " " .. CHOICE_SPELL_FMT:format(spell)
        end
        if hint then
            line = line .. " " .. hint
        end
        GameTooltip:SetOwner(anchor, above and "ANCHOR_TOP" or "ANCHOR_BOTTOM")
        -- The line color paints the lead, the separator and the hint.
        local n = TARGET_TIP.note
        GameTooltip:AddLine(line, n[1], n[2], n[3])
        GameTooltip:Show()
        nativeOwner = anchor
        return
    end
    if spellName then
        hint = CHOICE_SPELL_FMT:format(spellName)
    end
    if not lastTargetTooltip then
        local tip = CreateFrame("Frame", nil, UIParent, "BackdropTemplate") --[[@as TargetTooltip]]
        tip:SetFrameStrata("TOOLTIP")
        BR.SetThemeBackdrop(tip, {
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        BR.SetThemeBackdropColors(tip, TARGET_TIP.bg, TARGET_TIP.edge)
        tip.name = tip:CreateFontString(nil, "OVERLAY")
        tip.name:SetPoint("CENTER", 0, 0)
        BR.RegisterScaledFrame(tip)
        lastTargetTooltip = tip
    end
    local tip = lastTargetTooltip
    BR.DisplayFonts.Apply(tip.name, 13)
    local r, g, b = 1, 1, 1
    if c then
        r, g, b = c.r, c.g, c.b
    end
    -- A color escape in the hint overrides SetTextColor for that part only.
    local text = hint and (name .. " |cff888888" .. hint .. "|r") or name
    tip.name:SetText(lead and ("|cff888888" .. lead .. "|r " .. text) or text)
    tip.name:SetTextColor(r, g, b)
    local textWidth, textHeight = BR.DisplayFonts.GetStringSize(tip.name)
    tip:SetSize(textWidth + 24, textHeight + 16)
    tip:ClearAllPoints()
    if above then
        tip:SetPoint("BOTTOM", anchor, "TOP", 0, 4)
    else
        tip:SetPoint("TOP", anchor, "BOTTOM", 0, -4)
    end
    tip:Show()
end

local function HideLastTargetTooltip()
    if lastTargetTooltip then
        lastTargetTooltip:Hide()
    end
    if nativeOwner and GameTooltip:IsOwned(nativeOwner) then
        GameTooltip:Hide()
    end
    nativeOwner = nil
end

---@class HoverTip
---@field owner Frame The hovered frame
---@field frame BuffFrame The buff frame that the tooltip describes
---@field show fun() Draws the tooltip from the current state
---@field ticker? FunctionContainer

---@type HoverTip?
local hoverTip

---@param owner Frame
local function HideHoverTip(owner)
    HideLastTargetTooltip()
    BR.Display.EndHoverTooltip(owner)
    BR.HideTooltipOf(owner)
end

local function ForgetHoverTip()
    local ticker = hoverTip and hoverTip.ticker
    if ticker then
        ticker:Cancel()
    end
    hoverTip = nil
end

---@param owner Frame The frame that the cursor left
local function EndHoverTip(owner)
    if hoverTip and hoverTip.owner == owner then
        ForgetHoverTip()
    end
    HideHoverTip(owner)
end

---Draw the tooltip of the current hover again. Safe to call in combat.
local function RefreshHoverTip()
    local tip = hoverTip
    if not tip or InCombatLockdown() then
        return
    end
    local owner = tip.owner
    -- A frame that hides under the cursor can send no OnLeave.
    if not (tip.frame:IsVisible() and owner:IsVisible() and owner:IsMouseOver()) then
        ClickTargets.ReleasePick(tip.frame.key)
        EndHoverTip(owner)
        return
    end
    HideHoverTip(owner)
    tip.show()
end

---Draw the tooltip of a hover. Pair every call with EndHoverTip on leave.
---@param owner Frame The hovered frame
---@param frame BuffFrame The buff frame that the tooltip describes
---@param show fun() Draws the tooltip from the current state
local function StartHoverTip(owner, frame, show)
    ForgetHoverTip()
    -- The range picks the member of a castOnMissing buff, and a change of range fires no event.
    local def = frame.buffDef
    local ticker = def and def.castOnMissing and C_Timer.NewTicker(1, RefreshHoverTip) or nil
    hoverTip = { owner = owner, frame = frame, show = show, ticker = ticker }
    show()
end

-- ============================================================================
-- CLICK-TO-CAST OVERLAY
-- ============================================================================

-- An empty `type<button>` resolves to no handler. A nil one can fall back to the bare `type`.
---@param kind SecureActionKind?
---@return string
local function TypeAttribute(kind)
    return kind and kind ~= "none" and kind or ""
end

-- The secure resolver reads `type<button>` for the mouse button that was clicked.
-- It does not reliably fall back to the bare `type`, so a click resolves to no
-- action unless every variant carries the type. This overwrites type2, so it
-- clears the right-click mode and the next SetRightClickMode re-applies.
---@param button SecureActionButton Secure button (click overlay or consumable action button)
---@param kind SecureActionKind
local function SetActionType(button, kind)
    button._br_action_type = kind
    local attr = TypeAttribute(kind)
    button:SetAttribute("type", attr)
    for i = 1, 5 do
        button:SetAttribute("type" .. i, attr)
    end
    button._br_rightClick = nil
    -- The right button stays on the overlay, because it opens the reminder menu.
    if kind == "none" then
        button:SetPassThroughButtons("LeftButton", "MiddleButton", "Button4", "Button5")
    else
        button:SetPassThroughButtons()
    end
end

-- On hover, the game highlights the unit of the `unit` attribute, so a cast with no
-- range gets no unit. Always write unit, because nil clears a unit that a previous
-- action left, and a stale unit retargets the cast.

---@param button SecureActionButton Secure button
---@param spell number|string|nil Spell ID or spell name
---@param unit string?
local function WriteSpellCast(button, spell, unit)
    button:SetAttribute("spell", spell)
    button:SetAttribute("unit", spell and unit and C_Spell.SpellHasRange(spell) and unit or nil)
end

---@param button SecureActionButton Secure button
---@param action BRSecureAction A spell action
local function WriteActionCast(button, action)
    WriteSpellCast(button, action.spellName or action.spellID, action.unit)
end

---@param button SecureActionButton Secure button
---@param itemID number
---@param unit string?
local function WriteItemUse(button, itemID, unit)
    button:SetAttribute("item", "item:" .. itemID)
    button:SetAttribute("unit", unit and C_Item.ItemHasRange(itemID) and unit or nil)
end

-- "menu" gives the right button no action, and PostClick opens the reminder menu.
-- "own" gives the button's own action to the right click.
-- Call it after SetActionType, which overwrites type2. Self-gated, so callers can
-- re-apply on every display cycle. Must run out of combat.
---@param button SecureActionButton
local function SetRightClickMode(button)
    local mode = BR.profile.defaults.rightClickMenu and "menu" or "own"
    if button._br_rightClick == mode then
        return
    end
    button._br_rightClick = mode
    button:SetAttribute("type2", TypeAttribute(mode == "own" and button._br_action_type or nil))
end

---Open the reminder menu on a right-click up event of a button in "menu" mode.
---@param button SecureActionButton The secure button
---@param mouseButton string
---@param down boolean
---@param frame BuffFrame? The buff frame of the button
---@return boolean handled true when the click belongs to the menu
local function HandleMenuClick(button, mouseButton, down, frame)
    if mouseButton ~= "RightButton" or button._br_rightClick ~= "menu" then
        return false
    end
    if not down and frame then
        BR.Display.OpenReminderMenu(frame)
    end
    return true
end

---Whether the click event ran the secure action. A button that listens to both events runs
---its action on one only: the down event, or the up event when key-down casting is off.
---@param button SecureActionButton
---@param down boolean
---@return boolean
local function IsActionEvent(button, down)
    return down == SecureActionButton_ShouldUseOnKeyDown(button)
end

-- ============================================================================
-- SECURE ACTIONS
-- ============================================================================
-- ApplyAction is the only place that writes secure attributes. A new attribute concern belongs in
-- ApplyAction, never at a call site.

---@class SecureActionButton: Button
---@field itemID? number
---@field _br_action? BRSecureAction
---@field _br_action_type? SecureActionKind
---@field _br_rightClick? "menu"|"own"
---@field _br_has_action? boolean
---@field _br_clickMacroFn? function
---@field _br_clickMacroSpellID? number
---@field _br_pickDef? RaidBuff
---@field _br_clickSpellFn? fun(): number?
---@field _br_chatRequestKey? string
---@field _br_chatRequestCooldownUntil? number

---@class CastButton: SecureActionButton
---@field _br_hostFrame BuffFrame
---@field _br_spellCleared? boolean
---@field _br_chatRequestCooldown? ArtCooldown

---@class ClickOverlay: CastButton
---@field highlight Texture
---@field _br_pet_hover_hooked? boolean
---@field _br_pet_hovering? boolean
---@field _br_pet_real_icon? number|string
---@field _br_left? number
---@field _br_bottom? number
---@field _br_width? number
---@field _br_height? number
---@field _br_driver_active? boolean The combat driver shows the overlay

---@param a BRSecureAction?
---@param b BRSecureAction?
---@return boolean
local function SameAction(a, b)
    return a ~= nil
        and b ~= nil
        and a.kind == b.kind
        and a.tag == b.tag
        and a.id == b.id
        and a.unit == b.unit
        and a.slot == b.slot
        and a.prefix == b.prefix
        and a.before == b.before
        and a.after == b.after
end

---Copy the scratch action into the button's own table, which SameAction reads on
---the next cycle.
---@param button SecureActionButton
---@param action BRSecureAction
local function StoreAction(button, action)
    local stored = button._br_action
    if stored then
        wipe(stored)
    else
        stored = { kind = action.kind, tag = action.tag }
        button._br_action = stored
    end
    for key, value in pairs(action) do
        stored[key] = value
    end
end

---@return SubIconReveal
local function RowRevealMode()
    return BR.profile.defaults.subIconReveal
end

---@param frame BuffFrame The buff frame
---@return boolean
local function HasRow(frame)
    local category = frame.buffCategory
    return frame._br_rowItems ~= nil
        or (ClickTargets.RowOf(frame.buffDef) ~= nil and category ~= nil and BR.Config.CanOpenRow(category))
end

---@type BRSecureAction
local NO_ACTION = { kind = "none", tag = "none", id = true }

---Wire an action onto a secure button. UpdateActionButtons resolves every shown frame on
---every display cycle, but the action rarely changes, so SameAction gates the
---attribute writes. The right-click write stays outside that gate, because the
---right-click option can change while the action does not.
---@param button SecureActionButton Secure button (click overlay or consumable action button)
---@param action BRSecureAction
local function ApplyAction(button, action)
    button._br_has_action = true
    button.itemID = action.itemID
    button._br_clickMacroFn = action.macroFn
    button._br_clickMacroSpellID = action.macroSpellID
    button._br_pickDef = action.pickDef
    button._br_clickSpellFn = action.spellFn
    button._br_chatRequestKey = action.chatKey
    if not action.chatKey then
        button._br_chatRequestCooldownUntil = nil
    end
    if not SameAction(button._br_action, action) then
        SetActionType(button, action.kind)
        if action.kind == "item" then
            WriteItemUse(button, action.itemID, action.unit)
        elseif action.kind == "spell" then
            WriteActionCast(button, action)
        else
            button:SetAttribute("unit", nil)
            if action.kind == "macro" then
                button:SetAttribute("macrotext", ClickActions.MacroText(action))
            end
        end
        StoreAction(button, action)
    end
    SetRightClickMode(button)
end

-- Buff frames that own a secure child. Most frames never get one, so the sync
-- and hide-all paths iterate this set instead of every frame.
-- Weak keys are only a backstop: an overlay's script closures pin its frame, so
-- removal paths call UnregisterSecureHost. A custom buff deleted in combat stays
-- registered on purpose, so the next sync hides its orphaned overlay.
---@type table<BuffFrame, true>
local secureHostFrames = setmetatable({}, { __mode = "k" })

---The overlays sit on UIParent, so they follow a host only through a sync. A host can
---show or hide with no render, for example through a parent, so its visibility syncs.
---@param host BuffFrame
local function SyncOnVisibilityChange(host)
    if host._br_visibility_hooked then
        return
    end
    host._br_visibility_hooked = true
    host:HookScript("OnShow", function()
        if not InCombatLockdown() then
            BR.SecureButtons.ScheduleSecureSync("hostShown")
        end
    end)
    host:HookScript("OnHide", function()
        if not InCombatLockdown() then
            BR.SecureButtons.ScheduleSecureSync("hostHidden")
        end
    end)
end

---An extra frame registers its main frame, which is what SyncSecureButtons iterates.
---@param frame BuffFrame The frame a secure child was created for
local function RegisterSecureHost(frame)
    secureHostFrames[frame.isExtraFrame and frame.mainFrame or frame] = true
    SyncOnVisibilityChange(frame)
end

---@param frame BuffFrame
local function UnregisterSecureHost(frame)
    secureHostFrames[frame] = nil
end

---@param fn fun(frame: BuffFrame)
local function EachHostFrame(fn)
    for frame in pairs(secureHostFrames) do
        fn(frame)
    end
end

local ICON_HOVER_ATLAS = "UI-HUD-ActionBar-IconFrame-Mouseover"

---Match the hover highlight of a click overlay to the icon style. The Blizzard
---style gets the action-button hover art over its frame art. The flat style, or
---a missing atlas, keeps the square highlight.
local function StyleOverlayHighlight(overlay)
    local highlight = overlay.highlight
    local IconStyle = BR.IconStyle
    if IconStyle.UsesBlizzardArt() and BR.HasThemeAtlas(ICON_HOVER_ATLAS) then
        if not highlight._br_actionArt then
            highlight:ClearAllPoints()
            highlight:SetPoint("TOPLEFT", 0, 0)
            -- SetAtlas keeps an earlier SetTexCoord crop.
            highlight:SetTexCoord(0, 1, 0, 1)
            highlight:SetAtlas(ICON_HOVER_ATLAS)
            highlight:SetBlendMode("BLEND")
            highlight._br_actionArt = true
        end
        local width, height = overlay:GetSize()
        highlight:SetSize(width, height)
    elseif highlight._br_actionArt then
        highlight:ClearAllPoints()
        highlight:SetAllPoints()
        highlight:SetBlendMode("BLEND")
        highlight:SetColorTexture(1, 1, 1, 0.2)
        highlight:SetTexCoord(BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET, BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET)
        highlight._br_actionArt = false
    end
end

-- ============================================================================
-- CHOICE PICK AND CHOICE ROW
-- ============================================================================
-- A subChoices reminder names its next cast and its person on hover. The click and
-- the choice row act on that person while the pick stays valid.

local NEXT_LEAD = L["Tooltip.Next"]

-- Frames whose row is open in "hover" mode.
---@type table<BuffFrame, true>
local openRows = setmetatable({}, { __mode = "k" })

---Shown above the anchor, because the choice row can open below it.
---@param anchor Frame
---@param unit string
---@param spellID number
---@param lead? string
local function ShowPickTooltip(anchor, unit, spellID, lead)
    local _, class = UnitClass(unit)
    local name = Plain(UnitName(unit)) or unit
    ShowLastTargetTooltip(anchor, name, Plain(class), nil, lead, true, spellID)
end

---Show the pick of a subChoices buff. Out of combat only.
---@param overlay ClickOverlay
---@param frame BuffFrame The buff frame
---@return boolean shown false when the click casts nothing
local function ShowNextPick(overlay, frame)
    local entry = BR.Reminders.entries[frame.key]
    if InCombatLockdown() or (entry and entry.noClick) then
        return false
    end
    local def = frame.buffDef
    if not def then
        return false
    end
    local spellID, unit = ClickTargets.CurrentPick(def)
    if not spellID or not unit then
        return false
    end
    if unit ~= "player" then
        ShowPickTooltip(overlay, unit, spellID, NEXT_LEAD)
        return true
    end
    -- A self pick names no person, so only the description tooltip shows it.
    local pickItem = ClickTargets.RowOf(def).pickItem
    local itemID = pickItem and pickItem(def)
    BR.SecureButtons.ShowDescriptionTooltip(overlay, frame, itemID and { itemID = itemID } or { spellID = spellID })
    return true
end

local SetRowCover = BR.TextAnchors.SetRowCover

---@param frame BuffFrame The buff frame
local function FinishCloseRow(frame)
    SetRowCover(frame, false)
    BR.SecureButtons.ScheduleSecureSync("rowClose")
end

---Close the row. The secure sync does not run in combat, so the covered texts
---come back here.
---@param frame BuffFrame The buff frame
---@param instant? boolean Skip the fade-out
local function CloseRow(frame, instant)
    openRows[frame] = nil
    local fading = false
    if not instant and not InCombatLockdown() and RowRevealMode() == "hover" then
        for _, btn in ipairs(frame.actionButtons or {}) do
            if btn:IsVisible() then
                btn._br_fadeIn:Stop()
                -- A fading button must not cast.
                btn:EnableMouse(false)
                btn._br_fadeOut:Play()
                fading = true
            end
        end
    end
    if not fading then
        FinishCloseRow(frame)
        return
    end
    C_Timer.After(SubIcons.FADE_OUT_DURATION, function()
        if not openRows[frame] then
            FinishCloseRow(frame)
        end
    end)
end

---@param frame BuffFrame The buff frame
local function EndRow(frame)
    ClickTargets.ReleasePick(frame.key)
    -- An "always" row never closes, and a close shows the covered texts for one frame.
    if RowRevealMode() == "hover" then
        CloseRow(frame)
    end
end

local HOVER_GRACE = 0.3

---@type BuffFrame? The icon whose row select mode keeps open
local selectedFrame

---Release the pick and close the row when the cursor leaves both the icon and its
---row. The delay covers the gap between them.
---@param frame BuffFrame The buff frame
local function EndHoverSoon(frame)
    C_Timer.After(HOVER_GRACE, function()
        if frame == selectedFrame then
            return
        end
        -- IsMouseOver ignores the mouse state, so it also covers an icon with no overlay.
        if frame:IsVisible() and frame:IsMouseOver() then
            return
        end
        local overlay = frame.clickOverlay
        if overlay and overlay:IsVisible() and overlay:IsMouseOver() then
            return
        end
        for _, btn in ipairs(frame.actionButtons or {}) do
            if btn:IsVisible() and btn:IsMouseOver() then
                -- A button with the mouse off gets no OnLeave to end the hover.
                if not btn:IsMouseEnabled() then
                    EndHoverSoon(frame)
                end
                return
            end
        end
        EndRow(frame)
    end)
end

---In "hover" mode, show the row while the cursor is on the icon or the row.
---@param frame BuffFrame The buff frame
local function OpenRow(frame)
    if InCombatLockdown() or RowRevealMode() ~= "hover" or openRows[frame] then
        return
    end
    openRows[frame] = true
    -- The fill gives the mouse back to the buttons that a fade-out took it from.
    if frame._br_rowItems then
        frame._br_rowDirty = true
    end
    -- A faded button can stay on its driver until the sync parks it: undo the fade.
    -- The sync takes the mouse back.
    for _, btn in ipairs(frame.actionButtons or {}) do
        btn._br_fadeOut:Stop()
        btn:SetAlpha(btn._br_alpha)
    end
    BR.SecureButtons.ScheduleSecureSync("rowOpen")
end

---Hold the pick and open the row while the player is on the icon.
---@param frame BuffFrame The buff frame
local function BeginRow(frame)
    if HasRow(frame) then
        ClickTargets.HoldPick(frame.key)
        OpenRow(frame)
    end
end

---Draw the swipe of the chat-request lockout over a click overlay.
---@param overlay CastButton
---@param frame BuffFrame The buff frame of the overlay
local function ShowRequestLockout(overlay, frame)
    if not overlay._br_chatRequestCooldown then
        local cd = CreateFrame("Cooldown", nil, overlay, "CooldownFrameTemplate") --[[@as ArtCooldown]]
        cd:SetDrawBling(false)
        cd:SetHideCountdownNumbers(true)
        cd.noCooldownCount = true
        overlay._br_chatRequestCooldown = cd
    end
    BR.IconStyle.AnchorCooldown(overlay._br_chatRequestCooldown, overlay, frame)
    overlay._br_chatRequestCooldown:SetCooldown(GetTime(), REQUEST_LOCKOUT_SECONDS)
end

---Draw the hover tooltip of a click overlay from the current state.
---@param overlay ClickOverlay
---@param frame BuffFrame The buff frame of the overlay
local function ShowOverlayTooltip(overlay, frame)
    if
        frame.buffDef
        and frame.buffDef.subChoices
        and IsCategoryClickable(frame.buffCategory)
        and ShowNextPick(overlay, frame)
    then
        return
    end
    -- The tooltip names the unit that the click casts on. Only the caster class
    -- casts, and a self cast names nobody unless the user pinned it.
    local def = frame.buffDef
    local pickDef = overlay._br_pickDef
    local name, class, hint
    if def and ClickTargets.PicksMember(def, frame.buffCategory) and not (def.class and def.class ~= playerClass) then
        local pinned = def.pinnedTarget and BR.profile.defaults[def.pinnedTarget]
        local unit, blocked = ClickTargets.GetTarget(def, frame.buffCategory)
        if blocked then
            name, hint = pinned, L["Tooltip.PinNotInGroup"]
        elseif overlay._br_action_type ~= "none" and unit and (pinned or Plain(UnitIsUnit(unit, "player")) ~= true) then
            local _, unitClass = UnitClass(unit)
            name, class, hint = Plain(GetUnitName(unit, true)), Plain(unitClass), def.targetHint
        end
    elseif pickDef and overlay._br_action_type ~= "none" then
        local stored = overlay._br_action
        local _, unit, blocked, group = ClickTargets.PickDefCast(pickDef, stored and stored.spellID)
        if blocked then
            name = L["Tooltip.NoneInRange"]
        elseif unit and (group or Plain(UnitIsUnit(unit, "player")) ~= true) then
            -- In a raid, a group rank names its target also when it is the player, so the subgroup shows.
            local _, unitClass = UnitClass(unit)
            name, class = Plain(GetUnitName(unit, true)), Plain(unitClass)
            hint = group and L["Tooltip.Subgroup"]:format(group)
        end
    end
    -- The anchor is the overlay: the cursor is over the overlay, not over the
    -- buff frame below it.
    if name then
        local function showTargetInfo()
            ShowLastTargetTooltip(overlay, name, class, hint)
        end
        -- The target joins the description as a line. While the tooltip key is
        -- up, and where the description is off, the target info shows alone.
        local shown = BR.SecureButtons.ShowDescriptionTooltip(overlay, frame, {
            addLines = function(tooltip)
                -- The description owns GameTooltip by now, so only the own frame hides.
                if lastTargetTooltip then
                    lastTargetTooltip:Hide()
                end
                local c = class and ClassColor(class)
                local text = hint and (name .. " |cff888888" .. hint .. "|r") or name
                tooltip:AddLine(" ")
                tooltip:AddLine(L["Tooltip.TargetLine"]:format(text), c and c.r or 1, c and c.g or 1, c and c.b or 1)
            end,
            fallback = showTargetInfo,
        })
        if not shown then
            showTargetInfo()
        end
        return
    end
    BR.SecureButtons.ShowDescriptionTooltip(overlay, frame)
end

---Hide an overlay until the next sync places it. A plain Hide() does not hold: the
---combat driver shows the overlay again out of combat, with its mouse still off.
---Out of combat only.
---@param overlay ClickOverlay
local function ParkOverlay(overlay)
    overlay:EnableMouse(false)
    if overlay._br_driver_active == false then
        return
    end
    RegisterStateDriver(overlay, "visibility", "hide")
    overlay._br_driver_active = false
    overlay._br_left = nil
end

---@param delay number Seconds
local function RefreshAfterClick(delay)
    C_Timer.After(delay, function()
        if not InCombatLockdown() then
            BR.GameContext.Invalidate("item")
            BR.GameContext.Invalidate("consumables")
            BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
        end
    end)
end

-- Never write macrotext for a chat-request overlay here. The secure dispatcher
-- can read the attribute snapshot before the write propagates, which sends a
-- stale channel prefix. RefreshChatRequestMacros rewires those overlays instead.
---@param self CastButton
---@param button string
local function PrepareCast(self, button)
    local frame = self._br_hostFrame
    if button == "RightButton" and self._br_rightClick == "menu" then
        return
    end
    -- A spell action with no spell casts nothing. PostClick writes the spell back.
    local entry = BR.Reminders.entries[frame.key]
    if entry and entry.noClick and self._br_action_type == "spell" and not InCombatLockdown() then
        self:SetAttribute("spell", nil)
        self._br_spellCleared = true
        return
    end
    if self._br_clickMacroFn then
        local noClick = entry and entry.noClick
        self:SetAttribute("macrotext", noClick and "" or self._br_clickMacroFn(self._br_clickMacroSpellID))
    end
    local pickDef = self._br_pickDef
    if pickDef and not InCombatLockdown() then
        -- With no pick, the click casts nothing, and PostClick writes the spell back.
        local castID, castUnit = ClickTargets.PickDefCast(pickDef, self._br_action.spellID)
        WriteSpellCast(self, castID, castUnit or "player")
        self._br_spellCleared = castID == nil or nil
    end
    local spellFn = self._br_clickSpellFn
    if spellFn and not InCombatLockdown() then
        self:SetAttribute("spell", spellFn())
    end
end

---Whether a chat request went out a moment ago, so that the next one must wait.
---@param overlay CastButton
---@return boolean
local function IsRequestLocked(overlay)
    local lockedUntil = overlay._br_chatRequestCooldownUntil
    return lockedUntil ~= nil and lockedUntil > GetTime()
end

---@param self CastButton
---@param button string
---@param down boolean
local function FinishCast(self, button, down)
    local frame = self._br_hostFrame
    if self._br_spellCleared then
        self._br_spellCleared = nil
        if not InCombatLockdown() then
            WriteActionCast(self, self._br_action)
        end
    end
    if HandleMenuClick(self, button, down, frame) then
        return
    end
    -- The down event can carry the cast, so the up event drops the pick. The
    -- refresh after the cast fills the row for the next pick.
    if not down then
        ClickTargets.ForgetPick(frame.key)
    end
    -- XXX: A chat lockout on the other event blocks the send.
    if self._br_action_type == "none" or not IsActionEvent(self, down) then
        return
    end
    if self._br_chatRequestKey then
        -- The "cast next" button shares the lockout of the overlay.
        local overlay = frame.clickOverlay or self
        overlay._br_chatRequestCooldownUntil = GetTime() + REQUEST_LOCKOUT_SECONDS
        overlay:EnableMouse(false)
        ShowRequestLockout(overlay, frame)
        C_Timer.After(REQUEST_LOCKOUT_SECONDS, function()
            -- A cleared flag makes a stale fire after a role change do nothing.
            -- EnableMouse is protected during lockdown. The post-combat button
            -- update restores the mouse.
            if overlay._br_chatRequestKey then
                overlay._br_chatRequestCooldownUntil = nil
                if not InCombatLockdown() then
                    overlay:EnableMouse(true)
                    BR.SecureButtons.ScheduleSecureSync("castNext")
                end
            end
        end)
        return
    end
    BR.ConsumableMemory.RememberChoice(self.itemID, frame)
    RefreshAfterClick(0.3)
    -- Second refresh for spells with a cast time, such as rogue poisons.
    if self._br_clickMacroFn then
        RefreshAfterClick(2)
    end
end

-- The overlay is parented to UIParent with NO anchor to the buff frame hierarchy:
-- a layout dependency on that hierarchy makes the hierarchy protected.
-- SyncSecureButtons positions it after each layout pass.
---@param frame BuffFrame The parent buff frame
---@return ClickOverlay
local function CreateClickOverlay(frame)
    RegisterSecureHost(frame)
    local overlay = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate") --[[@as ClickOverlay]]
    overlay:RegisterForClicks("AnyDown", "AnyUp")
    overlay:Hide()
    ParkOverlay(overlay)
    overlay._br_hostFrame = frame
    -- IsVisible(), not IsShown(): the frame's own shown state can be true while
    -- its parent container is hidden.
    overlay:SetScript("OnShow", function(self)
        if not frame:IsVisible() then
            self:Hide()
        end
    end)
    overlay:SetScript("PreClick", PrepareCast)
    overlay:SetScript("PostClick", FinishCast)
    overlay.highlight = overlay:CreateTexture(nil, "HIGHLIGHT")
    overlay.highlight:SetAllPoints()
    overlay.highlight:SetTexCoord(BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET, BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET)
    overlay.highlight:SetColorTexture(1, 1, 1, 0.2)
    overlay:HookScript("OnEnter", StyleOverlayHighlight)
    overlay:HookScript("OnEnter", function()
        BeginRow(frame)
        StartHoverTip(overlay, frame, function()
            ShowOverlayTooltip(overlay, frame)
        end)
    end)
    overlay:HookScript("OnLeave", function()
        if HasRow(frame) then
            EndHoverSoon(frame)
        end
        EndHoverTip(overlay)
    end)
    frame.clickOverlay = overlay
    return overlay
end

-- ============================================================================
-- PET SPEC ICON HOVER
-- ============================================================================
-- On hover, a pet frame shows its spec ability icon. Each overlay is hooked once.
-- The event handler reads the spec icon from the buff frame, so it stays current
-- across display updates.

---@param overlay ClickOverlay
---@param frame BuffFrame The buff frame whose icon to swap
local function HookPetSpecIconHover(overlay, frame)
    if overlay._br_pet_hover_hooked then
        return
    end
    overlay._br_pet_hover_hooked = true
    overlay:HookScript("OnEnter", function()
        if not BR.profile.defaults.petSpecIconOnHover then
            return
        end
        local specIcon = frame._br_pet_action and frame._br_pet_action.petSpecIcon
        if specIcon then
            overlay._br_pet_hovering = true
            overlay._br_pet_real_icon = frame.icon:GetTexture()
            frame.icon:SetTexture(specIcon)
        end
    end)
    overlay:HookScript("OnLeave", function()
        overlay._br_pet_hovering = nil
        local realIcon = overlay._br_pet_real_icon
        if realIcon then
            frame.icon:SetTexture(realIcon)
            overlay._br_pet_real_icon = nil
        end
    end)
end

--- Call after a display update: it saves the icon the update applied, then puts the
--- spec icon back if the cursor is still on the overlay.
---@param frame BuffFrame The buff frame to check
local function ReapplyPetSpecIconIfHovered(frame)
    local overlay = frame.clickOverlay
    if not overlay or not overlay._br_pet_hovering then
        return
    end
    local specIcon = frame._br_pet_action and frame._br_pet_action.petSpecIcon
    if specIcon and BR.profile.defaults.petSpecIconOnHover then
        overlay._br_pet_real_icon = frame.icon:GetTexture()
        frame.icon:SetTexture(specIcon)
    end
end

-- ============================================================================
-- CONSUMABLE ACTION BUTTONS
-- ============================================================================

---@param owner SubIconButton An item row button
local function ShowItemRowTooltip(owner)
    local frame = owner._br_buff_frame
    if not frame then
        return
    end
    if owner.itemID then
        BR.SecureButtons.ShowDescriptionTooltip(owner, frame, { itemID = owner.itemID })
    elseif owner._br_petSpellID then
        BR.SecureButtons.ShowDescriptionTooltip(owner, frame, { spellID = owner._br_petSpellID })
    end
end

---@return SubIconButton btn The created button
local function CreateActionButton()
    local btn = SubIcons.CreateButton()
    -- The refresh runs shortly after the click so the consumed buff disappears fast.
    btn:SetScript("PostClick", function(self, button, down)
        if
            HandleMenuClick(self, button, down, self._br_buff_frame)
            or not self.itemID
            or not IsActionEvent(self, down)
        then
            return
        end
        BR.ConsumableMemory.RememberChoice(self.itemID, self._br_buff_frame)
        RefreshAfterClick(0.3)
    end)
    btn:SetScript("OnEnter", ShowItemRowTooltip)
    btn:SetScript("OnLeave", function(self)
        BR.Display.EndHoverTooltip(self)
        GameTooltip:Hide()
        EndHoverSoon(self._br_buff_frame)
    end)

    return btn
end

---@alias RowEntry BagItem|PetAction
---@alias RowKind "item"|"pet"

---Set the item row of a buff frame to actionItems[startIndex..]: the bag items of a
---consumable or the summons of a pet. If no entry is at or after startIndex, the row
---clears. SyncSecureButtons builds and positions the buttons.
---@param frame BuffFrame The buff frame
---@param actionItems RowEntry[]|false|nil
---@param startIndex? number First index in actionItems to show (default 1)
---@param kind? RowKind Required with actionItems
local function SetItemRow(frame, actionItems, startIndex, kind)
    startIndex = startIndex or 1
    if actionItems and #actionItems >= startIndex then
        frame._br_rowItems = actionItems
        frame._br_rowKind = kind
        frame._br_rowStart = startIndex
        frame._br_rowDirty = true
        RegisterSecureHost(frame)
        return
    end
    frame._br_rowItems = nil
    openRows[frame] = nil
    SetRowCover(frame, false)
    if not frame.actionButtons then
        return
    end
    local inCombat = InCombatLockdown()
    for _, btn in ipairs(frame.actionButtons) do
        -- A plain field: the next sync parks the button.
        btn._br_visible = false
        if not inCombat then
            btn:Hide()
        end
    end
end

---Fill the item row buttons from the items that SetItemRow stored. Out of combat only.
---@param frame BuffFrame The buff frame
local function FillItemRow(frame)
    local items, start = frame._br_rowItems, frame._br_rowStart
    if not (items and start) then
        return
    end
    local buttons = frame.actionButtons
    if not buttons then
        buttons = {}
        frame.actionButtons = buttons
    end
    local clickable = IsCategoryClickable(frame.buffCategory)
    local showHighlight = clickable and GetCategorySetting(frame.buffCategory, "clickableHighlight")
    local def = frame.buffDef
    frame._br_rowDirty = nil
    local count = 0
    for i = start, #items do
        count = count + 1
        local item = items[i]
        local btn = buttons[count]
        if not btn then
            btn = CreateActionButton()
            btn._br_buff_frame = frame
            buttons[count] = btn
        end

        btn.icon:SetTexture(item.icon or 134400)
        if frame._br_rowKind == "pet" then
            ---@cast item PetAction
            ApplyAction(btn, ClickActions.PetSummonAction(item))
            btn._br_petSpellID = item.spellID
            btn._br_item = nil
        elseif def then
            ApplyAction(btn, ClickActions.ConsumableItemAction(item, def))
            btn._br_petSpellID = nil
            btn._br_item = item
        end

        btn:EnableMouse(clickable)
        btn.highlight:SetShown(showHighlight)
        btn._br_needs_sync = true
    end
    frame._br_rowCount = count
    for i = count + 1, #buttons do
        buttons[i]._br_visible = false
        buttons[i]:Hide()
    end
end

---Fill the item row if its items or settings changed, then show or hide it. Out of combat only.
---@param frame BuffFrame The buff frame
---@param shown boolean The row is open
local function ShowItemRow(frame, shown)
    if frame._br_rowDirty then
        FillItemRow(frame)
    end
    local count = shown and frame._br_rowCount or 0
    for i, btn in ipairs(frame.actionButtons) do
        btn._br_visible = i <= count
    end
    SetRowCover(frame, count > 0)
end

---A click-through hover area over an icon whose item row has no overlay to open it.
---@param frame BuffFrame The buff frame
---@param on boolean
local function SetHoverCatcher(frame, on)
    local catcher = frame._br_hoverCatcher
    if not on then
        if catcher then
            catcher:Hide()
        end
        return
    end
    if not catcher then
        catcher = CreateFrame("Frame", nil, frame)
        catcher:SetAllPoints()
        -- The catcher covers the icon, so it passes the hover on to the icon scripts.
        catcher:SetScript("OnEnter", function()
            OpenRow(frame)
            local onEnter = frame:GetScript("OnEnter")
            if onEnter then
                onEnter(frame)
            end
        end)
        catcher:SetScript("OnLeave", function()
            EndHoverSoon(frame)
            local onLeave = frame:GetScript("OnLeave")
            if onLeave then
                onLeave(frame)
            end
        end)
        -- After the scripts, because an OnEnter script turns the whole mouse on.
        -- Motion only, so a click reaches the world.
        catcher:SetMouseClickEnabled(false)
        catcher:SetMouseMotionEnabled(true)
        frame._br_hoverCatcher = catcher
    end
    catcher:Show()
end

---A consumable action button that casts one choice of a choice row, or uses the
---item of an item choice.
---@param frame BuffFrame The buff frame
---@return SubIconButton btn
local function CreateChoiceButton(frame)
    local btn = CreateActionButton()
    btn._br_buff_frame = frame
    btn._br_choice = true
    btn:SetScript("PreClick", function(self, button)
        local def = frame.buffDef
        local choice = self._br_subChoice
        if
            InCombatLockdown()
            or not def
            or not choice
            or choice.itemID
            or (button == "RightButton" and self._br_rightClick == "menu")
        then
            return
        end
        local unit = ClickTargets.ChoiceUnit(def) or "player"
        local castID = ClickTargets.ChoiceCast(choice, unit)
        WriteSpellCast(self, castID, unit)
    end)
    btn:SetScript("PostClick", function(self, button, down)
        HandleMenuClick(self, button, down, frame)
    end)
    local function showTip()
        if InCombatLockdown() then
            return
        end
        local itemID = btn.itemID
        if itemID then
            BR.SecureButtons.ShowDescriptionTooltip(btn, frame, { itemID = itemID })
            return
        end
        local def = frame.buffDef
        local choice = btn._br_subChoice
        if not def or not choice or choice.itemID then
            return
        end
        local pickSpellID, pickUnit = ClickTargets.CurrentPick(def)
        if not pickSpellID or not pickUnit then
            return
        end
        local unit = ClickTargets.ChoiceUnit(def)
        local castID = unit and ClickTargets.ChoiceCast(choice, unit)
        if unit and castID then
            ShowPickTooltip(btn, unit, castID)
        end
    end
    btn._br_showTip = showTip
    btn:SetScript("OnEnter", function()
        ClickTargets.HoldPick(frame.key)
        StartHoverTip(btn, frame, showTip)
    end)
    btn:SetScript("OnLeave", function()
        EndHoverTip(btn)
        EndHoverSoon(frame)
    end)
    return btn
end

---Fill the choice row of a buff frame with the other choices for the
---person of the main icon. SyncSecureButtons positions the row. Out of combat only.
---@param frame BuffFrame The buff frame
---@param active boolean The click overlay shows
---@param shown boolean The row is open
local function UpdateChoiceRow(frame, active, shown)
    local buttons = frame.actionButtons
    local others, unit
    local def = frame.buffDef
    if active and def then
        local spellID, pickUnit = ClickTargets.CurrentPick(def)
        others = spellID and pickUnit and ClickTargets.RowOf(def).others(def, pickUnit, spellID)
        unit = others and ClickTargets.ChoiceUnit(def)
    end
    local valid, count = 0, 0
    if others and unit then
        local showHighlight = GetCategorySetting(frame.buffCategory, "clickableHighlight")
        for _, choice in ipairs(others) do
            local itemID = choice.itemID
            local castID = ClickTargets.ChoiceCast(choice, unit)
            local usable = itemID ~= nil or castID ~= nil
            if usable then
                valid = valid + 1
            end
            if shown and usable then
                if not buttons then
                    buttons = {}
                    frame.actionButtons = buttons
                end
                count = count + 1
                local btn = buttons[count]
                if not btn then
                    btn = CreateChoiceButton(frame)
                    buttons[count] = btn
                end
                btn._br_subChoice = choice
                local action = btn._br_action
                if itemID then
                    local slot = choice.slot
                    if not action or action.itemID ~= itemID or action.slot ~= slot then
                        btn.icon:SetTexture(C_Item.GetItemIconByID(itemID) or 134400)
                        ApplyAction(btn, ClickActions.ItemAction(itemID, slot))
                    end
                elseif castID and (not action or action.spellID ~= castID or action.unit ~= unit) then
                    btn.icon:SetTexture(BR.Icons.GetBuffTexture(castID))
                    ApplyAction(btn, ClickActions.SpellAction(castID, unit))
                end
                -- ApplyAction runs only when the choice changes, and the setting can change alone.
                SetRightClickMode(btn)
                btn.highlight:SetShown(showHighlight)
                btn:EnableMouse(true)
                btn._br_visible = true
            end
        end
    end
    frame._br_rowHasChoices = valid > 0
    if buttons then
        for i = count + 1, #buttons do
            buttons[i]._br_visible = false
        end
    end
    SetRowCover(frame, count > 0)
end

---Do what a hover does, for a player with no mouse: open the row, and show the tooltip.
---@param frame BuffFrame
---@param region BuffFrame|SubIconButton The icon, or a button of its row
local function BeginSelect(frame, region)
    selectedFrame = frame
    BeginRow(frame)
    if region == frame then
        if frame.clickOverlay then
            ShowOverlayTooltip(frame.clickOverlay, frame)
        end
    else
        ---@cast region SubIconButton
        local showTip = region._br_showTip
        if showTip then
            showTip()
        else
            ShowItemRowTooltip(region)
        end
    end
end

---@param frame BuffFrame
---@param region BuffFrame|SubIconButton
---@param keepRow boolean The selection stays on the icon or its row
local function EndSelect(frame, region, keepRow)
    selectedFrame = nil
    HideHoverTip(region == frame and frame.clickOverlay or region)
    if not keepRow and HasRow(frame) then
        EndRow(frame)
    end
end

---Whether the row of the icon holds an alternative that a click can use. The row can be closed.
---@param frame BuffFrame
---@return boolean
local function HasRowChoice(frame)
    return (frame._br_rowItems ~= nil or frame._br_rowHasChoices == true) and IsCategoryClickable(frame.buffCategory)
end

---The alternatives of the icon that a click can use and that show now.
---@param frame BuffFrame
---@return SubIconButton[]
local function OpenChoices(frame)
    local choices = {}
    for _, btn in ipairs(HasRowChoice(frame) and frame.actionButtons or {}) do
        if btn._br_visible and btn:IsShown() and btn._br_action then
            choices[#choices + 1] = btn
        end
    end
    return choices
end

---The action that a click on the icon runs now.
---@param frame BuffFrame
---@return BRSecureAction? action nil when a click casts nothing
local function LiveAction(frame)
    local overlay = frame.clickOverlay
    local action = overlay and overlay:IsShown() and overlay._br_has_action and overlay._br_action or nil
    if action and action.kind == "none" then
        return nil
    end
    return action
end

local function CloseAllRows()
    for frame in pairs(openRows) do
        CloseRow(frame, true)
    end
end

-- ============================================================================
-- SECURE FRAME SYNC
-- ============================================================================

-- A mover drag calls this. Without it, sub-icons stay at the old position.
---@param groupId string
local function HideSecureFramesForGroup(groupId)
    if InCombatLockdown() then
        return
    end
    for frame in pairs(secureHostFrames) do
        if GroupOfFrame(frame) == groupId then
            openRows[frame] = nil
            if frame._br_hoverCatcher then
                frame._br_hoverCatcher:Hide()
            end
            if frame.actionButtons then
                for _, btn in ipairs(frame.actionButtons) do
                    SubIcons.Park(btn)
                end
            end
            if frame.clickOverlay then
                ParkOverlay(frame.clickOverlay)
            end
            if frame.extraFrames then
                for _, extra in ipairs(frame.extraFrames) do
                    if extra.clickOverlay then
                        ParkOverlay(extra.clickOverlay)
                    end
                end
            end
        end
    end
end

-- Safe to call at any time. It does nothing during combat lockdown.
local function HideAllSecureFrames()
    if InCombatLockdown() then
        return
    end
    BR.CastNext.Clear()
    for frame in pairs(secureHostFrames) do
        if frame.clickOverlay then
            ParkOverlay(frame.clickOverlay)
        end
        openRows[frame] = nil
        if frame._br_hoverCatcher then
            frame._br_hoverCatcher:Hide()
        end
        if frame.actionButtons then
            for _, btn in ipairs(frame.actionButtons) do
                SubIcons.Park(btn)
            end
        end
        SetRowCover(frame, false)
        if frame.extraFrames then
            for _, extra in ipairs(frame.extraFrames) do
                if extra.clickOverlay then
                    ParkOverlay(extra.clickOverlay)
                end
            end
        end
    end
end

---@alias OverlaySyncResult
---| "placed" # The overlay shows over the host
---| "hidden"
---| "noRect" # The host has no rect yet on the frame after a layout pass, so the sync retries

---Place a click overlay over its host and show it, or hide it. On a shown overlay,
---the caller sets the mouse.
---@param overlay ClickOverlay
---@param host BuffFrame The frame that the overlay covers
---@param active boolean The overlay takes clicks
---@return OverlaySyncResult
local function SyncOverlay(overlay, host, active)
    if not active or not host:IsVisible() then
        if overlay._br_driver_active then
            ParkOverlay(overlay)
        end
        return "hidden"
    end
    local left, bottom, width, height = host:GetRect()
    if not left then
        return "noRect"
    end
    if
        overlay._br_left ~= left
        or overlay._br_bottom ~= bottom
        or overlay._br_width ~= width
        or overlay._br_height ~= height
    then
        overlay:ClearAllPoints()
        overlay:SetSize(width, height)
        overlay:SetFrameStrata(host:GetFrameStrata())
        overlay:SetFrameLevel(host:GetFrameLevel() + 5)
        overlay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
        overlay._br_left = left
        overlay._br_bottom = bottom
        overlay._br_width = width
        overlay._br_height = height
    end
    if not overlay._br_driver_active then
        RegisterStateDriver(overlay, "visibility", "[combat] hide; show")
        overlay._br_driver_active = true
    end
    if not overlay:IsShown() then
        overlay:Show()
    end
    return "placed"
end

---@alias SecureSyncReason
---| "render"
---| "hostShown"
---| "hostHidden"
---| "frameLock"
---| "clickPick"
---| "rowOpen"
---| "rowClose"
---| "actions"
---| "mover"
---| "editMode"
---| "castNext"
---| "retry"

---@alias SecureSyncEnd "combat"|"testOrUnlocked"|"ran"

---@alias OverlayHiddenReason "noOverlay"|"notClickable"|"noAction"

---@class SecureSyncHost
---@field key string?
---@field result OverlaySyncResult? nil when the host has no overlay
---@field why OverlayHiddenReason?

---A ring slot that the next runs overwrite in place.
---@class SecureSyncEntry
---@field time number
---@field reasons SecureSyncReason[]
---@field ending SecureSyncEnd?
---@field hosts SecureSyncHost[] Only the first numHosts records belong to this run
---@field numHosts integer
---@field error string?

local SYNC_LOG_SIZE = 10
---@type SecureSyncEntry[]
local syncLog = {}
local syncLogHead = 0

---@param entry SecureSyncEntry
---@param frame BuffFrame
---@param result OverlaySyncResult?
---@param why OverlayHiddenReason?
local function RecordSyncHost(entry, frame, result, why)
    local n = entry.numHosts + 1
    entry.numHosts = n
    local record = entry.hosts[n]
    if not record then
        entry.hosts[n] = { key = frame.key, result = result, why = why }
        return
    end
    record.key = frame.key
    record.result = result
    record.why = why
end

-- Secure buttons are placed in screen coordinates, never anchored, so they cannot
-- taint the buff frame hierarchy. Safe to call at any time. It does nothing during
-- combat lockdown.
---@param entry SecureSyncEntry The log entry of this run
---@return boolean complete false when a host had no rect to place its buttons on
local function SyncSecureButtons(entry)
    if InCombatLockdown() then
        entry.ending = "combat"
        return true
    end
    -- Test mode shows frames that no real buff state backs. Unlock mode moves the frames, so a click must not cast.
    if BR.TestMode.IsOn() or not BR.Display.IsFrameLocked() then
        entry.ending = "testOrUnlocked"
        HideAllSecureFrames()
        return true
    end
    entry.ending = "ran"
    local rectMissing = false
    local outlineFlag = BR.DisplayFonts.GetOutline()
    for frame in pairs(secureHostFrames) do
        local overlay = frame.clickOverlay
        local hostVisible = frame:IsVisible()
        if overlay then
            local clickable = IsCategoryClickable(frame.buffCategory)
                or KeepsClickWhenCastOff(frame.buffCategory, frame.buffDef, overlay._br_chatRequestKey ~= nil)
            local hasAction = overlay._br_has_action == true
            local result = SyncOverlay(overlay, frame, clickable and hasAction)
            rectMissing = rectMissing or result == "noRect"
            SubIcons.SetArtBounce(overlay, result == "placed" and BR.Bounce.IsBouncing(frame))
            if result == "placed" then
                -- The cooldown timer clears the timestamp when it expires.
                -- The next sync run then re-enables the mouse.
                overlay:EnableMouse(not IsRequestLocked(overlay))
            end
            if hostVisible or result == "noRect" then
                ---@type OverlayHiddenReason?
                local why
                if result == "hidden" then
                    why = not clickable and "notClickable" or "noAction"
                end
                RecordSyncHost(entry, frame, result, why)
            end
        elseif hostVisible then
            RecordSyncHost(entry, frame, nil, "noOverlay")
        end
        local itemRow = frame._br_rowItems ~= nil
        local overlayShown = overlay ~= nil and overlay:IsShown()
        if itemRow or (overlay and ClickTargets.RowOf(frame.buffDef)) then
            if not frame:IsVisible() then
                openRows[frame] = nil
            end
            local revealed = openRows[frame] or RowRevealMode() == "always"
            if itemRow then
                ShowItemRow(frame, revealed)
            else
                -- A choice only casts, so a row opens only with click-to-cast on.
                local active = overlayShown and IsCategoryClickable(frame.buffCategory)
                UpdateChoiceRow(frame, active, active and revealed)
                if not frame._br_rowHasChoices then
                    openRows[frame] = nil
                end
            end
        end
        SetHoverCatcher(frame, itemRow and not overlayShown and RowRevealMode() == "hover")
        -- Sync action buttons (consumable item row or choice row)
        if frame.actionButtons then
            if frame:IsVisible() then
                local left, bottom, width, height = frame:GetRect()
                rectMissing = rectMissing or not left
                if left then
                    -- The row follows the icon art, inside the border.
                    local hostInset = frame._br_borderInset or 0
                    left, bottom = left + hostInset, bottom + hostInset
                    width, height = width - 2 * hostInset, height - 2 * hostInset
                    local catSettings = GetCategorySettings(frame.buffCategory)
                    local size, btnSpacing = SubIcons.Metrics(frame, catSettings.iconSize)
                    local subIconSide = catSettings.subIconSide
                    local visibleCount = 0
                    for _, btn in ipairs(frame.actionButtons) do
                        if btn._br_visible then
                            visibleCount = visibleCount + 1
                        end
                    end
                    if visibleCount > 0 then
                        local subLabels = catSettings.subLabels
                        local stack, badge = subLabels.stackCount, subLabels.badge
                        local showQuality = catSettings.showQualityIcon
                        local blizzardArt = BR.IconStyle.UsesBlizzardArt()
                        -- The buttons already inherit the UIParent alpha.
                        local uiAlpha = UIParent:GetEffectiveAlpha()
                        local hostAlpha = uiAlpha > 0 and frame:GetEffectiveAlpha() / uiAlpha or 1
                        local hostBounce = BR.Bounce.IsBouncing(frame)
                        local idx = 0
                        for _, btn in ipairs(frame.actionButtons) do
                            if btn._br_visible then
                                local btnX, btnY = SubIcons.Position(
                                    idx,
                                    visibleCount,
                                    subIconSide,
                                    left,
                                    bottom,
                                    width,
                                    height,
                                    size,
                                    btnSpacing
                                )
                                btnX, btnY = Pixels.Round(btnX, frame), Pixels.Round(btnY, frame)
                                -- The size and outline stamps let the dirty check see
                                -- a font setting change. A face change needs no stamp:
                                -- linked fontstrings follow the shared font object.
                                local needsUpdate = btn._br_needs_sync
                                    or btn._br_x ~= btnX
                                    or btn._br_y ~= btnY
                                    or btn._br_size ~= size
                                    or btn._br_font_size ~= stack.size
                                    or btn._br_stack_shown ~= stack.shown
                                    or btn._br_stack_zone ~= stack.zone
                                    or btn._br_stack_x ~= stack.x
                                    or btn._br_stack_y ~= stack.y
                                    or btn._br_badge_font_size ~= badge.size
                                    or btn._br_badge_shown ~= badge.shown
                                    or btn._br_badge_zone ~= badge.zone
                                    or btn._br_badge_x ~= badge.x
                                    or btn._br_badge_y ~= badge.y
                                    or btn._br_quality_shown ~= showQuality
                                    or btn._br_font_outline ~= outlineFlag
                                    or btn._br_blizzardArt ~= blizzardArt
                                if needsUpdate then
                                    btn:ClearAllPoints()
                                    btn:SetSize(size, size)
                                    SubIcons.ApplyStyle(btn, blizzardArt)
                                    StyleOverlayHighlight(btn)
                                    local strata = frame:GetFrameStrata()
                                    btn:SetFrameStrata(btn._br_choice and SubIcons.STRATA_ABOVE[strata] or strata)
                                    btn:SetFrameLevel(frame:GetFrameLevel() + 4)
                                    btn:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", btnX, btnY)
                                    btn._br_x = btnX
                                    btn._br_y = btnY
                                    btn._br_size = size
                                    SubIcons.ApplyItemLabels(btn, btn.count, btn._br_item, size, subLabels, showQuality)
                                    btn._br_font_size = stack.size
                                    btn._br_stack_shown = stack.shown
                                    btn._br_stack_zone = stack.zone
                                    btn._br_stack_x = stack.x
                                    btn._br_stack_y = stack.y
                                    btn._br_badge_font_size = badge.size
                                    btn._br_badge_shown = badge.shown
                                    btn._br_badge_zone = badge.zone
                                    btn._br_badge_x = badge.x
                                    btn._br_badge_y = badge.y
                                    btn._br_quality_shown = showQuality
                                    btn._br_font_outline = outlineFlag
                                    btn._br_needs_sync = false
                                end
                                BR.IconStyle.ApplyItemCooldown(btn, btn, btn._br_item)
                                SubIcons.SetAlpha(btn, hostAlpha)
                                -- A new button starts on the "hide" driver.
                                if SubIcons.Activate(btn) and RowRevealMode() == "hover" then
                                    btn._br_fadeIn:Play()
                                end
                                if not btn:IsShown() then
                                    btn:Show()
                                end
                                SubIcons.SetArtBounce(btn, hostBounce)
                                idx = idx + 1
                            end
                        end
                    end
                    for _, btn in ipairs(frame.actionButtons) do
                        if not btn._br_visible and btn._br_driver_active then
                            SubIcons.Park(btn)
                        end
                    end
                end
            else
                for _, btn in ipairs(frame.actionButtons) do
                    SubIcons.Park(btn)
                end
            end
        end
        -- Extra frame click overlays (expanded consumables, pet actions)
        if frame.extraFrames then
            local clickable = IsCategoryClickable(frame.buffCategory)
            for _, extra in ipairs(frame.extraFrames) do
                local extraOverlay = extra.clickOverlay
                if extraOverlay then
                    local result = SyncOverlay(extraOverlay, extra, clickable and extraOverlay._br_has_action == true)
                    rectMissing = rectMissing or result == "noRect"
                    SubIcons.SetArtBounce(extraOverlay, result == "placed" and BR.Bounce.IsBouncing(extra))
                    if result == "placed" then
                        extraOverlay:EnableMouse(true)
                    end
                end
            end
        end
    end
    BR.CastNext.Update()
    return not rectMissing
end

---Merges the requests of one frame into one call of fn on a later frame.
---@param fn fun()
---@return fun(): boolean request false when a run already waits
---@return fun(): boolean, number status Whether a run waits, and the GetTime() of its first request
local function NewNextFrameRunner(fn)
    -- No parent, so that a hidden UIParent does not stop the runs.
    local runner = CreateFrame("Frame")
    runner:Hide()
    local requestedAt = 0
    runner:SetScript("OnUpdate", function(self)
        -- XXX: A request inside another OnUpdate can reach this OnUpdate in the same frame.
        if GetTime() == requestedAt then
            return
        end
        self:Hide()
        fn()
    end)
    local function Request()
        if runner:IsShown() then
            return false
        end
        requestedAt = GetTime()
        runner:Show()
        return true
    end
    local function Status()
        return runner:IsShown(), requestedAt
    end
    return Request, Status
end

-- The sync runs on the next frame, after the layout pass calculates the rects.
local MAX_SYNC_RETRIES = 5
local syncDropped = 0
local syncRetries = 0
---@type table<SecureSyncReason, true>
local pendingReasons = {}

local function OnSyncError(err)
    syncLog[syncLogHead].error = tostring(err)
    geterrorhandler()(err)
end

---@return boolean complete true also when the run threw, so that an error does not retry
local function RunSecureSync()
    syncLogHead = syncLogHead % SYNC_LOG_SIZE + 1
    local entry = syncLog[syncLogHead]
    if not entry then
        entry = { time = 0, reasons = {}, hosts = {}, numHosts = 0 }
        syncLog[syncLogHead] = entry
    end
    entry.time = GetTime()
    entry.ending = nil
    entry.error = nil
    entry.numHosts = 0
    local reasons = entry.reasons
    wipe(reasons)
    for reason in pairs(pendingReasons) do
        reasons[#reasons + 1] = reason
    end
    wipe(pendingReasons)
    -- Unlike Lua 5.1, the xpcall of WoW passes the extra arguments to the function.
    local ok, complete = xpcall(SyncSecureButtons, OnSyncError, entry)
    return not ok or complete
end

local ScheduleSecureSync

local RequestSync, GetSyncStatus = NewNextFrameRunner(function()
    syncDropped = 0
    if RunSecureSync() or syncRetries >= MAX_SYNC_RETRIES then
        syncRetries = 0
        return
    end
    syncRetries = syncRetries + 1
    ScheduleSecureSync("retry")
end)

---@param reason SecureSyncReason
ScheduleSecureSync = function(reason)
    pendingReasons[reason] = true
    if not RequestSync() then
        syncDropped = syncDropped + 1
    end
end

---@return SecureSyncEntry[] entries The logged sync runs, newest first
local function GetSyncLog()
    local entries = {}
    for i = 0, SYNC_LOG_SIZE - 1 do
        local entry = syncLog[(syncLogHead - 1 - i) % SYNC_LOG_SIZE + 1]
        if entry then
            entries[#entries + 1] = entry
        end
    end
    return entries
end

---@return boolean pending A sync waits for the next frame
---@return number since GetTime() when the waiting sync was scheduled
---@return integer dropped Requests merged into the waiting sync
local function GetSyncLatch()
    local pending, since = GetSyncStatus()
    return pending, since, syncDropped
end

BR.CallbackRegistry:RegisterCallback("FrameLockChanged", function()
    ScheduleSecureSync("frameLock")
end)
-- The choice row holds the choices for the picked person.
BR.CallbackRegistry:RegisterCallback("ClickPickChanged", function()
    ScheduleSecureSync("clickPick")
end)

---@param overlay ClickOverlay
local function DisableOverlay(overlay)
    overlay._br_has_action = false
    overlay._br_clickMacroFn = nil
    overlay._br_clickMacroSpellID = nil
    overlay._br_pickDef = nil
    overlay._br_clickSpellFn = nil
    overlay._br_chatRequestKey = nil
    overlay._br_chatRequestCooldownUntil = nil
    overlay.itemID = nil
    ParkOverlay(overlay)
end

-- ============================================================================
-- SUB-ELEMENT HANDLERS
-- ============================================================================

---@param frame BuffFrame The buff frame
---@param actionItems BagItem[]?
---@param frameHighlight boolean Per-frame highlight
---@param db BRProfile
local function UpdateConsumableSubElements(frame, actionItems, frameHighlight, db)
    local displayMode = db.defaults.consumableDisplayMode

    -- The sync applies the click settings to the item row.
    if frame._br_rowItems then
        frame._br_rowDirty = true
    end

    local def = frame.buffDef
    if displayMode == "expanded" and frame.extraFrames and actionItems and def then
        for _, extra in ipairs(frame.extraFrames) do
            -- Display sets _br_item: an expiring buff shows a subset of actionItems.
            if extra:IsShown() and extra._br_item then
                local eOverlay = extra.clickOverlay or CreateClickOverlay(extra)
                ApplyAction(eOverlay, ClickActions.ConsumableItemAction(extra._br_item, def))
                eOverlay:EnableMouse(true)
                if eOverlay.highlight then
                    eOverlay.highlight:SetShown(frameHighlight)
                end
            elseif extra.clickOverlay then
                DisableOverlay(extra.clickOverlay)
            end
        end
    elseif frame.extraFrames then
        for _, extra in ipairs(frame.extraFrames) do
            if extra.clickOverlay then
                DisableOverlay(extra.clickOverlay)
            end
        end
    end
end

---Each pet extra frame has its own summon spell. A frame with no extra frames is
---safe to pass: the function does nothing.
---@param frame BuffFrame The main buff frame
---@param frameHighlight boolean Whether to show the highlight texture
local function UpdateExtraFrameOverlays(frame, frameHighlight)
    if not frame.extraFrames then
        return
    end
    for _, extra in ipairs(frame.extraFrames) do
        local pet = extra._br_pet_action
        if extra:IsShown() and pet then
            local eOverlay = extra.clickOverlay or CreateClickOverlay(extra)
            ApplyAction(eOverlay, ClickActions.PetSummonAction(pet))
            eOverlay:EnableMouse(true)
            if eOverlay.highlight then
                eOverlay.highlight:SetShown(frameHighlight)
            end
            if pet.petSpecIcon then
                HookPetSpecIconHover(eOverlay, extra)
            end
        elseif extra.clickOverlay then
            DisableOverlay(extra.clickOverlay)
        end
    end
end

---@param frame BuffFrame The buff frame
local function DisableFrameAndChildren(frame)
    if frame.clickOverlay then
        DisableOverlay(frame.clickOverlay)
    end
    -- An item row stays on screen with the mouse off. A choice row closes with its overlay.
    if frame.actionButtons then
        for _, btn in ipairs(frame.actionButtons) do
            btn:EnableMouse(false)
        end
    end
    if frame.extraFrames then
        for _, extra in ipairs(frame.extraFrames) do
            if extra.clickOverlay then
                DisableOverlay(extra.clickOverlay)
            end
        end
    end
end

---@param frame BuffFrame
---@return BRSecureAction? action
---@return BagItem[]? actionItems
local function ResolveFrameAction(frame)
    return ClickActions.Resolve(
        frame.key,
        frame.buffDef,
        frame.buffCategory,
        frame._br_pet_action,
        frame.isPlayerBuff,
        frame.displayName
    )
end

-- ============================================================================
-- DESCRIPTION TOOLTIPS
-- ============================================================================
-- The game tooltip of the spell or item that an icon uses. The tooltip setting of
-- the category gates it, and it never shows in combat. Info tooltips (the last
-- target and the next pick) are separate: the setting never gates them.

---@class DescriptionTooltipOpts
---@field spellID? number Spell to show in place of the resolved subject
---@field itemID? number Item to show in place of the resolved subject
---@field addLines? fun(tooltip: GameTooltip) Adds lines at the end, before the tooltip shows
---@field fallback? fun() Draws a short tooltip while the tooltip key is up

---@param owner Frame
---@param def BuffDef? For the provider line
---@param kind TooltipSubjectKind? nil shows only the name
---@param id number?
---@param name string?
---@param addLines (fun(tooltip: GameTooltip))?
local function DrawDescriptionTooltip(owner, def, kind, id, name, addLines)
    -- The tooltip key can redraw after combat starts.
    if InCombatLockdown() then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if kind == "item" then
        GameTooltip:SetItemByID(id)
    elseif kind == "spell" then
        GameTooltip:SetSpellByID(id)
        -- The provider line helps only when another class gives the buff.
        if def and def.class and def.class ~= playerClass then
            local className = BR.Classes.Name(def.class)
            local c = ClassColor(def.class)
            GameTooltip:AddLine(
                L["BuffTooltip.ProvidedBy"]:format(className),
                c and c.r or 1,
                c and c.g or 1,
                c and c.b or 1
            )
        end
    else
        -- The color arguments of GameTooltip:SetText are optional in game.
        ---@diagnostic disable-next-line: missing-parameter
        GameTooltip:SetText(name or "")
    end
    if addLines then
        addLines(GameTooltip)
    end
    GameTooltip:Show()
end

---Show the description tooltip of a frame. The single gate for description tooltips:
---callers do not check the setting.
---@param owner Frame The hovered frame, which anchors the tooltip
---@param frame BuffFrame The buff frame or extra frame that the tooltip describes
---@param opts DescriptionTooltipOpts?
---@return boolean shown false when the setting or combat blocks the tooltip, or when nothing describes the frame
local function ShowDescriptionTooltip(owner, frame, opts)
    if InCombatLockdown() or not BR.Config.ShowsTooltips(frame.buffCategory) then
        return false
    end
    ---@type TooltipSubjectKind?, number?
    local kind, id
    if opts and opts.itemID then
        kind, id = "item", opts.itemID
    elseif opts and opts.spellID then
        kind, id = "spell", opts.spellID
    else
        kind, id = ClickActions.Subject(frame.buffDef, ResolveFrameAction(frame), frame._br_item, frame._br_pet_action)
    end
    local host = frame.isExtraFrame and frame.mainFrame or frame
    local def = host.buffDef
    local name = host.displayName or (def and def.name)
    if not kind and not name then
        return false
    end
    local optLines = opts and opts.addLines
    local defLines = def and def.tooltipLines
    local addLines = optLines
    if defLines then
        addLines = function(tooltip)
            defLines(tooltip)
            if optLines then
                optLines(tooltip)
            end
        end
    end
    BR.Display.ShowHoverTooltip(owner, function()
        DrawDescriptionTooltip(owner, def, kind, id, name, addLines)
    end, opts and opts.fallback)
    return true
end

-- ============================================================================
-- UPDATE ACTION BUTTONS (CLICK-TO-CAST WIRING)
-- ============================================================================

---Wire the clicks of the shown icons of a category. Each render wires the icons that it shows, so a
---hidden icon keeps its old action until then.
---@param category CategoryName
local function UpdateActionButtons(category)
    if InCombatLockdown() or BR.TestMode.IsOn() then
        return
    end

    -- A category with no frames skips the whole pass, the sync included.
    local frames = BR.Display.framesByCategory and BR.Display.framesByCategory[category]
    if not frames or not next(frames) then
        return
    end

    local db = BR.profile
    local enabled = IsCategoryClickable(category)
    local showHighlight = enabled and GetCategorySetting(category, "clickableHighlight")

    local mayOverride = ClickActions.MayResolve(category)

    for _, frame in pairs(frames) do
        if frame:IsShown() then
            local action, actionItems
            if mayOverride then
                action, actionItems = ResolveFrameAction(frame)
            end
            if not action and enabled and not BR.CATEGORIES[category].ownsClicks and db.defaults.rightClickMenu then
                -- The right-click menu needs an overlay also where the left click does nothing.
                action = NO_ACTION
            end

            local frameEnabled = enabled
            local frameHighlight = showHighlight
            if
                not frameEnabled
                and action
                and KeepsClickWhenCastOff(category, frame.buffDef, action.chatKey ~= nil)
            then
                frameEnabled = true
                frameHighlight = true
            end

            if not frameEnabled then
                DisableFrameAndChildren(frame)
            else
                if action then
                    local overlay = frame.clickOverlay or CreateClickOverlay(frame)
                    ApplyAction(overlay, action)
                    overlay:EnableMouse(true)
                    if overlay.highlight then
                        overlay.highlight:SetShown(frameHighlight and action.kind ~= "none")
                    end
                    if frame._br_pet_action and frame._br_pet_action.petSpecIcon then
                        HookPetSpecIconHover(overlay, frame)
                    end
                elseif frame.clickOverlay then
                    DisableOverlay(frame.clickOverlay)
                end

                if category == "consumable" then
                    UpdateConsumableSubElements(frame, actionItems, frameHighlight, db)
                else
                    UpdateExtraFrameOverlays(frame, frameHighlight)
                end
            end
        end
    end
    ScheduleSecureSync("actions")
end

-- ChatAction puts the channel prefix inside the macrotext, and it follows the party, raid
-- and instance transitions. A rebuild in PreClick comes too late: the secure dispatcher can
-- read the old macrotext and send to the wrong channel.
local function RefreshChatRequestMacros()
    for _, cat in ipairs(ChatRequest.Categories()) do
        UpdateActionButtons(cat)
    end
end

---Wire the shown icons of every category, also the ones whose click to cast just turned off.
local function UpdateAllActionButtons()
    for _, cat in ipairs(BR.CATEGORY_ORDER) do
        UpdateActionButtons(cat)
    end
end

-- The registry maps a path to one refresh event, and some of these paths already have one.
local CLICK_SETTING_KEYS = { clickable = true, clickableHighlight = true }
local RequestRewire = NewNextFrameRunner(UpdateAllActionButtons)

-- Deferred, so that one SetMulti rewires once, after every cache wipe.
BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
    if CLICK_SETTING_KEYS[path:match("[^.]+$")] or path:match("^[^.]+") == "chatRequestMessages" then
        RequestRewire()
    end
end)

-- The repair macro branches on whether the repair mount can be summoned here, and
-- that answer follows the subzone. Subzone crossings are frequent, so the secure
-- rebuild waits for a changed verdict. A verdict that changes in combat still
-- lands: the render at combat end wires every shown icon.
local lastRepairMountUsable
local function RefreshRepairAction()
    local usable = BR.GameContext.Equipment.IsRepairMountUsable()
    if usable == lastRepairMountUsable then
        return
    end
    lastRepairMountUsable = usable
    UpdateActionButtons("utility")
end

BR.CallbackRegistry:RegisterCallback("RenderRequested", function(_, _, reason)
    if reason == "zoneSettled" then
        RefreshRepairAction()
    end
end)

BR.Scheduler.AddEventListener({
    PLAYER_ENTERING_WORLD = function()
        -- IsIndoors() still answers for the old zone while the loading screen runs, so
        -- the repair macro waits for the zone to settle.
        lastRepairMountUsable = nil
        C_Timer.After(1, RefreshRepairAction)
        -- The client can still move frames and load spells and items after the loading screen.
        C_Timer.After(1, UpdateAllActionButtons)
    end,
    -- A subzone can block mounts on its own, so the repair macro tracks both events.
    ZONE_CHANGED = RefreshRepairAction,
    ZONE_CHANGED_INDOORS = RefreshRepairAction,
    -- A ghost cannot mount, so a corpse run resolves the repair macro to the item.
    PLAYER_UNGHOST = RefreshRepairAction,
    -- A newly collected repair mount changes the repair reminder's click action.
    NEW_MOUNT_ADDED = function()
        UpdateActionButtons("utility")
    end,
    GROUP_ROSTER_UPDATE = RefreshChatRequestMacros,
    GROUP_FORMED = RefreshChatRequestMacros,
    PLAYER_REGEN_DISABLED = CloseAllRows,
    -- Click overlays sit at screen coordinates, so they do not follow an anchor frame that Edit Mode moves.
    EDIT_MODE_LAYOUTS_UPDATED = function()
        ScheduleSecureSync("editMode")
    end,
})

BR.SecureButtons = {
    ShowDescriptionTooltip = ShowDescriptionTooltip,
    UnregisterSecureHost = UnregisterSecureHost,
    EachHostFrame = EachHostFrame,
    UpdateAllActionButtons = UpdateAllActionButtons,
    SetItemRow = SetItemRow,
    HideAllSecureFrames = HideAllSecureFrames,
    LiveAction = LiveAction,
    HasRowChoice = HasRowChoice,
    OpenChoices = OpenChoices,
    IsRequestLocked = IsRequestLocked,
    BeginSelect = BeginSelect,
    EndSelect = EndSelect,
    ApplyAction = ApplyAction,
    PrepareCast = PrepareCast,
    FinishCast = FinishCast,
    NO_ACTION = NO_ACTION,
    HideSecureFramesForGroup = HideSecureFramesForGroup,
    ScheduleSecureSync = ScheduleSecureSync,
    GetSyncLog = GetSyncLog,
    GetSyncLatch = GetSyncLatch,
    ReapplyPetSpecIconIfHovered = ReapplyPetSpecIconIfHovered,
    RefreshHoverTip = RefreshHoverTip,
}
