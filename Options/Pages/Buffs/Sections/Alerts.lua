local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Alerts (glow and bounce)
-- ============================================================================
-- A glow row and a bounce row under a header per alert kind, in category and in All categories. The
-- enable key and the style keys of a glow form one cascade unit, which the row and the drawer edit together.

local L = BR.L
local Components = BR.Components
local SectionLayout = BR.Options.SectionLayout
local Cascade = BR.Options.Cascade
local GlowDrawer = BR.Options.Dialogs.GlowDrawer

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

local ROW_H = 26

---@class GlowScope : SectionScope
---@field prefix GlowKeyPrefix
---@field name string The full unit name, which titles the drawer
---@field stored fun(key: string): boolean True while the scope stores a value of the key
---@field override? OverrideState The mark of the glow unit. Absent in All categories

---@param kind AlertKind
---@return GlowKeyPrefix
local function GlowPrefix(kind)
    return kind == "missing" and "missingGlow" or "glow"
end

---@param kind AlertKind
---@return string
local function GlowEnableKey(kind)
    return kind == "missing" and "showMissingGlow" or "showExpirationGlow"
end

---@param kind AlertKind
---@return string
local function BounceEnableKey(kind)
    return kind == "missing" and "showMissingBounce" or "showExpirationBounce"
end

---@param kind AlertKind
---@return string[]
local function GlowUnitKeys(kind)
    local keys = { GlowEnableKey(kind) }
    for _, key in ipairs(BR.Glow.GetStyleKeys(GlowPrefix(kind))) do
        keys[#keys + 1] = key
    end
    return keys
end

---The value of a glow unit: Off, or the type and the color that the row shows.
---@param kind AlertKind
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
            return on and style(read) or L["Common.Off"]
        end
        local parts = {}
        if own(enableKey) then
            parts[#parts + 1] = on and L["Common.On"] or L["Common.Off"]
        end
        for _, key in ipairs(styleKeys) do
            if own(key) then
                parts[#parts + 1] = style(read)
                break
            end
        end
        return Cascade.JoinParts(parts)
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

---The track demands of the glow and bounce rows of every scope.
---@return ColumnTracks
local function AlertColumns()
    local names = { L["Options.Glow"], L["Options.Bounce"] }
    return {
        name = Components.CHECKBOX_LABEL_X + Components.MeasureSharedLabelWidth(names, "GameFontHighlightSmall", 0),
        mid1 = Components.DropdownHolderWidth(0, GlowTypeWidth()),
        mid2 = Components.ColorSwatchWidth(ColorLabelWidth(), true),
        tail = Components.TextLinkWidth(L["Options.Customize"]),
    }
end

---@param category? CategoryName nil is All categories
---@param kind AlertKind
---@param name string
---@return GlowScope
local function NewGlowScope(category, kind, name)
    local scope = Cascade.SectionScope(category) --[[@as GlowScope]]
    scope.prefix = GlowPrefix(kind)
    scope.name = name
    scope.override = scope.mark(GlowUnitKeys(kind), name, { format = GlowFormat(kind), listOwn = true })
    scope.stored = function(key)
        local settings = scope.settings()
        return settings ~= nil and settings[key] ~= nil
    end
    return scope
end

---Whether a row tooltip notes that the expiring alerts also fire on a low stock of consumable charges.
---Consumables says so in its header.
---@param category? CategoryName nil is All categories
---@param kind AlertKind
---@return boolean
local function NotesLowStock(category, kind)
    return kind == BR.LOW_STOCK_ALERT and category == nil and BR.CHARGED_CONSUMABLE ~= nil
end

---One glow row, added to the layout. While the kind is off, every control but the checkbox is
---disabled.
---@param ctx table The section context. ctx.category nil is All categories
---@param layout table
---@param kind AlertKind
---@param name string The unit name, which the marks and the drawer print out of the row
---@param label string The visible name of the row
local function LayoutGlowRow(ctx, layout, kind, name, label)
    local columns = ctx.columns
    local scope = NewGlowScope(ctx.category, kind, name)
    local read, prefix = scope.read, scope.prefix
    local enableKey = GlowEnableKey(kind)

    local offReason = L["DisabledReason.TurnOnLabel"]:format(label)
    local desc = L["Options.GlowReminderIcons.CpuWarning"]
    if NotesLowStock(ctx.category, kind) then
        desc = desc .. "\n\n" .. L["Options.Alerts.LowStock.Desc"]
    end
    local function IsOn()
        return read(enableKey) == true
    end

    local row = CreateFrame("Frame", nil, ctx.content)
    row:SetSize(columns:Room(0), ROW_H)

    local check = Components.Checkbox(row, {
        label = label,
        holderWidth = Components.CHECKBOX_LABEL_X
            + Components.MeasureSharedLabelWidth({ label }, "GameFontHighlightSmall", 0),
        tooltip = { title = label, desc = desc },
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

---One bounce row, added to the layout.
---@param ctx table The section context. ctx.category nil is All categories
---@param layout table
---@param kind AlertKind
---@param name string The unit name, which the marks print out of the row
---@param label string The visible name of the row
local function LayoutBounceRow(ctx, layout, kind, name, label)
    local scope = Cascade.SectionScope(ctx.category)
    local key = BounceEnableKey(kind)
    local tooltip
    if NotesLowStock(ctx.category, kind) then
        tooltip = { title = label, desc = L["Options.Alerts.LowStock.Desc"] }
    end
    local check = Components.Checkbox(ctx.content, {
        label = label,
        tooltip = tooltip,
        override = scope.markToggle(key, name),
        get = function()
            return scope.read(key) == true
        end,
        onChange = function(checked)
            scope.write(key, checked)
        end,
    })
    layout:Add(check, nil, COMPONENT_GAP)
end

---The Alerts section of a category, and of All categories for ctx.category nil.
local function BuildAlerts(ctx, layout)
    local category = ctx.category ---@type CategoryName?
    local glow, bounce = L["Options.Glow"], L["Options.Bounce"]
    local pet = category == "pet"
    local missingGlow = pet and L["Options.GlowMissingPets"] or L["Options.MissingGlow"]
    local missingBounce = pet and L["Options.BounceMissingPets"] or L["Options.MissingBounce"]
    SectionLayout.Header(layout, ctx.content, L["Options.Alerts"])
    SectionLayout.SubsectionHeader(layout, ctx.content, L["Options.Alerts.WhenMissing"])
    LayoutGlowRow(ctx, layout, "missing", missingGlow, glow)
    LayoutBounceRow(ctx, layout, "missing", missingBounce, bounce)
    if not category or BR.PreviewSamples.ExpiringBuff(category) ~= nil then
        local header = L["Options.Alerts.WhenExpiring"]
        if category == "consumable" and BR.CHARGED_CONSUMABLE then
            header = L["Options.Alerts.WhenExpiringOrRunningLow"]
        end
        SectionLayout.SubsectionHeader(layout, ctx.content, header)
        LayoutGlowRow(ctx, layout, "expiring", L["Options.ExpiringGlow"], glow)
        LayoutBounceRow(ctx, layout, "expiring", L["Options.ExpiringBounce"], bounce)
    end
end

BR.Options.BuffSections.Alerts = BuildAlerts
BR.Options.BuffSections.AlertColumns = AlertColumns
