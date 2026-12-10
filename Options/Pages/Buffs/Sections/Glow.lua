local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Glow
-- ============================================================================
-- One row per glow kind, in category and in All categories. The enable key and the style keys of a
-- kind form one cascade unit, which the row and the drawer edit together.

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers
local GlowDrawer = BR.Options.Dialogs.GlowDrawer

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

local ROW_H = 26

---@class GlowScope : SectionScope
---@field prefix GlowKeyPrefix
---@field name string The name of the row, which titles the drawer
---@field stored fun(key: string): boolean True while the scope stores a value of the key
---@field override? OverrideState The mark of the glow unit. Absent in All categories

---@param kind GlowKind
---@return GlowKeyPrefix
local function GlowPrefix(kind)
    return kind == "missing" and "missingGlow" or "glow"
end

---@param kind GlowKind
---@return string
local function GlowEnableKey(kind)
    return kind == "missing" and "showMissingGlow" or "showExpirationGlow"
end

---@param kind GlowKind
---@return string[]
local function GlowUnitKeys(kind)
    local keys = { GlowEnableKey(kind) }
    for _, key in ipairs(BR.Glow.GetStyleKeys(GlowPrefix(kind))) do
        keys[#keys + 1] = key
    end
    return keys
end

---The value of a glow unit: Off, or the type and the color that the row shows.
---@param kind GlowKind
---@return CascadeFormat
local function GlowFormat(kind)
    local prefix = GlowPrefix(kind)
    local enableKey = GlowEnableKey(kind)
    local styleKeys = { prefix .. "Type", prefix .. "Color", prefix .. "ProcUseCustomColor" }
    local function style(read)
        local typeIndex, color = BR.Glow.ResolveLook(read, prefix)
        local name = BR.Glow.Types[typeIndex].name
        return color and name .. " " .. Components.FormatColor(color) or name
    end
    return function(read, own)
        local on = read(enableKey)
        if not own then
            return on and style(read) or L["Options.Off"]
        end
        local parts = {}
        if own(enableKey) then
            parts[#parts + 1] = on and L["Options.On"] or L["Options.Off"]
        end
        for _, key in ipairs(styleKeys) do
            if own(key) then
                parts[#parts + 1] = style(read)
                break
            end
        end
        return Helpers.JoinParts(parts)
    end
end

---@return DropdownOption[]
local function GlowTypeOptions()
    local options = {}
    for i, glowType in ipairs(BR.Glow.Types) do
        options[i] = { label = glowType.name, value = i }
    end
    return options
end

---@return number
local function GlowTypeWidth()
    local names = {}
    for i, glowType in ipairs(BR.Glow.Types) do
        names[i] = glowType.name
    end
    return Components.DropdownWidth(names, 60)
end

---@return number
local function ColorLabelWidth()
    return Components.MeasureSharedLabelWidth({ L["Options.GlowColor"] }, "GameFontHighlightSmall", 0)
end

---The track demands of the glow rows of every scope.
---@return ColumnTracks
local function GlowColumns()
    local names = { L["Options.ExpiringGlow"], L["Options.MissingGlow"], L["Options.GlowMissingPets"] }
    return {
        name = Components.CHECKBOX_LABEL_X + Components.MeasureSharedLabelWidth(names, "GameFontHighlightSmall", 0),
        mid1 = Components.DropdownHolderWidth(0, GlowTypeWidth()),
        mid2 = Components.ColorSwatchWidth(ColorLabelWidth(), true),
        tail = Components.TextLinkWidth(L["Options.Customize"]),
    }
end

---@param category? CategoryName nil is All categories
---@param kind GlowKind
---@param name string
---@return GlowScope
local function NewGlowScope(category, kind, name)
    local scope = Helpers.SectionScope(category) --[[@as GlowScope]]
    scope.prefix = GlowPrefix(kind)
    scope.name = name
    scope.override = scope.mark(GlowUnitKeys(kind), name, { format = GlowFormat(kind), listOwn = true })
    scope.stored = function(key)
        local settings = scope.settings()
        return settings ~= nil and settings[key] ~= nil
    end
    return scope
end

---One glow row, added to the layout. While the kind is off, every control but the checkbox is
---disabled.
---@param ctx table The section context. ctx.category nil is All categories
---@param layout table
---@param kind GlowKind
---@param name string
local function LayoutGlowRow(ctx, layout, kind, name)
    local columns = ctx.columns
    local scope = NewGlowScope(ctx.category, kind, name)
    local read, prefix = scope.read, scope.prefix
    local enableKey = GlowEnableKey(kind)

    local offReason = L["DisabledReason.TurnOnLabel"]:format(name)
    local function IsOn()
        return read(enableKey) == true
    end

    local row = CreateFrame("Frame", nil, ctx.content)
    row:SetSize(columns:Room(0), ROW_H)

    local check = Components.Checkbox(row, {
        label = name,
        holderWidth = Components.CHECKBOX_LABEL_X
            + Components.MeasureSharedLabelWidth({ name }, "GameFontHighlightSmall", 0),
        get = IsOn,
        onChange = function(checked)
            scope.write(enableKey, checked)
        end,
        override = scope.override,
    })
    check:SetPoint("LEFT", row, "LEFT", 0, 0)

    local swatch = Components.ColorSwatch(row, {
        label = L["Options.GlowColor"],
        labelWidth = ColorLabelWidth(),
        hasOpacity = true,
        get = function()
            local color = read(prefix .. "Color") or BR.Glow.DEFAULT_COLOR
            return color[1], color[2], color[3], color[4] or 1
        end,
        onChange = function(r, g, b, a)
            scope.write(prefix .. "Color", { r, g, b, a or 1 })
        end,
        enabled = function()
            return IsOn() and not select(3, BR.Glow.ResolveLook(read, prefix))
        end,
        disabledReason = function()
            if IsOn() then
                return L["DisabledReason.GlowProcArt"]:format(L["Options.UseCustomColor"], L["Options.Customize"])
            end
            return offReason
        end,
    })
    swatch:SetPoint("LEFT", row, "LEFT", columns:X(2), 0)

    local glowType = Components.Dropdown(row, {
        label = "",
        labelWidth = 0,
        width = GlowTypeWidth(),
        options = GlowTypeOptions(),
        get = function()
            return (BR.Glow.ResolveLook(read, prefix))
        end,
        onChange = function(value)
            scope.write(prefix .. "Type", value)
        end,
        enabled = IsOn,
        disabledReason = offReason,
    })
    glowType:SetPoint("LEFT", row, "LEFT", columns:X(1), 0)

    local link = Components.TextLink(row, {
        text = function()
            return L["Options.Customize"]
        end,
        isSet = function()
            return GlowDrawer.Tuned(scope) ~= nil
        end,
        onClick = function(anchor)
            GlowDrawer.Show(scope, anchor)
        end,
        enabled = IsOn,
        disabledReason = offReason,
        tooltip = {
            title = L["Options.Customize"],
            desc = function()
                return GlowDrawer.Tuned(scope)
            end,
        },
    })
    link:SetPoint("LEFT", row, "LEFT", columns:X(3), 0)

    layout:Add(row, ROW_H, COMPONENT_GAP)
end

---The Glow section of a category, and of All categories for ctx.category nil.
local function BuildGlow(ctx, layout)
    local category = ctx.category ---@type CategoryName?
    Helpers.LayoutSectionHeader(layout, ctx.content, L["Options.Glow"], {
        warningTooltip = {
            title = L["Options.Glow"],
            desc = L["Options.GlowReminderIcons.CpuWarning"],
        },
    })
    if not category or Helpers.HasExpiration(category) then
        LayoutGlowRow(ctx, layout, "expiring", L["Options.ExpiringGlow"])
        LayoutGlowRow(ctx, layout, "missing", L["Options.MissingGlow"])
    else
        local name = category == "pet" and L["Options.GlowMissingPets"] or L["Options.MissingGlow"]
        LayoutGlowRow(ctx, layout, "missing", name)
    end
end

BR.Options.BuffSections.Glow = BuildGlow
BR.Options.BuffSections.GlowColumns = GlowColumns
