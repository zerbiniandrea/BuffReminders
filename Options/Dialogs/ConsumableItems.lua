local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- CONSUMABLE ITEMS DIALOG
-- ============================================================================
-- One checkbox per item of a consumable category. An unchecked item goes into
-- defaults.ignoredConsumableItems, so the bag scan skips it.

local L = BR.L
local Components = BR.Components
local C = BR.Options.Constants

local DIALOG_W = 380
local DIALOG_H = 460
local MARGIN = C.DIALOG_MARGIN
local SEARCH_TOP = 44
local NOTE_GAP = 8
local LIST_GAP = 8
local ROW_H = 22
local ID_W = 56
local FALLBACK_ICON = 134400

local Dialog = BR.Options.Helpers.CreateDialog({
    name = "BuffRemindersConsumableItemsDialog",
    width = DIALOG_W,
    height = DIALOG_H,
    level = 220,
    icon = true,
})

---@return table<number, true>
local function IgnoredSet()
    return BR.profile.defaults.ignoredConsumableItems
end

---@param itemID number
---@param ignored boolean
local function SetIgnored(itemID, ignored)
    -- Config.Set stores each path segment as a string key, and the set uses number keys.
    local set = CopyTable(IgnoredSet())
    set[itemID] = ignored or nil
    BR.Config.Set("defaults.ignoredConsumableItems", set)
end

---@param category string
---@return number
local function CountIgnored(category)
    local count = 0
    local ignored = IgnoredSet()
    for itemID in pairs(BR.ConsumableData.items[category]) do
        if ignored[itemID] then
            count = count + 1
        end
    end
    return count
end

---@param itemID number
---@return string
local function ItemName(itemID)
    return C_Item.GetItemNameByID(itemID) or tostring(itemID)
end

---@param itemID number
---@return string
local function ItemLabel(itemID)
    local icon = C_Item.GetItemIconByID(itemID) or FALLBACK_ICON
    return "|T" .. icon .. ":16|t " .. ItemName(itemID)
end

---Open the item list of one consumable category.
---@param category string Key of BR.ConsumableData.items
---@param title string
---@param icon? number
local function Show(category, title, icon)
    local body, dialog = Dialog:Open(title)
    Dialog:SetIcon(icon or FALLBACK_ICON)

    local innerW = DIALOG_W - MARGIN * 2
    local search = Dialog:Track(Components.TextInput(body, {
        label = L["ConsumableItems.Search"],
        width = innerW - 80 - 5,
    }))
    search:SetPoint("TOPLEFT", MARGIN, -SEARCH_TOP)

    local note = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -NOTE_GAP)
    note:SetWidth(innerW)
    note:SetJustifyH("LEFT")
    note:SetText(L["ConsumableItems.Note"])

    local listTop = SEARCH_TOP + search:GetHeight() + NOTE_GAP + math.ceil(note:GetStringHeight()) + LIST_GAP
    local listH = DIALOG_H - listTop - MARGIN
    local scrollFrame, content = Components.ScrollableContainer(body, { width = innerW, contentHeight = listH })
    scrollFrame:SetPoint("TOPLEFT", MARGIN, -listTop)
    scrollFrame:SetHeight(listH)
    local rowW = scrollFrame:GetContentWidth()

    local empty = content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    empty:SetPoint("TOPLEFT", 0, 0)
    empty:SetText(L["ConsumableItems.NoMatch"])

    ---@type { itemID: number, holder: table }[]
    local rows = {}
    for itemID in pairs(BR.ConsumableData.items[category]) do
        local holder = Dialog:Track(Components.Checkbox(content, {
            label = ItemLabel(itemID),
            holderWidth = rowW - ID_W,
            get = function()
                return not IgnoredSet()[itemID]
            end,
            onChange = function(checked)
                SetIgnored(itemID, not checked)
            end,
        }))
        local idText = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        idText:SetPoint("LEFT", holder, "RIGHT", 0, 0)
        idText:SetWidth(ID_W)
        idText:SetJustifyH("RIGHT")
        idText:SetText(tostring(itemID))
        -- The item tooltip tells apart two qualities of one item, which share a name.
        holder:EnableMouse(true)
        holder:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(itemID)
            GameTooltip:Show()
        end)
        holder:SetScript("OnLeave", GameTooltip_Hide)
        rows[#rows + 1] = { itemID = itemID, holder = holder }
    end

    local function Relayout()
        local query = search:GetValue():lower()
        table.sort(rows, function(a, b)
            local aName, bName = ItemName(a.itemID), ItemName(b.itemID)
            if aName == bName then
                return a.itemID < b.itemID
            end
            return aName < bName
        end)
        local y = 0
        for _, row in ipairs(rows) do
            local match = query == "" or ItemName(row.itemID):lower():find(query, 1, true) ~= nil
            row.holder:SetShown(match)
            if match then
                row.holder:ClearAllPoints()
                row.holder:SetPoint("TOPLEFT", 0, -y)
                y = y + ROW_H
            end
        end
        empty:SetShown(y == 0)
        scrollFrame:SetContentHeight(math.max(y, 1))
    end

    search.editBox:SetScript("OnTextChanged", function()
        Relayout()
        scrollFrame:SetVerticalScroll(0)
    end)

    -- A name that loads later updates its label and its place in the sorted list.
    for _, row in ipairs(rows) do
        if not C_Item.GetItemNameByID(row.itemID) then
            Item:CreateFromItemID(row.itemID):ContinueOnItemLoad(function()
                -- A close releases the body, so a load after the close finds it without a parent.
                if body:GetParent() then
                    row.holder.label:SetText(ItemLabel(row.itemID))
                    Relayout()
                end
            end)
        end
    end

    Relayout()
    BR.ApplyPanelScale(dialog)
    dialog:Show()
    Components.RefreshAll()
end

BR.Options.Dialogs.ConsumableItems = {
    Show = Show,
    CountIgnored = CountIgnored,
}
