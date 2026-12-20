local _, ns = ...
---@class BR
local BR = ns

-- The section rhythm of the options pages: band, section and subsection headers, the notes
-- under them, and the column grid of a page.

local ceil = math.ceil
local L = BR.L
local Components = BR.Components
local Cascade = BR.Options.Cascade
local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local COL_PADDING = BR.Options.Constants.COL_PADDING
local SECTION_GAP = BR.Options.Constants.SECTION_GAP
local Theme = BR.Theme
local TITLE_COLOR_CODE = BR.TITLE_COLOR_CODE

---@class OptionsSectionLayout
local SectionLayout = {}

---The layout height of a text row: the string height, at least 12.
---@param fontString FontString
---@return number
local function TextHeight(fontString)
    local h = ceil(fontString:GetStringHeight())
    if h < 12 then
        return 12
    end
    return h
end

-- The section header owns the vertical rhythm:
--   * It adds BEFORE_HEADER_GAP before every header but the first. The start y of the
--     VerticalLayout supplies the space above the first one.
--   * It resets layout x to COL_PADDING, so the accent line spans the full content width.
--   * It starts the rows at COL_PADDING + CONTENT_INDENT after the header, so later content
--     nests under the accent line. A marked layout adds the mark gutter there. A caller can
--     override this with layout:SetX.
local SEP_OFFSET = 4
local SEP_HEIGHT = 1
local TRAILING_GAP = 8
local AFTER_HEADER_GAP = BR.Options.Constants.AFTER_HEADER_GAP
local BEFORE_HEADER_GAP = BR.Options.Constants.BEFORE_HEADER_GAP
local CONTENT_INDENT = BR.Options.Constants.CONTENT_INDENT

-- The section headers of each layout since its last band header.
local sectionCounts = setmetatable({}, { __mode = "k" }) ---@type table<VerticalLayout, number>

---The count of the own units of a section, at the right end of its title line. A click makes every
---own unit of the section follow All categories.
---@param container Frame
---@param collect fun(): SectionMark[] The marks of the section now
---@return FollowCount count
local function AddOwnCount(container, collect)
    ---The marks of the section, and the keys of their units.
    ---@return ScopeMark[], string[]
    local function Marks()
        local states, keys = {}, {}
        for i, mark in ipairs(collect()) do
            local state = mark.state --[[@as ScopeMark]]
            states[i] = state
            for _, key in ipairs(state.keys) do
                keys[#keys + 1] = key
            end
        end
        return states, keys
    end
    -- The count shows only while the section has a mark, so a hover finds a first mark.
    local count = Components.FollowCount(container, {
        count = function()
            local states, keys = Marks()
            local first = states[1]
            if not first then
                return 0
            end
            return #Cascade.OwnSettings(first.scope, keys)
        end,
        label = function(n)
            return n == 1 and L["Scope.Status.Own.One"] or L["Scope.Status.Own"]:format(n)
        end,
        follow = function()
            local states = Marks()
            return L["Override.Section.Follow"]:format(states[1].scope.widerName)
        end,
        desc = function()
            local states, keys = Marks()
            local entry = states[1].scope
            local lines = {}
            for _, setting in ipairs(Cascade.OwnSettings(entry, keys)) do
                local values = {}
                for i, unit in ipairs(setting.units) do
                    values[i] = unit.format(entry.read)
                end
                lines[#lines + 1] =
                    L["Override.Section.Value"]:format(setting.name, table.concat(values, L["Keep.Own.Separator"]))
            end
            return table.concat(lines, "\n")
        end,
        onClick = function()
            for _, state in ipairs(Marks()) do
                if #Cascade.OwnUnits(state.scope, state.keys) > 0 then
                    state.reset()
                end
            end
        end,
    })
    return count
end

---Add the gap before a section header, then count the header. The first header of a layout gets no gap.
---@param layout VerticalLayout
---@param continues? boolean The layout continues the section of another layout, so its first header gets the gap
function SectionLayout.HeaderGap(layout, continues)
    local sectionCount = sectionCounts[layout] or 0
    if continues or sectionCount > 0 then
        layout:Space(BEFORE_HEADER_GAP)
    end
    sectionCounts[layout] = sectionCount + 1
end

---@param layout VerticalLayout
---@param parent Frame
---@param text string
---@param trailing? Frame Sits at the right end of the title line. The title is cut before it, with a tooltip
---@return FontString header
function SectionLayout.Header(layout, parent, text, trailing)
    layout:SetX(COL_PADDING)
    SectionLayout.HeaderGap(layout)

    local container = CreateFrame("Frame", nil, parent)

    local header = trailing and Components.TruncatingText(container, "GameFontNormal")
        or container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetWordWrap(false)
    header:SetText(TITLE_COLOR_CODE .. text .. "|r")

    local headerH = ceil(header:GetStringHeight())
    if headerH < 14 then
        headerH = 14
    end

    local sepY = -(headerH + SEP_OFFSET)
    local sepLeft, sepRight = BR.CreateRule(container, "ARTWORK", Theme.sectionRule)
    sepLeft:SetPoint("TOPLEFT", 0, sepY)
    sepLeft:SetPoint("TOPRIGHT", container, "TOP", 0, sepY)
    sepRight:SetPoint("TOPLEFT", container, "TOP", 0, sepY)
    sepRight:SetPoint("TOPRIGHT", 0, sepY)

    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local containerW = parentWidth - COL_PADDING * 2
    if containerW < 1 then
        containerW = 1
    end
    container:SetSize(containerW, headerH + SEP_OFFSET + SEP_HEIGHT)

    layout:Add(container, headerH + SEP_OFFSET + SEP_HEIGHT, AFTER_HEADER_GAP)

    layout:StartRows(COL_PADDING + CONTENT_INDENT)
    local collect = layout:SectionMarks()
    if trailing then
        trailing:SetParent(container)
        header:SetPoint("RIGHT", trailing, "LEFT", -TRAILING_GAP, 0)
    elseif collect then
        trailing = AddOwnCount(container, collect)
    end
    if trailing then
        trailing:ClearAllPoints()
        trailing:SetPoint("RIGHT", container, "TOPRIGHT", 0, -headerH / 2)
    end

    return header
end

-- A band groups the sections above one question, for example how the icons look. Its
-- label sits above the first section header of the band, which then adds no gap.
function SectionLayout.BandHeader(layout, parent, text)
    layout:SetX(COL_PADDING)
    if (sectionCounts[layout] or 0) > 0 then
        layout:Space(BEFORE_HEADER_GAP + SECTION_GAP)
    end
    sectionCounts[layout] = 0
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    BR.ApplyNoteColor(label)
    label:SetText(text:upper())
    local h = TextHeight(label)
    layout:AddRegion(label, h, COMPONENT_GAP)
    return label
end

-- Compact header with no accent line, at the current layout x. It adds the space above
-- itself, so every subsection boundary has the same height. A caller adds no space before it.
function SectionLayout.SubsectionHeader(layout, parent, text)
    layout:Space(SECTION_GAP)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    header:SetText(TITLE_COLOR_CODE .. text .. "|r")
    local h = TextHeight(header)
    layout:AddRegion(header, h, COMPONENT_GAP)
    return header
end

-- Anchored at COL_PADDING, so the note aligns with the section header and does not nest
-- under it. The layout x stays unchanged, so later controls stay nested.
function SectionLayout.Note(layout, parent, text)
    local note = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetJustifyH("LEFT")
    BR.ApplyNoteColor(note)

    local parentWidth = parent.GetWidth and parent:GetWidth() or 600
    local noteWidth = parentWidth - COL_PADDING * 2
    if noteWidth < 1 then
        noteWidth = 1
    end
    note:SetWidth(noteWidth)
    note:SetText(text)

    local h = TextHeight(note)

    local prevX = layout:GetX()
    layout:SetX(COL_PADDING)
    layout:AddRegion(note, h, COMPONENT_GAP)
    layout:SetX(prevX)
    return note
end

---@class DynamicNote : ComponentHolder
---@field Refresh fun(self: DynamicNote) Reads getText again

---A note at x with the text of getText. While the text is nil, the note hides and takes no height.
---@param layout VerticalLayout
---@param parent Frame
---@param x number
---@param width number
---@param getText fun(): string?
---@param relayout? fun() Called when :Refresh changes the text
---@return DynamicNote holder Registered in BR.RefreshableComponents
function SectionLayout.DynamicNote(layout, parent, x, width, getText, relayout)
    local holder = CreateFrame("Frame", nil, parent) --[[@as DynamicNote]]
    holder:SetSize(width, 1)
    local note = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT")
    note:SetWidth(width)
    note:SetJustifyH("LEFT")
    BR.ApplyNoteColor(note)
    local text = getText()
    local height = 0
    local function Paint()
        note:SetText(text or "")
        height = 0
        if text then
            height = TextHeight(note) + COMPONENT_GAP
        end
        holder:SetShown(text ~= nil)
    end
    Paint()
    local prevX = layout:GetX()
    layout:SetX(x)
    layout:AddDynamic(holder, function()
        return height
    end, 0)
    layout:SetX(prevX)
    function holder:Refresh()
        local now = getText()
        if now ~= text then
            text = now
            Paint()
            if relayout then
                relayout()
            end
        end
    end
    table.insert(BR.RefreshableComponents, holder)
    return holder
end

---The column grid of a settings page, over the width of its rows.
---@param contentWidth number
---@param tracks ColumnTracks
---@return ColumnGrid
function SectionLayout.PageColumns(contentWidth, tracks)
    return Components.ColumnGrid({ width = contentWidth - COL_PADDING * 2 - CONTENT_INDENT, tracks = tracks })
end

BR.Options.SectionLayout = SectionLayout
