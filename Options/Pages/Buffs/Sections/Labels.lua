local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Labels
-- ============================================================================
-- First the text color and opacity that every label of the scope uses, then one row per label that
-- the scope draws, in one fixed order. All categories shows a label only if every category draws it,
-- or all but one. Each control of a row is one cascade unit with a gutter of its own, except the
-- keys that only some categories store, for example the caption content of raid: they draw no dot.
-- The offsets of a label open in the drawer.

local L = BR.L
local Components = BR.Components
local Helpers = BR.Options.Helpers
local TextPositions = BR.TextPositions
local PreviewSamples = BR.PreviewSamples
local OverlayTextOf = BR.OverlayTextOf
local UnitText = Components.UnitText
local floor, max = math.floor, math.max

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP
local DEPENDENT_INDENT = BR.Options.Constants.DEPENDENT_INDENT

local ROW_H = 26
local OFFSET_MAX = 40
local SIZE_MIN = 6
local FONT = "GameFontHighlightSmall"

---@class LabelExtraContext
---@field parent table
---@field layout table
---@field isOn fun(): boolean
---@field reason string
---@field width number
---@field columns ColumnGrid
---@field write fun(key: string, value: any)
---@field category CategoryName

---@alias LabelExtra fun(ctx: LabelExtraContext)

---@class LabelSpec
---@field name string
---@field desc? string
---@field oneAtATime? boolean The label never shows at once with the other labels that set it
---@field sample fun(category?: CategoryName): string? A value that the label shows in the scope, for the row tooltip
---@field sizeMax number
---@field extra? table<CategoryName, LabelExtra> Builds the indented controls under the row in that category

---A sample that no preview icon draws.
---@param sample string
---@return fun(category?: CategoryName): string
local function Sample(sample)
    return function()
        return sample
    end
end

---The buff that the preview icon of the scope shows. In All categories, the first category that
---draws the label.
---@param category? CategoryName
---@param label IconLabel
---@return BuffDef?
local function PreviewBuff(category, label)
    if category then
        return PreviewSamples.Buff(category)
    end
    for _, each in ipairs(BR.AVAILABLE_CATEGORIES) do
        if TextPositions.HasLabel(each, label) then
            return PreviewSamples.Buff(each)
        end
    end
    return nil
end

---The value that the preview icon of the scope draws for a label.
---@param label IconLabel
---@param valueOf fun(def: BuffDef): string?
---@return fun(category?: CategoryName): string?
local function PreviewSample(label, valueOf)
    return function(category)
        local def = PreviewBuff(category, label)
        if def then
            return valueOf(def)
        end
        return nil
    end
end

---@param text string
---@return string
local function OneLine(text)
    return (text:gsub("\n", " "))
end

---@param def BuffDef
---@return string?
local function StatusWordOf(def)
    local text = OverlayTextOf(def)
    return text and OneLine(text)
end

---@param def BuffDef
---@return string
local function CaptionOf(def)
    local pet = PreviewSamples.PetOf(def)
    return pet and pet.label or def.name
end

---@type table<CaptionContent, string>
local CHOICE_NAMES = {
    name = L["Options.CaptionContent.Name"],
    ownBuff = L["Options.CaptionContent.OwnBuff"],
}

-- A fact of a choice that its name does not tell. The toggle of a label that offers the choice states it.
---@type table<CaptionContent, string>
local CHOICE_DESCS = {
    ownBuff = L["Options.CaptionContent.OwnBuff.Desc"],
}

---@type LabelExtra
local function BuildCaptionContent(ctx)
    local category = ctx.category
    local options = {}
    for i, choice in ipairs(TextPositions.CaptionChoices(category) or {}) do
        options[i] = { label = CHOICE_NAMES[choice], value = choice }
    end
    local content = Components.Dropdown(ctx.parent, {
        label = L["Options.Labels.Content"],
        labelWidth = ctx.columns:LabelWidth(DEPENDENT_INDENT),
        width = ctx.columns:FieldWidth(),
        options = options,
        get = function()
            return TextPositions.CaptionContent(category)
        end,
        onChange = function(value)
            ctx.write("captionContent", value)
        end,
        enabled = ctx.isOn,
        disabledReason = ctx.reason,
    })
    ctx.layout:Add(content, nil, COMPONENT_GAP)
end

---@type LabelExtra
local function BuildMissingCountOnly(ctx)
    local isOn = ctx.isOn
    local missingCount = Components.Checkbox(ctx.parent, {
        label = L["Options.ShowMissingCountOnly"],
        get = function()
            return BR.profile.showMissingCountOnly
        end,
        enabled = isOn,
        disabledReason = ctx.reason,
        tooltip = { title = L["Options.ShowMissingCountOnly"], desc = L["Options.ShowMissingCountOnly.Desc"] },
        onChange = function(checked)
            BR.Config.Set("showMissingCountOnly", checked)
            Components.RefreshAll()
        end,
    })
    ctx.layout:Add(missingCount, nil, COMPONENT_GAP)
end

---@type LabelExtra
local function BuildBadgeOnSubIcons(ctx)
    local isOn = ctx.isOn
    local function IsSubIcons()
        return BR.Config.Get("defaults.consumableDisplayMode") == "sub_icons"
    end
    local badgeOnSubIcons = Components.Checkbox(ctx.parent, {
        label = L["Options.ConsumableBadgeOnSubIcons"],
        get = function()
            return BR.profile.defaults.consumableBadgeOnSubIcons
        end,
        enabled = function()
            return isOn() and IsSubIcons()
        end,
        disabledReason = function()
            if not isOn() then
                return ctx.reason
            end
            return L["DisabledReason.DisplayMode"]:format(L["Options.DisplayMode.SubIcons"], L["Options.ItemDisplay"])
        end,
        tooltip = {
            title = L["Options.ConsumableBadgeOnSubIcons"],
            desc = L["Options.ConsumableBadgeOnSubIcons.Desc"],
        },
        onChange = function(checked)
            BR.Config.Set("defaults.consumableBadgeOnSubIcons", checked)
        end,
    })
    ctx.layout:Add(badgeOnSubIcons, nil, COMPONENT_GAP)
end

---@type LabelExtra
local function BuildPetClasses(ctx)
    -- The pet section loads after this file.
    BR.Options.BuffSections.PetCaptionClasses(ctx)
end

---@type table<IconLabel, LabelSpec>
local SPECS = {
    count = {
        name = L["Options.TextPositions.Count"],
        oneAtATime = true,
        sample = PreviewSamples.Count,
        sizeMax = 32,
        extra = { raid = BuildMissingCountOnly },
    },
    timer = {
        name = L["Options.TextPositions.Timer"],
        oneAtATime = true,
        sample = Sample(L["Overlay.MinutesFormat"]:format(12)),
        sizeMax = 32,
    },
    statusWord = {
        name = L["Options.TextPositions.StatusWord"],
        desc = L["Options.TextPositions.StatusWord.Desc"],
        oneAtATime = true,
        sample = PreviewSample("statusWord", StatusWordOf),
        sizeMax = 32,
    },
    caption = {
        name = L["Options.TextPositions.Caption"],
        desc = L["Options.TextPositions.Caption.Desc"],
        sample = PreviewSample("caption", CaptionOf),
        sizeMax = 40,
        extra = { raid = BuildCaptionContent, pet = BuildPetClasses },
    },
    stackCount = {
        name = L["Options.TextPositions.StackCount"],
        desc = L["Options.TextPositions.StackCount.Desc"],
        sample = Sample("3"),
        sizeMax = 40,
    },
    itemDetails = {
        name = L["Options.TextPositions.ItemDetails"],
        desc = L["Options.TextPositions.ItemDetails.Desc"],
        sample = Sample(L["Label.Mastery"]),
        sizeMax = 40,
    },
    badge = {
        name = L["Options.TextPositions.Badge"],
        desc = L["Options.TextPositions.Badge.Desc"],
        sample = Sample(L["Badge.Hearty"]),
        sizeMax = 40,
        extra = { consumable = BuildBadgeOnSubIcons },
    },
}

-- The order of the rows. TextPositions.LABELS holds the stacking order on the icon instead.
---@type IconLabel[]
local ROW_ORDER = { "count", "timer", "statusWord", "caption", "stackCount", "itemDetails", "badge" }

---@type table<TextZone, string>
local ZONE_NAMES = {
    ABOVE_L = L["Options.TextPositions.Zone.AboveLeft"],
    ABOVE_C = L["Options.TextPositions.Zone.Above"],
    ABOVE_R = L["Options.TextPositions.Zone.AboveRight"],
    INSIDE_TL = L["Options.TextPositions.Zone.TopLeft"],
    INSIDE_T = L["Options.TextPositions.Zone.Top"],
    INSIDE_TR = L["Options.TextPositions.Zone.TopRight"],
    INSIDE_L = L["Options.TextPositions.Zone.Left"],
    INSIDE_C = L["Options.TextPositions.Zone.Center"],
    INSIDE_R = L["Options.TextPositions.Zone.Right"],
    INSIDE_BL = L["Options.TextPositions.Zone.BottomLeft"],
    INSIDE_B = L["Options.TextPositions.Zone.Bottom"],
    INSIDE_BR = L["Options.TextPositions.Zone.BottomRight"],
    BELOW_L = L["Options.TextPositions.Zone.BelowLeft"],
    BELOW_C = L["Options.TextPositions.Zone.Below"],
    BELOW_R = L["Options.TextPositions.Zone.BelowRight"],
}

-- The spot menu: the spots on the icon, then the spots above it, then the spots below it.
---@type DropdownEntry[]
local SPOT_OPTIONS = {}
---@type (TextZone|"divider")[]
local SPOT_ORDER = {
    "INSIDE_TL",
    "INSIDE_T",
    "INSIDE_TR",
    "INSIDE_L",
    "INSIDE_C",
    "INSIDE_R",
    "INSIDE_BL",
    "INSIDE_B",
    "INSIDE_BR",
    "divider",
    "ABOVE_L",
    "ABOVE_C",
    "ABOVE_R",
    "divider",
    "BELOW_L",
    "BELOW_C",
    "BELOW_R",
}
for i, entry in ipairs(SPOT_ORDER) do
    if entry == "divider" then
        SPOT_OPTIONS[i] = "divider"
    else
        SPOT_OPTIONS[i] = { label = ZONE_NAMES[entry], value = entry }
    end
end

local SHOWN_UNIT = L["Options.Labels.Unit.Shown"]
local SIZE_UNIT = L["Options.Labels.Unit.Size"]
local SPOT_UNIT = L["Options.Labels.Unit.Spot"]
local OFFSET_UNIT = L["Options.Labels.Unit.Offset"]
local SAMPLE_FORMAT = L["Options.Labels.Sample"]

---@param text string
---@return number
local function TextWidth(text)
    return Components.MeasureSharedLabelWidth({ text }, FONT, 0)
end

---@param zone any
---@return string
local function ZoneName(zone)
    return ZONE_NAMES[TextPositions.KnownZone(zone)]
end

---@class LabelScope : SectionScope
---@field unit fun(keys: string[], name: string, format: CascadeFormat, setting?: string): OverrideState? mark, but nil in a category that does not inherit the first key

---The names of the content choices that the caption dropdown offers.
---@return string[]
local function ContentChoiceNames()
    local names = {}
    for _, choiceName in pairs(CHOICE_NAMES) do
        names[#names + 1] = choiceName
    end
    return names
end

---@return number
local function ChoiceWidth()
    return Components.DropdownWidth(ContentChoiceNames(), 60)
end

---@return number
local function SpotWidth()
    local zoneNames = {}
    for _, zoneName in pairs(ZONE_NAMES) do
        zoneNames[#zoneNames + 1] = zoneName
    end
    return Components.DropdownWidth(zoneNames, 90)
end

---@param label IconLabel
---@param pattern string A unit name pattern of the locale, with the name of the label as its argument
---@return string
local function UnitName(label, pattern)
    return pattern:format(SPECS[label].name)
end

---The link that opens the X and Y offsets of a label in the drawer. In a category, the reset clears
---the own offset, so the label follows All categories again.
---@param scope LabelScope
---@param parent table
---@param label IconLabel
---@param gate OffsetLinkGate
---@return TextLink
local function OffsetLink(scope, parent, label, gate)
    local keys = TextPositions.KEYS[label]
    local name = SPECS[label].name
    local unit = scope.unit({ keys.x, keys.y }, UnitName(label, OFFSET_UNIT), Helpers.OffsetFormat(keys), name)
    local canReset
    if unit then
        canReset = unit.isOwn
    end
    return Helpers.OffsetLink(parent, {
        title = name,
        keys = keys,
        max = OFFSET_MAX,
        read = scope.read,
        write = scope.write,
        unit = unit,
        canReset = canReset,
        reset = function()
            if unit then
                unit.reset()
                Components.RefreshAll()
            else
                scope.write(keys.x, 0)
                scope.write(keys.y, 0)
            end
        end,
    }, gate)
end

---The row of one label: its toggle, the size, the spot, and the link that opens the offsets. Under it,
---the extra controls of the category. While the label is off, every control but the toggle is disabled.
---@param scope LabelScope
---@param parent table
---@param layout table
---@param label IconLabel
---@param columns ColumnGrid
---@param lacking? CategoryName In All categories, the one category that does not draw the label
local function BuildRow(scope, parent, layout, label, columns, lacking)
    local category, read, write = scope.category, scope.read, scope.write
    local keys = TextPositions.KEYS[label]
    local spec = SPECS[label]
    local choices = label == "caption" and TextPositions.CaptionChoices(category) or nil
    local function IsOn()
        return read(keys.show) == true
    end
    local reason = L["DisabledReason.TurnOnLabel"]:format(spec.name)
    local lines = {}
    if spec.desc then
        lines[#lines + 1] = spec.desc
    end
    if spec.oneAtATime then
        lines[#lines + 1] = L["Options.Labels.OneAtATime"]
    end
    for _, choice in ipairs(choices or {}) do
        lines[#lines + 1] = CHOICE_DESCS[choice]
    end
    if lacking then
        lines[#lines + 1] = L["Options.Labels.NotIn"]:format(Helpers.ScopeLabel(lacking))
    end

    -- The sample follows the preview, for example the count of raid, so the tooltip reads it on hover.
    local function TooltipDesc()
        local sample = spec.sample(category)
        local parts = {}
        if sample then
            parts[1] = BR.ColorCode(BR.Theme.note) .. SAMPLE_FORMAT:format(sample) .. "|r"
        end
        for _, line in ipairs(lines) do
            parts[#parts + 1] = line
        end
        if #parts > 0 then
            return table.concat(parts, "\n")
        end
        return nil
    end

    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(columns:Room(0), ROW_H)

    local check = Components.Checkbox(row, {
        label = spec.name,
        holderWidth = Components.CHECKBOX_LABEL_X + TextWidth(spec.name),
        tooltip = { title = spec.name, desc = TooltipDesc },
        get = IsOn,
        onChange = function(checked)
            write(keys.show, checked)
        end,
        override = scope.unit({ keys.show }, UnitName(label, SHOWN_UNIT), Helpers.ToggleFormat(keys.show), spec.name),
    })
    check:SetPoint("LEFT", row, "LEFT", 0, 0)

    local size = Components.NumberField(row, {
        label = "",
        labelWidth = 0,
        min = SIZE_MIN,
        max = spec.sizeMax,
        unit = "px",
        get = function()
            return read(keys.size)
        end,
        onChange = function(value)
            write(keys.size, value)
        end,
        enabled = IsOn,
        disabledReason = reason,
        override = scope.unit({ keys.size }, UnitName(label, SIZE_UNIT), function(get)
            return UnitText(get(keys.size), "px")
        end, spec.name),
    })
    size:SetPoint("LEFT", row, "LEFT", columns:X(1), 0)

    local spot = Components.Dropdown(row, {
        label = "",
        labelWidth = 0,
        width = SpotWidth(),
        options = SPOT_OPTIONS,
        get = function()
            return TextPositions.KnownZone(read(keys.zone))
        end,
        onChange = function(zone)
            write(keys.zone, zone)
        end,
        enabled = IsOn,
        disabledReason = reason,
        override = scope.unit({ keys.zone }, UnitName(label, SPOT_UNIT), function(get)
            return ZoneName(get(keys.zone))
        end, spec.name),
    })
    spot:SetPoint("LEFT", row, "LEFT", columns:X(2), 0)

    local link = OffsetLink(scope, row, label, { enabled = IsOn, disabledReason = reason })
    link:SetPoint("LEFT", row, "LEFT", columns:X(3), 0)

    layout:Add(row, ROW_H, COMPONENT_GAP)

    local extra = category and spec.extra and spec.extra[category]
    if not category or not extra then
        return
    end
    local x = layout:GetX()
    layout:SetX(x + DEPENDENT_INDENT)
    extra({
        parent = parent,
        layout = layout,
        isOn = IsOn,
        reason = reason,
        width = columns:Room(0) - DEPENDENT_INDENT,
        columns = columns,
        write = write,
        category = category,
    })
    layout:SetX(x)
end

---The row with the text color and the text opacity, which every label of the scope uses.
---@param scope LabelScope
---@param parent table
---@param layout table
---@param columns ColumnGrid
local function BuildSharedRow(scope, parent, layout, columns)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(columns:Room(0), ROW_H)

    local colorName, opacityName = L["Appearance.TextColor"], L["Appearance.TextOpacity"]
    local swatch = Components.ColorSwatch(row, {
        label = colorName,
        labelWidth = columns:LabelWidth(),
        get = function()
            local color = scope.read("textColor")
            return color[1], color[2], color[3]
        end,
        onChange = function(r, g, b)
            scope.write("textColor", { r, g, b })
        end,
        override = scope.unit({ "textColor" }, colorName, function(get)
            return Components.FormatColor(get("textColor"))
        end),
    })
    swatch:SetPoint("LEFT", row, "LEFT", 0, 0)

    ---@param alpha number
    ---@return number
    local function Percent(alpha)
        return floor(alpha * 100 + 0.5)
    end
    local opacity = Components.Slider(row, {
        label = opacityName,
        labelWidth = columns:Line2LabelWidth(),
        width = columns:Room(2),
        sliderWidth = Components.GRID_SLIDER_W,
        min = 0,
        max = 100,
        unit = "%",
        get = function()
            return Percent(scope.read("textAlpha"))
        end,
        onChange = function(value)
            scope.write("textAlpha", value / 100)
        end,
        override = scope.unit({ "textAlpha" }, opacityName, function(get)
            return UnitText(Percent(get("textAlpha")), "%")
        end),
    })
    opacity:SetPoint("LEFT", row, "LEFT", columns:X(2), 0)
    layout:Add(row, ROW_H, COMPONENT_GAP)
end

---The track demands of the rows. They fit every label, so the lines stay when the scope changes.
---@return ColumnTracks
local function Columns()
    local names = {}
    local sizeWidth = 0
    for _, spec in pairs(SPECS) do
        names[#names + 1] = spec.name
        sizeWidth =
            max(sizeWidth, Components.NumberFieldWidth(0, { UnitText(SIZE_MIN, "px"), UnitText(spec.sizeMax, "px") }))
    end
    return {
        name = max(
            TextWidth(L["Appearance.TextColor"]),
            Components.CHECKBOX_LABEL_X + Components.MeasureSharedLabelWidth(names, FONT, 0),
            DEPENDENT_INDENT + TextWidth(L["Options.Labels.Content"])
        ),
        mid1 = sizeWidth,
        mid2 = Components.DropdownHolderWidth(0, SpotWidth()),
        tail = Helpers.OffsetLinkWidth(OFFSET_MAX),
        field = ChoiceWidth(),
        name2 = TextWidth(L["Appearance.TextOpacity"]),
    }
end

---@param ctx table
---@param layout table
local function Build(ctx, layout)
    local category = ctx.category ---@type CategoryName?
    local parent = ctx.content

    local scope = Helpers.SectionScope(category) --[[@as LabelScope]]
    scope.unit = function(keys, name, format, setting)
        if not category or Helpers.InheritingScopeOf(category).inherits(keys[1]) then
            return scope.mark(keys, name, { format = format }, setting)
        end
    end

    Helpers.LayoutSectionHeader(layout, parent, L["Options.Labels"])
    local columns = ctx.columns
    BuildSharedRow(scope, parent, layout, columns)
    for _, label in ipairs(ROW_ORDER) do
        if TextPositions.HasLabel(category, label) then
            local lacking
            if not category then
                _, lacking = Helpers.InEveryCategory(function(each)
                    return TextPositions.HasLabel(each, label)
                end)
            end
            BuildRow(scope, parent, layout, label, columns, lacking)
        end
    end
end

BR.Options.BuffSections.Labels = Build
BR.Options.BuffSections.LabelsColumns = Columns
