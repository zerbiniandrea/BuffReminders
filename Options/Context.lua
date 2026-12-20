local _, ns = ...
---@class BR
local BR = ns

-- Must load before every Options/Dialogs and Options/Pages file, which fill these tables.
BR.Options = BR.Options or {}
BR.Options.Dialogs = BR.Options.Dialogs or {}
BR.Options.Pages = BR.Options.Pages or {}
BR.Options.BuffSections = {}
BR.Options.BuffRow = {}
BR.Options.PreviewHeader = {}

-- ============================================================================
-- SHARED CONSTANTS
-- ============================================================================

BR.Options.Constants = {
    PANEL_WIDTH = 920,
    PANEL_HEIGHT = 670,
    SIDEBAR_WIDTH = 160,
    SIDEBAR_X = 14,
    CONTENT_TOP_OFFSET = 48, -- y offset of the content top, below the header bar
    PANEL_BOTTOM_MARGIN = 14,
    -- The x inset of page content and the right margin of the panel chrome.
    -- 28 aligns the panel title with the sidebar button labels.
    COL_PADDING = 28,
    SECTION_SPACING = 12,
    ITEM_HEIGHT = 22,
    SCROLLBAR_WIDTH = 24,
    COMPONENT_GAP = 6,
    SECTION_GAP = 8,
    BEFORE_HEADER_GAP = 16, -- between the last item of a section and the next section header
    AFTER_HEADER_GAP = 8, -- between the accent line of a section header and its first row
    DROPDOWN_EXTRA = 8, -- extra clearance after a dropdown, except the last row of a group
    DEPENDENT_INDENT = 16, -- x indent of a control under the checkbox that gates it
    CONTENT_INDENT = 10, -- how far content nests under each section header
    PAGE_TOP_PADDING = -16, -- start y of the top VerticalLayout of a page

    -- A dialog declares its own width. These metrics cover the shared dialog chrome.
    DIALOG_MARGIN = 16,
    DIALOG_TITLE_TOP = -12, -- y offset of the dialog title from TOP
    DIALOG_ICON_SIZE = 18,
    DIALOG_MIN_HEIGHT = 80, -- height of a dialog before its body sizes it
    DIALOG_LEVEL = 200,
    DIALOG_FOOTER_H = 44, -- height of the strip under the body that holds the buttons
    DIALOG_FOOTER_INSET = 12, -- y offset of a footer button from the bottom edge
}

-- ============================================================================
-- LOADOUT SCOPES
-- ============================================================================

-- Content tiers where a loadout rule applies, in dropdown order. A key insert or a match
-- start locks gear and talents, so no scope splits by difficulty. Dungeon covers every
-- difficulty, including M+. Arena and Battleground are separate, because their setups differ.
---@type { value: string, labelKey: string }[]
BR.Options.LoadoutScopes = {
    { value = "openWorld", labelKey = "Content.OpenWorld" },
    { value = "dungeon", labelKey = "Content.Dungeon" },
    { value = "delve", labelKey = "Content.Delve" },
    { value = "raid", labelKey = "Content.Raid" },
    { value = "arena", labelKey = "Content.Arena" },
    { value = "battleground", labelKey = "Content.Battleground" },
}

-- Scope to locale key, for a summary line that names one scope.
---@type table<string, string>
BR.Options.LoadoutScopeLabel = {}
for _, scope in ipairs(BR.Options.LoadoutScopes) do
    BR.Options.LoadoutScopeLabel[scope.value] = scope.labelKey
end

-- ============================================================================
-- SIDEBAR GROUPS / PAGE ORDER
-- ============================================================================
-- A page ID must match the key that the page registers on BR.Options.Pages.
-- Each group answers one user question:
--   Buffs:             WHAT do I track?
--   Look & Behavior:   HOW, WHERE and WHEN does a reminder show?
--   Addon Settings:    WHAT does the addon itself do?
BR.Options.Sidebar = {
    {
        titleKey = "Sidebar.Buffs",
        -- The aura trackers go last, because they show buffs that are present, not missing buffs.
        pages = { "allBuffs", "custom", "loadout", "externals", "combatBuffs" },
    },
    {
        titleKey = "Sidebar.LookBehavior",
        pages = { "general", "groups", "categories", "visibility" },
    },
    {
        titleKey = "Sidebar.AddonSettings",
        pages = { "addon", "profiles" },
    },
}
