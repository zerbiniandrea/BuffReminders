local _, ns = ...
---@class BR
local BR = ns

-- On-demand diagnostics for bug reports. Each command prints the raw values that
-- feed one check, so a user can paste the output into an issue. The commands are
-- intentionally not localized. The file must load after Display.lua, because it adds
-- its commands to BR.Display.

-- Diagnostic for the DK "Wrong Rune" false-positive reports: every value that
-- feeds the dkRuneMH / dkRuneOH checks.
local function PrintRuneDebug()
    local PREFIX = "|cff00ccffBuffReminders rune debug:|r "
    local function line(...)
        print(PREFIX .. table.concat({ ... }, " "))
    end

    local class = BR.GameContext.PLAYER_CLASS
    line("class =", tostring(class))

    local specId = BR.GameContext.Spec.GetPlayerSpecId()
    local specName
    if specId then
        specName = select(2, GetSpecializationInfoByID(specId))
    end
    line("specId =", tostring(specId), "(" .. tostring(specName) .. ")")

    local hasOH = BR.GameContext.Equipment.HasOffHandWeapon()
    line("HasOffHandWeapon =", tostring(hasOH), "| HasShield =", tostring(BR.GameContext.Equipment.HasShield()))
    line("IsRestricted =", tostring(BR.Reminders.IsRestricted()), "(checks are suppressed when true)")

    -- The visibility lines below read the entries of a fresh compute.
    BR.CallbackRegistry:TriggerEvent("RenderRequested", true)
    line("hideReason =", tostring(BR.Reminders.hideReason), "(the entries stay stale while it is set)")

    local runeByEnchant = {}
    for _, rune in ipairs(BR.BuffData.dkRuneforges) do
        runeByEnchant[rune.enchantID] = BR.GetSpellName(rune.spellID) or rune.key
    end
    local function enchantLabel(id)
        if not id then
            return "none"
        end
        return tostring(id) .. " (" .. (runeByEnchant[id] or "UNKNOWN - not in DK_RUNEFORGES") .. ")"
    end

    -- An escaped link prints as literal text. A clickable link drops the enchant payload on paste.
    local function escapeLink(link)
        if not link then
            return "nil"
        end
        return (link:gsub("|", "||"))
    end
    line("MH link =", escapeLink(GetInventoryItemLink("player", BR.HandSlot.MainHand)))
    line("OH link =", escapeLink(GetInventoryItemLink("player", BR.HandSlot.OffHand)))
    line("MH permanent enchant =", enchantLabel(BR.GameContext.Weapons.GetPermanentEnchantID(BR.HandSlot.MainHand)))
    line("OH permanent enchant =", enchantLabel(BR.GameContext.Weapons.GetPermanentEnchantID(BR.HandSlot.OffHand)))

    -- The rune checks ignore temporary enchants. The line is context only.
    local hasMain, _, _, mainID, hasOff, _, _, offID = GetWeaponEnchantInfo()
    line("temp enchant MH =", tostring(hasMain), tostring(mainID), "| OH =", tostring(hasOff), tostring(offID))

    local prefs = BR.profile.dkRunePreferences
    local specPrefs = prefs and specId and prefs[specId]
    local function dumpBucket(name, bucket)
        if not bucket or not next(bucket) then
            line("prefs." .. name, "= (empty)")
            return
        end
        local parts = {}
        for id in pairs(bucket) do
            parts[#parts + 1] = enchantLabel(id)
        end
        line("prefs." .. name, "=", table.concat(parts, ", "))
    end
    if not specPrefs then
        line("dkRunePreferences[specId] = nil (nothing configured for this spec)")
    else
        dumpBucket("mainhand (2H)", specPrefs.mainhand)
        dumpBucket("dw_mainhand", specPrefs.dw_mainhand)
        dumpBucket("dw_offhand", specPrefs.dw_offhand)
    end

    line("MH check uses bucket:", hasOH and "dw_mainhand" or "mainhand (2H)")
    local mhEntry = BR.Reminders.entries and BR.Reminders.entries.dkRuneMH
    local ohEntry = BR.Reminders.entries and BR.Reminders.entries.dkRuneOH
    line("dkRuneMH visible =", tostring(mhEntry and mhEntry.visible))
    line("dkRuneOH visible =", tostring(ohEntry and ohEntry.visible))
end

-- Diagnostic for false "missing" reports: the C_Secrets answers, and for one spell a
-- cross-check of its secrecy class against a live read. Only a mismatch in this
-- cross-check justifies an OVERRIDE_NOT_TRACKABLE entry.

local SECRECY_LEVEL_NAMES = { [0] = "NeverSecret", [1] = "AlwaysSecret", [2] = "ContextuallySecret" }

local function PrintSecretDebug(arg)
    local PREFIX = "|cff00ccffBuffReminders secret debug:|r "
    local function line(...)
        print(PREFIX .. table.concat({ ... }, " "))
    end
    local function str(v)
        if v == nil then
            return "nil"
        end
        if issecretvalue(v) then
            return "SECRET"
        end
        return tostring(v)
    end
    -- Every C_Secrets call is wrapped: a client without the namespace or a
    -- member must not stop the dump.
    local function ask(fn, ...)
        if type(fn) ~= "function" then
            return "unavailable"
        end
        local ok, v = pcall(fn, ...)
        if not ok then
            return "ERROR(" .. tostring(v) .. ")"
        end
        return str(v)
    end
    local S = C_Secrets
    local AuraField = BR.Secret.AuraField

    line("addon =", C_AddOns.GetAddOnMetadata("BuffReminders", "Version") or "?", "| client =", (GetBuildInfo()))
    local _, instanceType, difficultyID = GetInstanceInfo()
    line(
        "zone =",
        str(instanceType),
        "| difficultyID =",
        str(difficultyID),
        "| InCombatLockdown =",
        tostring(InCombatLockdown())
    )
    line("IsRestricted() =", tostring(BR.Reminders.IsRestricted()))

    line("HasSecretRestrictions =", ask(S.HasSecretRestrictions))
    line("ShouldAurasBeSecret =", ask(S.ShouldAurasBeSecret))
    line("ShouldCooldownsBeSecret =", ask(S.ShouldCooldownsBeSecret))
    line("ShouldUnitIdentityBeSecret(player) =", ask(S.ShouldUnitIdentityBeSecret, "player"))

    -- Group-unit identity sample: the ally class and role caches of GameContext.Roster
    -- exist because these reads can degrade to secrets.
    if IsInGroup() then
        local unit = UnitExists("party1") and "party1" or "raid1"
        line(
            "ShouldUnitIdentityBeSecret(" .. unit .. ") =",
            ask(S.ShouldUnitIdentityBeSecret, unit),
            "| UnitClass =",
            str(select(2, UnitClass(unit))),
            "| UnitGroupRolesAssigned =",
            str(UnitGroupRolesAssigned(unit)),
            "| UnitIsPlayer =",
            str(UnitIsPlayer(unit)),
            "| UnitLevel =",
            str(UnitLevel(unit))
        )
    end

    local okEnum, firstAura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", 1, "HELPFUL")
    line("enumerate player =", okEnum and ("OK spellId=" .. str(AuraField(firstAura, "spellId"))) or "THREW")

    if not arg then
        return
    end
    local id = tonumber(arg)
    if not id then
        line("unknown spell '" .. tostring(arg) .. "'. Usage: /br secretdebug [spellID]")
        return
    end

    -- A non-nil aura table proves presence, because table identity is never secret.
    local level
    local okLevel, rawLevel = pcall(S.GetSpellAuraSecrecy, id)
    if okLevel and not issecretvalue(rawLevel) then
        level = rawLevel
    end
    local okRead, aura = pcall(C_UnitAuras.GetUnitAuraBySpellID, "player", id)
    local readResult
    if not okRead then
        readResult = "THREW"
    elseif aura == nil then
        readResult = "nil"
    elseif issecretvalue(aura) then
        readResult = "SECRET"
    else
        readResult = "FOUND"
    end
    line(
        "live check",
        tostring(id),
        str(C_Spell.GetSpellName(id)),
        "| classification =",
        SECRECY_LEVEL_NAMES[level] or str(level),
        "| ShouldSpellAuraBeSecret =",
        ask(S.ShouldSpellAuraBeSecret, id),
        "| IsAuraSpellTrackable =",
        tostring(BR.Restrictions.IsAuraSpellTrackable(id)),
        "| GetUnitAuraBySpellID(player) =",
        readResult
    )
end

local SPELL_DEBUG_CATEGORIES = { "raid", "presence", "targeted", "self", "pet", "consumable", "utility" }

---@class SpellDebugRow
---@field id number?
---@field role "aura"|"npc"|"cast"|"icon scan"

---The spell IDs that the aura check of the buff queries, then its cast spell.
---@param buff BuffDef
---@return SpellDebugRow[]
local function BuffSpellRows(buff)
    local rows = {}
    local ids = BR.Auras.QueryIDs(buff)
    if ids == false then
        rows[1] = { role = "icon scan" }
    elseif ids then
        for _, id in ipairs(BR.GameContext.Spells.AsList(ids)) do
            rows[#rows + 1] = { id = id, role = id == buff.npcSpellID and "npc" or "aura" }
        end
    end
    local castIDs = buff.castSpellID
    if castIDs then
        local queried = {}
        for _, row in ipairs(rows) do
            if row.id then
                queried[row.id] = true
            end
        end
        for _, id in ipairs(BR.GameContext.Spells.AsList(castIDs)) do
            if not queried[id] then
                rows[#rows + 1] = { id = id, role = "cast" }
            end
        end
    end
    return rows
end

---@class SpellDebugWindow : BRPanel
---@field area TextAreaHolder
---@field hint FontString
---@field title FontString

local spellDebugWindow
local COPY_HINT = "Press Ctrl+C, then Esc to close."
local COPIED_HINT_SECONDS = 2

---@param text string
---@param titleText string
local function ShowCopyWindow(text, titleText)
    if not spellDebugWindow then
        local panel = BR.CreatePanel("BuffRemindersSpellDebug", 720, 460, { escClose = true }) --[[@as SpellDebugWindow]]
        panel:SetPoint("CENTER")
        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        BR.ApplyTitleColor(title)
        title:SetPoint("TOP", 0, -12)
        BR.AddCloseButton(panel)

        local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("BOTTOMLEFT", 16, 16)
        local hintToken = 0
        local area = BR.Components.TextArea(panel, {
            width = 688,
            height = 372,
            copyOnly = true,
            onCopy = function()
                hintToken = hintToken + 1
                local token = hintToken
                hint:SetText("Copied.")
                C_Timer.After(COPIED_HINT_SECONDS, function()
                    if token == hintToken then
                        hint:SetText(COPY_HINT)
                    end
                end)
            end,
        })
        area:SetPoint("TOPLEFT", 16, -44)
        -- The area holds the focus, so Esc closes the window in one press.
        area.editBox:SetScript("OnEscapePressed", function()
            panel:Hide()
        end)
        panel.area = area
        panel.hint = hint
        panel.title = title
        spellDebugWindow = panel
    end
    spellDebugWindow.title:SetText(titleText)
    spellDebugWindow.hint:SetText(COPY_HINT)
    spellDebugWindow.area:SetText(text)
    spellDebugWindow:Show()
    -- An edit box in a hidden frame takes no focus, so this must follow Show.
    spellDebugWindow.area:SetFocus()
    spellDebugWindow.area:HighlightText()
end

-- Opens a copy window with one row per spell ID that a buff check queries, for every buff
-- of the active client.
local function ShowSpellDebug()
    local S = C_Secrets
    local class = BR.GameContext.PLAYER_CLASS
    local version, build = GetBuildInfo()
    local lines = {
        string.format(
            "client=%s project=%s build=%s.%s class=%s level=%s",
            BR.CLIENT,
            tostring(WOW_PROJECT_ID),
            tostring(version),
            tostring(build),
            tostring(class),
            tostring(UnitLevel("player"))
        ),
        "category | key | role | id | name | rank | known | secrecy | on player | buff trackable",
    }
    for _, category in ipairs(SPELL_DEBUG_CATEGORIES) do
        for _, buff in ipairs(BR.BuffData.buffTables[category] or {}) do
            local trackable = tostring(BR.Auras.IsTrackable(buff))
            for _, row in ipairs(BuffSpellRows(buff)) do
                local id = row.id
                local name, rank, known, levelName, onPlayer = "-", "-", "-", "-", "-"
                if id then
                    local okLevel, level = pcall(S.GetSpellAuraSecrecy, id)
                    local okAura, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
                    onPlayer = not okAura and "THREW" or issecretvalue(aura) and "SECRET" or tostring(aura ~= nil)
                    levelName = okLevel and not issecretvalue(level) and SECRECY_LEVEL_NAMES[level] or "?"
                    name = tostring((C_Spell.GetSpellName(id)))
                    rank = tostring((C_Spell.GetSpellSubtext(id)))
                    known = tostring(C_SpellBook.IsSpellKnown(id))
                end
                lines[#lines + 1] = string.format(
                    "%s | %s | %s | %s | %s | %s | %s | %s | %s | %s",
                    category,
                    tostring(buff.key),
                    row.role,
                    id and tostring(id) or "-",
                    name,
                    rank,
                    known,
                    levelName,
                    onPlayer,
                    trackable
                )
            end
        end
    end
    ShowCopyWindow(table.concat(lines, "\n"), "BuffReminders spell debug")
end

local lastEnterTime, lastEnterKind
local enterWatcher = CreateFrame("Frame")
BR.Client.RegisterEvent(enterWatcher, "PLAYER_ENTERING_WORLD")
enterWatcher:SetScript("OnEvent", function(_, _, isInitialLogin, isReloadingUi)
    lastEnterTime = GetTime()
    lastEnterKind = isInitialLogin and "login" or isReloadingUi and "reload" or "zone"
end)

local CLICK_ATTRIBUTES = { "type", "type1", "type2", "spell", "item", "unit", "macrotext" }

---@param v any
---@return string
local function ClickStr(v)
    if v == nil then
        return "nil"
    end
    if issecretvalue(v) then
        return "SECRET"
    end
    if type(v) == "number" then
        return (string.format("%.2f", v):gsub("%.?0+$", ""))
    end
    return (tostring(v):gsub("\n", "\\n"))
end

---Calls a method of the object and joins its results with commas.
---@param obj ScriptRegion
---@param method string
---@return string
local function Ask(obj, method, ...)
    local fn = obj[method]
    if type(fn) ~= "function" then
        return "n/a"
    end
    local function join(ok, ...)
        if not ok then
            return "ERROR(" .. tostring((...)) .. ")"
        end
        local parts = {}
        for i = 1, select("#", ...) do
            parts[i] = ClickStr((select(i, ...)))
        end
        return #parts > 0 and table.concat(parts, ",") or "nil"
    end
    return join(pcall(fn, obj, ...))
end

---@param frame ScriptRegion?
---@return string
local function FrameName(frame)
    if not frame then
        return "nil"
    end
    local okForbidden, forbidden = pcall(frame.IsForbidden, frame)
    if okForbidden and forbidden then
        return "FORBIDDEN"
    end
    local okDebug, debugName = pcall(frame.GetDebugName, frame)
    if okDebug and debugName and debugName ~= "" then
        return ClickStr(debugName)
    end
    local okName, name = pcall(frame.GetName, frame)
    if okName and name then
        return ClickStr(name)
    end
    return tostring(frame)
end

---The rect of the frame in screen pixels, or nil when the frame has no rect.
---@param frame Region
---@return number?, number?, number?, number?
local function PixelRect(frame)
    local okRect, left, bottom, width, height = pcall(frame.GetRect, frame)
    local okScale, scale = pcall(frame.GetEffectiveScale, frame)
    if not okRect or not okScale or not left or issecretvalue(left) or issecretvalue(scale) then
        return nil
    end
    return left * scale, bottom * scale, width * scale, height * scale
end

---@param host BuffFrame
---@param overlay ClickOverlay
---@return string
local function RectMatch(host, overlay)
    local hl, hb, hw, hh = PixelRect(host)
    local ol, ob, ow, oh = PixelRect(overlay)
    if not hl or not ol then
        return "unknown"
    end
    local match = math.abs(hl - ol) <= 0.5
        and math.abs(hb - ob) <= 0.5
        and math.abs(hw - ow) <= 0.5
        and math.abs(hh - oh) <= 0.5
    return tostring(match)
end

---@param lines string[]
---@param label string
---@param host BuffFrame
---@param overlay ClickOverlay?
local function AddOverlayLines(lines, label, host, overlay)
    if not overlay then
        lines[#lines + 1] = "  " .. label .. ": none"
        return
    end
    lines[#lines + 1] = string.format(
        "  %s: shown=%s visible=%s mouse=%s rect=%s scale=%s strata=%s level=%s hasAction=%s actionType=%s"
            .. " chatKey=%s chatCooldownUntil=%s",
        label,
        Ask(overlay, "IsShown"),
        Ask(overlay, "IsVisible"),
        Ask(overlay, "IsMouseEnabled"),
        Ask(overlay, "GetRect"),
        Ask(overlay, "GetEffectiveScale"),
        Ask(overlay, "GetFrameStrata"),
        Ask(overlay, "GetFrameLevel"),
        ClickStr(overlay._br_has_action),
        ClickStr(overlay._br_action_type),
        ClickStr(overlay._br_chatRequestKey),
        ClickStr(overlay._br_chatRequestCooldownUntil)
    )
    local attrs = {}
    for _, name in ipairs(CLICK_ATTRIBUTES) do
        attrs[#attrs + 1] = name .. "=" .. Ask(overlay, "GetAttribute", name)
    end
    lines[#lines + 1] = "    attrs: " .. table.concat(attrs, " ")
    lines[#lines + 1] = string.format(
        "    rectMatch=%s cached=%s,%s,%s,%s",
        RectMatch(host, overlay),
        ClickStr(overlay._br_left),
        ClickStr(overlay._br_bottom),
        ClickStr(overlay._br_width),
        ClickStr(overlay._br_height)
    )
end

---@param lines string[]
---@param frame BuffFrame
local function AddHostLines(lines, frame)
    local category = frame.buffCategory
    local clickable = category and BR.Config.GetCategorySetting(category, "clickable")
    local okPoint, _, relativeTo = pcall(frame.GetPoint, frame, 1)
    local overlay = frame.clickOverlay
    local okVisible, visible = pcall(frame.IsVisible, frame)
    local okShown, overlayShown = pcall(function()
        return overlay and overlay:IsShown()
    end)
    local stuck = not InCombatLockdown()
        and okVisible
        and visible == true
        and overlay ~= nil
        and overlay._br_has_action == true
        and clickable == true
        and okShown
        and not overlayShown
    lines[#lines + 1] = string.format(
        "host key=%s category=%s clickable=%s shown=%s visible=%s rect=%s scale=%s alpha=%s strata=%s"
            .. " level=%s points=%s anchor=%s%s",
        ClickStr(frame.key),
        ClickStr(category),
        ClickStr(clickable),
        Ask(frame, "IsShown"),
        Ask(frame, "IsVisible"),
        Ask(frame, "GetRect"),
        Ask(frame, "GetEffectiveScale"),
        Ask(frame, "GetEffectiveAlpha"),
        Ask(frame, "GetFrameStrata"),
        Ask(frame, "GetFrameLevel"),
        Ask(frame, "GetNumPoints"),
        okPoint and FrameName(relativeTo) or "ERROR",
        stuck and " stuck=true" or ""
    )
    AddOverlayLines(lines, "overlay", frame, overlay)
    for i, extra in ipairs(frame.extraFrames or {}) do
        AddOverlayLines(lines, "extra" .. i .. " overlay", extra, extra.clickOverlay)
    end
    for i, btn in ipairs(frame.actionButtons or {}) do
        lines[#lines + 1] = string.format(
            "  sub%d: shown=%s visible=%s mouse=%s rect=%s type=%s spell=%s item=%s",
            i,
            Ask(btn, "IsShown"),
            Ask(btn, "IsVisible"),
            Ask(btn, "IsMouseEnabled"),
            Ask(btn, "GetRect"),
            Ask(btn, "GetAttribute", "type"),
            Ask(btn, "GetAttribute", "spell"),
            Ask(btn, "GetAttribute", "item")
        )
    end
end

-- Opens a copy window with every value that decides whether a click reaches a secure
-- button of the addon.
local function ShowClickDebug()
    ---@type BuffFrame[]
    local hosts = {}
    BR.SecureButtons.EachHostFrame(function(frame)
        hosts[#hosts + 1] = frame
    end)
    local function visibleRank(frame)
        local ok, visible = pcall(frame.IsVisible, frame)
        return ok and visible == true and 0 or 1
    end
    table.sort(hosts, function(a, b)
        local ra, rb = visibleRank(a), visibleRank(b)
        if ra ~= rb then
            return ra < rb
        end
        return tostring(a.key) < tostring(b.key)
    end)

    local ownButtons = {} ---@type table<Frame, string>
    for _, frame in ipairs(hosts) do
        local key = tostring(frame.key)
        if frame.clickOverlay then
            ownButtons[frame.clickOverlay] = key .. " overlay"
        end
        for i, extra in ipairs(frame.extraFrames or {}) do
            if extra.clickOverlay then
                ownButtons[extra.clickOverlay] = key .. " extra" .. i .. " overlay"
            end
        end
        for i, btn in ipairs(frame.actionButtons or {}) do
            ownButtons[btn] = key .. " sub" .. i
        end
    end

    local syncLog = BR.SecureButtons.GetSyncLog()
    local syncPending, syncPendingSince, syncDropped = BR.SecureButtons.GetSyncLatch()
    local now = GetTime()
    local version, build = GetBuildInfo()
    local physicalWidth, physicalHeight = GetPhysicalScreenSize()
    local lines = {
        "Hover the icon that does not react to clicks while you type /br clickdebug.",
        string.format(
            "addon=%s client=%s build=%s.%s",
            ClickStr(C_AddOns.GetAddOnMetadata("BuffReminders", "Version")),
            ClickStr(BR.CLIENT),
            ClickStr(version),
            ClickStr(build)
        ),
        string.format(
            "combat=%s testMode=%s locked=%s sinceEnterWorld=%s enterKind=%s sinceSync=%s syncPending=%s pendingFor=%s dropped=%s",
            ClickStr(InCombatLockdown()),
            ClickStr(BR.TestMode.IsOn()),
            ClickStr(BR.Display.IsFrameLocked()),
            lastEnterTime and ClickStr(now - lastEnterTime) or "nil",
            ClickStr(lastEnterKind),
            syncLog[1] and ClickStr(now - syncLog[1].time) or "nil",
            ClickStr(syncPending),
            syncPending and ClickStr(now - syncPendingSince) or "nil",
            ClickStr(syncDropped)
        ),
        string.format(
            "screen physical=%sx%s size=%sx%s uiScale=%s useUiScale=%s parentScale=%s parentEffective=%s"
                .. " parentRect=%s",
            ClickStr(physicalWidth),
            ClickStr(physicalHeight),
            ClickStr(GetScreenWidth()),
            ClickStr(GetScreenHeight()),
            ClickStr(C_CVar.GetCVar("uiScale")),
            ClickStr(C_CVar.GetCVar("useUiScale")),
            Ask(UIParent, "GetScale"),
            Ask(UIParent, "GetEffectiveScale"),
            Ask(UIParent, "GetRect")
        ),
    }

    lines[#lines + 1] = "last syncs:" .. (#syncLog == 0 and " none" or "")
    for _, entry in ipairs(syncLog) do
        lines[#lines + 1] = string.format(
            "  %.1fs ago reasons=%s end=%s%s",
            now - entry.time,
            #entry.reasons > 0 and table.concat(entry.reasons, ",") or "none",
            ClickStr(entry.ending),
            entry.error and (" error=" .. entry.error) or ""
        )
        for i = 1, entry.numHosts do
            local host = entry.hosts[i]
            lines[#lines + 1] = string.format(
                "    %s %s%s",
                ClickStr(host.key),
                tostring(host.result),
                host.why and (" " .. host.why) or ""
            )
        end
    end

    local okFoci, foci = pcall(GetMouseFoci)
    if not okFoci or type(foci) ~= "table" then
        lines[#lines + 1] = "focus: unavailable"
        foci = {}
    elseif #foci == 0 then
        lines[#lines + 1] = "focus: none"
    end
    for i, focus in ipairs(foci) do
        local okForbidden, forbidden = pcall(focus.IsForbidden, focus)
        if okForbidden and forbidden then
            lines[#lines + 1] = string.format("focus%d: FORBIDDEN", i)
        else
            local okParent, parent = pcall(focus.GetParent, focus)
            lines[#lines + 1] = string.format(
                "focus%d: name=%s parent=%s type=%s strata=%s level=%s mouse=%s mouseClick=%s protected=%s own=%s",
                i,
                FrameName(focus),
                okParent and FrameName(parent) or "ERROR",
                Ask(focus, "GetObjectType"),
                Ask(focus, "GetFrameStrata"),
                Ask(focus, "GetFrameLevel"),
                Ask(focus, "IsMouseEnabled"),
                Ask(focus, "IsMouseClickEnabled"),
                Ask(focus, "IsProtected"),
                ownButtons[focus] or "no"
            )
        end
    end

    if #hosts == 0 then
        lines[#lines + 1] = "hosts: none"
    end
    for _, frame in ipairs(hosts) do
        AddHostLines(lines, frame)
    end
    ShowCopyWindow(table.concat(lines, "\n"), "BuffReminders click debug")
end

BR.Display.PrintRuneDebug = PrintRuneDebug
BR.Display.PrintSecretDebug = PrintSecretDebug
BR.Display.ShowSpellDebug = ShowSpellDebug
BR.Display.ShowClickDebug = ShowClickDebug
