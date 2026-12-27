local _, ns = ...
---@class BR
local BR = ns
local L = BR.L

-- ============================================================================
-- CHAT REQUEST (definition + resolution)
-- ============================================================================
-- A buff is requestable in chat only when its definition in BR.BuffData.buffTables
-- carries `chatRequestable = true`.

local ChatRequest = {}

-- The scan order fixes the order of the results. The user-authored categories (custom and
-- loadout) are absent: no UI can flag them, so they never carry `chatRequestable`.
local STATIC_CATEGORIES = BR.STATIC_CATEGORIES

---@type table<string, table[]>
local buffsByCategory
local categoryList
local categorySet

-- BR.BuffData.buffTables is static after load (custom buffs are not scanned), so one
-- build is safe to cache for the session.
local function build()
    buffsByCategory = {}
    categoryList = {}
    categorySet = {}
    for _, cat in ipairs(STATIC_CATEGORIES) do
        local tbl = BR.BuffData.buffTables[cat]
        if tbl then
            for _, def in ipairs(tbl) do
                if def.chatRequestable then
                    if not categorySet[cat] then
                        categorySet[cat] = true
                        categoryList[#categoryList + 1] = cat
                        buffsByCategory[cat] = {}
                    end
                    local list = buffsByCategory[cat]
                    list[#list + 1] = def
                end
            end
        end
    end
end

---@class ChatRequestEntry
---@field key string Key of the message in the profile
---@field name string
---@field def BuffDef
---@field spellID? number The choice of a buff with chatRequestChoices

local CHOICE_SEPARATOR = ":"

---The message of one choice of a buff.
---@param def BuffDef
---@param choice RankedChoice
---@return ChatRequestEntry
function ChatRequest.ChoiceEntry(def, choice)
    local spellID = choice.spellIDs[1]
    return {
        key = def.key .. CHOICE_SEPARATOR .. choice.key,
        name = BR.GetSpellName(spellID) or def.name,
        def = def,
        spellID = spellID,
    }
end

---The messages of a category in display order. A buff with chatRequestChoices has one for each choice.
---@param category string
---@return ChatRequestEntry[]
function ChatRequest.EntriesIn(category)
    if not buffsByCategory then
        build()
    end
    local entries = {}
    for _, def in ipairs(buffsByCategory[category] or {}) do
        local request = def.chatRequestChoices
        if request then
            for _, choice in ipairs(request.choices) do
                entries[#entries + 1] = ChatRequest.ChoiceEntry(def, choice)
            end
        else
            entries[#entries + 1] = { key = def.key, name = def.name, def = def }
        end
    end
    return entries
end

--- Ordered list of categories that host at least one requestable buff.
---@return string[] categories
function ChatRequest.Categories()
    if not categoryList then
        build()
    end
    return categoryList
end

--- True when the category can produce a chat request for the current profile.
--- The click-to-cast setting of the category does not gate a request: the player
--- turned requests on, so the wiring paths that skip a
--- non-clickable category must still visit this one.
---@param category string
---@return boolean
function ChatRequest.WantsCategory(category)
    if BR.profile.requestBuffInChat ~= true then
        return false
    end
    if not categorySet then
        build()
    end
    return categorySet[category] == true
end

--- Slash-command prefix for the current group context (instance > raid > party > say).
---@return string prefix trailing space included, ready to prepend to the message
function ChatRequest.GetPrefix()
    if IsInGroup(2) then -- instance group
        return "/instance "
    elseif IsInRaid() then
        return "/raid "
    elseif IsInGroup() then
        return "/party "
    end
    return "/say "
end

---The message of a key when the profile has no custom message. The choices of a buff share
---one localized text, and its %s takes the name of the choice.
---@param key string
---@param name string? The whole message when no locale entry exists
---@return string?
function ChatRequest.DefaultMessage(key, name)
    local text = L["ChatRequest." .. strsplit(CHOICE_SEPARATOR, key)]
    return text and text:format(name or "") or name
end

-- The chat server rejects a message with an escape sequence.
---A message as the addon saves it, or nil when it is empty or the default.
---@param text string?
---@param defaultText string?
---@return string?
function ChatRequest.CleanMessage(text, defaultText)
    text = strtrim(((text or ""):gsub("|", "")))
    if text == "" or text == defaultText then
        return nil
    end
    return text
end

---The saved message of a buff, or nil while the buff sends its default.
---@param key string
---@param name string? Buff or choice name for the default message
---@return string?
function ChatRequest.CustomMessage(key, name)
    return ChatRequest.CleanMessage(BR.profile.chatRequestMessages[key], ChatRequest.DefaultMessage(key, name))
end

---The names of the buffs with a custom message, or nil if none has one.
---@return string[]?
function ChatRequest.CustomizedNames()
    local names
    for _, cat in ipairs(ChatRequest.Categories()) do
        for _, entry in ipairs(ChatRequest.EntriesIn(cat)) do
            if ChatRequest.CustomMessage(entry.key, entry.name) then
                names = names or {}
                names[#names + 1] = entry.name
            end
        end
    end
    return names
end

---@param key string
---@param name string? Buff or choice name for the default message
---@return string?
function ChatRequest.ResolveMessage(key, name)
    return ChatRequest.CustomMessage(key, name) or ChatRequest.DefaultMessage(key, name)
end

BR.ChatRequest = ChatRequest
