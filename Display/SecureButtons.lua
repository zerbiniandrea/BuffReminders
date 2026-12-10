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

local floor, max = math.floor, math.max
local wipe = wipe

local playerClass = BR.GameContext.PLAYER_CLASS
local GetCategorySettings = BR.Helpers.GetCategorySettings
local IsCategorySplit = BR.Helpers.IsCategorySplit
local HandSlot = BR.HandSlot
local ClassColor = BR.Classes.Color
local GetCategorySetting = BR.Config.GetCategorySetting

local ChatRequest = BR.ChatRequest

local GetTime = GetTime
local Plain = BR.Secret.Plain
local IsCountdownEntry = BR.Reminders.IsCountdownEntry
local ClickActions = BR.ClickActions
local GetCastableSpell = ClickActions.GetCastableSpell
local KeepsClickWhenCastOff = ClickActions.KeepsClickWhenCastOff
local SubIcons = BR.SubIcons
local Pixels = BR.Pixels

---@param category string?
---@return boolean
local function IsCategoryClickable(category)
    return category ~= nil and GetCategorySetting(category, "clickable") == true
end

---Whether the frames of a category can resolve a click action. A category with click-to-cast
---off still resolves when it can host a chat request: only the resolver knows whether a given
---frame lands on one. A custom buff resolves its own click action.
---@param category string
---@return boolean
local function MayResolveAction(category)
    return IsCategoryClickable(category) or category == "custom" or ChatRequest.WantsCategory(category)
end

-- ============================================================================
-- SPELL HELPERS
-- ============================================================================

-- Spell names never change once the client resolves them. An unresolved name at
-- login is not cached, so the next display cycle retries it.
local felDomMacroCache = {}

local function GetFelDomPetMacro(petSpell)
    local cached = felDomMacroCache[petSpell]
    if cached then
        return cached
    end
    local felDomName = C_Spell.GetSpellName(ClickActions.FEL_DOMINATION_ID)
    local spellName = BR.GetSpellName(petSpell)
    if not felDomName or not spellName then
        return nil
    end
    local macro = "/cast " .. felDomName .. "\n/cast " .. spellName
    felDomMacroCache[petSpell] = macro
    return macro
end

---@param buff CustomBuff?
---@return ClickAction? actionType
---@return any actionValue The spell ID, item ID, or macro text
local function ResolveCustomClickAction(buff)
    if not buff then
        return nil, nil
    end
    local action = buff.clickAction
    if action == "macro" then
        if buff.castMacro and buff.castMacro ~= "" then
            return "macro", buff.castMacro
        end
        return nil, nil
    end
    if action == "item" then
        if buff.itemIDs then
            return "item", ClickActions.GetCustomItem(buff)
        end
        return nil, nil
    end
    local spellID = ClickActions.GetCustomSpell(buff)
    if spellID then
        return "spell", spellID
    end
    return nil, nil
end

-- ============================================================================
-- INFO TOOLTIPS
-- ============================================================================
-- Addon info about a cast: the last target of a targeted buff and the next pick.
-- The description tooltip setting never gates them. A theme with a native tooltip
-- uses GameTooltip, which that client skins.

local TARGET_TIP = BR.Theme.targetTooltip
local CHOICE_SPELL_FMT = L["Tooltip.ChoiceSpell"]

---@param c RGBA
---@return string
local function ColorEscape(c)
    return string.format("|cff%02x%02x%02x", floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5), floor(c[3] * 255 + 0.5))
end
local SPELL_ESCAPE = ColorEscape(TARGET_TIP.spell)

local lastTargetTooltip
local nativeOwner

---@param anchor table Frame to anchor to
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
        local tip = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        tip:SetFrameStrata("TOOLTIP")
        BR.SetThemeBackdrop(tip, {
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        local bg, edge = TARGET_TIP.bg, TARGET_TIP.edge
        tip:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
        tip:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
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
---@field owner table The hovered frame
---@field frame BuffFrame The buff frame that the tooltip describes
---@field show fun() Draws the tooltip from the current state
---@field ticker? FunctionContainer

---@type HoverTip?
local hoverTip

---@param owner table
local function HideHoverTip(owner)
    HideLastTargetTooltip()
    BR.Display.EndHoverTooltip(owner)
    if GameTooltip:IsOwned(owner) then
        GameTooltip:Hide()
    end
end

local function ForgetHoverTip()
    local ticker = hoverTip and hoverTip.ticker
    if ticker then
        ticker:Cancel()
    end
    hoverTip = nil
end

---@param owner table The frame that the cursor left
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
        ClickActions.ReleasePick(tip.frame.key)
        EndHoverTip(owner)
        return
    end
    HideHoverTip(owner)
    tip.show()
end

---Draw the tooltip of a hover. Pair every call with EndHoverTip on leave.
---@param owner table The hovered frame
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
---@param button table Secure button (click overlay or consumable action button)
---@param kind SecureActionKind
local function SetActionType(button, kind)
    button._br_action_type = kind
    local attr = TypeAttribute(kind)
    button:SetAttribute("type", attr)
    for i = 1, 5 do
        button:SetAttribute("type" .. i, attr)
    end
    button._br_rightClick = nil
end

-- On hover, the game highlights the unit of the `unit` attribute, so a cast with no
-- range gets no unit. Always write unit, because nil clears a unit that a previous
-- action left, and a stale unit retargets the cast.

---@param button table Secure button
---@param spellID number?
---@param unit string?
local function WriteSpellCast(button, spellID, unit)
    button:SetAttribute("spell", spellID)
    button:SetAttribute("unit", spellID and unit and C_Spell.SpellHasRange(spellID) and unit or nil)
end

---@param button table Secure button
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
---@param button table
local function SetRightClickMode(button)
    local mode = BR.profile.defaults.rightClickMenu == false and "own" or "menu"
    if button._br_rightClick == mode then
        return
    end
    button._br_rightClick = mode
    button:SetAttribute("type2", TypeAttribute(mode == "own" and button._br_action_type or nil))
end

---Open the reminder menu on a right-click up event of a button in "menu" mode.
---@param button table The secure button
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

-- ============================================================================
-- SECURE ACTIONS
-- ============================================================================
-- ResolveAction turns a buff frame into a plain action table. ApplyAction is the
-- only place that writes secure attributes. A new attribute concern belongs in
-- ApplyAction, never at a call site.

---@alias SecureActionKind "macro"|"item"|"spell"|"none"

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
---@field _br_chatRequestMsg? string
---@field _br_chatRequestCooldownUntil? number

---@class ClickOverlay: SecureActionButton
---@field highlight Texture
---@field _br_hostFrame BuffFrame
---@field _br_chatRequestCooldown? Cooldown
---@field _br_pet_hover_hooked? boolean
---@field _br_pet_hovering? boolean
---@field _br_pet_real_icon? number|string
---@field _br_spellCleared? boolean
---@field _br_left? number
---@field _br_bottom? number
---@field _br_width? number
---@field _br_height? number
---@field _br_driver_active? boolean The combat driver shows the overlay

---@class BRSecureAction
---@field kind SecureActionKind "none": the left click does nothing
---@field tag string Namespace for the dirty gate. Two actions of one kind from
---different sources must not compare equal.
---@field id any Identity within the tag
---@field macrotext string? Macro text, when it does not depend on live state
---@field itemID number? Item behind the action, also for tooltips and click memory
---@field slot HandSlot? Weapon slot the macro applies the item to
---@field atPlayer boolean? The macro uses the item at the player location
---@field before string? Macro lines that run before the item use
---@field after string? Macro lines that run after the item use
---@field spellID number? kind == "spell"
---@field unit string? Cast target (nil = default targeting)
---@field macroFn function? Builds the macro text, also re-run by PreClick
---@field macroSpellID number? Argument for macroFn
---@field prefix string? Chat channel command in front of chatMsg
---@field chatKey string? Buff key when the action is a chat request
---@field chatMsg string? Request text without the channel prefix
---@field pickDef RaidBuff? PreClick picks the spell and the unit for this buff
---@field spellFn (fun(): number?)? PreClick writes the spell that this function returns
---@field tipSpellID number? Spell that the hover tooltip names, for a macro
---@field tipItemID number? Item that the hover tooltip names, for a macro. With tipSpellID: the item indoors

-- Every resolver fills this one table, and ApplyAction copies what it needs before
-- the next fill. A resolve runs for every frame on every display cycle, so it must
-- not allocate.
local scratchAction = {}

---@param kind SecureActionKind
---@param tag string
---@param id any
---@return BRSecureAction
local function NewAction(kind, tag, id)
    wipe(scratchAction)
    scratchAction.kind = kind
    scratchAction.tag = tag
    scratchAction.id = id
    return scratchAction
end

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

---A macro action that depends on live state carries its inputs, not its text, so a
---resolve never pays the concat. The write path builds the text.
---@param action BRSecureAction
---@return string?
local function MacroText(action)
    if action.macroFn then
        return action.macroFn(action.macroSpellID)
    end
    if action.prefix then
        return action.prefix .. action.chatMsg
    end
    local use
    if action.slot then
        use = "/use item:" .. action.itemID .. "\n/use " .. action.slot
    elseif action.atPlayer then
        use = "/use [@player] item:" .. action.itemID
    elseif action.before or action.after then
        use = "/use item:" .. action.itemID
    else
        return action.macrotext
    end
    if action.before then
        use = action.before .. "\n" .. use
    end
    if action.after then
        use = use .. "\n" .. action.after
    end
    return use
end

---Copy the scratch action into the button's own table, which SameAction reads on
---the next cycle.
---@param button table
---@param action BRSecureAction
local function StoreAction(button, action)
    local stored = button._br_action
    if stored then
        wipe(stored)
    else
        stored = {}
        button._br_action = stored
    end
    for key, value in pairs(action) do
        stored[key] = value
    end
end

---@return SubIconReveal
local function RowRevealMode()
    local defaults = BR.profile.defaults
    return defaults and defaults.subIconReveal == "always" and "always" or "hover"
end

---A choice only casts, so a choice row needs click-to-cast.
---@param frame BuffFrame The buff frame
---@return boolean
local function HasRow(frame)
    return frame._br_rowItems ~= nil
        or (ClickActions.RowOf(frame.buffDef) ~= nil and IsCategoryClickable(frame.buffCategory))
end

---Wire an action onto a secure button. UpdateActionButtons resolves every frame on
---every display cycle, but the action rarely changes, so SameAction gates the
---attribute writes. The right-click write stays outside that gate, because the
---right-click option can change while the action does not.
---@param button table Secure button (click overlay or consumable action button)
---@param action BRSecureAction
local function ApplyAction(button, action)
    button._br_has_action = true
    button.itemID = action.itemID
    button._br_clickMacroFn = action.macroFn
    button._br_clickMacroSpellID = action.macroSpellID
    button._br_pickDef = action.pickDef
    button._br_clickSpellFn = action.spellFn
    button._br_chatRequestKey = action.chatKey
    button._br_chatRequestMsg = action.chatMsg
    if not action.chatKey then
        button._br_chatRequestCooldownUntil = nil
    end
    if not SameAction(button._br_action, action) then
        SetActionType(button, action.kind)
        if action.kind == "item" then
            WriteItemUse(button, action.itemID, action.unit)
        elseif action.kind == "spell" then
            WriteSpellCast(button, action.spellID, action.unit)
        else
            button:SetAttribute("unit", nil)
            if action.kind == "macro" then
                button:SetAttribute("macrotext", MacroText(action))
            end
        end
        StoreAction(button, action)
    end
    SetRightClickMode(button)
end

---@param itemID number
---@param slot HandSlot? nil for a buff that is not a weapon buff
---@param tag string? Overrides the dirty-gate namespace
---@param unit string? Use target (nil = default targeting)
---@param before string? Macro lines that run before the item use
---@param after string? Macro lines that run after the item use
---@return BRSecureAction
local function ItemAction(itemID, slot, tag, unit, before, after)
    local asMacro = slot or before or after
    local action = NewAction(asMacro and "macro" or "item", tag or (asMacro and "macroitem" or "item"), itemID)
    action.itemID = itemID
    action.slot = slot
    action.unit = unit
    action.before = before
    action.after = after
    return action
end

---@param spellID number
---@param unit string? Cast target (nil = default targeting)
---@return BRSecureAction
local function SpellAction(spellID, unit)
    local action = NewAction("spell", "spell", spellID)
    action.spellID = spellID
    action.unit = unit
    return action
end

---A macro the resolver can spell out in full. The text is then also the identity,
---unless a smaller `id` describes it.
---@param tag string
---@param macrotext string
---@param id any?
---@return BRSecureAction
local function MacroAction(tag, macrotext, id)
    local action = NewAction("macro", tag, id or macrotext)
    action.macrotext = macrotext
    return action
end

---@param frame BuffFrame The buff frame
---@return HandSlot?
local function GetWeaponSlot(frame)
    if frame.key == "weaponBuff" then
        return HandSlot.MainHand
    end
    if frame.key == "weaponBuffOH" then
        return HandSlot.OffHand
    end
    return nil
end

---A bag item from the consumable scan. A feast or cauldron drops at the player location when
---the placeAtPlayer setting is on, because a ground target needs a second click.
---@param item table Scan entry with itemID and placed
---@param frame BuffFrame The buff frame
---@return BRSecureAction
local function ConsumableItemAction(item, frame)
    local before, after = ClickActions.GetItemMacroLines(frame.key)
    if item.placed and BR.profile.defaults.placeAtPlayer then
        local action = NewAction("macro", "placeditem", item.itemID)
        action.itemID = item.itemID
        action.atPlayer = true
        action.before = before
        action.after = after
        return action
    end
    return ItemAction(item.itemID, GetWeaponSlot(frame), nil, nil, before, after)
end

---Summon a pet, wrapped in Fel Domination when the warlock has the option on.
---@param spell string Pet summon spell name
---@return BRSecureAction
local function PetAction(spell)
    local felMacro = ClickActions.UsesFelDomination() and GetFelDomPetMacro(spell)
    if felMacro then
        return MacroAction("petmacro", felMacro)
    end
    -- The spell attribute also takes a name.
    return SpellAction(spell --[[@as number]])
end

-- Buff frames that own a secure child. Most frames never get one, so the sync
-- and hide-all paths iterate this set instead of every frame.
-- Weak keys are only a backstop: an overlay's script closures pin its frame, so
-- removal paths call UnregisterSecureHost. A custom buff deleted in combat stays
-- registered on purpose, so the next sync hides its orphaned overlay.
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

---@param frame table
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
local openRows = setmetatable({}, { __mode = "k" })

---Shown above the anchor, because the choice row can open below it.
---@param anchor table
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
    local spellID, unit = ClickActions.CurrentPick(def)
    if not spellID or not unit then
        return false
    end
    if unit ~= "player" then
        ShowPickTooltip(overlay, unit, spellID, NEXT_LEAD)
        return true
    end
    -- A self pick names no person, so only the description tooltip shows it.
    BR.SecureButtons.ShowDescriptionTooltip(overlay, frame, { spellID = spellID })
    return true
end

---Hide the pet name lines while a row is open, because the row draws over them.
---@param frame BuffFrame The buff frame
---@param covered boolean
local function SetPetLabelsCovered(frame, covered)
    local alpha = covered and 0 or 1
    if frame._br_pet_name_text then
        frame._br_pet_name_text:SetAlpha(alpha)
    end
    if frame._br_pet_family_text then
        frame._br_pet_family_text:SetAlpha(alpha)
    end
    if frame._br_pet_extra_text then
        frame._br_pet_extra_text:SetAlpha(alpha)
    end
end

---@param frame BuffFrame The buff frame
local function FinishCloseRow(frame)
    if frame.buffText then
        frame.buffText:SetAlpha(1)
    end
    SetPetLabelsCovered(frame, false)
    BR.SecureButtons.ScheduleSecureSync("rowClose")
end

---Close the row. The secure sync does not run in combat, so the "BUFF!" text
---comes back here.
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

local HOVER_GRACE = 0.3

---Release the pick and close the row when the cursor leaves both the icon and its
---row. The delay covers the gap between them.
---@param frame BuffFrame The buff frame
local function EndHoverSoon(frame)
    C_Timer.After(HOVER_GRACE, function()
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
        ClickActions.ReleasePick(frame.key)
        -- An "always" row never closes, and a close shows the "BUFF!" text for one frame.
        if RowRevealMode() == "hover" then
            CloseRow(frame)
        end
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

---Draw the 5 s swipe of the chat-request lockout over a click overlay.
---@param overlay ClickOverlay
---@param frame BuffFrame The buff frame of the overlay
local function ShowRequestLockout(overlay, frame)
    if not overlay._br_chatRequestCooldown then
        local cd = CreateFrame("Cooldown", nil, overlay, "CooldownFrameTemplate") --[[@as Cooldown]]
        cd:SetDrawBling(false)
        cd:SetHideCountdownNumbers(true)
        cd.noCooldownCount = true
        overlay._br_chatRequestCooldown = cd
    end
    BR.IconStyle.AnchorCooldown(overlay._br_chatRequestCooldown, overlay, frame)
    overlay._br_chatRequestCooldown:SetCooldown(GetTime(), 5)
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
    local name, class, hint
    if def and ClickActions.PicksMember(def, frame.buffCategory) and not (def.class and def.class ~= playerClass) then
        local pinned = def.pinnedTarget and def.pinnedTarget()
        local unit, blocked = ClickActions.GetTarget(def, frame.buffCategory)
        if blocked then
            name, hint = pinned, L["Tooltip.PinNotInGroup"]
        elseif overlay._br_action_type ~= "none" and unit and (pinned or Plain(UnitIsUnit(unit, "player")) ~= true) then
            local _, unitClass = UnitClass(unit)
            name, class, hint = Plain(GetUnitName(unit, true)), Plain(unitClass), def.targetHint
        end
    elseif def and def.castOnMissing and overlay._br_action_type ~= "none" then
        local stored = overlay._br_action
        local _, unit, blocked, group = ClickActions.PickDefCast(def, stored and stored.spellID)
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
    -- Never write macrotext for a chat-request overlay here. The secure dispatcher
    -- can read the attribute snapshot before the write propagates, which sends a
    -- stale channel prefix. RefreshChatRequestMacros rewires those overlays instead.
    overlay:SetScript("PreClick", function(self, button)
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
        if self._br_clickMacroFn and not self._br_chatRequestKey then
            local noClick = entry and entry.noClick
            self:SetAttribute("macrotext", noClick and "" or self._br_clickMacroFn(self._br_clickMacroSpellID))
        end
        local pickDef = self._br_pickDef
        if pickDef and not InCombatLockdown() then
            -- With no pick, the click casts nothing, and PostClick writes the spell back.
            local castID, castUnit = ClickActions.PickDefCast(pickDef, self._br_action.spellID)
            WriteSpellCast(self, castID, castUnit or "player")
            self._br_spellCleared = castID == nil or nil
        end
        local spellFn = self._br_clickSpellFn
        if spellFn and not InCombatLockdown() then
            self:SetAttribute("spell", spellFn())
        end
    end)
    overlay:SetScript("PostClick", function(self, button, down)
        if self._br_spellCleared then
            self._br_spellCleared = nil
            if not InCombatLockdown() then
                WriteSpellCast(self, self._br_action.spellID, self._br_action.unit)
            end
        end
        if HandleMenuClick(self, button, down, frame) then
            return
        end
        -- The down event can carry the cast, so the up event drops the pick. The
        -- refresh after the cast fills the row for the next pick.
        if not down then
            ClickActions.ForgetPick(frame.key)
        end
        if self._br_action_type == "none" then
            return
        end
        if self._br_chatRequestKey then
            -- Anti-spam gate. It can stop the chat dispatch in restricted contexts for an
            -- unknown cause, so a setting turns it off.
            if BR.profile.chatRequestCooldown ~= false then
                self._br_chatRequestCooldownUntil = GetTime() + 5
                self:EnableMouse(false)
                ShowRequestLockout(self, frame)
                C_Timer.After(5, function()
                    -- A cleared flag makes a stale fire after a role change do nothing.
                    -- EnableMouse is protected during lockdown. The post-combat button
                    -- update restores the mouse.
                    if self._br_chatRequestKey then
                        self._br_chatRequestCooldownUntil = nil
                        if not InCombatLockdown() then
                            self:EnableMouse(true)
                        end
                    end
                end)
            end
            return
        end
        BR.ConsumableMemory.RememberChoice(self.itemID, frame)
        C_Timer.After(0.3, function()
            if not InCombatLockdown() then
                BR.GameContext.Invalidate("item")
                BR.GameContext.Invalidate("consumables")
                BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
            end
        end)
        -- Second refresh for spells with a cast time, such as rogue poisons.
        if self._br_clickMacroFn then
            C_Timer.After(2, function()
                if not InCombatLockdown() then
                    BR.GameContext.Invalidate("item")
                    BR.GameContext.Invalidate("consumables")
                    BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
                end
            end)
        end
    end)
    overlay.highlight = overlay:CreateTexture(nil, "HIGHLIGHT")
    overlay.highlight:SetAllPoints()
    overlay.highlight:SetTexCoord(BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET, BR.TEXCOORD_INSET, 1 - BR.TEXCOORD_INSET)
    overlay.highlight:SetColorTexture(1, 1, 1, 0.2)
    overlay:HookScript("OnEnter", StyleOverlayHighlight)
    overlay:HookScript("OnEnter", function()
        if HasRow(frame) then
            ClickActions.HoldPick(frame.key)
            OpenRow(frame)
        end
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
        if not (BR.profile.defaults or {}).petSpecIconOnHover then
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
    if specIcon and (BR.profile.defaults or {}).petSpecIconOnHover then
        overlay._br_pet_real_icon = frame.icon:GetTexture()
        frame.icon:SetTexture(specIcon)
    end
end

-- ============================================================================
-- CONSUMABLE ACTION BUTTONS
-- ============================================================================

local BADGE_COLORS = {
    [L["Badge.Hearty"]] = { r = 0.4, g = 0.7, b = 1 },
    [L["Badge.Fleeting"]] = { r = 0.4, g = 0.7, b = 1 },
    [L["Badge.Cauldron"]] = { r = 0.4, g = 0.7, b = 1 },
}

---@param item TextItem?
---@return number fontSize Screen pixels
local function ComputeConsumableFontSize(item)
    return BR.TextPositions.GetSizePixels(item)
end

---@param owner table An item row button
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

---@return table btn The created button
local function CreateActionButton()
    local btn = SubIcons.CreateButton()
    -- The refresh runs shortly after the click so the consumed buff disappears fast.
    btn:SetScript("PostClick", function(self, button, down)
        if HandleMenuClick(self, button, down, self._br_buff_frame) or not self.itemID then
            return
        end
        BR.ConsumableMemory.RememberChoice(self.itemID, self._br_buff_frame)
        C_Timer.After(0.3, function()
            if not InCombatLockdown() then
                BR.GameContext.Invalidate("item")
                BR.GameContext.Invalidate("consumables")
                BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
            end
        end)
    end)
    btn:SetScript("OnEnter", ShowItemRowTooltip)
    btn:SetScript("OnLeave", function(self)
        BR.Display.EndHoverTooltip(self)
        GameTooltip:Hide()
        EndHoverSoon(self._br_buff_frame)
    end)

    return btn
end

---Stack count text for a bag item. A permanent item shows none.
---@param item table?
---@return string
local function FormatStackCount(item)
    if not item or item.permanent then
        return ""
    end
    return tostring(item.count)
end

---Cooldown of a bag item, or nil when it has none. C_Item.GetItemCooldown throws
---in a restricted context, and its returns can be secret values, so a failed or
---secret read yields nil.
---@param itemID number?
---@return number? start
---@return number? duration
local function GetItemCooldown(itemID)
    if not itemID then
        return nil
    end
    if BR.Restrictions.CooldownsRestricted() then
        return nil
    end
    local ok, start, duration = pcall(C_Item.GetItemCooldown, itemID)
    if not ok then
        return nil
    end
    start, duration = Plain(start), Plain(duration)
    if not start or not duration or duration <= 0 then
        return nil
    end
    return start, duration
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
    SetPetLabelsCovered(frame, false)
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
    local showHighlight = clickable and GetCategorySetting(frame.buffCategory, "clickableHighlight") ~= false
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
            ApplyAction(btn, PetAction(item.spellName))
            btn._br_petSpellID = item.spellID
        else
            ApplyAction(btn, ConsumableItemAction(item, frame))
            btn._br_petSpellID = nil
        end

        btn:EnableMouse(clickable)
        btn.highlight:SetShown(showHighlight)
        btn._br_count = item.count
        btn._br_permanent = item.permanent
        btn._br_qualityAtlas = item.qualityAtlas
        btn._br_badge = item.badge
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
    SetPetLabelsCovered(frame, count > 0)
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

---@param btn table A choice button
---@param unit string
---@return number? spellID
local function ChoiceCast(btn, unit)
    return btn._br_spell or (btn._br_ranks and BR.Reach.FitRank(btn._br_ranks, unit))
end

---A consumable action button that casts one choice of a choice row, or uses the
---item of an item choice.
---@param frame BuffFrame The buff frame
---@return table btn
local function CreateChoiceButton(frame)
    local btn = CreateActionButton()
    btn._br_buff_frame = frame
    btn._br_choice = true
    btn:SetScript("PreClick", function(self, button)
        if
            InCombatLockdown()
            or not (self._br_ranks or self._br_spell)
            or (button == "RightButton" and self._br_rightClick == "menu")
        then
            return
        end
        local unit = ClickActions.ChoiceUnit(frame.buffDef) or "player"
        local castID = ChoiceCast(self, unit)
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
        if not (btn._br_ranks or btn._br_spell) then
            return
        end
        local pickSpellID, pickUnit = ClickActions.CurrentPick(frame.buffDef)
        if not pickSpellID or not pickUnit then
            return
        end
        local unit = ClickActions.ChoiceUnit(frame.buffDef)
        local castID = unit and ChoiceCast(btn, unit)
        if unit and castID then
            ShowPickTooltip(btn, unit, castID)
        end
    end
    btn:SetScript("OnEnter", function()
        ClickActions.HoldPick(frame.key)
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
    if active then
        local def = frame.buffDef
        local spellID, pickUnit = ClickActions.CurrentPick(def)
        others = spellID and pickUnit and ClickActions.RowOf(def).others(def, pickUnit, spellID)
        unit = others and ClickActions.ChoiceUnit(def)
    end
    local valid, count = 0, 0
    if others and unit then
        local showHighlight = GetCategorySetting(frame.buffCategory, "clickableHighlight") ~= false
        for _, choice in ipairs(others) do
            local itemID = choice.itemID
            local fixedID = choice.spellID
            local ranks = not itemID and not fixedID and choice or nil
            local castID = fixedID or (ranks and BR.Reach.FitRank(ranks, unit))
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
                btn._br_ranks = ranks
                btn._br_spell = fixedID
                local action = btn._br_action
                if itemID then
                    if not action or action.itemID ~= itemID then
                        btn.icon:SetTexture(C_Item.GetItemIconByID(itemID) or 134400)
                        ApplyAction(btn, ItemAction(itemID))
                    end
                elseif castID and (not action or action.spellID ~= castID or action.unit ~= unit) then
                    btn.icon:SetTexture(BR.Icons.GetBuffTexture(castID))
                    ApplyAction(btn, SpellAction(castID, unit))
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
    -- The row covers the "BUFF!" text below the icon.
    if frame.buffText then
        frame.buffText:SetAlpha(count > 0 and 0 or 1)
    end
end

-- An open row closes on combat start.
local rowEvents = CreateFrame("Frame")
BR.Client.RegisterEvent(rowEvents, "PLAYER_REGEN_DISABLED")
rowEvents:SetScript("OnEvent", function()
    for frame in pairs(openRows) do
        CloseRow(frame, true)
    end
end)

-- ============================================================================
-- SECURE FRAME SYNC
-- ============================================================================

---@param frame BuffFrame
---@return string category The frame's own category when it is split, else "main"
local function GetEffectiveCategory(frame)
    if IsCategorySplit(frame.buffCategory) then
        return frame.buffCategory
    end
    return "main"
end

-- A mover drag calls this. Without it, sub-icons stay at the old position.
local function HideSecureFramesForCatKey(catKey)
    if InCombatLockdown() then
        return
    end
    for frame in pairs(secureHostFrames) do
        -- A detached icon matches on its buff key or its groupId, because a grouped
        -- buff stores its detach state under the group key.
        local effectiveCat = GetEffectiveCategory(frame)
        local groupId = frame.buffDef and frame.buffDef.groupId
        if effectiveCat == catKey or frame.key == catKey or groupId == catKey then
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
---@param host table The frame that the overlay covers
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
    if BR.Display.IsTestMode() or not BR.Display.IsFrameLocked() then
        entry.ending = "testOrUnlocked"
        HideAllSecureFrames()
        return true
    end
    entry.ending = "ran"
    local rectMissing = false
    local outlineFlag = BR.DisplayFonts.GetOutline()
    local ApplyFont = BR.DisplayFonts.ApplyPixels
    for frame in pairs(secureHostFrames) do
        local overlay = frame.clickOverlay
        local hostVisible = frame:IsVisible()
        if overlay then
            local clickable = IsCategoryClickable(frame.buffCategory)
                or KeepsClickWhenCastOff(frame.buffCategory, frame.buffDef, overlay._br_chatRequestKey ~= nil)
            local hasAction = overlay._br_has_action == true
            local result = SyncOverlay(overlay, frame, clickable and hasAction)
            rectMissing = rectMissing or result == "noRect"
            if result == "placed" then
                -- The cooldown timer clears the timestamp when it expires.
                -- The next sync run then re-enables the mouse.
                local cdEnabled = BR.profile.chatRequestCooldown ~= false
                local cdUntil = cdEnabled and overlay._br_chatRequestCooldownUntil
                overlay:EnableMouse(not (cdUntil and cdUntil > GetTime()))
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
        if itemRow or (overlay and ClickActions.RowOf(frame.buffDef)) then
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
                    -- The row and its metrics follow the icon art, inside the border.
                    local hostInset = frame._br_borderInset or 0
                    left, bottom = left + hostInset, bottom + hostInset
                    width, height = width - 2 * hostInset, height - 2 * hostInset
                    local effectiveCat = GetEffectiveCategory(frame)
                    local catSettings = GetCategorySettings(effectiveCat)
                    local baseIconSize = (catSettings.iconSize or 64) - 2 * (frame._br_artBorder or 0)
                    local size, btnSpacing = SubIcons.Metrics(baseIconSize)
                    size = Pixels.Snap(size, frame)
                    btnSpacing = Pixels.Snap(btnSpacing, frame)
                    local subIconSide = (BR.profile.defaults or {}).subIconSide or "BOTTOM"
                    local visibleCount = 0
                    for _, btn in ipairs(frame.actionButtons) do
                        if btn._br_visible then
                            visibleCount = visibleCount + 1
                        end
                    end
                    if visibleCount > 0 then
                        local stackFontSize = ComputeConsumableFontSize("stackCount")
                        local badgeFontSize = ComputeConsumableFontSize("badge")
                        local showSubIconBadge = BR.Config.Get("defaults.consumableBadgeOnSubIcons") == true
                        local blizzardArt = BR.IconStyle.UsesBlizzardArt()
                        -- The buttons already inherit the UIParent alpha.
                        local uiAlpha = UIParent:GetEffectiveAlpha()
                        local hostAlpha = uiAlpha > 0 and frame:GetEffectiveAlpha() / uiAlpha or 1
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
                                    or btn._br_font_size ~= stackFontSize
                                    or btn._br_badge_font_size ~= badgeFontSize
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
                                    btn.count:SetText(
                                        (btn._br_count and not btn._br_permanent) and tostring(btn._br_count) or ""
                                    )
                                    ApplyFont(btn.count, stackFontSize)
                                    -- The holder sits at +10 to draw above borders and glows.
                                    if btn._br_qualityAtlas then
                                        if not btn._br_qualityIcon then
                                            local qHolder = CreateFrame("Frame", nil, btn)
                                            qHolder:SetAllPoints()
                                            qHolder:SetFrameLevel(btn:GetFrameLevel() + 10)
                                            btn._br_qualityIcon = qHolder:CreateTexture(nil, "OVERLAY", nil, 7)
                                        end
                                        local qOffset = -floor(size * 0.125)
                                        local qSize = max(10, floor(size * 0.45))
                                        btn._br_qualityIcon:ClearAllPoints()
                                        btn._br_qualityIcon:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", qOffset, qOffset)
                                        btn._br_qualityIcon:SetSize(qSize, qSize)
                                        btn._br_qualityIcon:SetAtlas(btn._br_qualityAtlas)
                                        btn._br_qualityIcon:Show()
                                    elseif btn._br_qualityIcon then
                                        btn._br_qualityIcon:Hide()
                                    end
                                    local bc = showSubIconBadge and btn._br_badge and BADGE_COLORS[btn._br_badge]
                                    if bc then
                                        if not btn._br_badgeLabel then
                                            btn._br_badgeLabel = btn:CreateFontString(nil, "OVERLAY", nil, 7)
                                        end
                                        btn._br_badgeLabel:ClearAllPoints()
                                        btn._br_badgeLabel:SetPoint(
                                            "TOPLEFT",
                                            btn,
                                            "TOPLEFT",
                                            btn._br_textInset,
                                            -btn._br_textInset
                                        )
                                        ApplyFont(btn._br_badgeLabel, badgeFontSize)
                                        btn._br_badgeLabel:SetTextColor(bc.r, bc.g, bc.b, 1)
                                        btn._br_badgeLabel:SetText(btn._br_badge)
                                        btn._br_badgeLabel:Show()
                                    elseif btn._br_badgeLabel then
                                        btn._br_badgeLabel:Hide()
                                    end
                                    btn._br_font_size = stackFontSize
                                    btn._br_badge_font_size = badgeFontSize
                                    btn._br_font_outline = outlineFlag
                                    btn._br_needs_sync = false
                                end
                                do
                                    local cdStart, cdDuration
                                    if btn._br_permanent then
                                        cdStart, cdDuration = GetItemCooldown(btn.itemID)
                                    end
                                    if cdStart and cdDuration then
                                        if not btn._br_cooldown then
                                            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate") --[[@as Cooldown]]
                                            cd:EnableMouse(false)
                                            btn._br_cooldown = cd
                                        end
                                        BR.IconStyle.AnchorCooldown(btn._br_cooldown, btn, btn)
                                        BR.IconStyle.StyleItemCooldown(btn._br_cooldown, btn)
                                        btn._br_cooldown:SetCooldown(cdStart, cdDuration)
                                    elseif btn._br_cooldown then
                                        btn._br_cooldown:Clear()
                                    end
                                end
                                SubIcons.SetAlpha(btn, hostAlpha)
                                -- A new button starts on the "hide" driver.
                                if SubIcons.Activate(btn) and RowRevealMode() == "hover" then
                                    btn._br_fadeIn:Play()
                                end
                                if not btn:IsShown() then
                                    btn:Show()
                                end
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
                    if result == "placed" then
                        extraOverlay:EnableMouse(true)
                    end
                end
            end
        end
    end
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
    overlay._br_chatRequestMsg = nil
    overlay._br_chatRequestCooldownUntil = nil
    overlay.itemID = nil
    ParkOverlay(overlay)
end

---Run a macro whose text depends on state that PreClick reads at click time, such
---as the weapon slot a poison applies to. The identity is the spell, because
---PreClick rebuilds the text on every click.
---@param macroFn function Builds the macro text from a spell ID
---@param spellID number
---@return BRSecureAction
local function ClickMacroAction(macroFn, spellID)
    local action = NewAction("macro", "clickmacro", spellID)
    action.macroFn = macroFn
    action.macroSpellID = spellID
    return action
end

---Ask the group for a buff the player cannot cast.
---@param frame BuffFrame The buff frame
---@return BRSecureAction? action nil when the buff resolves no request text
local function ChatAction(frame)
    local msg = ChatRequest.ResolveMessage(frame.key, frame.displayName)
    if not msg then
        return nil
    end
    -- The prefix is compared, not folded into the identity: a group change must
    -- rewrite the macro, and the concat belongs on the write path.
    local action = NewAction("macro", "chat", msg)
    action.prefix = ChatRequest.GetPrefix()
    action.chatKey = frame.key
    action.chatMsg = msg
    return action
end

-- ============================================================================
-- SUB-ELEMENT HANDLERS
-- ============================================================================

---@param frame BuffFrame The buff frame
---@param actionItems table[]? Cached consumable items
---@param frameHighlight boolean Per-frame highlight
---@param db BRProfile
local function UpdateConsumableSubElements(frame, actionItems, frameHighlight, db)
    local displayMode = (db.defaults or {}).consumableDisplayMode or "sub_icons"

    -- The sync applies the click settings to the item row.
    if frame._br_rowItems then
        frame._br_rowDirty = true
    end

    if displayMode == "expanded" and frame.extraFrames and actionItems then
        for _, extra in ipairs(frame.extraFrames) do
            -- Display sets _br_item: an expiring buff shows a subset of actionItems.
            if extra:IsShown() and extra._br_item then
                local eOverlay = extra.clickOverlay or CreateClickOverlay(extra)
                ApplyAction(eOverlay, ConsumableItemAction(extra._br_item, frame))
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
        local petSpell = extra._br_pet_action and extra._br_pet_action.spellName
        if extra:IsShown() and petSpell then
            local eOverlay = extra.clickOverlay or CreateClickOverlay(extra)
            ApplyAction(eOverlay, PetAction(petSpell))
            eOverlay:EnableMouse(true)
            if eOverlay.highlight then
                eOverlay.highlight:SetShown(frameHighlight)
            end
            if extra._br_pet_action.petSpecIcon then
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

-- ============================================================================
-- UPDATE ACTION BUTTONS (CLICK-TO-CAST WIRING)
-- ============================================================================

---Resolve the click action for a buff frame. Reads buff data and config only:
---no frame writes, no secure API. The branch order is the action priority.
---@param frame BuffFrame The buff frame
---@param category string
---@param db BRProfile
---@return BRSecureAction? action nil when the frame has no click action
---@return table[]? actionItems Consumable items behind the action (consumable category only)
local function ResolveAction(frame, category, db)
    local def = frame.buffDef

    -- A click must not spend again the item that started the countdown.
    local entry = BR.Reminders.entries[frame.key]
    if entry and IsCountdownEntry(entry) then
        return nil
    end

    if category == "consumable" then
        local actionItems = ClickActions.GetConsumableItems(def)
        if actionItems then
            return ConsumableItemAction(actionItems[1], frame), actionItems
        end
        -- Nothing in the bags. Cast the creation spell if the player knows one.
        if def and (not def.casterClass or def.casterClass == playerClass) then
            local castableID = def.castSpellID or def.spellID
            if def.clickMacro then
                return ClickMacroAction(def.clickMacro, castableID), actionItems
            end
            if def.castSpellID then
                return SpellAction(def.castSpellID), actionItems
            end
        end
        -- The player cannot create the consumable and carries none. Ask the
        -- provider class in chat, as raid and presence buffs do.
        if def and def.chatRequestable and db.requestBuffInChat then
            return ChatAction(frame), actionItems
        end
        return nil, actionItems
    end

    if frame.key == "petPassive" then
        return MacroAction("petassist", "/petassist")
    end

    if frame.key == "repairGear" then
        -- The macro summons the vendor mount where it can be summoned, and uses the
        -- repair item everywhere else. The conditions exclude each other, so one
        -- click never spends both. A player who owns neither gets an inert icon.
        local sources = BR.GameContext.Equipment.GetRepairSources()
        local mountName = sources.mountSpellID and BR.GetSpellName(sources.mountSpellID)
        local itemID = sources.itemID
        local macro, tipSpellID, tipItemID
        if mountName and itemID then
            -- Where the mount is blocked, the item takes the whole macro: an area
            -- can block mounts and still read as outdoors, and the conditional
            -- would send the click to a cast that fails.
            tipItemID = itemID
            if BR.GameContext.Equipment.IsRepairMountUsable() then
                macro = "/use [indoors] item:" .. itemID .. "\n/cast [outdoors] " .. mountName
                tipSpellID = sources.mountSpellID
            else
                macro = "/use item:" .. itemID
            end
        elseif mountName then
            macro = "/cast " .. mountName
            tipSpellID = sources.mountSpellID
        elseif itemID then
            macro = "/use item:" .. itemID
            tipItemID = itemID
        else
            return nil
        end
        local action = MacroAction("repair", macro)
        action.tipSpellID = tipSpellID
        action.tipItemID = tipItemID
        return action
    end

    if def and def.clickMacroText then
        local macrotext = def.clickMacroText()
        return macrotext and MacroAction("clickmacrotext", macrotext) or nil
    end

    if def and def.clickItem then
        local itemID = def.clickItem
        if type(itemID) == "function" then
            itemID = itemID()
        end
        if itemID then
            local unit, blocked = ClickActions.GetTarget(def, category)
            if blocked then
                return NewAction("none", "pinblocked", true)
            end
            return ItemAction(itemID, nil, nil, unit)
        end
    end

    local petSpell = frame._br_pet_action and frame._br_pet_action.spellName
    local castableID
    if petSpell then
        castableID = petSpell
    elseif category == "custom" then
        local customType, customValue = ResolveCustomClickAction(def)
        if customType == "spell" then
            castableID = customValue
        elseif customType == "macro" then
            return MacroAction("custommacro", customValue)
        elseif customType == "item" then
            return ItemAction(customValue, nil, "customitem")
        end
    else
        castableID = GetCastableSpell(def)
    end

    if castableID and not (def and def.noClickToCast) then
        if def and def.clickMacro then
            return ClickMacroAction(def.clickMacro, castableID)
        end
        if petSpell then
            return PetAction(castableID)
        end
        -- The stored unit is the current pick, for the hover highlight. PreClick
        -- picks again at click time, because the group can change in between.
        if category == "raid" and def and def.castOnMissing then
            local _, pickUnit, blocked = ClickActions.PickDefCast(def, castableID)
            local action = SpellAction(castableID, not blocked and (pickUnit or "player") or nil)
            action.pickDef = def
            return action
        end
        if def and def.clickSpell then
            local action = SpellAction(castableID, def.castUnit)
            action.spellFn = def.clickSpell
            return action
        end
        -- A pin blocks only a cast that takes a target, so Create Soulstone still casts.
        local unit, blocked = ClickActions.GetTarget(def, category)
        if blocked and C_Spell.SpellHasRange(castableID) then
            return NewAction("none", "pinblocked", true)
        end
        return SpellAction(castableID, unit)
    end

    if db.requestBuffInChat and def and def.chatRequestable and not frame.isPlayerBuff then
        return ChatAction(frame)
    end
    return nil
end

-- ============================================================================
-- DESCRIPTION TOOLTIPS
-- ============================================================================
-- The game tooltip of the spell or item that an icon uses. The tooltip setting of
-- the category gates it, and it never shows in combat. Info tooltips (the last
-- target and the next pick) are separate: the setting never gates them.

---@alias TooltipSubjectKind "spell"|"item"

---@class DescriptionTooltipOpts
---@field spellID? number Spell to show in place of the resolved subject
---@field itemID? number Item to show in place of the resolved subject
---@field addLines? fun(tooltip: table) Adds lines at the end, before the tooltip shows
---@field fallback? fun() Draws a short tooltip while the tooltip key is up

---The spell or item that a click on the frame uses, read at hover time. Where no
---click resolves, the spell that the icon shows. Out of combat only: the click
---resolvers read unit state, which combat can make secret.
---@param frame BuffFrame The hovered buff frame or extra frame
---@return TooltipSubjectKind? kind
---@return number? id
local function ResolveDescriptionSubject(frame)
    if frame._br_item then
        return "item", frame._br_item.itemID
    end
    if frame._br_pet_action then
        return "spell", frame._br_pet_action.spellID
    end
    local def = frame.buffDef
    if not def then
        return nil
    end
    local tooltipItemID = def.tooltipItemID and def.tooltipItemID()
    if tooltipItemID then
        return "item", tooltipItemID
    end
    -- ResolveAction fills the shared scratch action. A hover never runs inside a resolve.
    local action = ResolveAction(frame, frame.buffCategory, BR.profile)
    -- A chat request asks for the buff, so the buff spell describes it.
    if action and not action.chatKey then
        -- The repair macro uses the item indoors and the mount outdoors.
        if action.tipSpellID and not (action.tipItemID and IsIndoors()) then
            return "spell", action.tipSpellID
        end
        local itemID = action.tipItemID or action.itemID
        if itemID then
            return "item", itemID
        end
        local spellID = action.macroSpellID or action.spellID
        if action.pickDef then
            spellID = ClickActions.PickDefCast(action.pickDef, spellID)
        elseif action.spellFn then
            spellID = action.spellFn()
        end
        if spellID then
            return "spell", spellID
        end
    end
    local spellID = GetCastableSpell(def) or (type(def.spellID) == "table" and def.spellID[1] or def.spellID)
    if spellID then
        return "spell", spellID
    end
    return nil
end

---@param owner table
---@param def BuffDef? For the provider line
---@param kind TooltipSubjectKind? nil shows only the name
---@param id number?
---@param name string?
---@param addLines (fun(tooltip: table))?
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
---@param owner table The hovered frame, which anchors the tooltip
---@param frame BuffFrame The buff frame or extra frame that the tooltip describes
---@param opts DescriptionTooltipOpts?
---@return boolean shown false when the setting or combat blocks the tooltip, or when nothing describes the frame
local function ShowDescriptionTooltip(owner, frame, opts)
    if InCombatLockdown() or not BR.Display.IsDescriptionTooltipOn(frame.buffCategory) then
        return false
    end
    ---@type TooltipSubjectKind?, number?
    local kind, id
    if opts and opts.itemID then
        kind, id = "item", opts.itemID
    elseif opts and opts.spellID then
        kind, id = "spell", opts.spellID
    else
        kind, id = ResolveDescriptionSubject(frame)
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

---@param category string
local function UpdateActionButtons(category)
    if InCombatLockdown() or BR.Display.IsTestMode() then
        return
    end

    -- A category with no frames skips the whole pass, the sync included.
    local frames = BR.Display.framesByCategory and BR.Display.framesByCategory[category]
    if not frames or not next(frames) then
        return
    end

    local db = BR.profile
    local enabled = IsCategoryClickable(category)
    local showHighlight = enabled and GetCategorySetting(category, "clickableHighlight") ~= false

    local mayOverride = MayResolveAction(category)

    for _, frame in pairs(frames) do
        if frame.buffCategory == category then
            local entry = BR.Reminders.entries[frame.key]
            -- Set also where nothing resolves, so the display never asks again for the same state.
            frame._br_resolvedCountdown = entry ~= nil and IsCountdownEntry(entry)
            local action, actionItems
            if mayOverride then
                action, actionItems = ResolveAction(frame, category, db)
            end
            -- The right-click menu needs an overlay also where the left click does
            -- nothing. A loadout frame takes its own clicks, so no overlay covers it.
            if not action and enabled and category ~= "loadout" and db.defaults.rightClickMenu ~= false then
                action = NewAction("none", "none", true)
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

-- ChatAction puts the channel prefix inside the macrotext, and PreClick cannot
-- rewrite it in time. Only a new resolve makes the prefix current after the
-- player changes group or profile.
local function RefreshChatRequestMacros()
    for _, cat in ipairs(ChatRequest.Categories()) do
        UpdateActionButtons(cat)
    end
end

---Rewire every category, also the ones whose click to cast just turned off.
local function UpdateAllActionButtons()
    for _, cat in ipairs(BR.CATEGORY_ORDER) do
        UpdateActionButtons(cat)
    end
end

-- The registry maps a path to one refresh event, and some of these paths already have one.
local CLICK_SETTING_KEYS = { clickable = true, clickableHighlight = true, useCustomInteraction = true }
local CHAT_SETTING_ROOTS = { requestBuffInChat = true, chatRequestMessages = true }
local RequestRewire = NewNextFrameRunner(UpdateAllActionButtons)

-- Deferred, so that one SetMulti rewires once, after every cache wipe of the write.
BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
    if CLICK_SETTING_KEYS[path:match("[^.]+$")] or CHAT_SETTING_ROOTS[path:match("^[^.]+")] then
        RequestRewire()
    end
end)

local function RefreshOverlaySpells()
    if InCombatLockdown() or BR.Display.IsTestMode() then
        return
    end

    -- An event can fire before the first PLAYER_ENTERING_WORLD builds the frames.
    local framesByCategory = BR.Display.framesByCategory
    if not framesByCategory then
        return
    end
    for cat in pairs(framesByCategory) do
        if MayResolveAction(cat) then
            UpdateActionButtons(cat)
        end
    end
end

BR.SecureButtons = {
    UpdateActionButtons = UpdateActionButtons,
    ShowDescriptionTooltip = ShowDescriptionTooltip,
    UnregisterSecureHost = UnregisterSecureHost,
    EachHostFrame = EachHostFrame,
    RefreshOverlaySpells = RefreshOverlaySpells,
    RefreshChatRequestMacros = RefreshChatRequestMacros,
    SetItemRow = SetItemRow,
    HideAllSecureFrames = HideAllSecureFrames,
    HideSecureFramesForCatKey = HideSecureFramesForCatKey,
    ScheduleSecureSync = ScheduleSecureSync,
    GetSyncLog = GetSyncLog,
    GetSyncLatch = GetSyncLatch,
    ComputeConsumableFontSize = ComputeConsumableFontSize,
    FormatStackCount = FormatStackCount,
    GetItemCooldown = GetItemCooldown,
    BADGE_COLORS = BADGE_COLORS,
    ReapplyPetSpecIconIfHovered = ReapplyPetSpecIconIfHovered,
    RefreshHoverTip = RefreshHoverTip,
}
