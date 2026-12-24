local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- CATEGORIES PAGE (pinned header)
-- ============================================================================
-- The title of a pinned header picks the scope: every category at once, one category, or one aura
-- tracker. In the same header, a stage of sample icons shows the look of the scope.
-- A category body composes its sections through _Template.lua. A body builds on its first
-- activation and stays. A scope switch toggles visibility and calls RefreshAll.

local L = BR.L
local Components = BR.Components
local Cascade = BR.Options.Cascade
local ScopeLabel = Cascade.ScopeLabel

local GetScopeSetting = BR.Config.GetScopeSetting
local AllSettingKey = BR.Config.AllSettingKey

local COL_PADDING = BR.Options.Constants.COL_PADDING
local PAGE_TOP_PADDING = BR.Options.Constants.PAGE_TOP_PADDING
local SCROLLBAR_WIDTH = BR.Options.Constants.SCROLLBAR_WIDTH

-- The aura tracker scopes are not in CATEGORY_ORDER, because no consumer of that list
-- applies to a Blizzard-rendered container.
-- Their body is a standalone section, not the shared template.
---@type table<PreviewScope, AuraTrackerScope>
local TRACKER_SCOPES = {}
-- The "all" scope edits the values that every category inherits.
---@type PreviewScope
local ALL_SCOPE = "all"
---@type PreviewScope[]
local SCOPES = { ALL_SCOPE }
for _, entry in ipairs(Cascade.INHERITING_SCOPES) do
    SCOPES[#SCOPES + 1] = entry.scope
    TRACKER_SCOPES[entry.scope] = entry.tracker
end

-- The height of the scope title and the status line under it.
local BAR_H = 40
-- The gap between the own value dot and the count after it, in a scope menu item.
local DOT_GAP = 4
-- The least room between the label and the dot of a scope menu item.
local OWN_COUNT_GAP = 6
-- The least room between the status line and the parts right of it.
local STATUS_GAP = 12
-- Bottom padding that the last section leaves under the category body.
local APPEARANCE_PADDING = 16
-- Distance of the bar below the content top. PAGE_TOP_PADDING is negative.
local STRIP_TOP = -PAGE_TOP_PADDING
-- The height of the header without the stage.
local HEADER_H = STRIP_TOP + BAR_H
-- The status line sits this far under the scope title.
local STATUS_TOP_GAP = 2
local STATUS_H = 14
local SCOPE_HINT_WIDTH = 330
local SCOPE_HINT_WEDGE_X = 40
---The text that names a set of scopes, and its argument: the name of a single scope, or the count.
---@param base string A locale key with the variants ".One" (a scope name) and ".Trackers"
---@param entries InheritingScope[]
---@return string pattern, string|number scopes
local function ScopesText(base, entries)
    if #entries == 1 then
        return L[base .. ".One"], ScopeLabel(entries[1].scope)
    end
    for _, entry in ipairs(entries) do
        if entry.tracker then
            return L[base .. ".Trackers"], #entries
        end
    end
    return L[base], #entries
end

---The names of the scopes as one list, for example "Raid, Pet and Loadout".
---@param entries InheritingScope[]
---@return string
local function JoinScopeNames(entries)
    local names = {}
    for i, entry in ipairs(entries) do
        names[i] = ScopeLabel(entry.scope)
    end
    local count = #names
    if count == 1 then
        return names[1]
    end
    return L["Keep.Own.And"]:format(table.concat(names, L["Keep.Own.Separator"], 1, count - 1), names[count])
end

---The sentence that names the scopes that keep their own value of a unit, or nil for no scope.
---@param owners InheritingScope[] The scopes that store their own value of the unit
---@return string?
local function KeepOwnText(owners)
    if #owners == 0 then
        return nil
    end
    local pattern = #owners == 1 and L["Keep.Own.One"] or L["Keep.Own"]
    return pattern:format(JoinScopeNames(owners))
end

---How many settings a scope stores itself.
---@param entry InheritingScope
---@return number
local function CountOwnValues(entry)
    local keys = {}
    -- A table that is not a value itself can hold values, for example the content visibility leaves.
    local function CollectIn(settings, prefix)
        for key, value in pairs(settings) do
            local path = prefix .. tostring(key)
            if entry.inherits(path) then
                keys[#keys + 1] = path
            elseif type(value) == "table" then
                CollectIn(value, path .. ".")
            end
        end
    end
    CollectIn(entry.settings(), "")
    return #Cascade.OwnSettings(entry, keys)
end

local KEEP_LINE_H = 34
-- The second line holds a button, then a gap to the bottom edge.
local KEEP_OWN_LINE_H = 28
local KEEP_BAR_MAX_H = KEEP_LINE_H + KEEP_OWN_LINE_H

---@class KeepBar : Frame
---@field Update fun(self: KeepBar)
---@field Track fun(self: KeepBar, key: string, oldValue: any)
---@field Dismiss fun(self: KeepBar)

---The bar at the bottom of the viewport that follows an edit in All categories. It offers to keep
---the old value of the unit in each scope that followed it. A second line names the scopes that
---keep their own value of the unit, and offers to make them follow.
---@param scrollFrame ScrollableContainerFrame
---@param level number
---@return KeepBar
local function CreateKeepBar(scrollFrame, level)
    local tokens = BR.Theme.keepBar
    local bar = CreateFrame("Frame", nil, scrollFrame) --[[@as KeepBar]]
    bar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMLEFT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", -SCROLLBAR_WIDTH, 0)
    bar:SetHeight(KEEP_LINE_H)
    bar:SetFrameLevel(level)
    -- The bar takes the clicks, so they do not reach the controls under it.
    bar:EnableMouse(true)
    bar:Hide()

    local fill = bar:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints(bar)
    BR.SetThemeColorTexture(fill, tokens.fill)

    -- The scroll child draws a pixel past the viewport clip, so the fill continues outside the clip.
    local apron = CreateFrame("Frame", nil, scrollFrame:GetParent())
    apron:SetPoint("TOPLEFT", bar, "BOTTOMLEFT")
    apron:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT")
    apron:SetHeight(2)
    apron:SetFrameLevel(level)
    apron:Hide()
    local apronFill = apron:CreateTexture(nil, "BACKGROUND")
    apronFill:SetAllPoints(apron)
    BR.SetThemeColorTexture(apronFill, tokens.fill)
    bar:SetScript("OnShow", function()
        apron:Show()
    end)
    bar:SetScript("OnHide", function()
        apron:Hide()
    end)

    local line = bar:CreateTexture(nil, "BORDER")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT")
    line:SetPoint("TOPRIGHT")
    BR.SetThemeColorTexture(line, tokens.line)

    local unit ---@type CascadeUnit?
    -- The values of the unit keys before the edit. Another key reads its current value.
    local old ---@type table<string, any>
    local isUnitKey ---@type table<string, true>

    local function readNew(key)
        return GetScopeSetting(nil, key)
    end

    local function readOld(key)
        if isUnitKey[key] then
            return old[key]
        end
        return GetScopeSetting(nil, key)
    end

    ---@return boolean
    local function unitChanged()
        for key in pairs(isUnitKey) do
            if not Cascade.SameValue(old[key], readNew(key)) then
                return true
            end
        end
        return false
    end

    local firstLine = CreateFrame("Frame", nil, bar)
    firstLine:SetPoint("TOPLEFT")
    firstLine:SetPoint("TOPRIGHT")
    firstLine:SetHeight(KEEP_LINE_H)

    local closeButton = BR.CreateCloseButton(bar, function()
        bar:Dismiss()
    end)
    closeButton:SetPoint("RIGHT", firstLine, "RIGHT", -6, 0)

    local keepButton
    keepButton = BR.CreateButton(bar, "", function()
        if not unit then
            return
        end
        local entries = {}
        for _, entry in ipairs(Cascade.InheritingScopes(unit.keys, false)) do
            entries[#entries + 1] = {
                label = Cascade.ScopeLabel(entry.scope),
                onClick = function()
                    for key, value in pairs(old) do
                        if entry.inherits(key) then
                            BR.Config.Set(entry.path(key), type(value) == "table" and CopyTable(value) or value)
                        end
                    end
                end,
            }
        end
        Components.OpenContextMenu(keepButton, entries)
    end)
    keepButton:SetPoint("RIGHT", closeButton, "LEFT", -8, 0)

    local message = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    message:SetPoint("LEFT", firstLine, "LEFT", COL_PADDING, 0)
    message:SetPoint("RIGHT", keepButton, "LEFT", -8, 0)
    message:SetJustifyH("LEFT")
    message:SetWordWrap(false)

    local ownLine = CreateFrame("Frame", nil, bar)
    ownLine:Hide()

    local followButton = BR.CreateButton(ownLine, "", function()
        if unit then
            Cascade.FollowUnit(unit.keys)
            Components.RefreshAll()
        end
    end)

    local ownMessage = Components.TruncatingText(ownLine, "GameFontHighlightSmall")
    BR.ApplyNoteColor(ownMessage)
    ownMessage:SetPoint("LEFT", ownLine, "LEFT", COL_PADDING, 0)
    ownMessage:SetPoint("RIGHT", followButton, "LEFT", -8, 0)

    ---Without a follower, the own line takes the place of the first line.
    ---@param hasFollowers boolean
    ---@param hasOwners boolean
    local function Arrange(hasFollowers, hasOwners)
        message:SetShown(hasFollowers)
        keepButton:SetShown(hasFollowers)
        ownLine:SetShown(hasOwners)
        ownLine:ClearAllPoints()
        followButton:ClearAllPoints()
        if hasFollowers then
            ownLine:SetPoint("TOPLEFT", firstLine, "BOTTOMLEFT")
            ownLine:SetPoint("TOPRIGHT", firstLine, "BOTTOMRIGHT")
            ownLine:SetHeight(22)
            followButton:SetPoint("TOPRIGHT", keepButton, "BOTTOMRIGHT", 0, -6)
        else
            ownLine:SetAllPoints(firstLine)
            followButton:SetPoint("RIGHT", closeButton, "LEFT", -8, 0)
        end
        bar:SetHeight((hasFollowers and hasOwners) and KEEP_BAR_MAX_H or KEEP_LINE_H)
    end

    -- The bar hides while no scope follows or owns the unit, or while the edit restored the old value.
    -- A hidden bar drops its snapshot, so the next edit takes a new one.
    function bar:Update()
        if not unit then
            return
        end
        local followers = Cascade.InheritingScopes(unit.keys, false)
        local owners = Cascade.InheritingScopes(unit.keys, true)
        if (#followers == 0 and #owners == 0) or not unitChanged() then
            bar:Dismiss()
            return
        end
        if #followers > 0 then
            if unit.list then
                local pattern, scopes = ScopesText("Keep.Changed", followers)
                message:SetText(pattern:format(unit.label, scopes))
                keepButton:SetText(L["Keep.Button.Old"])
            else
                local pattern, scopes = ScopesText("Keep.Message", followers)
                message:SetText(pattern:format(unit.label, unit.format(readNew), scopes))
                keepButton:SetText(L["Keep.Button"]:format(unit.format(readOld)))
            end
        end
        if #owners > 0 then
            ownMessage:SetText(L["Keep.Own.Bar"]:format(unit.label, KeepOwnText(owners)))
            followButton:SetText(#owners == 1 and L["Keep.Follow.One"] or L["Keep.Follow"])
        end
        Arrange(#followers > 0, #owners > 0)
        bar:Show()
    end

    ---Follow a write to a value of All categories. The first write of a unit takes the snapshot of its old values,
    ---so a slider drag or a write of several keys keeps the values from before the edit.
    ---@param key string
    ---@param oldValue any
    function bar:Track(key, oldValue)
        local keyUnit = Cascade.UnitOf(key)
        if not keyUnit then
            return
        end
        if keyUnit ~= unit then
            unit, old, isUnitKey = keyUnit, {}, {}
            for _, unitKey in ipairs(keyUnit.keys) do
                old[unitKey] = GetScopeSetting(nil, unitKey)
                isUnitKey[unitKey] = true
            end
            old[key] = BR.Config.AllSettingFromStored(key, oldValue)
        end
        bar:Update()
    end

    function bar:Dismiss()
        unit = nil
        bar:Hide()
    end

    return bar
end

local revealInteraction ---@type fun() Set by Build

local function Build(content, scrollFrame)
    local contentWidth = scrollFrame:GetContentWidth()

    local scopeFrames = {}
    local activeScope ---@type PreviewScope?
    local interactionHeader ---@type FontString
    local previewHeader ---@type PreviewHeader
    local keepBar = CreateKeepBar(scrollFrame, scrollFrame:GetPinnedLevel())

    local function UpdatePageHeight()
        local frame = activeScope and scopeFrames[activeScope]
        if not frame then
            return
        end
        local height = previewHeader:GetHeight() + frame:GetHeight()
        -- The keep bar covers the bottom of the viewport, so the body can scroll its last row above it.
        if activeScope == ALL_SCOPE and keepBar:IsShown() then
            height = height + keepBar:GetHeight()
        end
        content:SetHeight(height)
    end
    keepBar:HookScript("OnShow", UpdatePageHeight)
    keepBar:HookScript("OnHide", UpdatePageHeight)
    keepBar:HookScript("OnSizeChanged", UpdatePageHeight)

    ---@param scope PreviewScope
    local function BuildScopeContent(scope)
        local frame = CreateFrame("Frame", nil, content)
        frame:SetPoint("TOPLEFT", 0, -previewHeader:GetHeight())
        frame:SetSize(contentWidth, 400)

        local tracker = TRACKER_SCOPES[scope]
        if tracker then
            local ctx, layout, fitHeight =
                BR.Options.Pages.BuffTemplate.NewContext(frame, scrollFrame, nil, APPEARANCE_PADDING, UpdatePageHeight)
            ctx.scope = tracker
            BR.Options.BuffSections.TrackerAppearance(ctx, layout)
            fitHeight()
            return frame
        end

        if scope == ALL_SCOPE then
            local ctx, layout, fitHeight =
                BR.Options.Pages.BuffTemplate.NewContext(frame, scrollFrame, nil, APPEARANCE_PADDING, UpdatePageHeight)
            interactionHeader = BR.Options.BuffSections.AllCategories(ctx, layout)
            fitHeight()
            return frame
        end

        -- The resize hooks let the template size the frame and grow the page.
        BR.Options.Pages.BuffTemplate.Build(frame, scrollFrame, scope --[[@as CategoryName]], {
            appearancePadding = APPEARANCE_PADDING,
            onAppearanceResize = UpdatePageHeight,
        })
        return frame
    end

    local scopeDropdown
    local UpdateStatus ---@type fun()

    ---@param scope PreviewScope
    local function Activate(scope)
        if activeScope == scope then
            return
        end
        activeScope = scope
        keepBar:Dismiss()
        for _, frame in pairs(scopeFrames) do
            frame:Hide()
        end
        if not scopeFrames[scope] then
            scopeFrames[scope] = BuildScopeContent(scope)
        end
        scopeFrames[scope]:Show()
        scrollFrame:SetVerticalScroll(0)
        Components.RefreshAll()
        UpdatePageHeight()
        previewHeader:Activate(scope)
        UpdateStatus()
    end

    -- Dividers part All categories, the categories, and the aura trackers.
    ---@return DropdownEntry[]
    local function ScopeOptions()
        local options = {} ---@type DropdownEntry[]
        local wasTracker = false
        for i, scope in ipairs(SCOPES) do
            local isTracker = TRACKER_SCOPES[scope] ~= nil
            -- The first scope is All categories.
            if i == 2 or isTracker ~= wasTracker then
                options[#options + 1] = "divider"
            end
            wasTracker = isTracker
            options[#options + 1] = { label = Cascade.ScopeLabel(scope), value = scope }
        end
        return options
    end

    -- The bar parents to the scroll viewport, so it stays pinned while the body scrolls
    -- under it. The right edge stops before the scrollbar column.
    local bar = CreateFrame("Frame", nil, scrollFrame)
    bar:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", -SCROLLBAR_WIDTH, 0)
    bar:SetHeight(HEADER_H)
    bar:SetFrameLevel(scrollFrame:GetPinnedLevel())

    local mask = bar:CreateTexture(nil, "BACKGROUND")
    mask:SetAllPoints(bar)
    -- An opaque mask in the panel body color hides the content under the bar.
    BR.SetThemeColorTexture(mask, BR.Theme.stripMask)

    local ruleLeft, ruleRight = BR.CreateRule(bar, "BORDER", BR.Theme.categoriesHeader.rule)
    ruleLeft:SetPoint("BOTTOMLEFT")
    ruleLeft:SetPoint("BOTTOMRIGHT", bar, "BOTTOM")
    ruleRight:SetPoint("BOTTOMLEFT", bar, "BOTTOM")
    ruleRight:SetPoint("BOTTOMRIGHT")

    local markTokens = BR.Theme.overrideMark
    local countParts = {} ---@type table<MenuItem, { text: FontString, dot: table }>
    local countWidth = Components.MeasureSharedLabelWidth({ "00" }, "GameFontHighlightSmall", 0)
    scopeDropdown = Components.TitleDropdown(bar, {
        options = ScopeOptions(),
        width = 200,
        itemTailWidth = OWN_COUNT_GAP + markTokens.dotSize + DOT_GAP + countWidth,
        itemInit = function(item, _, opt)
            local parts = countParts[item]
            if not parts then
                local text = item:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                text:SetPoint("RIGHT", -8, 0)
                BR.ApplyNoteColor(text)
                local dot = Components.Dot(item, markTokens.dotSize, markTokens.dot)
                dot:SetPoint("RIGHT", text, "LEFT", -DOT_GAP, 0)
                parts = { text = text, dot = dot }
                countParts[item] = parts
            end
            local count = opt.value ~= ALL_SCOPE and CountOwnValues(Cascade.InheritingScopeOf(opt.value)) or 0
            parts.text:SetText(tostring(count))
            parts.text:SetShown(count > 0)
            parts.dot:SetShown(count > 0)
        end,
        get = function()
            return activeScope
        end,
        onChange = Activate,
    })
    scopeDropdown:SetPoint("TOPLEFT", bar, "TOPLEFT", COL_PADDING, -STRIP_TOP)

    -- The parts right of the title center on its row.
    local titleRowY = -(STRIP_TOP + BAR_H / 2)

    local status = CreateFrame("Frame", nil, bar)
    local statusDot = Components.Dot(status, markTokens.dotSize, markTokens.dot)
    statusDot:SetPoint("LEFT", 0, 0)
    local statusText = Components.TruncatingText(status, "GameFontHighlightSmall")
    BR.ApplyNoteColor(statusText)
    statusText:SetPoint("RIGHT")

    local scopeHint = BR.Options.AttachHint(bar, scopeDropdown.dropdown.button, "scope", {
        look = "light",
        text = L["Hint.Scope"],
        width = SCOPE_HINT_WIDTH,
        wedgeX = SCOPE_HINT_WEDGE_X,
    })
    scopeHint:SetPoint("TOPLEFT", scopeDropdown, "BOTTOMLEFT")
    -- The hint takes the place of the status line.
    scopeHint:HookScript("OnShow", function()
        status:Hide()
    end)
    scopeHint:HookScript("OnHide", function()
        status:Show()
    end)

    -- The RIGHT anchor sets the vertical center, so its y must sit STATUS_H / 2 under the top anchor.
    local statusRightY = BAR_H / 2 - scopeDropdown:GetHeight() - STATUS_TOP_GAP - STATUS_H / 2

    ---The status line ends before the first shown part right of it.
    ---@param endPart Frame
    local function PlaceStatusEnd(endPart)
        status:ClearAllPoints()
        status:SetPoint("TOPLEFT", scopeDropdown, "BOTTOMLEFT", 0, -STATUS_TOP_GAP)
        status:SetPoint("RIGHT", endPart, "LEFT", -STATUS_GAP, statusRightY)
    end

    UpdateStatus = function()
        local scope = activeScope
        if not scope then
            return
        end
        local count = 0
        local entry = Cascade.FindInheritingScope(scope)
        if entry then
            count = CountOwnValues(entry)
            if count == 0 then
                statusText:SetText(L["Scope.Status.Follows"])
            else
                statusText:SetText(count == 1 and L["Scope.Status.Own.One"] or L["Scope.Status.Own"]:format(count))
            end
        else
            statusText:SetText(L["Scope.Status.All"])
        end
        statusDot:SetShown(count > 0)
        statusText:SetPoint("LEFT", count > 0 and markTokens.dotSize + 5 or 0, 0)
    end

    previewHeader = BR.Options.PreviewHeader.Create({
        bar = bar,
        scrollFrame = scrollFrame,
        restHeight = HEADER_H,
        rowY = titleRowY,
        onResize = function(height)
            for _, frame in pairs(scopeFrames) do
                frame:SetPoint("TOPLEFT", 0, -height)
            end
            UpdatePageHeight()
        end,
        onPartsChange = PlaceStatusEnd,
    })

    BR.CallbackRegistry:RegisterCallback("SettingChanged", UpdateStatus)
    BR.CallbackRegistry:RegisterCallback("ProfileRefreshed", UpdateStatus)

    -- The bar hides with the hidden viewport, so its OnHide does not fire on this dismiss.
    scrollFrame:HookScript("OnHide", function()
        keepBar:Dismiss()
        UpdatePageHeight()
    end)

    BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path, _, oldValue)
        local key = activeScope == ALL_SCOPE and scrollFrame:IsVisible() and AllSettingKey(path)
        if key then
            keepBar:Track(key, oldValue)
            return
        end
        -- A write to a scope changes the followers of the unit.
        if keepBar:IsShown() then
            local scope = path:match("^categorySettings%.([^.]+)%.") or TRACKER_SCOPES[path:match("^([^.]+)%.")]
            if Cascade.FindInheritingScope(scope) then
                keepBar:Update()
            end
        end
    end)
    BR.CallbackRegistry:RegisterCallback("ProfileChanged", function()
        keepBar:Dismiss()
    end)

    Activate(ALL_SCOPE)

    revealInteraction = function()
        Activate(ALL_SCOPE)
        -- A new body has its positions only on the next frame.
        C_Timer.After(0, function()
            local top, headerTop = content:GetTop(), interactionHeader:GetTop()
            if top and headerTop then
                scrollFrame:ScrollTo(top - headerTop - previewHeader:GetHeight() + PAGE_TOP_PADDING)
            end
        end)
    end
end

BR.Options.Pages.categories = {
    title = L["Page.Categories"],
    Build = Build,
}

BR.Options.Categories = {
    ---Open the page on All categories, at its Interaction section.
    OpenInteraction = function()
        BR.Options.ActivatePage("categories")
        revealInteraction()
    end,
}
