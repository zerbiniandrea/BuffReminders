local _, ns = ...
---@class BR
local BR = ns

-- The choices of where a category or a buff shows: its group, its category, or a new group.

local L = BR.L
local Components = BR.Components

---@class OptionsGroupChoices
local GroupChoices = {}

local CHOICE_CATEGORY = "category"
local CHOICE_NEW = "new"

---A group id, "category" for a buff that shows with its category, or "new" for a new group.
---@alias GroupChoiceValue string|"category"|"new"

---@class GroupChoice : ContextMenuButton
---@field value GroupChoiceValue
---@field name string The label without the " (here)" suffix

---@class GroupSubject.Category
---@field kind "category"
---@field category CategoryName

---@class GroupSubject.Buff
---@field kind "buff"
---@field entry BuffIndexEntry

---What a group choice moves. A check of `kind` narrows the variant.
---@alias GroupSubject GroupSubject.Category|GroupSubject.Buff

---Move a subject to the group of a choice. "New group" creates a group named after the subject, with the
---layout of the group that it leaves.
---@param subject GroupSubject
---@param value GroupChoiceValue
local function ChooseGroup(subject, value)
    local Groups = BR.Groups
    if subject.kind == "category" then
        local category = subject.category
        local toId = value
        if value == CHOICE_NEW then
            toId = Groups.Create(Groups.OfCategory(category), BR.CATEGORIES[category].label)
        end
        Groups.MoveCategory(category, toId)
    else
        local entry = subject.entry
        local key = entry.settingKey
        local toId = value ---@type string?
        if value == CHOICE_NEW then
            toId = Groups.Create(Groups.OfBuff(key, entry.category), entry.name)
        elseif value == CHOICE_CATEGORY then
            toId = nil
        end
        Groups.MoveBuff(key, entry.category, toId)
    end
    Components.RefreshAll()
end

---The tooltip line that names the group of the category of a buff.
---@param buff BuffIndexEntry
---@return string
function GroupChoices.CategoryShowsIn(buff)
    local Groups = BR.Groups
    return L["Groups.CategoryShowsIn"]:format(Groups.Name(Groups.OfCategory(buff.category)))
end

---Every choice of where a subject shows: the groups in page order, a divider, then "New group". A buff
---gets "With its category" first. Each choice moves the subject on click.
---@param subject GroupSubject
---@return (GroupChoice|"divider")[] choices
---@return GroupChoiceValue current
function GroupChoices.Of(subject)
    local Groups = BR.Groups
    local choices = {}
    local current ---@type GroupChoiceValue
    if subject.kind == "category" then
        current = Groups.OfCategory(subject.category)
    else
        local entry = subject.entry
        current = Groups.OwnGroup(entry.settingKey) or CHOICE_CATEGORY
        local label = L["Groups.WithCategory"]:format(Groups.Name(Groups.OfCategory(entry.category)))
        local here = current == CHOICE_CATEGORY
        choices[1] = {
            label = here and L["Groups.Here"]:format(label) or label,
            name = label,
            value = CHOICE_CATEGORY,
            disabled = here,
            onClick = function()
                ChooseGroup(subject, CHOICE_CATEGORY)
            end,
        }
        choices[2] = "divider"
    end
    for _, id in ipairs(Groups.Ids()) do
        local name = Groups.Name(id)
        if not Groups.Get(id).enabled then
            name = L["Groups.Off"]:format(name)
        end
        choices[#choices + 1] = {
            label = id == current and L["Groups.Here"]:format(name) or name,
            name = name,
            value = id,
            disabled = id == current,
            onClick = function()
                ChooseGroup(subject, id)
            end,
        }
    end
    choices[#choices + 1] = "divider"
    choices[#choices + 1] = {
        label = L["Groups.NewGroupEntry"],
        name = L["Groups.NewGroupEntry"],
        value = CHOICE_NEW,
        onClick = function()
            ChooseGroup(subject, CHOICE_NEW)
        end,
    }
    return choices, current
end

---@class GroupDropdownConfig
---@field label string
---@field labelWidth number
---@field width number
---@field tooltip? TooltipText

---A dropdown of the group choices of a subject. Its check marks the current choice, so the entries
---leave out the " (here)" suffix.
---@param parent table
---@param subject GroupSubject
---@param config GroupDropdownConfig
---@return LabeledDropdownHolder
function GroupChoices.Dropdown(parent, subject, config)
    local choices ---@type (GroupChoice|"divider")[]
    local current ---@type GroupChoiceValue
    ---@return DropdownEntry[]
    local function options()
        choices, current = GroupChoices.Of(subject)
        local list = {}
        for i, choice in ipairs(choices) do
            list[i] = choice == "divider" and choice or { label = choice.name, value = choice.value }
        end
        return list
    end
    local holder = Components.Dropdown(parent, {
        label = config.label,
        labelWidth = config.labelWidth,
        width = config.width,
        tooltip = config.tooltip,
        options = options(),
        get = function()
            return current
        end,
        onChange = function(value)
            if value == current then
                return
            end
            for _, choice in ipairs(choices) do
                if choice ~= "divider" and choice.value == value then
                    choice.onClick()
                    return
                end
            end
        end,
    })
    local refresh = holder.Refresh
    function holder:Refresh()
        self.dropdown:SetOptions(options())
        refresh(self)
    end
    return holder
end

BR.Options.GroupChoices = GroupChoices
