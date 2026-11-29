local _, ns = ...
---@class BR
local BR = ns

if BR.CLIENT ~= BR.ClientType.Retail then
    return
end

-- ============================================================================
-- RUNEFORGE EDITOR (inline section)
-- ============================================================================
-- A 4-tab strip (Blood / Frost 2H / Frost Dual-Wield / Unholy) of accepted
-- runeforge checkboxes, stored per spec.
--
-- BuildInline(parent, opts) draws the editor into `parent` at (opts.x, opts.y)
-- within opts.width and returns the vertical space it consumed. The buff panel
-- rebuilds its body (and this editor) on every open, so the editor holds no
-- widget state between builds. Checkbox holders go to opts.registerHolder, so the
-- panel can unregister them on teardown.

local L = BR.L
local Components = BR.Components
local Spec = BR.Spec

local CHECKBOX_HEIGHT = 22
local CHECKBOX_GAP = 3
local TAB_HEIGHT = 24
local TAB_GAP = 2
local TABS_TO_CONTENT_GAP = 10
local DW_LABEL_HEIGHT = 18
local RUNE_LABEL_FONT = "GameFontHighlight"

local cachedRuneIcons = nil
local function GetRuneIcons()
    if cachedRuneIcons then
        return cachedRuneIcons
    end
    cachedRuneIcons = {}
    for _, rune in ipairs(BR.BuffData.dkRuneforges) do
        local texture = C_Spell.GetSpellTexture(rune.spellID)
        cachedRuneIcons[rune.enchantID] = texture and { texture } or nil
    end
    return cachedRuneIcons
end

local function EnsureSpecPrefs(specId)
    local db = BR.profile
    if not db.dkRunePreferences then
        db.dkRunePreferences = {}
    end
    if not db.dkRunePreferences[specId] then
        db.dkRunePreferences[specId] = {}
    end
    return db.dkRunePreferences[specId]
end

-- Tab to open on each build: the player's current spec. Frost splits into
-- dual-wield and two-handed.
local function DefaultTabKey()
    local specId = BR.GameContext.GetPlayerSpecId()
    if specId == Spec.DeathKnightFrost then
        return BR.GameContext.Equipment.HasOffHandWeapon() and "frostdw" or "frost2h"
    elseif specId == Spec.DeathKnightUnholy then
        return "unholy"
    end
    return "blood"
end

---Render the runeforge editor into `parent`. Returns the height consumed (px).
---@param parent table Frame to parent the editor into
---@param opts table { x, y, width, registerHolder? }
---@return number height
local function BuildInline(parent, opts)
    local x, y, width = opts.x, opts.y, opts.width
    local register = opts.registerHolder or function(_) end
    local runeIcons = GetRuneIcons()
    local numRunes = #BR.BuffData.dkRuneforges

    local function CreateRuneCheckboxes(content, specId, slot, cx, startY, maxLabelWidth)
        local cy = startY
        for _, rune in ipairs(BR.BuffData.dkRuneforges) do
            local enchantID = rune.enchantID
            local holder = Components.Checkbox(content, {
                label = BR.GetSpellName(rune.spellID) or rune.key,
                labelFont = RUNE_LABEL_FONT,
                icons = runeIcons[enchantID],
                get = function()
                    local prefs = EnsureSpecPrefs(specId)
                    return prefs[slot] and prefs[slot][enchantID] or false
                end,
                onChange = function(checked)
                    local prefs = EnsureSpecPrefs(specId)
                    if not prefs[slot] then
                        prefs[slot] = {}
                    end
                    prefs[slot][enchantID] = checked or nil
                    BR.CallbackRegistry:TriggerEvent("DisplayRefresh")
                end,
            })
            if maxLabelWidth and holder.label then
                holder.label:SetWidth(maxLabelWidth)
                holder.label:SetWordWrap(false)
            end
            holder:SetPoint("TOPLEFT", cx, cy)
            register(holder)
            cy = cy - (CHECKBOX_HEIGHT + CHECKBOX_GAP)
        end
        return cy
    end

    local _, bloodName = GetSpecializationInfoByID(Spec.DeathKnightBlood)
    local _, frostName = GetSpecializationInfoByID(Spec.DeathKnightFrost)
    local _, unholyName = GetSpecializationInfoByID(Spec.DeathKnightUnholy)
    local DK_TABS = {
        { key = "blood", specId = Spec.DeathKnightBlood, label = bloodName or "Blood" },
        {
            key = "frost2h",
            specId = Spec.DeathKnightFrost,
            label = (frostName or "Frost") .. " " .. L["Options.RuneTwoHanded"],
        },
        {
            key = "frostdw",
            specId = Spec.DeathKnightFrost,
            label = (frostName or "Frost") .. " " .. L["Options.RuneDualWield"],
        },
        { key = "unholy", specId = Spec.DeathKnightUnholy, label = unholyName or "Unholy" },
    }

    local tabButtons = {}
    local tabContents = {}
    local function SetActiveTab(activeKey)
        for key, tab in pairs(tabButtons) do
            tab:SetActive(key == activeKey)
        end
        for key, content in pairs(tabContents) do
            content:SetShown(key == activeKey)
        end
    end

    local numTabs = #DK_TABS
    local tabWidth = (width - (numTabs - 1) * TAB_GAP) / numTabs
    local prevTab, firstTab
    for _, tabDef in ipairs(DK_TABS) do
        local tab = Components.Tab(parent, { label = tabDef.label, width = tabWidth })
        if prevTab then
            tab:SetPoint("LEFT", prevTab, "RIGHT", TAB_GAP, 0)
        else
            tab:SetPoint("TOPLEFT", x, y)
            firstTab = tab
        end
        local key = tabDef.key
        tab:SetScript("OnClick", function()
            SetActiveTab(key)
        end)
        tabButtons[key] = tab
        prevTab = tab
    end
    Components.TabBaseline(parent, firstTab, width)

    -- Content height fits the tallest tab. Frost Dual-Wield adds a column-label
    -- row above its checkboxes. Shorter tabs leave slack below.
    local contentTop = y - TAB_HEIGHT - TABS_TO_CONTENT_GAP
    local contentH = DW_LABEL_HEIGHT + numRunes * (CHECKBOX_HEIGHT + CHECKBOX_GAP)

    for _, tabDef in ipairs(DK_TABS) do
        local content = CreateFrame("Frame", nil, parent)
        content:SetPoint("TOPLEFT", x, contentTop)
        content:SetSize(width, contentH)
        content:Hide()
        tabContents[tabDef.key] = content

        if tabDef.key == "frostdw" then
            local colWidth = width / 2
            local mhLabel = content:CreateFontString(nil, "OVERLAY", RUNE_LABEL_FONT)
            mhLabel:SetPoint("TOPLEFT", 0, -2)
            mhLabel:SetText("|cffffcc00" .. L["Options.RuneMainHand"] .. "|r")
            local ohLabel = content:CreateFontString(nil, "OVERLAY", RUNE_LABEL_FONT)
            ohLabel:SetPoint("TOPLEFT", colWidth, -2)
            ohLabel:SetText("|cffffcc00" .. L["Options.RuneOffHand"] .. "|r")

            local dwLabelWidth = colWidth - 46
            CreateRuneCheckboxes(content, tabDef.specId, "dw_mainhand", 6, -DW_LABEL_HEIGHT, dwLabelWidth)
            CreateRuneCheckboxes(content, tabDef.specId, "dw_offhand", colWidth + 6, -DW_LABEL_HEIGHT, dwLabelWidth)
        else
            CreateRuneCheckboxes(content, tabDef.specId, "mainhand", 6, -2)
        end
    end

    SetActiveTab(DefaultTabKey())

    local finalY = contentTop - contentH
    return y - finalY
end

BR.Options.Dialogs.Runeforge = {
    BuildInline = BuildInline,
    Name = L["BuffRow.Option.Runeforge"],
    Width = 504,
}
