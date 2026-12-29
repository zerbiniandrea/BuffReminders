local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- AURA TRACKER PAGES (selection)
-- ============================================================================
-- The Externals page and the Combat Buffs page: the buffs that the player wants to see.
-- Their appearance is on the tab of each scope on the Categories page.
-- The ticked set is the switch. No separate enable toggle exists, so the first tick starts
-- the display.
-- Rows repaint through one page-wide function, because a section toggle and a row checkbox
-- each change what the other shows.

local L = BR.L
local Components = BR.Components
local BuffPanel = BR.Options.Dialogs.BuffPanel
local Drawer = BR.Options.Dialogs.Drawer

local COL_PADDING = BR.Options.Constants.COL_PADDING
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local SECTION_GAP = BR.Options.Constants.SECTION_GAP
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING
local ITEM_HEIGHT = BR.Options.Constants.ITEM_HEIGHT

local TEXCOORD_INSET = BR.TEXCOORD_INSET

local abs = math.abs
local format = string.format

local ROW = BR.Theme.buffRow
local TITLE = BR.Theme.titleText
local NOTE_COLOR_CODE = BR.ColorCode(BR.Theme.note)

-- The header-to-note gap of the Reminders page, plus room for the header descenders.
-- This page has no note between a header and its rows.
local HEADER_TO_ROWS_GAP = 22
local ROW_INDENT = 6
local INTER_SECTION_GAP = 10

local ICON_SIZE = 16
local FALLBACK_ICON = 134400

local GLYPH_SIZE = 13
local GLYPH_GAP = 6
local SOUND_ATLAS = "chatframe-button-icon-voicechat"

-- A link that appears under the pointer must not move the buff name, so the name clamps
-- against this fixed reserve whether the link shows or not. A longer sound name clips,
-- and the tooltip carries the full name.
local LINK_RESERVE = 66
local LINK_HEIGHT = 14
local GLYPH_TO_LINK_GAP = 7

local TOGGLE_GAP = 8
local TOGGLE_HEIGHT = 14

-- The right column carries the player's own entries, which grow, so it starts lighter.
---@type ExternalSection[]
local LEFT_SECTIONS = { "personal", "groupDefensives", "minorGroupDefensives", "aggro" }
---@type ExternalSection[]
local RIGHT_SECTIONS = { "boosts", "movement", "augmentation" }

---@type table<ExternalSection, TrackerEntry[]> entries bucketed by section key, built once
local entriesBySection = {}
for _, entry in ipairs(BR.EXTERNALS) do
    local bucket = entriesBySection[entry.section]
    if not bucket then
        bucket = {}
        entriesBySection[entry.section] = bucket
    end
    bucket[#bucket + 1] = entry
end

local SECTION_BY_KEY = {}
for _, section in ipairs(BR.EXTERNAL_SECTIONS) do
    SECTION_BY_KEY[section.key] = section
end

---The sound model for one entry. The row glyph and the card a player's own entry
---opens both drive the same drawer row through it.
---@param GetEntry fun(): TrackerEntry?
---@return SoundModel
local function BuildSoundModel(GetEntry)
    local function Path(entry)
        return "externals.sounds." .. entry.key
    end

    return {
        get = function()
            local entry = GetEntry()
            return entry and BR.GetExternalEntrySound(entry) or BR.Sounds.NO_SOUND
        end,
        set = function(value)
            local entry = GetEntry()
            if not entry then
                return
            end
            BR.Config.Set(Path(entry), value)
        end,
        override = {
            desc = L["Externals.Sound.Override.Desc"],
            isOn = function()
                local entry = GetEntry()
                return entry ~= nil and BR.IsExternalSoundOverridden(entry.key)
            end,
            setOn = function(on)
                local entry = GetEntry()
                if not entry then
                    return
                end
                if not on then
                    BR.Config.Set(Path(entry), nil)
                    return
                end
                -- Store the current sound, so the override changes nothing until the
                -- player picks another sound.
                BR.Config.Set(Path(entry), BR.GetExternalEntrySound(entry))
            end,
        },
    }
end

---Pointer feedback for one row: the list hover strip and the reveal of a trailing link. A row
---sets `row.ShowTip` for a tooltip of its own.
---@param row table
local function AddRowHover(row)
    Components.RowHover(row, function(_, hovered)
        if row.link and not row.link.persistent then
            row.link:SetAlpha(hovered and 1 or 0)
        end
    end)
    -- The row tooltip covers only the row area, so a child keeps its own tooltip.
    row:HookScript("OnEnter", function(self)
        if self.ShowTip then
            self.ShowTip(self)
        end
    end)
    row:HookScript("OnLeave", function(self)
        if self.ShowTip then
            BR.HideTooltip()
        end
    end)
end

---A small text link. `SetFixedWidth` pins its width, so a row can clamp its label
---against the reserve whether the link shows or not. An unpinned link sizes to its text.
---@param parent Frame
---@param color RGBA
---@param onClick function
local function CreateLink(parent, color, onClick)
    local btn = CreateFrame("Button", nil, parent)
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    local mark = Components.Chevron(btn, Components.CHEVRON_INLINE, "right")
    local markWidth = Components.CHEVRON_INLINE + Components.CHEVRON_LABEL_GAP
    text:SetPoint("LEFT", 0, 0)
    mark:SetPoint("LEFT", text, "RIGHT", Components.CHEVRON_LABEL_GAP, 0)
    btn:SetFontString(text)
    btn:SetHeight(LINK_HEIGHT)
    btn.idle = color

    local function Tint(c)
        text:SetTextColor(c[1], c[2], c[3])
        mark:SetVertexColor(c[1], c[2], c[3])
    end
    Tint(color)

    function btn:SetFixedWidth(width)
        self.fixedWidth = width
        self:SetWidth(width)
        mark:ClearAllPoints()
        mark:SetPoint("RIGHT", 0, 0)
        text:ClearAllPoints()
        text:SetPoint("RIGHT", mark, "LEFT", -Components.CHEVRON_LABEL_GAP, 0)
        text:SetWidth(width - markWidth)
        text:SetJustifyH("RIGHT")
        text:SetWordWrap(false)
    end

    function btn:SetIdleColor(c)
        self.idle = c
        Tint(c)
    end

    function btn:SetLabel(label)
        text:SetText(label)
        if not self.fixedWidth then
            self:SetWidth(text:GetStringWidth() + markWidth + 2)
        end
    end

    function btn:SetTooltip(title, desc)
        self.tipTitle, self.tipDesc = title, desc
    end

    btn:SetScript("OnEnter", function(self)
        Tint(ROW.glyphHover)
        if self.tipTitle then
            BR.ShowTooltip(self, self.tipTitle, self.tipDesc, "ANCHOR_RIGHT")
        end
    end)
    btn:SetScript("OnLeave", function(self)
        Tint(self.idle)
        if self.tipTitle then
            BR.HideTooltip()
        end
    end)
    btn:SetScript("OnClick", onClick)
    return btn
end

---The sound controls for one row. As on the All Buffs rows, the glyph only reports and
---the link opens the settings. Both read the entry through a getter, because a pooled
---row serves a different entry on every render. A row with a link of its own passes
---`withLink` false. The glyph has Update() to repaint the pair, and `.link` holds the link.
---@param row table
---@param GetEntry fun(): TrackerEntry?
---@param withLink? boolean
---@return table glyph
local function CreateSoundControls(row, GetEntry, withLink)
    local model = BuildSoundModel(GetEntry)

    -- A sound only means something for a buff the player tracks, so the row's own
    -- checkbox gates both controls.
    local function IsTracked()
        local entry = GetEntry()
        if not entry then
            return false
        end
        return BR.profile.externals.entries[entry.key] == true
    end

    ---The name of the sound of this row, or nil when it has none. An earlier entry that holds
    ---every spell ID of this row also silences it.
    ---@return string? label
    ---@return boolean plays False for a sound that is not available
    local function SoundLabel()
        local entry = GetEntry()
        if not entry or BR.FindExternalSoundOwner(entry) then
            return nil, false
        end
        local sound = BR.GetExternalEntrySound(entry)
        return BR.Sounds.Label(sound), BR.Sounds.Resolve(sound) ~= nil
    end

    ---Why this row sounds the way it does.
    local function Describe()
        local entry = GetEntry()
        if not entry then
            return ""
        end
        local owner = BR.FindExternalSoundOwner(entry)
        if owner then
            return format(L["Externals.Sound.Claimed"], BR.GetTrackerLabel(owner))
        end
        local label, plays = SoundLabel()
        if plays then
            return format(L["Externals.Sound.Plays"], label)
        elseif label then
            return L["Externals.Sound.NotAvailable"]
        end
        if BR.IsExternalSoundOverridden(entry.key) then
            return L["Externals.Sound.Silenced"]
        end
        if entry.defaultSound == false then
            return L["Externals.Sound.SilentByDefault"]
        end
        return L["Externals.Sound.NoAlert"]
    end

    local glyph = CreateFrame("Frame", nil, row)
    glyph:SetSize(GLYPH_SIZE, GLYPH_SIZE)
    local tex = glyph:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    tex:SetAtlas(SOUND_ATLAS)

    local link
    if withLink then
        link = CreateLink(row, ROW.link, function(self)
            local entry = GetEntry()
            if not entry or not IsTracked() then
                return
            end
            BuffPanel.ShowSound({
                title = BR.GetTrackerLabel(entry),
                icon = C_Spell.GetSpellTexture(entry.spellIDs[1]),
                model = model,
            }, self)
        end)
        link:SetFixedWidth(LINK_RESERVE)
        glyph.link = link
    end

    function glyph.Update()
        local tracked = IsTracked()
        local label, plays = SoundLabel()
        -- An untracked row draws no marker at all: a control that does nothing must
        -- not look like one.
        tex:SetShown(tracked)
        local tint = plays and ROW.glyph or ROW.glyphUnset
        tex:SetVertexColor(tint[1], tint[2], tint[3])

        if not link then
            return
        end
        link:SetShown(tracked)
        if not tracked then
            return
        end
        -- A link in the title color that always shows marks a row that overrides the page sound. The
        -- muted link only reports the inherited sound, so it shows on hover.
        local overridden = BR.IsExternalSoundOverridden(GetEntry().key)
        link.persistent = overridden
        link:SetIdleColor(overridden and TITLE or ROW.link)
        if label then
            link:SetLabel(label)
        elseif overridden then
            link:SetLabel(L["Externals.Sound.Silent"])
        else
            link:SetLabel(L["Externals.Sound.Link"])
        end
        link:SetTooltip(L["Externals.Sound"], Describe())
        -- Repaints run while the pointer sits on the row, so the hover state wins.
        link:SetAlpha((overridden or row:IsMouseOver()) and 1 or 0)
    end

    glyph.Update()
    return glyph
end

---Section select-all: one click tracks the whole group, the next clears it.
---Exposes Update() so the label follows the row checkboxes.
---@param parent Frame
---@param entries TrackerEntry[]
local function CreateSectionToggle(parent, entries)
    local btn = CreateFrame("Button", nil, parent)
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("LEFT", 0, 0)
    btn:SetFontString(text)

    local function AllTracked()
        local enabled = BR.profile.externals.entries
        for _, entry in ipairs(entries) do
            if not enabled[entry.key] then
                return false
            end
        end
        return true
    end

    local function Tint(color)
        text:SetTextColor(color[1], color[2], color[3])
    end

    function btn.Update()
        local all = AllTracked()
        btn.tracksAll = all
        text:SetText(all and L["Externals.SelectNone"] or L["Externals.SelectAll"])
        btn:SetSize(text:GetStringWidth() + 2, TOGGLE_HEIGHT)
        Tint(ROW.glyph)
    end

    btn:SetScript("OnEnter", function(self)
        Tint(ROW.glyphHover)
        local all = btn.tracksAll
        BR.ShowTooltip(
            self,
            all and L["Externals.SelectNone"] or L["Externals.SelectAll"],
            all and L["Externals.SelectNone.Tooltip"] or L["Externals.SelectAll.Tooltip"],
            "ANCHOR_RIGHT"
        )
    end)

    btn:SetScript("OnLeave", function()
        Tint(ROW.glyph)
        BR.HideTooltip()
    end)

    btn:SetScript("OnClick", function()
        local settings = BR.profile.externals
        -- nil, not false, keeps dead keys out of the SavedVariables.
        local track = not btn.tracksAll or nil
        for _, entry in ipairs(entries) do
            settings.entries[entry.key] = track
        end
        -- RefreshAll re-reads every row checkbox and runs the page repaint hook.
        Components.RefreshAll()
        BR.CallbackRegistry:TriggerEvent("AuraTrackersRefresh")
    end)

    btn.Update()
    return btn
end

---What the custom section reads from its page.
---@class CustomSectionContext
---@field customUpdaters fun()[] The repaints of the custom rows
---@field Repaint fun() Repaints every row of the page
---@field SetCustomExtent fun(bottom: number) Takes the distance from the content top to the last custom row

---@class ExternalsContext : CustomSectionContext
---@field updaters fun()[] The repaints of the curated rows

---One row: enable checkbox, spell icon, name, sound glyph, sound link.
---@param ctx ExternalsContext
local function RenderRow(parent, x, y, entry, rowWidth, ctx)
    local key = entry.key
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", x, y)
    row:SetSize(rowWidth, ITEM_HEIGHT)

    local soundGlyph = CreateSoundControls(row, function()
        return entry
    end, true)
    row.link = soundGlyph.link
    soundGlyph:SetPoint("RIGHT", 0, 0)
    row.link:SetPoint("RIGHT", soundGlyph, "LEFT", -GLYPH_TO_LINK_GAP, 0)
    ctx.updaters[#ctx.updaters + 1] = soundGlyph.Update

    -- holderWidth 18: the label is drawn separately, so the checkbox holder covers
    -- the box alone. A wider holder pushes the icon far to the right.
    local checkbox = Components.Checkbox(row, {
        label = "",
        holderWidth = 18,
        get = function()
            return BR.profile.externals.entries[key] == true
        end,
        onChange = function(checked)
            local settings = BR.profile.externals
            -- nil, not false, keeps dead keys out of the SavedVariables.
            settings.entries[key] = checked or nil
            ctx.Repaint()
            BR.CallbackRegistry:TriggerEvent("AuraTrackersRefresh")
        end,
    })
    checkbox:SetPoint("LEFT", 0, 0)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
    icon:SetTexture(C_Spell.GetSpellTexture(entry.spellIDs[1]) or FALLBACK_ICON)
    icon:SetTexCoord(TEXCOORD_INSET, 1 - TEXCOORD_INSET, TEXCOORD_INSET, 1 - TEXCOORD_INSET)

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", icon, "RIGHT", 7, 0)
    label:SetPoint("RIGHT", row.link, "LEFT", -GLYPH_GAP, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(BR.GetTrackerLabel(entry))
    AddRowHover(row)

    return y - ITEM_HEIGHT
end

---@param ctx ExternalsContext
local function RenderColumn(parent, x, y, sectionKeys, colWidth, ctx)
    local rowsX = x + ROW_INDENT
    local rowWidth = colWidth - ROW_INDENT

    -- A client without curated entries in a section draws no heading for it.
    local present = {}
    for _, sectionKey in ipairs(sectionKeys) do
        if entriesBySection[sectionKey] then
            present[#present + 1] = sectionKey
        end
    end

    for i, sectionKey in ipairs(present) do
        local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        header:SetPoint("TOPLEFT", x, y)
        header:SetTextColor(TITLE[1], TITLE[2], TITLE[3])
        header:SetText(L[SECTION_BY_KEY[sectionKey].titleKey])

        local entries = entriesBySection[sectionKey]
        if #entries > 1 then
            local toggle = CreateSectionToggle(parent, entries)
            toggle:SetPoint("LEFT", header, "RIGHT", TOGGLE_GAP, 0)
            ctx.updaters[#ctx.updaters + 1] = toggle.Update
        end

        y = y - HEADER_TO_ROWS_GAP

        for _, entry in ipairs(entries) do
            y = RenderRow(parent, rowsX, y, entry, rowWidth, ctx)
        end

        if i < #present then
            y = y - INTER_SECTION_GAP
        end
    end

    return y
end

-- ============================================================================
-- THE PLAYER'S OWN ENTRIES
-- ============================================================================
-- The buff shortcut list reads the player auras, which return nothing in a restricted
-- context. So its empty state names that cause as well as the plain one.
--
-- A duplicate spell ID is allowed. The display draws one icon for the duplicates with
-- the same minimum stack count, and the sound engine gives each ID to one entry.

local CreateButton = BR.CreateButton
local ValidateSpell = BR.GameContext.Spells.Validate
local AuraByIndex = BR.Secret.AuraByIndex
local AuraField = BR.Secret.AuraField

local ceil = math.ceil

local EDITOR_LABEL_WIDTH = 52
local EDITOR_INPUT_WIDTH = 120
local EDITOR_ROW_HEIGHT = 20
local EDITOR_ROW_GAP = 6
local ACTION_BUTTON_WIDTH = 48
-- The card for one of the player's entries carries a row per spell ID, so it needs
-- more width than the per-buff cards.
local ENTRY_CARD_WIDTH = 380
local ENTRY_ID_WIDTH = 66
local ENTRY_ROW_GAP = 4
local REMOVE_SIZE = 18
-- Inline icon markup for the readout line. The trailing crop numbers trim the icon
-- border, the same slice TEXCOORD_INSET takes off a texture.
local ICON_MARKUP = "|T%d:12:12:0:0:64:64:5:59:5:59|t "
local NAME_GAP = "  "
-- The picker card sizes to its content, so past this many buffs the tail is counted
-- rather than drawn.
local GRAB_LIMIT = 12
local AURA_SCAN_LIMIT = 40

-- One target per spell ID field. Each target acts only while its field has focus.
---@type fun(link: string)[]
local linkTargets = {}
local linkHooked = false

---Every spell ID in a piece of text. A pasted spell link wins over the bare digits
---around it, so the link's trailing fields never read as extra IDs.
---@param text string?
---@return number[]
local function ParseSpellIDs(text)
    local ids, seen = {}, {}
    if not text then
        return ids
    end
    for match in text:gmatch("Hspell:(%d+)") do
        local id = tonumber(match)
        if id and not seen[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    if ids[1] then
        return ids
    end
    for match in text:gmatch("%d+") do
        local id = tonumber(match)
        if id and not seen[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    return ids
end

---The name of a spell, with a note when another entry already tracks the spell.
---@param scope AuraTrackerScope
---@param spellID number
---@param name string
---@param exceptKey string? Entry being edited, so it never reports itself as owner
---@return string
local function NameWithOwner(scope, spellID, name, exceptKey)
    local owner = BR.FindTrackerEntryBySpellID(scope, spellID, exceptKey)
    if not owner then
        return name
    end
    local note = format(L["Tracker.Custom.AlreadyIn"], BR.GetTrackerLabel(owner))
    return format("%s %s(%s)|r", name, NOTE_COLOR_CODE, note)
end

---One line naming what the typed IDs resolve to, and which entry already holds them.
---@param scope AuraTrackerScope
---@param ids number[]
---@param exceptKey string?
---@return string
local function DescribeSpellIDs(scope, ids, exceptKey)
    local parts = {}
    for _, id in ipairs(ids) do
        local _, name, iconID = ValidateSpell(id)
        if not name then
            parts[#parts + 1] = "|cffff4d4d" .. format(L["Tracker.Custom.Unknown"], id) .. "|r"
        else
            parts[#parts + 1] = format(ICON_MARKUP, iconID or FALLBACK_ICON)
                .. NameWithOwner(scope, id, name, exceptKey)
        end
    end
    return table.concat(parts, NAME_GAP)
end

---Helpful auras on the player that no entry of the scope covers yet.
---@param scope AuraTrackerScope
---@return { spellID: number, name: string, icon: number }[]
local function CollectNewPlayerBuffs(scope)
    local list, seen = {}, {}
    for index = 1, AURA_SCAN_LIMIT do
        local aura = AuraByIndex("player", index, "HELPFUL")
        if aura == nil then
            break
        end
        local spellID = AuraField(aura, "spellId")
        if spellID and not seen[spellID] then
            seen[spellID] = true
            if not BR.FindTrackerEntryBySpellID(scope, spellID, nil) then
                list[#list + 1] = {
                    spellID = spellID,
                    name = AuraField(aura, "name") or BR.GetSpellName(spellID) or tostring(spellID),
                    icon = AuraField(aura, "icon") or C_Spell.GetSpellTexture(spellID) or FALLBACK_ICON,
                }
            end
        end
    end
    return list
end

---The spell ID a dragged cursor carries, or nil when the cursor holds anything else.
---API generations place the ID in different positions of the payload, so the last
---numeric field wins and a lone leading number must still resolve to a spell.
---@return number?
local function CursorSpellID()
    local kind, first, second, third = GetCursorInfo()
    if kind ~= "spell" then
        return nil
    end
    if type(third) == "number" then
        return third
    end
    if type(second) == "number" then
        return second
    end
    if type(first) == "number" and second == nil and ValidateSpell(first) then
        return first
    end
    return nil
end

---The picker card: the buffs on the player that no entry covers, one click each.
---A card rather than a list on the page, so opening it never moves the rows.
---@param scope AuraTrackerScope
---@param anchor Frame The card opens beside it
---@param OnPick fun(spellID: number)
local function OpenBuffPicker(scope, anchor, OnPick)
    Drawer.Open(L["Tracker.Custom.GrabTitle"], nil, anchor, function(surface)
        local layout, body, width = surface.layout, surface.body, surface.width
        local buffs = CollectNewPlayerBuffs(scope)

        if not buffs[1] then
            local empty = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            empty:SetWidth(width)
            empty:SetJustifyH("LEFT")
            empty:SetText(L["Tracker.Custom.GrabEmpty"])
            layout:AddRegion(empty, ceil(empty:GetStringHeight()), 0)
            return
        end

        local shown = math.min(#buffs, GRAB_LIMIT)
        for index = 1, shown do
            local buff = buffs[index]
            local row = CreateFrame("Button", nil, body)
            row:SetSize(width, ITEM_HEIGHT)

            Components.RowHover(row)

            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(ICON_SIZE, ICON_SIZE)
            icon:SetPoint("LEFT", 0, 0)
            icon:SetTexture(buff.icon)
            icon:SetTexCoord(TEXCOORD_INSET, 1 - TEXCOORD_INSET, TEXCOORD_INSET, 1 - TEXCOORD_INSET)

            local idText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            idText:SetPoint("RIGHT", 0, 0)
            idText:SetJustifyH("RIGHT")
            idText:SetText(tostring(buff.spellID))

            local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            label:SetPoint("LEFT", icon, "RIGHT", 7, 0)
            label:SetPoint("RIGHT", idText, "LEFT", -GLYPH_GAP, 0)
            label:SetJustifyH("LEFT")
            label:SetWordWrap(false)
            label:SetText(buff.name)

            row:SetScript("OnClick", function()
                Drawer.Hide()
                OnPick(buff.spellID)
            end)

            layout:Add(row, ITEM_HEIGHT, 0)
        end

        if #buffs > shown then
            local more = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            more:SetWidth(width)
            more:SetJustifyH("LEFT")
            more:SetText(format(L["Tracker.Custom.GrabMore"], #buffs - shown))
            layout:AddRegion(more, LINK_HEIGHT, 0)
        end
    end)
end

---Drop one of the player's entries, and everything keyed to it.
---@param scope AuraTrackerScope
---@param key string
---@param OnChanged function
local function DeleteEntry(scope, key, OnChanged)
    local settings = BR.profile[scope]
    settings.custom[key] = nil
    settings.entries[key] = nil
    -- A scope without sounds has no sounds table.
    local sounds = settings.sounds
    if sounds then
        sounds[key] = nil
    end
    OnChanged()
end

---One spell ID of an entry: its icon, its name, its number, and a remove button. The
---number is static text, because a column of edit boxes reads as a form, not a list.
---@param scope AuraTrackerScope
---@param body Frame Card body
---@param width number
---@param spellID number
---@param exceptKey string Entry being edited, so it never reports itself as owner
---@param OnRemove function|nil nil hides the remove button
---@return Frame
local function CreateEntryIDRow(scope, body, width, spellID, exceptKey, OnRemove)
    local row = Components.RowHover(CreateFrame("Frame", nil, body))
    row:SetSize(width, ITEM_HEIGHT)

    local _, name, iconID = ValidateSpell(spellID)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", 0, 0)
    icon:SetTexture(iconID or FALLBACK_ICON)
    icon:SetTexCoord(TEXCOORD_INSET, 1 - TEXCOORD_INSET, TEXCOORD_INSET, 1 - TEXCOORD_INSET)

    local rightEdge, rightPoint, rightGap = row, "RIGHT", 0
    if OnRemove then
        local remove = BR.CreateCloseButton(row, OnRemove, nil, { title = L["Tracker.Custom.RemoveID"] })
        remove:SetSize(REMOVE_SIZE, REMOVE_SIZE)
        remove:SetPoint("RIGHT", 0, 0)
        rightEdge, rightPoint, rightGap = remove, "LEFT", -4
    end

    local idText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    BR.ApplyNoteColor(idText)
    idText:SetPoint("RIGHT", rightEdge, rightPoint, rightGap, 0)
    idText:SetJustifyH("RIGHT")
    idText:SetText(tostring(spellID))

    local nameText = Components.TruncatingText(row, "GameFontHighlightSmall")
    nameText:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    nameText:SetPoint("RIGHT", idText, "LEFT", -8, 0)

    if not name then
        nameText:SetText("|cffff4d4d" .. L["CustomBuff.NotFound"] .. "|r")
    else
        nameText:SetText(NameWithOwner(scope, spellID, name, exceptKey))
    end

    return row
end

---The row the add button opens: the card's only field, focused on arrival. It saves
---as soon as its ID resolves, whether the player presses Enter or clicks away, so
---nothing typed is lost. Enter also reopens the card, which is what turns the row
---into a listed ID and offers a fresh field.
---@param body Frame Card body
---@param width number
---@param OnCommit fun(spellID: number, reopen: boolean)
---@return Frame
local function CreateEntryIDInput(body, width, OnCommit)
    local row = CreateFrame("Frame", nil, body)
    row:SetSize(width, EDITOR_ROW_HEIGHT)

    local editBox = CreateFrame("EditBox", nil, row)
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetAutoFocus(true)
    -- Anchored before any text reaches it: an edit box laid out afterwards keeps
    -- its text hidden, with no error to say so.
    local container = BR.StyleEditBox(editBox)
    container:SetSize(ENTRY_ID_WIDTH, 18)
    container:SetPoint("LEFT", 0, 0)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", container, "RIGHT", 8, 0)
    icon:SetTexCoord(TEXCOORD_INSET, 1 - TEXCOORD_INSET, TEXCOORD_INSET, 1 - TEXCOORD_INSET)
    icon:Hide()

    local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameText:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    nameText:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)

    ---@return number? spellID nil while the field holds nothing usable
    local function Describe()
        local text = editBox:GetText()
        local spellID = ParseSpellIDs(text)[1]
        local valid, name, iconID = false, nil, nil
        if spellID then
            valid, name, iconID = ValidateSpell(spellID)
        end
        icon:SetShown(valid)
        if valid then
            icon:SetTexture(iconID or FALLBACK_ICON)
            nameText:SetText(name)
            return spellID
        end
        nameText:SetText(text ~= "" and ("|cffff4d4d" .. L["CustomBuff.NotFound"] .. "|r") or "")
        return nil
    end

    local committed = false
    local function Commit(reopen)
        if committed then
            return
        end
        local spellID = Describe()
        if not spellID then
            return
        end
        committed = true
        OnCommit(spellID, reopen)
    end

    editBox:SetScript("OnTextChanged", Describe)
    editBox:SetScript("OnEnterPressed", function(self)
        Commit(true)
        self:ClearFocus()
    end)
    editBox:HookScript("OnEditFocusLost", function()
        Commit(false)
    end)

    return row
end

---The card for one of the player's entries. Anchored to the row that opened it, so the
---list never moves under the pointer.
---A card sizes itself one time per open, so a change to the number of rows reopens it.
---@param scope AuraTrackerScope
---@param key string
---@param anchor Frame The row widget that the card opens beside
---@param OnChanged function
---@param withBlankRow? boolean Draw the empty row the add button asks for
local function OpenEntryDrawer(scope, key, anchor, OnChanged, withBlankRow)
    local def = BR.profile[scope].custom[key]
    if not def then
        return
    end

    local function Reopen(blank)
        OnChanged()
        OpenEntryDrawer(scope, key, anchor, OnChanged, blank)
    end

    local hasSounds = BR.AURA_TRACKER_SCOPES[scope].sounds
    local labels = {
        L["Common.SpellIDs"],
        L["Common.Name"],
        hasSounds and L["BuffPanel.Sound"] or L["Tracker.Custom.MinStacks"],
    }
    local labelWidth = Components.MeasureSharedLabelWidth(labels, "GameFontHighlightSmall", Drawer.LABEL_WIDTH)

    Drawer.Open(BR.GetTrackerLabel(def), C_Spell.GetSpellTexture(def.spellIDs[1]), anchor, function(surface)
        local layout, body, width = surface.layout, surface.body, surface.width
        local fieldX = labelWidth + Components.LABEL_GAP
        local fieldWidth = width - fieldX

        local listLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        listLabel:SetWidth(labelWidth)
        listLabel:SetWordWrap(false)
        listLabel:SetJustifyH("LEFT")
        listLabel:SetText(L["Common.SpellIDs"])
        BR.SetThemeTextColor(listLabel, BR.Theme.text)

        layout:SetX(fieldX)

        -- The last ID is what makes the entry an entry, so it keeps no remove
        -- button. Delete removes the whole entry instead.
        local removable = #def.spellIDs > 1
        for index, spellID in ipairs(def.spellIDs) do
            local row = CreateEntryIDRow(scope, body, fieldWidth, spellID, key, removable and function()
                table.remove(def.spellIDs, index)
                Drawer.Hide()
                Reopen(false)
            end or nil)
            if index == 1 then
                listLabel:SetPoint("LEFT", row, "LEFT", -fieldX, 0)
            end
            layout:Add(row, ITEM_HEIGHT, 0)
        end
        layout:Space(ENTRY_ROW_GAP)

        if withBlankRow then
            local row = CreateEntryIDInput(body, fieldWidth, function(spellID, reopen)
                def.spellIDs[#def.spellIDs + 1] = spellID
                if not reopen then
                    -- Focus left the field without Enter. The ID is saved, and
                    -- the card catches up the next time it opens.
                    OnChanged()
                    return
                end
                Drawer.Hide()
                Reopen(true)
            end)
            layout:Add(row, EDITOR_ROW_HEIGHT, SECTION_GAP)
        else
            local addBtn = CreateButton(body, L["CustomBuff.AddSpellID"], function()
                Drawer.Hide()
                OpenEntryDrawer(scope, key, anchor, OnChanged, true)
            end)
            addBtn:SetHeight(EDITOR_ROW_HEIGHT)
            layout:Add(addBtn, EDITOR_ROW_HEIGHT, SECTION_GAP)
        end
        layout:SetX(0)

        local nameHolder = Components.TextInput(body, {
            label = L["Common.Name"],
            labelWidth = labelWidth,
            width = fieldWidth,
            get = function()
                return def.name or ""
            end,
            onChange = function(text)
                local name = strtrim(text or "") ---@type string?
                name = name ~= "" and name or nil
                if def.name == name then
                    return
                end
                def.name = name
                OnChanged()
            end,
        })
        Drawer.Track(nameHolder)
        layout:Add(nameHolder, 20, SECTION_GAP)

        if hasSounds then
            BuffPanel.AddSoundRow(
                surface,
                BuildSoundModel(function()
                    return { key = key, spellIDs = def.spellIDs, name = def.name, custom = true }
                end),
                { labelWidth = labelWidth, fieldWidth = fieldWidth }
            )
        else
            -- Not for a scope with sounds, because the game plays the sound at the first stack.
            -- A new minimum creates aura buttons for the session, so a held button must not apply each step.
            local ApplySoon = BR.Options.Debounce(OnChanged)
            local stacksHolder = Components.NumberField(body, {
                label = L["Tracker.Custom.MinStacks"],
                labelWidth = labelWidth,
                min = 1,
                max = BR.TRACKER_MAX_STACKS,
                formatValue = function(value)
                    return value > 1 and format("%d", value) or L["Tracker.Custom.MinStacks.Any"]
                end,
                tooltip = { title = L["Tracker.Custom.MinStacks"], desc = L["Tracker.Custom.MinStacks.Desc"] },
                get = function()
                    return BR.GetTrackerMinStacks(def) or 1
                end,
                onChange = function(value)
                    local minStacks ---@type number?
                    if value > 1 then
                        minStacks = value
                    end
                    def.minStacks = minStacks
                    ApplySoon()
                end,
            })
            Drawer.Track(stacksHolder)
            layout:Add(stacksHolder, nil, COMPONENT_GAP)
        end

        Drawer.AddSeparator(surface)
        local deleteBtn = CreateButton(body, L["Tracker.Custom.Delete"], function()
            Drawer.Hide()
            DeleteEntry(scope, key, OnChanged)
        end)
        layout:Add(deleteBtn, nil, 0)
    end, ENTRY_CARD_WIDTH)
end

---The player's own entries: the add field, the shortcut list and the rows. Every
---widget is created once and repositioned per render, because the section's height
---moves with the row count, the shortcut list and the wrapped resolution line.
---@param parent Frame
---@param x number
---@param topY number
---@param colWidth number
---@param ctx CustomSectionContext
---@param scope AuraTrackerScope
---@return table
local function CreateCustomSection(parent, x, topY, colWidth, ctx, scope)
    local rowWidth = colWidth - ROW_INDENT
    local hasSounds = BR.AURA_TRACKER_SCOPES[scope].sounds

    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", x, topY)
    frame:SetSize(colWidth, 1)

    local Render, Commit, AppendSpellID

    local function EntriesChanged()
        Render()
        ctx.Repaint()
        BR.CallbackRegistry:TriggerEvent("AuraTrackersRefresh")
    end

    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetTextColor(TITLE[1], TITLE[2], TITLE[3])
    header:SetText(L["Tracker.Custom"])

    local idInput = Components.TextInput(frame, {
        label = L["Common.SpellID"],
        labelWidth = EDITOR_LABEL_WIDTH,
        width = EDITOR_INPUT_WIDTH,
    })
    local idBox = idInput.editBox

    local actionBtn = CreateButton(frame, L["Common.Add"], function()
        Commit()
    end)
    actionBtn:SetSize(ACTION_BUTTON_WIDTH, EDITOR_ROW_HEIGHT)

    -- Beside the field it fills, not beside the section header: the picker is an
    -- alternative way to answer the field, so it belongs on the same row.
    local grabLink = CreateLink(frame, ROW.glyph, function(self)
        OpenBuffPicker(scope, self, function(spellID)
            AppendSpellID(spellID)
        end)
    end)
    grabLink:SetLabel(L["Tracker.Custom.Grab"])
    grabLink:SetTooltip(L["Tracker.Custom.Grab"], L["Tracker.Custom.Grab.Tooltip"])

    local strip = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    strip:SetWidth(rowWidth)
    strip:SetJustifyH("LEFT")

    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetWidth(rowWidth)
    hint:SetJustifyH("LEFT")
    hint:SetText(L["Tracker.Custom.Hint"])

    local emptyText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    emptyText:SetWidth(rowWidth)
    emptyText:SetJustifyH("LEFT")
    emptyText:SetText(L["Tracker.Custom.Empty"])

    -- ------------------------------------------------------------------
    -- Rows
    -- ------------------------------------------------------------------

    local rowPool, rowCount = {}, 0

    local function CreateEntryRow()
        local row = CreateFrame("Frame", nil, frame)
        row:SetSize(rowWidth, ITEM_HEIGHT)

        local editLink = CreateLink(row, TITLE, function(self)
            if row.entry then
                OpenEntryDrawer(scope, row.entry.key, self, EntriesChanged)
            end
        end)
        editLink:SetLabel(L["Common.Edit"])

        if hasSounds then
            -- The card holds the name, the spell IDs and the sound, so the sound has no
            -- link of its own here: Edit is the row's one door.
            local glyph = CreateSoundControls(row, function()
                return row.entry
            end)
            row.glyph = glyph
            glyph:SetPoint("RIGHT", 0, 0)
            editLink:SetPoint("RIGHT", glyph, "LEFT", -GLYPH_TO_LINK_GAP, 0)
        else
            editLink:SetPoint("RIGHT", 0, 0)
        end

        local checkbox = Components.Checkbox(row, {
            label = "",
            holderWidth = 18,
            get = function()
                local entry = row.entry
                if not entry then
                    return false
                end
                return BR.profile[scope].entries[entry.key] == true
            end,
            onChange = function(checked)
                local entry = row.entry
                if not entry then
                    return
                end
                local settings = BR.profile[scope]
                -- nil, not false, keeps dead keys out of the SavedVariables.
                settings.entries[entry.key] = checked or nil
                ctx.Repaint()
                BR.CallbackRegistry:TriggerEvent("AuraTrackersRefresh")
            end,
        })
        checkbox:SetPoint("LEFT", 0, 0)

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(ICON_SIZE, ICON_SIZE)
        icon:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
        icon:SetTexCoord(TEXCOORD_INSET, 1 - TEXCOORD_INSET, TEXCOORD_INSET, 1 - TEXCOORD_INSET)

        local stacksText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        stacksText:SetPoint("RIGHT", editLink, "LEFT", -GLYPH_GAP, 0)

        local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", icon, "RIGHT", 7, 0)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)

        function row.ShowTip(self)
            local entry = self.entry
            if not entry then
                return
            end
            BR.ShowTooltip(
                self,
                BR.GetTrackerLabel(entry),
                format(L["Tracker.Custom.RowTooltip"], table.concat(entry.spellIDs, ", ")),
                "ANCHOR_RIGHT"
            )
        end

        function row.Fill(entry)
            row.entry = entry
            icon:SetTexture(C_Spell.GetSpellTexture(entry.spellIDs[1]) or FALLBACK_ICON)
            label:SetText(BR.GetTrackerLabel(entry))
            stacksText:SetText(entry.minStacks and entry.minStacks .. "+" or "")
            label:SetPoint("RIGHT", entry.minStacks and stacksText or editLink, "LEFT", -GLYPH_GAP, 0)
            checkbox:Refresh()
            if row.glyph then
                row.glyph.Update()
            end
        end

        AddRowHover(row)
        return row
    end

    local function Acquire(pool, index, Create)
        local row = pool[index]
        if not row then
            row = Create()
            pool[index] = row
        end
        row:ClearAllPoints()
        row:Show()
        return row
    end

    -- ------------------------------------------------------------------
    -- Adding
    -- ------------------------------------------------------------------

    AppendSpellID = function(spellID)
        local text = strtrim(idBox:GetText() or "")
        idBox:SetText(text == "" and tostring(spellID) or (text .. ", " .. spellID))
    end

    Commit = function()
        local valid = {}
        for _, id in ipairs(ParseSpellIDs(idBox:GetText())) do
            if ValidateSpell(id) then
                valid[#valid + 1] = id
            end
        end
        -- An ID the client cannot resolve is dropped rather than stored: it matches
        -- no aura and draws a nameless icon. The red line stays on screen.
        if not valid[1] then
            return
        end

        local settings = BR.profile[scope]

        local key = BR.NewTrackerKey(valid[1])
        settings.custom[key] = { spellIDs = valid }
        -- A new buff arrives tracked: adding it is the act of asking for it.
        settings.entries[key] = true

        idBox:SetText("")
        idBox:ClearFocus()
        EntriesChanged()
    end

    idBox:SetScript("OnTextChanged", function()
        Render()
    end)
    idBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        Commit()
    end)
    idBox:SetScript("OnReceiveDrag", function()
        local spellID = CursorSpellID()
        if spellID then
            AppendSpellID(spellID)
        end
        ClearCursor()
    end)

    linkTargets[#linkTargets + 1] = function(link)
        if not idBox:HasFocus() then
            return
        end
        local id = type(link) == "string" and link:match("Hspell:(%d+)")
        if id then
            AppendSpellID(tonumber(id))
        end
    end

    -- A shift-click on a spell routes through the chat link path, which is how the
    -- client delivers the link.
    if not linkHooked and type(ChatEdit_InsertLink) == "function" then
        linkHooked = true
        hooksecurefunc("ChatEdit_InsertLink", function(link)
            for _, InsertLinkedSpellID in ipairs(linkTargets) do
                InsertLinkedSpellID(link)
            end
        end)
    end

    -- ------------------------------------------------------------------
    -- Layout
    -- ------------------------------------------------------------------

    Render = function()
        local y = -HEADER_TO_ROWS_GAP

        idInput:ClearAllPoints()
        idInput:SetPoint("TOPLEFT", ROW_INDENT, y)
        actionBtn:ClearAllPoints()
        actionBtn:SetPoint("LEFT", idInput, "RIGHT", 6, 0)
        grabLink:ClearAllPoints()
        grabLink:SetPoint("LEFT", actionBtn, "RIGHT", 8, 0)
        y = y - EDITOR_ROW_HEIGHT - EDITOR_ROW_GAP

        local ids = ParseSpellIDs(idBox:GetText())
        strip:SetShown(ids[1] ~= nil)
        if ids[1] then
            strip:SetText(DescribeSpellIDs(scope, ids, nil))
            strip:ClearAllPoints()
            strip:SetPoint("TOPLEFT", ROW_INDENT, y)
            y = y - ceil(strip:GetStringHeight()) - EDITOR_ROW_GAP
        end

        hint:ClearAllPoints()
        hint:SetPoint("TOPLEFT", ROW_INDENT, y)
        y = y - ceil(hint:GetStringHeight()) - INTER_SECTION_GAP

        local entries = {}
        for _, entry in ipairs(BR.GetTrackerEntries(scope)) do
            if entry.custom then
                entries[#entries + 1] = entry
            end
        end

        for index = 1, rowCount do
            rowPool[index].entry = nil
            rowPool[index]:Hide()
        end
        rowCount = 0
        wipe(ctx.customUpdaters)

        emptyText:SetShown(entries[1] == nil)
        if not entries[1] then
            emptyText:ClearAllPoints()
            emptyText:SetPoint("TOPLEFT", ROW_INDENT, y)
            y = y - ceil(emptyText:GetStringHeight())
        else
            for index, entry in ipairs(entries) do
                rowCount = index
                local row = Acquire(rowPool, index, CreateEntryRow)
                row:SetPoint("TOPLEFT", frame, "TOPLEFT", ROW_INDENT, y)
                row.Fill(entry)
                if row.glyph then
                    ctx.customUpdaters[#ctx.customUpdaters + 1] = row.glyph.Update
                end
                y = y - ITEM_HEIGHT
            end
        end

        frame:SetHeight(abs(y) + 4)
        ctx.SetCustomExtent(abs(topY) + abs(y) + 4)
    end

    Render()
    return { Render = Render }
end

local function Build(content, scrollFrame)
    local contentWidth = scrollFrame:GetContentWidth()
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING })

    local soundRow = CreateFrame("Frame", nil, content)
    soundRow:SetSize(contentWidth - COL_PADDING * 2, 26)

    local soundDrop = Components.Dropdown(soundRow, {
        label = L["Externals.Sound"],
        width = 200,
        maxItems = 15,
        options = BR.Sounds.BuildOptions(),
        unlistedLabel = BR.Sounds.Label,
        tooltip = { title = L["Externals.Sound"], desc = L["Externals.Sound.Tooltip"] },
        get = function()
            return BR.profile.externals.sound
        end,
        onChange = function(val)
            BR.Config.Set("externals.sound", val)
            Components.RefreshAll()
        end,
    })
    soundDrop:SetPoint("LEFT", 0, 0)

    local preview = Components.SoundPreviewButton(soundRow, function()
        return BR.Sounds.Resolve(BR.profile.externals.sound)
    end)
    preview:SetPoint("LEFT", soundDrop, "RIGHT", 8, 0)

    local soundHint = soundRow:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    soundHint:SetPoint("LEFT", preview, "RIGHT", 10, 0)
    soundHint:SetPoint("RIGHT", 0, 0)
    soundHint:SetJustifyH("LEFT")
    soundHint:SetWordWrap(false)
    soundHint:SetText(L["Externals.Sound.Hint"])

    layout:Add(soundRow, 26, 16)

    local leftEndY, customExtent = 0, 0

    local updaters, customUpdaters = {}, {}
    ---@type ExternalsContext
    local ctx = {
        updaters = updaters,
        customUpdaters = customUpdaters,
        Repaint = function()
            for _, Update in ipairs(updaters) do
                Update()
            end
            for _, Update in ipairs(customUpdaters) do
                Update()
            end
        end,
        SetCustomExtent = function(bottom)
            customExtent = bottom
            content:SetHeight(math.max(abs(leftEndY), customExtent) + 16)
        end,
    }

    local colWidth = math.floor((contentWidth - COL_PADDING * 3) / 2)
    local startY = layout:GetY()
    leftEndY = RenderColumn(content, COL_PADDING, startY, LEFT_SECTIONS, colWidth, ctx)
    local rightX = COL_PADDING + colWidth + COL_PADDING
    local rightEndY = RenderColumn(content, rightX, startY, RIGHT_SECTIONS, colWidth, ctx)

    -- Last in the right column: the section grows with every buff the player adds,
    -- and from here that growth only extends the page instead of moving a row above.
    -- With no curated entries, it takes the top of the left column.
    local customX, customY = rightX, rightEndY - INTER_SECTION_GAP
    if next(entriesBySection) == nil then
        customX, customY = COL_PADDING, startY
    end
    local custom = CreateCustomSection(content, customX, customY, colWidth, ctx, "externals")

    -- Persistent hook rather than per-widget `enabled`: a glyph is a plain button,
    -- not a component holder, so RefreshAll never reaches it. A re-render of the
    -- custom section here also picks up an entry list a profile switch replaced.
    table.insert(BR.RefreshableComponents, {
        Refresh = function()
            custom.Render()
            ctx.Repaint()
        end,
    })
end

BR.Options.Pages.externals = {
    title = L["Externals.Title"],
    Build = Build,
}

---The Combat Buffs page: the custom section alone, at the column width of the Externals page.
local function BuildCombatBuffs(content, scrollFrame)
    local contentWidth = scrollFrame:GetContentWidth()
    local layout = Components.VerticalLayout(content, { x = COL_PADDING, y = PAGE_TOP_PADDING })
    BR.Options.SectionLayout.Note(layout, content, L["CombatBuffs.Note"])

    local customUpdaters = {}
    ---@type CustomSectionContext
    local ctx = {
        customUpdaters = customUpdaters,
        Repaint = function()
            for _, Update in ipairs(customUpdaters) do
                Update()
            end
        end,
        SetCustomExtent = function(bottom)
            content:SetHeight(bottom + 16)
        end,
    }

    local colWidth = math.floor((contentWidth - COL_PADDING * 3) / 2)
    local custom = CreateCustomSection(content, COL_PADDING, layout:GetY(), colWidth, ctx, "combatBuffs")

    -- A profile switch replaces the entry list, and RefreshAll reaches the section only here.
    table.insert(BR.RefreshableComponents, {
        Refresh = function()
            custom.Render()
        end,
    })
end

BR.Options.Pages.combatBuffs = {
    title = L["CombatBuffs.Title"],
    Build = BuildCombatBuffs,
}

BR.Options.WhatsNew.Register({ pageId = "combatBuffs", expires = "2027-01-13" })
