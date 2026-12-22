local _, ns = ...
---@class BR
local BR = ns

local L = BR.L

---@class IconStyleChoice
---@field options DropdownOption[]
---@field get fun(): IconStyle
---@field onChange fun(value: IconStyle)
---@field enabled fun(): boolean
---@field disabledReason fun(): string
---@field borderBlocked fun(): boolean True while the style draws its own frame in place of the border
---@field borderBlockedReason fun(): string

---The icon style choice: its options and its gate, the same on every page that offers it.
---@type IconStyleChoice
local IconStyleChoice = {
    options = {
        { label = L["Options.IconStyle.Modern"], value = "modern" },
        { label = L["Options.IconStyle.Blizzard"], value = "blizzard" },
    },
    get = function()
        return BR.profile.defaults.iconStyle
    end,
    -- The style gates other controls, for example the border of Custom Appearance.
    onChange = function(value)
        BR.Config.Set("defaults.iconStyle", value)
        BR.Components.RefreshAll()
    end,
    enabled = function()
        return BR.Display.IconStyleLock() == nil
    end,
    disabledReason = function()
        if BR.Display.IconStyleLock() == "noArt" then
            return L["DisabledReason.IconStyleNoArt"]
        end
        return L["DisabledReason.IconStyleMasque"]
    end,
    borderBlocked = BR.IconStyle.UsesBlizzardArt,
    borderBlockedReason = function()
        return L["DisabledReason.IconStyleFrame"]:format(L["Options.IconStyle.Modern"])
    end,
}

BR.Options.IconStyleChoice = IconStyleChoice
