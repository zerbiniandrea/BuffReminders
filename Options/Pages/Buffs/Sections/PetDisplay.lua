local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- BUFF PAGE SECTION: Pet Display (pet category only)
-- ============================================================================
-- The display mode. The file also exports the pet class row of the Caption row in the Labels
-- section.

local L = BR.L
local Components = BR.Components

local SectionLayout = BR.Options.SectionLayout
local SubIcons = BR.Options.SubIcons

local COMPONENT_GAP = BR.Options.Constants.COMPONENT_GAP

---@param ctx SectionContext
---@param layout VerticalLayout
local function Build(ctx, layout)
    local parent = ctx.content

    SectionLayout.Header(layout, parent, L["Options.PetDisplay"] or L["Tab.DisplayBehavior"])
    layout:Space(COMPONENT_GAP)

    SubIcons.LayoutIconDisplayModeRow(layout, parent, {
        setting = "defaults.petDisplayMode",
        category = "pet",
        columns = ctx.columns,
        descs = {
            icon_only = L["Options.PetDisplay.IconOnlyDesc"],
            sub_icons = L["Options.PetDisplay.SubIconsDesc"],
            expanded = L["Options.PetDisplay.ExpandedDesc"],
        },
    })
end

---The pet class checkboxes under the Caption row of the Labels section. They wrap to a second line
---when one line is too narrow.
---@type LabelExtra
local function BuildCaptionClasses(ctx)
    local parent, isOn, reason = ctx.parent, ctx.isOn, ctx.reason
    -- One checkbox per pet class, in the class color.
    local PET_CLASSES = {
        { key = "HUNTER", label = L["Class.Hunter"] },
        { key = "WARLOCK", label = L["Class.Warlock"] },
        { key = "DEATHKNIGHT", label = L["Class.DeathKnight"] },
        { key = "MAGE", label = L["Class.Mage"] },
    }

    local CLASS_LINE_H = 22
    local classRow = CreateFrame("Frame", nil, parent)
    classRow:SetSize(ctx.width, CLASS_LINE_H)
    local labelWidth = Components.MeasureSharedLabelWidth({ L["Options.CaptionClasses"] }, "GameFontHighlightSmall", 0)
    local classLabel = classRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    classLabel:SetPoint("LEFT", classRow, "TOPLEFT", 0, -CLASS_LINE_H / 2)
    classLabel:SetWidth(labelWidth)
    classLabel:SetJustifyH("LEFT")
    classLabel:SetText(L["Options.CaptionClasses"])

    local function isClassShown(key)
        local vis = BR.profile.defaults.petLabelClasses
        return not vis or vis[key] ~= false
    end

    local previous
    local x, y = labelWidth + 5, 0
    for _, class in ipairs(PET_CLASSES) do
        local color = BR.Classes.Color(class.key)
        local text = color and color:WrapTextInColorCode(class.label) or class.label
        local holder = Components.Checkbox(classRow, {
            label = text,
            holderWidth = Components.MeasureSharedLabelWidth({ class.label }, "GameFontHighlightSmall", 0) + 30,
            enabled = isOn,
            disabledReason = reason,
            get = function()
                return isClassShown(class.key)
            end,
            onChange = function(checked)
                BR.Config.Set("defaults.petLabelClasses." .. class.key, checked)
            end,
        })
        if previous and x + holder:GetWidth() > classRow:GetWidth() then
            x, y = labelWidth + 5, y - CLASS_LINE_H
        end
        holder:SetPoint("TOPLEFT", classRow, "TOPLEFT", x, y - 1)
        x = x + holder:GetWidth() + 10
        previous = holder
    end
    local rowHeight = CLASS_LINE_H - y
    classRow:SetHeight(rowHeight)

    function classRow:Refresh()
        BR.SetThemeTextColor(classLabel, isOn() and BR.Theme.text or BR.Theme.textDisabled)
    end
    classRow:Refresh()
    table.insert(BR.RefreshableComponents, classRow)

    ctx.layout:Add(classRow, rowHeight, COMPONENT_GAP)
end

BR.Options.BuffSections.PetDisplay = Build
BR.Options.BuffSections.PetDisplayColumns = SubIcons.IconDisplayModeColumns
BR.Options.BuffSections.PetCaptionClasses = BuildCaptionClasses
