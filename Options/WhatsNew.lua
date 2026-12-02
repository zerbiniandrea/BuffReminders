local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- WHAT'S-NEW TAGS
-- ============================================================================
-- Tags for the features that the user did not look at yet. A tag shows until the user
-- opens its page, until it has shown in MAX_OPENS panel opens, or until its expiry date
-- passes. The module owns state and lifecycle only. Each tag is drawn where its UI lives.

BR.Options.WhatsNew = {}
local WhatsNew = BR.Options.WhatsNew

local MAX_OPENS = 3

---@class WhatsNewEntry
---@field pageId string Sidebar page that gets a tag
---@field key? string Row or control that gets a tag
---@field expires string Last day that shows the tag, as YYYY-MM-DD

---@class WhatsNewRecord
---@field opens integer Panel opens that showed the tag
---@field done boolean

---@type WhatsNewEntry[]
local staticEntries = {}
local providers = {}

local unseenItems = {} -- key -> true
local unseenPages = {} -- pageId -> true

---Register a static what's-new entry.
---@param entry WhatsNewEntry
function WhatsNew.Register(entry)
    staticEntries[#staticEntries + 1] = entry
end

---Register a source of entries, for data that is not final at load time.
---@param fn fun(): WhatsNewEntry[]?
function WhatsNew.RegisterProvider(fn)
    providers[#providers + 1] = fn
end

---Visits each id once, because the members of a buff group share one entry.
---@param fn fun(entry: WhatsNewEntry, id: string)
local function ForEachEntry(fn)
    local visited = {}
    local function visit(entry)
        local id = entry.pageId .. "/" .. (entry.key or "")
        if not visited[id] then
            visited[id] = true
            fn(entry, id)
        end
    end
    for _, entry in ipairs(staticEntries) do
        visit(entry)
    end
    for _, provider in ipairs(providers) do
        local list = provider()
        if list then
            for _, entry in ipairs(list) do
                visit(entry)
            end
        end
    end
end

---@return table<string, WhatsNewRecord>
local function Records()
    local g = BR.aceDB.global
    g.whatsNew = g.whatsNew or {}
    return g.whatsNew
end

---@param records table<string, WhatsNewRecord>
---@param id string
---@return WhatsNewRecord
local function GetRecord(records, id)
    local record = records[id]
    if not record then
        record = { opens = 0, done = false }
        records[id] = record
    end
    return record
end

---@alias WhatsNewState "new"|"done"|"expired"

---@return string today YYYY-MM-DD
local function Today()
    return date("%Y-%m-%d") --[[@as string]]
end

---@param entry WhatsNewEntry
---@param record WhatsNewRecord
---@param today string YYYY-MM-DD, which compares as a string
---@return WhatsNewState
local function GetState(entry, record, today)
    if today > entry.expires then
        return "expired"
    end
    if record.done or record.opens >= MAX_OPENS then
        return "done"
    end
    return "new"
end

---Starts the record of each entry and drops the records of removed entries. Call it
---after every provider has its data.
---@param isFirstInstall boolean Nothing is new to a new user, so every entry starts done.
function WhatsNew.Initialize(isFirstInstall)
    local records = Records()
    local current = {}
    ForEachEntry(function(_, id)
        current[id] = true
        local record = GetRecord(records, id)
        if isFirstInstall then
            record.done = true
        end
    end)
    for id in pairs(records) do
        if not current[id] then
            records[id] = nil
        end
    end
end

---Takes the snapshot of the active entries for one panel open, and counts the open
---for each of them. Tags read the snapshot until the next open.
function WhatsNew.BeginSession()
    wipe(unseenItems)
    wipe(unseenPages)
    local records = Records()
    local today = Today()
    ForEachEntry(function(entry, id)
        local record = GetRecord(records, id)
        if GetState(entry, record, today) == "new" then
            record.opens = record.opens + 1
            if entry.key then
                unseenItems[entry.key] = true
            end
            unseenPages[entry.pageId] = true
        end
    end)
end

---Clears the entries of a page that the user opens. The sidebar tag hides at once.
---The tags on the page stay until the next open, so the user can still find them.
---@param pageId string
function WhatsNew.VisitPage(pageId)
    if not unseenPages[pageId] then
        return
    end
    unseenPages[pageId] = nil
    local records = Records()
    ForEachEntry(function(entry, id)
        if entry.pageId == pageId then
            GetRecord(records, id).done = true
        end
    end)
end

---@param key string
---@return boolean
function WhatsNew.IsItemNew(key)
    return unseenItems[key] == true
end

---@param parent table
---@param isNew fun(): boolean
---@return Frame tag
local function CreateTag(parent, isNew)
    local tag = BR.Components.NewTag(parent)
    local function refresh()
        tag:SetShown(isNew())
    end
    refresh()
    table.insert(BR.RefreshableComponents, { Refresh = refresh })
    return tag
end

---A "NEW" tag after the text of `label`, shown while `key` is new.
---@param label any FontString
---@param key string
---@return Frame tag
function WhatsNew.AttachTag(label, key)
    local tag = CreateTag(label:GetParent(), function()
        return unseenItems[key] == true
    end)
    -- From the text end, not the region edge: a fixed-width label column is
    -- wider than its text.
    tag:SetPoint("LEFT", label, "LEFT", label:GetStringWidth(), 0)
    return tag
end

---A "NEW" tag at the right edge of a sidebar button, shown while `pageId` is new.
---@param button table
---@param pageId string
---@return Frame tag
function WhatsNew.AttachPageTag(button, pageId)
    local tag = CreateTag(button, function()
        return unseenPages[pageId] == true
    end)
    tag:SetPoint("RIGHT")
    return tag
end

---Restarts one entry, or every entry when `id` is nil. An expired entry stays hidden.
---@param id? string
---@return boolean found
function WhatsNew.Reset(id)
    local records = Records()
    local found = false
    ForEachEntry(function(_, entryId)
        if id == nil or id == entryId then
            records[entryId] = nil
            GetRecord(records, entryId)
            found = true
        end
    end)
    return found
end

---@return table<string, WhatsNewState> states By entry id
function WhatsNew.GetStates()
    local states = {}
    local records = Records()
    local today = Today()
    ForEachEntry(function(entry, id)
        states[id] = GetState(entry, GetRecord(records, id), today)
    end)
    return states
end
