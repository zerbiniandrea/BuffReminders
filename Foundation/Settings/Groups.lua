local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- GROUPS
-- ============================================================================
-- A group is one display frame with its own layout and an ordered member list. A category that no
-- list holds belongs to Main, after its stored members, in MAIN_GROUP_ORDER. A buff member shows the
-- buff in its group, apart from its category. The first list that holds a member wins. A category
-- that the client lacks is no member, so a group of only such categories reads as empty.

local L = BR.L

local MAIN = "main"

local ids ---@type string[]?
local categoryGroup = {} ---@type table<CategoryName, string>
local buffGroup = {} ---@type table<string, string>
local membersOf = {} ---@type table<string, GroupMember[]>

---@param id string
---@return integer?
local function GroupNumber(id)
    return tonumber(id:match("^g(%d+)$"))
end

---Fill each layout key that a group lacks from the defaults of Main.
---@param group GroupSettings
local function FillDefaults(group)
    for key, value in pairs(BR.defaults.groups.main) do
        if group[key] == nil then
            group[key] = type(value) == "table" and CopyTable(value) or value
        end
    end
end

---@return string[]
local function Rebuild()
    local groups = BR.profile.groups
    local list = {}
    for id, group in pairs(groups) do
        if type(id) == "string" and GroupNumber(id) and type(group) == "table" then
            -- A broken import, or a save from before a layout key existed, lacks keys.
            FillDefaults(group)
            list[#list + 1] = id
        end
    end
    table.sort(list, function(a, b)
        return GroupNumber(a) < GroupNumber(b)
    end)
    table.insert(list, 1, MAIN)

    wipe(categoryGroup)
    wipe(buffGroup)
    wipe(membersOf)
    for _, id in ipairs(list) do
        local members = {}
        local stored = groups[id].members
        for _, member in ipairs(type(stored) == "table" and stored or {}) do
            if type(member) == "table" then
                local key = member.key
                local available = member.kind == "category" and BR.CATEGORIES[key] and BR.IsCategoryAvailable(key)
                if available and not categoryGroup[key] then
                    categoryGroup[key] = id
                    members[#members + 1] = member
                elseif member.kind == "buff" and type(key) == "string" and not buffGroup[key] then
                    buffGroup[key] = id
                    members[#members + 1] = member
                end
            end
        end
        membersOf[id] = members
    end
    local mainMembers = membersOf[MAIN]
    for _, category in ipairs(BR.MAIN_GROUP_ORDER) do
        if not categoryGroup[category] and BR.IsCategoryAvailable(category) then
            categoryGroup[category] = MAIN
            mainMembers[#mainMembers + 1] = { kind = "category", key = category }
        end
    end
    ids = list
    return list
end

local Groups = {
    MAIN = MAIN,
    FillDefaults = FillDefaults,
}

---The group ids in page order: Main, then the other groups by number.
---@return string[]
function Groups.Ids()
    local list = ids
    if not list then
        list = Rebuild()
    end
    return list
end

---The settings of a group. Pass only an id from Groups.Ids: any other id reads nil.
---@param id string
---@return GroupSettings
function Groups.Get(id)
    return BR.profile.groups[id]
end

local POSITION_STEP = 40

---Create an empty group with the layout of another group, placed below it.
---@param fromId string An id from Groups.Ids
---@param name string
---@return string id
function Groups.Create(fromId, name)
    local groups = BR.profile.groups
    local n = 1
    while groups["g" .. n] ~= nil do
        n = n + 1
    end
    local id = "g" .. n
    local group = CopyTable(Groups.Get(fromId))
    group.name = name
    group.members = {}
    group.enabled = true
    group.position.y = group.position.y - POSITION_STEP
    BR.Config.Set("groups." .. id, group)
    return id
end

---The members of a group in display order, with the categories that Main takes by default.
---@param id string
---@return GroupMember[]
function Groups.Members(id)
    Groups.Ids()
    return membersOf[id] or {}
end

---@param category CategoryName
---@return string
function Groups.OfCategory(category)
    Groups.Ids()
    return categoryGroup[category] or MAIN
end

---The group of a buff of its own, or nil when the buff shows with its category.
---@param settingKey string The groupId of the buff, else its key
---@return string?
function Groups.OwnGroup(settingKey)
    Groups.Ids()
    return buffGroup[settingKey]
end

---The group that shows a buff.
---@param settingKey string The groupId of the buff, else its key
---@param category CategoryName
---@return string
function Groups.OfBuff(settingKey, category)
    return Groups.OwnGroup(settingKey) or Groups.OfCategory(category)
end

---@param id string
---@return string
function Groups.Name(id)
    return Groups.Get(id).name or L["Groups.Main"]
end

---Write the member list of a group. The categories that the client lacks stay at the end of the
---stored list, so a profile keeps them for the other client.
---@param id string
---@param members GroupMember[] The members in their new order
---@param changes? table<string, any> Collects the write for one BR.Config.SetMulti in place of a write now
function Groups.SetMembers(id, members, changes)
    local list = {}
    for i, member in ipairs(members) do
        list[i] = member
    end
    local stored = Groups.Get(id).members
    for _, member in ipairs(type(stored) == "table" and stored or {}) do
        if type(member) == "table" and member.kind == "category" and BR.CATEGORIES[member.key] then
            if not BR.IsCategoryAvailable(member.key) then
                list[#list + 1] = member
            end
        end
    end
    local path = "groups." .. id .. ".members"
    if changes then
        changes[path] = list
    else
        BR.Config.Set(path, list)
    end
end

---The members of a group without one member.
---@param id string
---@param kind GroupMemberKind
---@param key string
---@return GroupMember[]
local function MembersWithout(id, kind, key)
    local list = {}
    for _, member in ipairs(Groups.Members(id)) do
        if member.kind ~= kind or member.key ~= key then
            list[#list + 1] = member
        end
    end
    return list
end

---Move a member to the end of a group, with one write of both lists, so the display reparents once.
---@param kind GroupMemberKind
---@param key string
---@param fromId? string nil for a buff that shows with its category
---@param toId? string nil drops the own group of a buff
local function Move(kind, key, fromId, toId)
    if fromId == toId then
        return
    end
    local changes = {}
    if fromId then
        Groups.SetMembers(fromId, MembersWithout(fromId, kind, key), changes)
    end
    if toId then
        local list = MembersWithout(toId, kind, key)
        list[#list + 1] = { kind = kind, key = key }
        Groups.SetMembers(toId, list, changes)
    end
    BR.Config.SetMulti(changes)
end

---@param category CategoryName
---@param toId string
function Groups.MoveCategory(category, toId)
    Move("category", category, Groups.OfCategory(category), toId)
end

---Move a buff into a group. A buff that moves into the group of its category shows with its category.
---@param settingKey string The groupId of the buff, else its key
---@param category CategoryName
---@param toId? string nil shows the buff with its category
function Groups.MoveBuff(settingKey, category, toId)
    if toId == Groups.OfCategory(category) then
        toId = nil
    end
    Move("buff", settingKey, Groups.OwnGroup(settingKey), toId)
end

---Drop the buff member of a deleted buff from every group.
---@param settingKey string
function Groups.RemoveBuff(settingKey)
    for _, id in ipairs(Groups.Ids()) do
        local members = Groups.Get(id).members
        if type(members) == "table" then
            for i = #members, 1, -1 do
                local member = members[i]
                if type(member) == "table" and member.kind == "buff" and member.key == settingKey then
                    table.remove(members, i)
                end
            end
        end
    end
    ids = nil
end

---Anchor a group to a frame, at offset 0, 0 from it.
---@param id string
---@param frameName? string nil places the group on the screen
function Groups.SetAnchor(id, frameName)
    -- Two writes, because BR.Config.SetMulti cannot write nil. The position goes first, so the
    -- LayoutRefresh of the anchor write reads the final offsets.
    BR.Config.Set("groups." .. id .. ".position", { point = "CENTER", x = 0, y = 0 })
    BR.Config.Set("groups." .. id .. ".anchorFrame", frameName)
end

---Move a group on the screen to the default position of Main, and an anchored group to its anchor.
---@param id string
function Groups.ResetPosition(id)
    local x, y = 0, 0
    if Groups.Get(id).anchorFrame == nil then
        local pos = BR.defaults.groups.main.position
        x, y = pos.x, pos.y
    end
    BR.Config.Set("groups." .. id .. ".position", { point = "CENTER", x = x, y = y })
end

BR.CallbackRegistry:RegisterCallback("SettingChanged", function(_, path)
    if path ~= "groups" and not path:match("^groups%.") then
        return
    end
    ids = nil
    local id, key = path:match("^groups%.([^.]+)%.?(.*)$")
    BR.CallbackRegistry:TriggerEvent("GroupsChanged", id, key)
end)
BR.CallbackRegistry:RegisterCallback("ProfileChanged", function()
    ids = nil
    BR.CallbackRegistry:TriggerEvent("GroupsChanged")
end)

---True for a direction that grows the icons along the vertical axis.
---@param direction LayoutDirection
---@return boolean
function Groups.IsVerticalDirection(direction)
    return direction == "UP" or direction == "DOWN"
end

BR.Groups = Groups
