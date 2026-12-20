local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF ROW
-- ============================================================================
-- Buffs that share a `groupId` collapse into one row, with the union of their spells and icons.

local L = BR.L
local Components = BR.Components
local GroupChoices = BR.Options.GroupChoices
local Groups = BR.Groups

local GetBuffIcons = BR.Icons.GetBuffIcons

local ITEM_HEIGHT = BR.Options.Constants.ITEM_HEIGHT
local CHEVRON_INLINE = Components.CHEVRON_INLINE
local CHEVRON_LABEL_GAP = Components.CHEVRON_LABEL_GAP

local Tokens = BR.Theme.buffRow
local TAG_TOKENS = Tokens.groupTag
local TAG_STYLE = { top = TAG_TOKENS.fill, bottom = TAG_TOKENS.fill, edge = TAG_TOKENS.edge, line = BR.THEME_CLEAR }

local LINK_GAP = 8
local GLYPH_SIZE = 13
local TAG_HEIGHT = 14
local TAG_MAX_WIDTH = 90
local TAG_PAD = 4
local GLYPH_GAP = 5
local GLYPH_TO_LINK_GAP = 7
local MATCH_HINT_GAP = 6
local MATCH_HINT_PREFIX = "\194\183 "

local SOUND_ATLAS = "chatframe-button-icon-voicechat"

---@type table<string, string>
local WHERE_LABELS = {}
for _, option in ipairs(BR.Options.Dialogs.BuffPanel.WHERE_OPTIONS) do
    WHERE_LABELS[option.value] = option.label
end

---The tooltip text of the content that a consumable narrows to, or nil when it does not narrow.
---@param content? ConsumableContent
---@param empty boolean
---@return string?
local function WhereDesc(content, empty)
    if not content then
        return nil
    end
    if empty then
        return WHERE_LABELS[content] .. "\n" .. L["BuffPanel.Where.Empty"]
    end
    return WHERE_LABELS[content]
end

-- The drawer opener of each row, by setting key.
---@type table<string, fun()>
local openersByKey = {}

---@param entry BuffIndexEntry
local function OpenPanel(entry, icons, readyCheckOnly, freeConsumable, anchor)
    BR.Options.Dialogs.BuffPanel.Show({
        entry = entry,
        icons = icons,
        readyCheckOnly = readyCheckOnly,
        freeConsumable = freeConsumable,
    }, anchor)
end

---@class BuffRowGlyph : Button
---@field paint fun(hovered: boolean)
---@field dynamicTitle? string
---@field dynamicDesc? string
---@field content? ConsumableContent
---@field empty? boolean
---@field groupName? string
---@field groupOff? boolean

---A glyph face of one texture.
---@param applyTexture fun(tex: Texture)
---@return fun(btn: BuffRowGlyph): fun(hovered: boolean)
local function TextureFace(applyTexture)
    return function(btn)
        local tex = btn:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints()
        applyTexture(tex)
        return function(hovered)
            BR.SetThemeVertexColor(tex, hovered and Tokens.glyphHover or Tokens.glyph)
        end
    end
end

-- One state glyph in the trailing cluster. buildFace draws on the button and returns its painter.
-- The glyph starts hidden, and the sync pass shows it.
---@param buildFace fun(btn: BuffRowGlyph): fun(hovered: boolean)
local function CreateGlyph(parent, buildFace, tooltipTitle, tooltipDesc)
    local btn = CreateFrame("Button", nil, parent) --[[@as BuffRowGlyph]]
    btn:SetSize(GLYPH_SIZE, GLYPH_SIZE)
    btn:SetFrameLevel(parent:GetFrameLevel() + 5)
    local paint = buildFace(btn)
    paint(false)
    btn.paint = paint
    btn:SetScript("OnEnter", function(self)
        paint(true)
        BR.ShowTooltip(self, self.dynamicTitle or tooltipTitle, self.dynamicDesc or tooltipDesc, "ANCHOR_RIGHT")
    end)
    btn:SetScript("OnLeave", function()
        paint(false)
        BR.HideTooltip()
    end)
    btn:Hide()
    return btn
end

-- The narrowed content of a consumable, as segments of the content bar.
---@param btn BuffRowGlyph
---@return fun(hovered: boolean)
local function WhereFace(btn)
    local chip = Components.ContentChip(btn, GLYPH_SIZE)
    chip:SetPoint("RIGHT")
    return function(hovered)
        local content = btn.content
        if content then
            chip:Paint(BR.CONSUMABLE_CONTENT_ROWS[content], btn.empty and "disabled" or "on", hovered)
            btn:SetWidth(chip:GetWidth())
        end
    end
end

-- The name of the own group of a buff, cut at TAG_MAX_WIDTH. The tooltip title holds the whole name.
---@param btn BuffRowGlyph
---@return fun(hovered: boolean)
local function GroupTagFace(btn)
    btn:SetHeight(TAG_HEIGHT)
    BR.PaintSurface(BR.CreateSurface(btn), TAG_STYLE)
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", TAG_PAD, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return function(hovered)
        local name = btn.groupName
        if not name then
            return
        end
        text:SetWidth(0)
        text:SetText(name)
        local textW = math.min(math.ceil(text:GetStringWidth()), TAG_MAX_WIDTH - TAG_PAD * 2)
        text:SetWidth(textW)
        btn:SetWidth(textW + TAG_PAD * 2)
        local color = Tokens.glyph
        if btn.groupOff then
            color = BR.Theme.textDisabled
        elseif hovered then
            color = Tokens.glyphHover
        end
        BR.SetThemeTextColor(text, color)
    end
end

---@param entry BuffIndexEntry The entry of the buff, or of the first member of a group
---@return number y, CheckboxHolder holder, fun(term?: string) setMatchHint
local function CreateBuffRow(parent, x, y, icons, entry, infoTooltip, readyCheckOnly, freeConsumable, rowWidth)
    local key, displayName = entry.settingKey, entry.name
    local holder = Components.Checkbox(parent, {
        label = displayName,
        icons = icons,
        infoTooltip = infoTooltip,
        -- The full column width right-aligns the trailing link and glyphs at the column edge.
        holderWidth = rowWidth,
        get = function()
            return BR.Config.IsBuffEnabled(key)
        end,
        onChange = function(checked)
            BR.Config.Set("enabledBuffs." .. key, checked)
            Components.RefreshAll()
        end,
    })
    holder:SetPoint("TOPLEFT", x, y)

    -- Right-aligned at the holder edge, so every row's link sits in one column.
    -- Declared before openPanel, because the drawer anchors to it.
    local settingsBtn = CreateFrame("Button", nil, holder)

    local function openPanel()
        OpenPanel(entry, icons, readyCheckOnly, freeConsumable, settingsBtn)
    end
    openersByKey[key] = openPanel

    settingsBtn:SetFrameLevel(holder:GetFrameLevel() + 5)
    local settingsText = settingsBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    local settingsMark = Components.Chevron(settingsBtn, CHEVRON_INLINE, "right")
    settingsMark:SetPoint("RIGHT", 0, 0)
    settingsText:SetPoint("RIGHT", settingsMark, "LEFT", -CHEVRON_LABEL_GAP, 0)
    ---@param c RGBA
    local function TintLink(c)
        settingsText:SetTextColor(c[1], c[2], c[3])
        settingsMark:SetVertexColor(c[1], c[2], c[3])
    end
    settingsBtn:SetPoint("RIGHT", holder, "RIGHT", 0, 0)

    local soundGlyph = CreateGlyph(
        holder,
        TextureFace(function(t)
            t:SetAtlas(SOUND_ATLAS)
        end),
        L["BuffRow.Glyph.Sound"],
        nil
    )
    local whereGlyph = CreateGlyph(holder, WhereFace, L["BuffPanel.Where"], nil)
    local groupTag = CreateGlyph(holder, GroupTagFace, nil, nil)

    local labelEnd = holder.infoIcon or holder.label
    local newTag = Components.NewTag(holder)
    newTag:SetPoint("LEFT", labelEnd, "RIGHT")

    local matchHint = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(matchHint)
    matchHint:SetJustifyH("LEFT")
    matchHint:SetWordWrap(false)
    matchHint:Hide()

    local labelNaturalW = holder.label:GetStringWidth()
    local infoTrailing = holder.infoIcon and Components.TIP_ICON_TRAILING or 0

    -- Repaints the trailing cluster from the buff's live state. Registered as a
    -- refreshable below, because the drawer edits these values and calls RefreshAll.
    local function syncTrailing()
        local BuffPanel = BR.Options.Dialogs.BuffPanel
        local isSpecial, warn = BuffPanel.GetSpecialState(key)
        local idle, hover
        if isSpecial then
            idle = warn and Tokens.warn or Tokens.extras
            hover = warn and Tokens.warnHover or Tokens.extrasHover
            settingsText:SetText(L["BuffRow.Extras"])
        else
            idle = Tokens.link
            hover = Tokens.linkHover
            settingsText:SetText(L["BuffPanel.SettingsLink"])
        end
        settingsBtn.idleColor = idle
        settingsBtn.hoverColor = hover
        settingsBtn.warn = warn
        TintLink(idle)
        settingsBtn:SetSize(settingsText:GetStringWidth() + CHEVRON_LABEL_GAP + CHEVRON_INLINE + 4, 16)

        -- Lay visible glyphs out right-to-left: [where][sound][group] <link>.
        local sounds = BR.profile.buffSounds
        local sound = sounds and sounds[key]
        local hasSound = sound ~= nil
        soundGlyph.dynamicDesc = sound and BR.Sounds.Label(sound) or nil
        local content, empty = BuffPanel.GetWhere(key)
        whereGlyph.content, whereGlyph.empty = content, empty
        whereGlyph.dynamicDesc = WhereDesc(content, empty)
        whereGlyph.paint(false)
        local groupId = Groups.OwnGroup(key)
        if groupId then
            local name = Groups.Name(groupId)
            local off = not Groups.Get(groupId).enabled
            local shownIn = GroupChoices.CategoryShowsIn(entry)
            groupTag.groupName, groupTag.groupOff = name, off
            groupTag.dynamicTitle = L["BuffRow.Glyph.Group"]:format(name)
            groupTag.dynamicDesc = off and L["BuffRow.Glyph.GroupOff"]:format(name) .. "\n" .. shownIn or shownIn
            groupTag.paint(false)
        end

        local anchor, anchorGap = settingsBtn, GLYPH_TO_LINK_GAP
        local trailingW = settingsBtn:GetWidth()
        for _, g in ipairs({ { groupTag, groupId ~= nil }, { soundGlyph, hasSound }, { whereGlyph, content ~= nil } }) do
            local glyph, active = g[1], g[2]
            if active then
                glyph:ClearAllPoints()
                glyph:SetPoint("RIGHT", anchor, "LEFT", -anchorGap, 0)
                glyph:Show()
                trailingW = trailingW + anchorGap + glyph:GetWidth()
                anchor, anchorGap = glyph, GLYPH_GAP
            else
                glyph:Hide()
            end
        end

        local isRowNew = BR.Options.WhatsNew.IsItemNew(key)
        newTag:SetShown(isRowNew)
        local tagW = isRowNew and newTag:GetWidth() or 0
        matchHint:SetPoint("LEFT", isRowNew and newTag or labelEnd, "RIGHT", isRowNew and 0 or MATCH_HINT_GAP, 0)

        -- The label, its info icon and the tag must end before the leftmost visible glyph.
        local maxLabelW = holder:GetWidth() - holder.labelOffset - infoTrailing - tagW - trailingW - LINK_GAP
        if labelNaturalW > maxLabelW then
            holder.label:SetWidth(maxLabelW)
            holder.label:SetJustifyH("LEFT")
        else
            holder.label:SetWidth(0)
        end
        matchHint:SetPoint("RIGHT", anchor, "LEFT", -LINK_GAP, 0)
    end
    syncTrailing()
    settingsBtn.Refresh = syncTrailing
    tinsert(BR.RefreshableComponents, settingsBtn)
    ---@param term? string
    local function setMatchHint(term)
        if term then
            matchHint:SetText(MATCH_HINT_PREFIX .. term)
        end
        matchHint:SetShown(term ~= nil)
    end

    settingsBtn:SetScript("OnEnter", function(self)
        TintLink(self.hoverColor or Tokens.linkHover)
        if self.warn then
            BR.ShowTooltip(self, displayName, L["BuffRow.Extras.Warn"], "ANCHOR_RIGHT", true)
        end
    end)
    settingsBtn:SetScript("OnLeave", function(self)
        TintLink(self.idleColor or Tokens.link)
        BR.HideTooltip()
    end)
    settingsBtn:SetScript("OnClick", openPanel)

    return y - ITEM_HEIGHT, holder, setMatchHint
end

-- Merge per-buff icon lists from every member of a group, deduped, in declared order.
local function MergeGroupIcons(group)
    local merged = {}
    local seen = {}
    for _, buff in ipairs(group) do
        for _, icon in ipairs(GetBuffIcons(buff)) do
            if not seen[icon] then
                seen[icon] = true
                tinsert(merged, icon)
            end
        end
    end
    return merged
end

local function AddSearchTerm(terms, seen, term)
    if term and term ~= "" and not seen[term] then
        seen[term] = true
        terms[#terms + 1] = term
    end
end

-- Spell and class names come from the client, so the terms follow the game language.
local function AddBuffSearchTerms(terms, seen, buff)
    AddSearchTerm(terms, seen, buff.name)
    local ids = buff.spellID
    if type(ids) == "number" then
        AddSearchTerm(terms, seen, BR.GetSpellName(ids))
    elseif type(ids) == "table" then
        for _, id in ipairs(ids) do
            AddSearchTerm(terms, seen, BR.GetSpellName(id))
        end
    end
    if buff.class then
        AddSearchTerm(terms, seen, BR.Classes.Name(buff.class))
    end
end

---@class BuffRowSearch
---@field frame CheckboxHolder
---@field setMatchHint fun(term?: string) Shows the search term that kept the row, when the row name does not show it
---@field terms string[] The row name first, then spell and class names
---@field lowerTerms string[]

---@param holder CheckboxHolder
---@param setMatchHint fun(term?: string)
---@param terms string[]
---@return BuffRowSearch
local function SearchRow(holder, setMatchHint, terms)
    local lowerTerms = {}
    for i, term in ipairs(terms) do
        lowerTerms[i] = term:lower()
    end
    return { frame = holder, setMatchHint = setMatchHint, terms = terms, lowerTerms = lowerTerms }
end

---@param entries BuffIndexEntry[]
---@param rows? BuffRowSearch[] Receives each row frame and its search terms
local function RenderBuffArray(parent, x, y, entries, rowWidth, rows)
    -- Bucket grouped buffs so the row factory sees one logical entry per groupId.
    local groupMembers = {}
    for _, entry in ipairs(entries) do
        local buff = entry.def
        if buff.groupId then
            groupMembers[buff.groupId] = groupMembers[buff.groupId] or {}
            tinsert(groupMembers[buff.groupId], buff)
        end
    end

    local seenGroups = {}
    for _, entry in ipairs(entries) do
        local buff = entry.def
        if buff.groupId then
            if not seenGroups[buff.groupId] then
                seenGroups[buff.groupId] = true
                local members = groupMembers[buff.groupId]
                local readyCheckOnly = false
                local freeConsumable = false
                local terms, seen = {}, {}
                AddSearchTerm(terms, seen, entry.name)
                for _, m in ipairs(members) do
                    if m.readyCheckMode or m.readyCheckSetting then
                        readyCheckOnly = true
                    end
                    if m.freeConsumable then
                        freeConsumable = true
                    end
                    AddBuffSearchTerms(terms, seen, m)
                end
                local holder, setMatchHint
                y, holder, setMatchHint = CreateBuffRow(
                    parent,
                    x,
                    y,
                    MergeGroupIcons(members),
                    entry,
                    buff.infoTooltip,
                    readyCheckOnly,
                    freeConsumable,
                    rowWidth
                )
                if rows then
                    rows[#rows + 1] = SearchRow(holder, setMatchHint, terms)
                end
            end
        else
            local holder, setMatchHint
            y, holder, setMatchHint = CreateBuffRow(
                parent,
                x,
                y,
                GetBuffIcons(buff),
                entry,
                buff.infoTooltip,
                (buff.readyCheckMode or buff.readyCheckSetting) ~= nil,
                buff.freeConsumable,
                rowWidth
            )
            if rows then
                local terms = {}
                AddBuffSearchTerms(terms, {}, buff)
                rows[#rows + 1] = SearchRow(holder, setMatchHint, terms)
            end
        end
    end

    return y
end

BR.Options.BuffRow.Render = RenderBuffArray

---Open the drawer of a rendered row.
---@param key string The setting key: the groupId or the buff key
---@return boolean opened false when no row has the key
function BR.Options.BuffRow.OpenSettings(key)
    local open = openersByKey[key]
    if not open then
        return false
    end
    open()
    return true
end
