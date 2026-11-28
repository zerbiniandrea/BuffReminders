local _, ns = ...
---@class BR
local BR = ns

-- On-demand diagnostics for bug reports. Each command prints the raw values that
-- feed one check, so a user can paste the output into an issue. The commands are
-- intentionally not localized. Loads after Display.lua and reads BR.Display at
-- call time.

-- Diagnostic for the DK "Wrong Rune" false-positive reports: every value that
-- feeds the dkRuneMH / dkRuneOH checks.
local function PrintRuneDebug()
    local PREFIX = "|cff00ccffBuffReminders rune debug:|r "
    local function line(...)
        print(PREFIX .. table.concat({ ... }, " "))
    end

    local _, class = UnitClass("player")
    line("class =", tostring(class))

    local specId = BR.StateHelpers.GetPlayerSpecId()
    local specName
    if specId then
        specName = select(2, GetSpecializationInfoByID(specId))
    end
    line("specId =", tostring(specId), "(" .. tostring(specName) .. ")")

    local hasOH = BR.BuffState.HasOffHandWeapon()
    line("HasOffHandWeapon =", tostring(hasOH), "| HasShield =", tostring(BR.BuffState.HasShield()))
    line("IsRestricted =", tostring(BR.BuffState.IsRestricted()), "(checks are suppressed when true)")

    -- Refresh so the permanent-enchant accessors reflect the current item links.
    BR.BuffState.Refresh("full")

    -- Enchant name lookup by enchantID from the runeforge table.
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

    -- Raw item links + the value the addon actually parses/uses. Escape the pipe
    -- codes (| -> ||) so the link prints as copyable literal text instead of
    -- rendering as a clickable [Item Name], which drops the enchant payload
    -- when the user pastes the output.
    local function escapeLink(link)
        if not link then
            return "nil"
        end
        return (link:gsub("|", "||"))
    end
    line("MH link =", escapeLink(GetInventoryItemLink("player", 16)))
    line("OH link =", escapeLink(GetInventoryItemLink("player", 17)))
    line("MH permanent enchant =", enchantLabel(BR.BuffState.GetPermanentWeaponEnchantID(16)))
    line("OH permanent enchant =", enchantLabel(BR.BuffState.GetPermanentWeaponEnchantID(17)))

    -- Temporary weapon enchants (oils/imbues) for completeness - not used by rune check.
    local hasMain, _, _, mainID, hasOff, _, _, offID = GetWeaponEnchantInfo()
    line("temp enchant MH =", tostring(hasMain), tostring(mainID), "| OH =", tostring(hasOff), tostring(offID))

    -- Configured preference buckets for this spec.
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

    -- Which bucket the MH check resolves to, and the verdict of each check.
    line("MH check uses bucket:", hasOH and "dw_mainhand" or "mainhand (2H)")
    local mhEntry = BR.BuffState.entries and BR.BuffState.entries.dkRuneMH
    local ohEntry = BR.BuffState.entries and BR.BuffState.entries.dkRuneOH
    line("dkRuneMH visible =", tostring(mhEntry and mhEntry.visible))
    line("dkRuneOH visible =", tostring(ohEntry and ohEntry.visible))
end

-- Diagnostic for restriction detection: the C_Secrets answers, plus the
-- classification-vs-live-read cross-check for one spell. Paste target for
-- false-"missing" reports; the cross-check is the API-lie detector that
-- justifies an OVERRIDE_NOT_TRACKABLE entry.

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
    line("IsRestricted() =", tostring(BR.BuffState.IsRestricted()))

    line("HasSecretRestrictions =", ask(S.HasSecretRestrictions))
    line("ShouldAurasBeSecret =", ask(S.ShouldAurasBeSecret))
    line("ShouldCooldownsBeSecret =", ask(S.ShouldCooldownsBeSecret))
    line("ShouldUnitIdentityBeSecret(player) =", ask(S.ShouldUnitIdentityBeSecret, "player"))

    -- Group-unit identity sample: the ally class/role caches in State.lua exist
    -- because these reads can degrade to secrets.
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

    -- Cross-check: classification against a real read. A non-nil aura table
    -- proves presence - table identity is never secret.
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
---@param buff table
---@return SpellDebugRow[]
local function BuffSpellRows(buff)
    local rows = {}
    local ids = BR.StateHelpers.AuraQueryIDs(buff)
    if ids == false then
        rows[1] = { role = "icon scan" }
    elseif ids then
        for _, id in ipairs(BR.StateHelpers.AsSpellList(ids)) do
            rows[#rows + 1] = { id = id, role = id == buff.npcSpellID and "npc" or "aura" }
        end
    end
    local castID = buff.castSpellID
    if type(castID) == "number" then
        local queried = false
        for _, row in ipairs(rows) do
            queried = queried or row.id == castID
        end
        if not queried then
            rows[#rows + 1] = { id = castID, role = "cast" }
        end
    end
    return rows
end

local spellDebugWindow
local COPY_HINT = "Press Ctrl+C, then Esc to close."
local COPIED_HINT_SECONDS = 2

---@param text string
local function ShowCopyWindow(text)
    if not spellDebugWindow then
        local panel = BR.CreatePanel("BuffRemindersSpellDebug", 720, 460, { escClose = true })
        panel:SetPoint("CENTER")
        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        BR.ApplyTitleColor(title)
        title:SetPoint("TOP", 0, -12)
        title:SetText("BuffReminders spell debug")
        BR.Options.Helpers.AddCloseButton(panel)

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
        spellDebugWindow = panel
    end
    spellDebugWindow.hint:SetText(COPY_HINT)
    spellDebugWindow.area:SetText(text)
    spellDebugWindow:Show()
    -- An edit box in a hidden frame takes no focus, so this must follow Show.
    spellDebugWindow.area:SetFocus()
    spellDebugWindow.area:HighlightText()
end

-- One row per spell ID that a buff check queries, then the cast spell, for every buff of
-- the active client: its role, whether the client and the player know the spell, its aura
-- secrecy, whether the player has the aura, and whether the buff is trackable here.
local function ShowSpellDebug()
    local S = C_Secrets
    local _, class = UnitClass("player")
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
            local trackable = tostring(BR.StateHelpers.IsAuraTrackable(buff))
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
    ShowCopyWindow(table.concat(lines, "\n"))
end

BR.Display.PrintRuneDebug = PrintRuneDebug
BR.Display.PrintSecretDebug = PrintSecretDebug
BR.Display.ShowSpellDebug = ShowSpellDebug
