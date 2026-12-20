local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- ALL BUFFS PAGE (control panel)
-- ============================================================================
-- Each static category renders as a section header, an optional note, and the shared buff rows,
-- in two columns. Custom buffs and loadout reminders have their own list-editor pages,
-- because the user defines them in a dialog.

local L = BR.L

local BUFF_TABLES = BR.BuffData.buffTables

local COL_PADDING = BR.Options.Constants.COL_PADDING
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING
local ITEM_HEIGHT = BR.Options.Constants.ITEM_HEIGHT

-- Keeps the header descenders (g, p, y) clear of the note caps.
local HEADER_TO_NOTE_GAP = 15
-- Includes the visual height of the note.
local NOTE_TO_ROWS_GAP = 16
local ROW_INDENT = 6
local INTER_SECTION_GAP = 10
-- Without a note, for example during a search, rows follow the header. The gap keeps the descenders clear.
local HEADER_TO_ROWS_GAP = 20

local SECTIONS = {
    {
        category = "raid",
        titleKey = "Category.RaidBuffs",
        noteKey = "Category.RaidNote",
    },
    {
        category = "presence",
        titleKey = "Category.PresenceBuffs",
        noteKey = "Category.PresenceNote",
    },
    {
        category = "targeted",
        titleKey = "Category.TargetedBuffs",
        noteKey = "Category.TargetedNote",
    },
    {
        category = "self",
        titleKey = "Category.SelfBuffs",
        noteKey = "Category.SelfNote",
    },
    {
        category = "pet",
        titleKey = "Category.PetReminders",
    },
    {
        category = "consumable",
        titleKey = "Category.Consumables",
        noteKey = "Category.ConsumableNote",
    },
    {
        category = "utility",
        titleKey = "Category.UtilityReminders",
        noteKey = "Category.UtilityNote",
    },
}

---@class AllBuffsSection
---@field header table
---@field note? table Absent for a category whose title needs no note
---@field title string Lowercase section title
---@field rows BuffRowSearch[]
---@field visibleRows table[] Row frames that the current query keeps, in list order

local function CreateSection(parent, headerText, noteText)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetText(BR.TITLE_COLOR_CODE .. headerText .. "|r")
    if not noteText then
        return header, nil
    end

    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(note)
    note:SetText(noteText)

    return header, note
end

---@param section AllBuffsSection
---@param searching boolean
---@return number
local function HeaderToRows(section, searching)
    return (searching or not section.note) and HEADER_TO_ROWS_GAP or HEADER_TO_NOTE_GAP + NOTE_TO_ROWS_GAP
end

-- Tries every split that keeps list order in each column and the first section on the left.
-- Picks the split with the shortest tallest column. A greedy fill leaves the last section unbalanced.
---@param heights number[]
---@return integer[] columns Column (1 or 2) of each entry in heights
local function AssignColumns(heights)
    local n = #heights
    local bestMask, bestMax, bestDiff = 0, math.huge, math.huge
    for mask = 0, 2 ^ math.max(n - 1, 0) - 1 do
        local h, count = { 0, 0 }, { 0, 0 }
        local m = mask
        for i = 1, n do
            local col = 1
            if i > 1 then
                col = m % 2 + 1
                m = math.floor(m / 2)
            end
            h[col] = h[col] + (count[col] > 0 and INTER_SECTION_GAP or 0) + heights[i]
            count[col] = count[col] + 1
        end
        local tallest, diff = math.max(h[1], h[2]), math.abs(h[1] - h[2])
        if tallest < bestMax or (tallest == bestMax and diff < bestDiff) then
            bestMask, bestMax, bestDiff = mask, tallest, diff
        end
    end

    local columns = {}
    for i = 1, n do
        local col = 1
        if i > 1 then
            col = bestMask % 2 + 1
            bestMask = math.floor(bestMask / 2)
        end
        columns[i] = col
    end
    return columns
end

-- A section title match keeps the whole section. A row kept by a term other than its name shows that term.
---@param rendered AllBuffsSection[]
---@return AllBuffsSection[] shown Sections that keep at least one row
---@return integer matches Number of kept rows
---@return boolean searching
local function FilterSections(rendered, query)
    query = query:lower():match("^%s*(.-)%s*$")
    local searching = query ~= ""
    local shown, matches = {}, 0
    for _, section in ipairs(rendered) do
        local titleHit = not searching or section.title:find(query, 1, true) ~= nil
        local visibleRows = {}
        for _, row in ipairs(section.rows) do
            local hit, hint = titleHit, nil
            if not titleHit then
                for i, term in ipairs(row.lowerTerms) do
                    if term:find(query, 1, true) then
                        hit = true
                        hint = i > 1 and row.terms[i] or nil
                        break
                    end
                end
            end
            row.frame:SetShown(hit)
            row.frame:SetMatchHint(hint)
            if hit then
                visibleRows[#visibleRows + 1] = row.frame
            end
        end
        section.visibleRows = visibleRows
        local keep = #visibleRows > 0
        section.header:SetShown(keep)
        local note = section.note
        if note then
            note:SetShown(keep and not searching)
        end
        if keep then
            shown[#shown + 1] = section
            matches = matches + #visibleRows
        end
    end
    return shown, matches, searching
end

---@param shown AllBuffsSection[]
---@param xs number[] Left edge of each column
---@return number height Height of the tallest column
local function PlaceSections(shown, xs, searching)
    local heights = {}
    for i, section in ipairs(shown) do
        heights[i] = HeaderToRows(section, searching) + #section.visibleRows * ITEM_HEIGHT
    end
    local columns = AssignColumns(heights)
    local ys = { PAGE_TOP_PADDING, PAGE_TOP_PADDING }
    for i, section in ipairs(shown) do
        local col = columns[i]
        local x, y = xs[col], ys[col]
        if y ~= PAGE_TOP_PADDING then
            y = y - INTER_SECTION_GAP
        end
        section.header:ClearAllPoints()
        section.header:SetPoint("TOPLEFT", x, y)
        local note = section.note
        if note then
            note:ClearAllPoints()
            note:SetPoint("TOPLEFT", x, y - HEADER_TO_NOTE_GAP)
        end
        y = y - HeaderToRows(section, searching)
        for _, frame in ipairs(section.visibleRows) do
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", x + ROW_INDENT, y)
            y = y - ITEM_HEIGHT
        end
        ys[col] = y
    end
    return math.max(-ys[1], -ys[2])
end

---@type fun(text: string): integer, boolean
local applyQuery

local function Build(content, scrollFrame)
    local contentWidth = scrollFrame:GetContentWidth()
    local colWidth = math.floor((contentWidth - COL_PADDING * 3) / 2)
    local xs = { COL_PADDING, COL_PADDING + colWidth + COL_PADDING }

    -- A row spans the column after ROW_INDENT, so the "Settings" link lands on the right edge of the column.
    local rowWidth = colWidth - ROW_INDENT
    local Render = BR.Options.BuffRow.Render
    ---@type AllBuffsSection[]
    local rendered = {}
    for _, section in ipairs(SECTIONS) do
        if BR.IsCategoryAvailable(section.category) then
            local title = L[section.titleKey]
            local header, note = CreateSection(content, title, section.noteKey and L[section.noteKey])
            local rows = {}
            Render(content, 0, 0, BR.BuffIndex.EntriesOf(section.category), rowWidth, rows)
            rendered[#rendered + 1] =
                { header = header, note = note, title = title:lower(), rows = rows, visibleRows = {} }
        end
    end

    local emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(emptyText)
    emptyText:SetPoint("TOPLEFT", xs[1], PAGE_TOP_PADDING)
    emptyText:SetText(L["Options.SearchEmpty"])

    -- The scroll position before a search comes back when the search clears.
    local savedScroll
    applyQuery = function(text)
        local shown, matches, searching = FilterSections(rendered, text)
        content:SetHeight(PlaceSections(shown, xs, searching) + 16)
        emptyText:SetShown(#shown == 0)
        if searching then
            savedScroll = savedScroll or scrollFrame:GetVerticalScroll()
            scrollFrame:SetVerticalScroll(0)
        elseif savedScroll then
            local restore = savedScroll
            savedScroll = nil
            -- The scroll range follows the new content height only after the next layout pass.
            C_Timer.After(0, function()
                scrollFrame:SetVerticalScroll(math.min(restore, scrollFrame:GetVerticalScrollRange() or 0))
            end)
        end
        return matches, searching
    end
    applyQuery("")
end

BR.Options.Pages.allBuffs = {
    title = L["Page.Reminders"],
    Build = Build,
    ---Filters the page. The options panel calls it from the header search box, only after Build.
    ---@param text string
    ---@return integer matches
    ---@return boolean searching
    Search = function(text)
        return applyQuery(text)
    end,
}

-- A provider, because BUFF_TABLES.custom and BUFF_TABLES.loadout fill at ADDON_LOADED,
-- after this file loads.
BR.Options.WhatsNew.RegisterProvider(function()
    local entries = {}
    for category in pairs(BUFF_TABLES) do
        for _, entry in ipairs(BR.BuffIndex.EntriesOf(category)) do
            local expires = entry.def.newTagExpires
            if expires then
                entries[#entries + 1] = {
                    pageId = "allBuffs",
                    key = entry.settingKey,
                    expires = expires,
                }
            end
        end
    end
    return entries
end)
