---@class BR
local BR = select(2, ...)

local L = BR.L

-- ============================================================================
-- Versioned SavedVariables migrations. They run on raw profile tables before
-- AceDB:New, so a key with a default reads nil and a nested table can be absent.
--
-- The runner runs each migration in (profile.dbVersion, DB_VERSION] in order,
-- then stamps DB_VERSION. A profile below MIN_DB_VERSION resets to a new profile.
-- Add a migration as a new numbered entry at the end and increase DB_VERSION.
-- Never renumber an entry. To raise the floor, set MIN_DB_VERSION and delete
-- the migrations at or below it.
-- ============================================================================

BR.Migrations = {}

BR.Migrations.DB_VERSION = 107
BR.Migrations.MIN_DB_VERSION = 48

---@param t any
---@param key any
---@return table? value t[key], or nil when t or t[key] is not a table
local function TableAt(t, key)
    if type(t) ~= "table" then
        return nil
    end
    local value = t[key]
    if type(value) ~= "table" then
        return nil
    end
    return value
end

---Return t[key], replaced by a new table when it is not one.
---@param t table
---@param key any
---@return table
local function EnsureTableAt(t, key)
    local value = t[key]
    if type(value) ~= "table" then
        value = {}
        t[key] = value
    end
    return value
end

---Set each key of t to nil. A t that is not a table stays as it is.
---@param t any
---@param ... string
local function ClearKeys(t, ...)
    if type(t) ~= "table" then
        return
    end
    for i = 1, select("#", ...) do
        t[select(i, ...)] = nil
    end
end

---Clear the saved entry and sound of curated externals that left the list.
---@param profile table One profile
---@param keys string[] Curated external keys
local function ClearExternals(profile, keys)
    local externals = TableAt(profile, "externals")
    for _, key in ipairs(keys) do
        ClearKeys(TableAt(externals, "entries"), key)
        ClearKeys(TableAt(externals, "sounds"), key)
    end
end

---Apply the recorded text sizes, scaled by the live pixels per UI unit, and clear the
---record. Safe to call on any profile: one without a record is left as it is.
---@param profile table The active profile
---@param pixelsPerUnit number Screen pixels per UI unit at the UIParent scale
---@return boolean applied
function BR.Migrations.ApplyTextScale(profile, pixelsPerUnit)
    local pending = profile.textScalePending
    if type(pending) ~= "table" then
        return false
    end
    profile.textScalePending = nil
    for path, value in pairs(pending) do
        local target = profile
        local keys = { strsplit(".", path) }
        for i = 1, #keys - 1 do
            target = EnsureTableAt(target, keys[i])
        end
        target[keys[#keys]] = math.max(1, math.floor(value * pixelsPerUnit + 0.5))
    end
    return true
end

-- Versioning predates multiple profiles, so an unversioned profile comes from a build
-- that did not stamp a new profile. Its data is current, and a reset deletes player
-- choices. 60 is the last DB_VERSION of such a build, so the later migrations still apply.
local UNVERSIONED_PROFILE_STAMP = 60

---Stamp each unversioned raw profile, before AceDB:New. Safe on every login: this
---build stamps a profile when it is created, so only an older build leaves one unversioned.
---@param profiles table? Raw BuffRemindersDB.profiles
function BR.Migrations.StampUnversionedProfiles(profiles)
    if not profiles then
        return
    end
    for _, profile in pairs(profiles) do
        if type(profile) == "table" and profile.dbVersion == nil then
            profile.dbVersion = UNVERSIONED_PROFILE_STAMP
        end
    end
end

---@param ids any number|number[] from a raw table
---@return number[]
local function IDList(ids)
    if type(ids) == "table" then
        return ids
    end
    return { ids }
end

---@param a any
---@param b any
---@return boolean
local function SameIDs(a, b)
    local listA, listB = IDList(a), IDList(b)
    if #listA ~= #listB then
        return false
    end
    for i = 1, #listA do
        if listA[i] ~= listB[i] then
            return false
        end
    end
    return true
end

---Convert one raw custom buff from the click item and required item keys to one item
---list and an explicit click action. Click priority was macro, then item, then spell.
---A buff with no required item checked its click items. A click item that differs from
---the required item becomes a /use macro, so the click and the check stay the same.
---Single custom buff strings skip the migrations, so the import also calls this.
---@param buff table Raw custom buff
function BR.Migrations.ConvertCustomBuffItems(buff)
    local castItems, requiredItems = buff.castItemID, buff.requireItemID
    local hasMacro = type(buff.castMacro) == "string" and buff.castMacro ~= ""

    if buff.clickAction == nil then
        if hasMacro then
            buff.clickAction = "macro"
        elseif castItems ~= nil then
            buff.clickAction = "item"
        elseif buff.castSpellID ~= nil then
            buff.clickAction = "spell"
        end
    end

    if buff.itemIDs == nil and (requiredItems ~= nil or castItems ~= nil) then
        local firstCastItem = castItems ~= nil and IDList(castItems)[1] or nil
        if
            buff.clickAction == "item"
            and requiredItems ~= nil
            and type(firstCastItem) == "number"
            and not SameIDs(castItems, requiredItems)
        then
            buff.castMacro = "/use item:" .. math.floor(firstCastItem)
            buff.clickAction = "macro"
        end
        buff.itemIDs = requiredItems ~= nil and requiredItems or castItems
    end

    if buff.itemGate == nil and (buff.requireItemMode == "equipped" or buff.requireItemMode == "bags") then
        buff.itemGate = buff.requireItemMode
    end

    if buff.clickAction ~= "spell" then
        buff.castSpellID = nil
    end
    if buff.clickAction ~= "macro" then
        buff.castMacro = nil
    end
    buff.castItemID = nil
    buff.requireItemID = nil
    buff.requireItemMode = nil
end

---A custom macro stored each line break as a literal backslash-n. Single custom buff
---strings skip the migrations, so the import also calls this.
---@param buff table Raw custom buff
function BR.Migrations.ConvertCustomMacroBreaks(buff)
    if type(buff.castMacro) == "string" then
        buff.castMacro = buff.castMacro:gsub("\\n", "\n")
    end
end

---A new or wiped profile holds current-format data, so it carries the current dbVersion.
---@param profile table Raw or AceDB profile table
function BR.Migrations.InitProfile(profile)
    profile.dbVersion = BR.Migrations.DB_VERSION
    local categorySettings = EnsureTableAt(profile, "categorySettings")
    for category, seed in pairs(BR.CATEGORY_SEED) do
        local settings = EnsureTableAt(categorySettings, category)
        for key, value in pairs(seed) do
            settings[key] = type(value) == "table" and CopyTable(value) or value
        end
    end
end

---Run the pending migrations on one raw profile table and stamp it. A profile below
---MIN_DB_VERSION resets to a new profile. A profile above DB_VERSION comes from a newer
---build and stays untouched.
---@param profile table Raw profile table
---@param isImport? boolean The profile comes from an import string
function BR.Migrations.RunProfile(profile, isImport)
    local version = tonumber(profile.dbVersion) or 0
    if version > BR.Migrations.DB_VERSION then
        return
    end
    if version < BR.Migrations.MIN_DB_VERSION then
        wipe(profile)
        BR.Migrations.InitProfile(profile)
        return
    end

    local migrations = {
        -- [49] The frame lock is session-only and starts locked at every login, so
        -- no code reads the saved `locked` field.
        [49] = function()
            profile.locked = nil
        end,
        -- [50] The entry set is the externals switch: a ticked buff is a tracked
        -- buff, so no code reads the enable flag. A profile with ticks under a
        -- disabled flag then shows those buffs.
        [50] = function()
            ClearKeys(profile.externals, "enabled")
        end,
        -- [51] Guardian of the Forgotten Queen leaves the curated externals list: it is a PvP
        -- talent, too niche to offer everyone. A tracked entry moves to a custom entry, sound
        -- override included. labelSpellID, not a stored name: aura 228050 reads as "Divine
        -- Shield", and the granting ability localizes on every client.
        [51] = function()
            local externals = TableAt(profile, "externals")
            local entries = TableAt(externals, "entries")
            if not externals or not entries or not entries.forgottenQueen then
                return
            end
            local key = BR.NewTrackerKey(228050)
            EnsureTableAt(externals, "custom")[key] = { spellIDs = { 228050 }, labelSpellID = 228049 }
            entries[key] = true
            entries.forgottenQueen = nil

            local sounds = TableAt(externals, "sounds")
            if sounds and sounds.forgottenQueen ~= nil then
                sounds[key] = sounds.forgottenQueen
                sounds.forgottenQueen = nil
            end
        end,
        -- [52] The options panel zoom replaces a raw frame scale that held 1.2 at
        -- 100%. The zoom snaps to a 10% step in the 80% to 150% range of that time.
        [52] = function()
            local scale = profile.optionsPanelScale
            if type(scale) == "number" then
                local percent = math.floor(scale / 1.2 * 100 / 10 + 0.5) * 10
                profile.optionsPanelZoom = math.min(150, math.max(80, percent))
            end
            profile.optionsPanelScale = nil
        end,
        -- [53] Aura Mastery leaves the curated externals list: aura 31821 lands on
        -- the paladin who casts it, not on the group, so the entry can never fire
        -- for the player it was offered to. Nothing walks a tracked key without a
        -- matching entry, so this pass only clears the dead saved keys.
        [53] = function()
            ClearExternals(profile, { "auraMastery" })
        end,
        -- [54] Luminous Barrier and Earthen Wall Totem leave the curated externals
        -- list: the game removed both abilities, so auras 271466 and 201633 can never
        -- apply. Nothing walks a tracked key without a matching entry, so this pass
        -- only clears the dead saved keys.
        [54] = function()
            ClearExternals(profile, { "luminousBarrier", "earthenWall" })
        end,
        -- [55] The icon cache leaves the custom buff entries. The display code
        -- wrote `_iconsCache` onto each entry, so SavedVariables and profile
        -- exports carried it.
        [55] = function()
            for _, buff in pairs(TableAt(profile, "customBuffs") or {}) do
                ClearKeys(buff, "_iconsCache")
            end
        end,
        -- [56] defaults.warlockDemon (one summon spell ID per row) becomes defaults.warlockDemons
        -- (a set of allowed demons per row). Every key is written, because a missing key follows
        -- the default, which allows Felhunter.
        [56] = function()
            local DEMON_KEYS = { [688] = "imp", [697] = "voidwalker", [691] = "felhunter", [366222] = "sayaad" }
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            local old = TableAt(profileDefaults, "warlockDemon")
            if old then
                local new = EnsureTableAt(profileDefaults, "warlockDemons")
                for row, spellID in pairs(old) do
                    if type(row) == "string" and DEMON_KEYS[spellID] then
                        local accepted = {}
                        for id, key in pairs(DEMON_KEYS) do
                            accepted[key] = id == spellID
                        end
                        new[row] = accepted
                    end
                end
            end
            profileDefaults.warlockDemon = nil
        end,
        -- [57] Ancestral Protection Totem leaves the curated externals list: the game
        -- removed the ability, so aura 207498 can never apply. Nothing walks a tracked
        -- key without a matching entry, so this pass only clears the dead saved keys.
        [57] = function()
            ClearExternals(profile, { "ancestralProtection" })
        end,
        -- [58] /br debug leaves: no code reads debugMode, so this pass clears the
        -- dead flag.
        [58] = function()
            profile.debugMode = nil
        end,
        -- [59] A category's direction moves from growDirection, read only under the appearance
        -- override, to layoutDirection, which inherits on its own. The effective direction stays
        -- the same: an override with no stored direction resolved to CENTER, and a direction
        -- stored without the override was ignored. The main frame has no override and always
        -- followed Defaults, so a stale main growDirection goes too.
        [59] = function()
            for category, catSettings in pairs(TableAt(profile, "categorySettings") or {}) do
                if type(catSettings) == "table" then
                    if
                        category ~= "main"
                        and catSettings.useCustomAppearance
                        and catSettings.layoutDirection == nil
                    then
                        catSettings.layoutDirection = catSettings.growDirection or "CENTER"
                    end
                    catSettings.growDirection = nil
                end
            end
        end,
        -- [60] The shared buff tooltip toggle (defaults.showBuffTooltips, read by raid and
        -- presence) becomes a key per category on both, so each keeps what it showed.
        [60] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            if profileDefaults.showBuffTooltips == true then
                local categorySettings = EnsureTableAt(profile, "categorySettings")
                EnsureTableAt(categorySettings, "raid").showBuffTooltips = true
                EnsureTableAt(categorySettings, "presence").showBuffTooltips = true
            end
            profileDefaults.showBuffTooltips = nil
        end,
        -- [61] defaults.feastAtPlayer becomes defaults.placeAtPlayer. The setting also places
        -- cauldrons.
        [61] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if profileDefaults and profileDefaults.feastAtPlayer ~= nil then
                profileDefaults.placeAtPlayer = profileDefaults.feastAtPlayer
                profileDefaults.feastAtPlayer = nil
            end
        end,
        -- [62] The paladin blessings move to a priority list per class
        -- (defaults.paladinBlessingsByClass). No code reads the blessing of each
        -- content row or the global blessing priority, so this pass clears them.
        [62] = function()
            ClearKeys(profile.defaults, "paladinBlessings", "paladinBlessingPriority")
        end,
        -- [63] The four choice-row keys become defaults.subIconReveal: one "always"
        -- keeps every row on screen. defaults.rightClickSnooze = false becomes
        -- defaults.rightClickMenu = false.
        [63] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            for _, key in ipairs({ "blessingSubIcons", "driveBySubIcons", "trackingSubIcons", "campSubIcons" }) do
                if profileDefaults[key] == "always" then
                    profileDefaults.subIconReveal = "always"
                end
                profileDefaults[key] = nil
            end
            if profileDefaults.rightClickSnooze == false then
                profileDefaults.rightClickMenu = false
            end
            profileDefaults.rightClickSnooze = nil
        end,
        -- [64] The paladin aura of each content row becomes a list with a backup
        -- (defaults.paladinAuraOrder). No code reads the single choice, so this pass clears it.
        [64] = function()
            ClearKeys(profile.defaults, "paladinAuras")
        end,
        -- [65] The expiring state below max level follows the duration share, so the
        -- levelingExpiring choice has no reader. This pass clears it.
        [65] = function()
            profile.levelingExpiring = nil
        end,
        -- [66] Consumable sub-icons follow defaults.subIconReveal. A local retail profile
        -- keeps the old look, always on screen. WoW Forever and an import start on the
        -- default. The sub-icon side becomes the global defaults.subIconSide.
        [66] = function()
            local profileDefaults = TableAt(profile, "defaults")
            local mode = profileDefaults and profileDefaults.consumableDisplayMode
            local reveal = profileDefaults and profileDefaults.subIconReveal
            if
                BR.CLIENT == BR.ClientType.Retail
                and not isImport
                and reveal == nil
                and (mode == nil or mode == "sub_icons")
            then
                EnsureTableAt(profile, "defaults").subIconReveal = "always"
            end
            local categorySettings = TableAt(profile, "categorySettings")
            if not categorySettings then
                return
            end
            local consumable = TableAt(categorySettings, "consumable")
            local side = consumable and consumable.subIconSide or nil
            if side ~= nil then
                EnsureTableAt(profile, "defaults").subIconSide = side
            end
            for _, catSettings in pairs(categorySettings) do
                ClearKeys(catSettings, "subIconSide")
            end
        end,
        -- [67] Click to cast, the hover highlight and the tooltips become global defaults with
        -- an Interaction override per category (useCustomInteraction). A key whose categories
        -- all agree becomes that global value, else the global takes its default. A category
        -- that differs from a global keeps its values under an override. A category without a
        -- control follows the global. The category key showBuffTooltips becomes
        -- showDescriptionTooltips.
        [67] = function()
            -- The categories that had each interaction control, and the global default of the control.
            local INTERACTION_FOLD = {
                {
                    key = "clickable",
                    default = true,
                    categories = { "raid", "presence", "targeted", "self", "pet", "consumable", "utility" },
                },
                {
                    key = "clickableHighlight",
                    default = true,
                    categories = { "raid", "presence", "targeted", "self", "pet", "consumable", "utility" },
                },
                {
                    key = "showDescriptionTooltips",
                    default = false,
                    categories = { "raid", "presence", "targeted", "self", "consumable" },
                },
            }
            -- The saved key that each interaction key replaces.
            local OLD_KEYS = { showDescriptionTooltips = "showBuffTooltips" }

            local profileDefaults = EnsureTableAt(profile, "defaults")
            local categorySettings = EnsureTableAt(profile, "categorySettings")

            -- The old effective value: clickable and clickableHighlight defaulted to on, and
            -- the consumable tooltip toggle was defaults.showConsumableTooltips.
            local function oldValue(category, key)
                if key == "showDescriptionTooltips" and category == "consumable" then
                    return profileDefaults.showConsumableTooltips == true
                end
                local cs = TableAt(categorySettings, category)
                local raw = cs and cs[OLD_KEYS[key] or key]
                if key == "showDescriptionTooltips" then
                    return raw == true
                end
                return raw ~= false
            end

            local globals = {}
            local controls = {}
            for _, fold in ipairs(INTERACTION_FOLD) do
                local first = oldValue(fold.categories[1], fold.key)
                local agree = true
                for _, category in ipairs(fold.categories) do
                    controls[category] = controls[category] or {}
                    controls[category][fold.key] = true
                    if oldValue(category, fold.key) ~= first then
                        agree = false
                    end
                end
                if agree then
                    globals[fold.key] = first
                else
                    globals[fold.key] = fold.default
                end
            end

            local overrides = {}
            for category, keys in pairs(controls) do
                for key in pairs(keys) do
                    if oldValue(category, key) ~= globals[key] then
                        local values = {}
                        for _, fold in ipairs(INTERACTION_FOLD) do
                            if keys[fold.key] then
                                values[fold.key] = oldValue(category, fold.key)
                            else
                                values[fold.key] = globals[fold.key]
                            end
                        end
                        overrides[category] = values
                        break
                    end
                end
            end

            for _, fold in ipairs(INTERACTION_FOLD) do
                profileDefaults[fold.key] = globals[fold.key]
            end
            for _, cs in pairs(categorySettings) do
                for _, fold in ipairs(INTERACTION_FOLD) do
                    ClearKeys(cs, fold.key, OLD_KEYS[fold.key] or fold.key)
                end
            end
            for category, values in pairs(overrides) do
                local cs = EnsureTableAt(categorySettings, category)
                cs.useCustomInteraction = true
                for key, value in pairs(values) do
                    cs[key] = value
                end
            end
            profileDefaults.showConsumableTooltips = nil
        end,
        -- [68] Spacing changes from a fraction of the icon size to whole pixels. Each stored
        -- value converts with the icon size of its own scope, so the gaps on screen stay the
        -- same. A category under the appearance override with no stored spacing drew 20% of its
        -- own size, so it gets that value in pixels. The main frame reads the Defaults spacing,
        -- so its own key has no reader.
        [68] = function()
            ---The pixel value is the gap that the display drew: the fraction times the icon
            ---dimension along the growth direction, rounded down.
            ---@param scope table defaults, or a category's settings
            ---@param direction string Effective growth direction of the scope
            ---@param keepNil boolean Leave a nil spacing as nil (it inherits)
            local function ToPixels(scope, direction, keepNil)
                local fraction = scope.spacing
                if type(fraction) ~= "number" then
                    if keepNil then
                        scope.spacing = nil
                        return
                    end
                    fraction = 0.2
                end
                local height = tonumber(scope.iconSize) or 64
                local width = tonumber(scope.iconWidth) or height
                local vertical = direction == "UP" or direction == "DOWN"
                scope.spacing = math.floor(fraction * (vertical and height or width))
            end

            local profileDefaults = TableAt(profile, "defaults")
            local globalDirection = profileDefaults and profileDefaults.growDirection or "CENTER"
            if profileDefaults then
                ToPixels(profileDefaults, globalDirection, false)
            end
            for category, catSettings in pairs(TableAt(profile, "categorySettings") or {}) do
                if category == "main" then
                    ClearKeys(catSettings, "spacing")
                elseif type(catSettings) == "table" then
                    local direction = globalDirection
                    if catSettings.split and catSettings.layoutDirection then
                        direction = catSettings.layoutDirection
                    end
                    ToPixels(catSettings, direction, not catSettings.useCustomAppearance)
                end
            end
        end,
        -- [69] The native border moves from outside the icon frame to inside it. Each scope that
        -- drew the border grows by it, so the icon art and the visible gaps stay the same. The
        -- Blizzard icon style and a Masque skin draw no native border on the reminder icons. The
        -- Masque check is an estimate: a disabled Masque group still counts as a skin.
        [69] = function()
            ---@param scope table defaults, a category's settings, or externals
            ---@param fallbackBorder number Border width when the scope stores none
            ---@param fill boolean Write the code defaults for keys the scope does not store
            ---@param sizeDefault number Code default of iconSize
            ---@param spacingDefault number Code default of spacing
            local function GrowByBorder(scope, fallbackBorder, fill, sizeDefault, spacingDefault)
                local border = tonumber(scope.borderSize) or fallbackBorder
                if border <= 0 then
                    return
                end
                local iconSize = tonumber(scope.iconSize) or (fill and sizeDefault or nil)
                if iconSize then
                    scope.iconSize = iconSize + 2 * border
                end
                if type(scope.iconWidth) == "number" then
                    scope.iconWidth = scope.iconWidth + 2 * border
                end
                local spacing = tonumber(scope.spacing) or (fill and spacingDefault or nil)
                if spacing then
                    scope.spacing = math.max(0, spacing - 2 * border)
                end
            end

            local profileDefaults = TableAt(profile, "defaults")
            local iconStyle = profileDefaults and profileDefaults.iconStyle
                or BR.ByClient({ retail = "modern", forever = "blizzard" })
            local masqueLoaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Masque")
            if iconStyle ~= "blizzard" and not masqueLoaded then
                profileDefaults = EnsureTableAt(profile, "defaults")
                local defaultBorder = tonumber(profileDefaults.borderSize) or 2
                GrowByBorder(profileDefaults, 2, true, 64, 12)
                for category, catSettings in pairs(TableAt(profile, "categorySettings") or {}) do
                    if category ~= "main" and type(catSettings) == "table" then
                        if catSettings.useCustomAppearance then
                            GrowByBorder(catSettings, 2, true, 64, 12)
                        else
                            GrowByBorder(catSettings, defaultBorder, false, 64, 12)
                        end
                    end
                end
            end
            -- The externals draw the native border under every icon style and skin.
            local externals = TableAt(profile, "externals")
            if externals and externals.useCustomAppearance then
                GrowByBorder(externals, 2, true, 40, 4)
            end
        end,
        -- [70] Text sizes become screen pixels, and no size derives from another setting or from
        -- the icon size. A value from a stored size keeps the font size that the display drew:
        -- "NO X" labels (0.6 of the text size), BUFF! and the loadout names (0.8 of the raid
        -- text size), the consumable texts (a percentage of the icon art) and the pet labels (a
        -- share of the icon width). The numbers of the other sizes stay as they are. Each size
        -- key names its text: textSize becomes countTextSize.
        [70] = function()
            local profileDefaults = EnsureTableAt(profile, "defaults")
            local categorySettings = TableAt(profile, "categorySettings") or {}

            -- The value that the display resolved: the category's own under the appearance
            -- override, else the Defaults value.
            local function EffectiveAppearance(category, key, codeDefault)
                local scope = TableAt(categorySettings, category)
                if not (scope and scope.useCustomAppearance) then
                    scope = profileDefaults
                end
                if scope[key] ~= nil then
                    return scope[key]
                end
                return codeDefault
            end

            -- A size derives only from a stored value. A profile on the old defaults gets the new
            -- defaults, which can differ by client.
            local textSize = tonumber(profileDefaults.textSize)
            if textSize then
                profileDefaults.missingTextSize = math.max(6, math.floor(textSize * 0.6))
            end
            for category, catSettings in pairs(categorySettings) do
                if category ~= "main" and type(catSettings) == "table" then
                    local own = tonumber(catSettings.textSize)
                    if own then
                        catSettings.missingTextSize = math.max(6, math.floor(own * 0.6))
                    end
                end
            end

            local raid = TableAt(categorySettings, "raid")
            local caption = raid and tonumber(raid.buffTextSize)
            if not caption then
                local raidTextSize = tonumber(EffectiveAppearance("raid", "textSize", nil))
                caption = raidTextSize and math.max(6, math.floor(raidTextSize * 0.8))
            end
            if caption then
                profileDefaults.captionTextSize = caption
            end
            ClearKeys(raid, "buffTextSize")

            -- The art is the icon frame minus the native border, which the Blizzard style and a
            -- Masque skin do not draw. The Masque check is an estimate, as in [69].
            local iconStyle = profileDefaults.iconStyle or BR.ByClient({ retail = "modern", forever = "blizzard" })
            local masqueLoaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Masque")
            local function ArtWidth(category)
                local height = tonumber(EffectiveAppearance(category, "iconSize", 64)) or 64
                local width = tonumber(EffectiveAppearance(category, "iconWidth", nil)) or height
                local border = 0
                if iconStyle ~= "blizzard" and not masqueLoaded then
                    border = tonumber(EffectiveAppearance(category, "borderSize", 2)) or 2
                end
                return width, width - 2 * border
            end

            local _, consumableArt = ArtWidth("consumable")
            local basePercent = tonumber(profileDefaults.consumableTextScale) or 25
            profileDefaults.itemTextSize = math.max(6, math.floor(consumableArt * basePercent / 100))
            profileDefaults.consumableTextScale = nil
            local textSizes = TableAt(profileDefaults, "textSizes") or {}
            for item, percent in pairs(textSizes) do
                if type(percent) == "number" then
                    textSizes[item] = math.max(6, math.floor(consumableArt * percent / 100))
                end
            end

            local petWidth = ArtWidth("pet")
            local petPercent = tonumber(profileDefaults.petLabelScale) or 100
            profileDefaults.petLabelSize = math.max(7, math.floor(petWidth * 0.18 * petPercent / 100))
            profileDefaults.petLabelScale = nil

            -- textSize becomes countTextSize, after every read of the old key above.
            profileDefaults.countTextSize = profileDefaults.textSize
            profileDefaults.textSize = nil
            for _, catSettings in pairs(categorySettings) do
                if type(catSettings) == "table" then
                    catSettings.countTextSize = catSettings.textSize
                    catSettings.textSize = nil
                end
            end
        end,
        -- [71] Record, for the one-time conversion at login, each text size of the profile in UI
        -- units. Migration 70 kept the numbers, so a UI scale that is not pixel-perfect drew them
        -- at another pixel size. The conversion multiplies each recorded value by the live pixels
        -- per UI unit, which only exists after login. A key that the profile does not store keeps
        -- its default, except where the default of the client equals the old look: then the
        -- default is recorded.
        [71] = function()
            local retail = BR.CLIENT ~= BR.ClientType.Forever
            local pending = {}
            local profileDefaults = TableAt(profile, "defaults") or {}
            -- Forever count, missing and caption sizes got new defaults with the pixel unit.
            local mainDefaults = {
                { "countTextSize", retail and 20 or nil },
                { "missingTextSize", retail and 12 or nil },
                { "captionTextSize", retail and 16 or nil },
                { "itemTextSize", retail and 15 or 16 },
                { "petLabelSize", 11 },
            }
            for _, entry in ipairs(mainDefaults) do
                local value = tonumber(profileDefaults[entry[1]]) or entry[2]
                if value then
                    pending["defaults." .. entry[1]] = value
                end
            end
            for item, value in pairs(TableAt(profileDefaults, "textSizes") or {}) do
                if type(value) == "number" then
                    pending["defaults.textSizes." .. item] = value
                end
            end
            for category, catSettings in pairs(TableAt(profile, "categorySettings") or {}) do
                if type(catSettings) == "table" then
                    for _, key in ipairs({ "countTextSize", "missingTextSize" }) do
                        if type(catSettings[key]) == "number" then
                            pending["categorySettings." .. category .. "." .. key] = catSettings[key]
                        end
                    end
                end
            end
            if retail then
                local externals = TableAt(profile, "externals") or {}
                pending["externals.durationSize"] = tonumber(externals.durationSize) or 16
                pending["externals.casterNameSize"] = tonumber(externals.casterNameSize) or 12
            end
            profile.textScalePending = pending
        end,
        -- [72] A custom buff gets one item list and an explicit click action.
        [72] = function()
            for _, buff in pairs(TableAt(profile, "customBuffs") or {}) do
                if type(buff) == "table" then
                    BR.Migrations.ConvertCustomBuffItems(buff)
                end
            end
        end,
        -- [73] The tracking scope becomes a set of tracking spells. The defaults allow the
        -- profession and racial spells, so only the "all" scope writes the class spells.
        [73] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            if profileDefaults.trackingScope == "all" then
                local class = EnsureTableAt(EnsureTableAt(profileDefaults, "trackingSpells"), "class")
                for _, key in ipairs({
                    "beasts",
                    "humanoids",
                    "undead",
                    "demons",
                    "elementals",
                    "giants",
                    "dragonkin",
                    "hidden",
                    "humanoidsCat",
                    "senseUndead",
                    "senseDemons",
                }) do
                    class[key] = true
                end
            end
            profileDefaults.trackingScope = nil
        end,
        -- [74] The reagent threshold becomes one count per reagent, with a default per
        -- reagent. A single count does not fit every reagent, so it is not carried over.
        [74] = function()
            ClearKeys(profile.defaults, "reagentThreshold")
        end,
        -- [75] The mage armor choice becomes one choice per content row. The old choice
        -- is not carried over, so every profile starts on the new per-content defaults.
        [75] = function()
            ClearKeys(profile.defaults, "mageArmorPreference")
        end,
        -- [76] WoW Forever: the stance and form grids change from content rows to talent group
        -- rows, and the imbue choice becomes one choice per talent group. Each talent group
        -- gets the old dungeon row. A content row does not tell which talent group it suits.
        [76] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            for _, setting in ipairs({ "warriorStances", "druidForms" }) do
                local grid = TableAt(profileDefaults, setting)
                if grid then
                    local dungeon = TableAt(grid, "dungeon")
                    local newGrid = {}
                    if dungeon then
                        for _, row in ipairs({ "spec1", "spec2" }) do
                            newGrid[row] = {}
                            for key, allowed in pairs(dungeon) do
                                newGrid[row][key] = allowed
                            end
                        end
                    end
                    profileDefaults[setting] = newGrid
                end
            end
            local imbue = profileDefaults.shamanImbue
            if imbue == "flametongue" or imbue == "rockbiter" or imbue == "frostbrand" then
                -- The default row allows Windfury, so the row writes it as false.
                profileDefaults.shamanImbues = {
                    spec1 = { windfury = false, [imbue] = true },
                    spec2 = { windfury = false, [imbue] = true },
                }
            end
            profileDefaults.shamanImbue = nil
        end,
        -- [77] defaults.battleShoutWithoutRage changes from a boolean to a mode. true showed the
        -- reminder without rage.
        [77] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            if profileDefaults.battleShoutWithoutRage == true then
                profileDefaults.battleShoutWithoutRage = "show"
            elseif type(profileDefaults.battleShoutWithoutRage) ~= "string" then
                profileDefaults.battleShoutWithoutRage = nil
            end
        end,
        -- [78] A custom buff stores no glow mode for "disabled".
        [78] = function()
            for _, buff in pairs(TableAt(profile, "customBuffs") or {}) do
                if type(buff) == "table" and buff.glowMode == "disabled" then
                    buff.glowMode = nil
                end
            end
        end,
        -- [79] On WoW Forever, reset the base tracking mode and the outside-instances override to their defaults.
        [79] = function()
            if BR.CLIENT == BR.ClientType.Forever then
                profile.buffTrackingMode = nil
                profile.outsideInstancesMode = nil
            end
        end,
        -- [80] The options panel zoom counts screen pixels per panel unit now, so an old
        -- value draws at another size. Every profile takes the default for its screen.
        [80] = function()
            profile.optionsPanelZoom = nil
        end,
        -- [81] The Incubus becomes its own choice of the demon grid, with the default of the
        -- Succubus. A row that saves a Succubus value gives the Incubus the same value, so that
        -- the default does not allow the Incubus where the player unticked the Succubus.
        [81] = function()
            local demons = TableAt(TableAt(profile, "defaults"), "warlockDemons")
            for _, row in pairs(demons or {}) do
                if type(row) == "table" and row.succubus ~= nil then
                    row.incubus = row.succubus
                end
            end
        end,
        -- [82] The consumable memory of WoW Forever moves from the fixed key 0 to one key per
        -- talent group. Both groups start from the old memory. A retail profile has no key 0.
        [82] = function()
            local mem = TableAt(profile, "rememberedConsumables")
            local old = TableAt(mem, 0)
            if not mem or not old then
                return
            end
            for _, group in ipairs({ 1, 2 }) do
                if mem[group] == nil then
                    mem[group] = CopyTable(old)
                end
            end
            mem[0] = nil
        end,
        -- [83] The pet sub-icons become the default pet display, and the "generic" pet display
        -- leaves the modes. A profile that saved it follows the new default.
        [83] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if profileDefaults and profileDefaults.petDisplayMode == "generic" then
                profileDefaults.petDisplayMode = nil
            end
        end,
        -- [84] Might becomes the last blessing of four class lists by default. A list that the
        -- profile saved keeps its empty last slot, which AceDB would now fill with Might.
        [84] = function()
            local lists = TableAt(TableAt(profile, "defaults"), "paladinBlessingsByClass")
            for _, class in ipairs({ "HUNTER", "DRUID", "SHAMAN", "PALADIN" }) do
                local order = TableAt(lists, class)
                if order and order[3] == nil then
                    order[3] = false
                end
            end
        end,
        -- [85] The food macro splits into lines before and after the food use. The old lines
        -- ran before it, and stored each line break as a literal backslash-n.
        [85] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            local prefix = profileDefaults.foodMacroPrefix
            if type(prefix) == "string" and prefix ~= "" then
                profileDefaults.foodMacroBefore = (prefix:gsub("\\n", "\n"))
            end
            profileDefaults.foodMacroPrefix = nil
        end,
        -- [86] A custom macro stores real line breaks.
        [86] = function()
            for _, buff in pairs(TableAt(profile, "customBuffs") or {}) do
                if type(buff) == "table" then
                    BR.Migrations.ConvertCustomMacroBreaks(buff)
                end
            end
        end,
        -- [87] Each category value and each tracker icon value follows All categories unless the
        -- scope stores its own, and the section overrides go away. Content visibility, the ready
        -- check choice and the icon texts join the same cascade.
        [87] = function()
            local profileDefaults = EnsureTableAt(profile, "defaults")
            local categorySettings = EnsureTableAt(profile, "categorySettings")
            local pending = TableAt(profile, "textScalePending")
            ---@type table<string, any>
            local OLD_DEFAULTS = {
                iconSize = 64,
                countTextSize = 20,
                missingTextSize = BR.ByClient({ retail = 12, forever = 13 }),
                iconAlpha = 1,
                textAlpha = 1,
                textColor = { 1, 1, 1 },
                spacing = BR.ByClient({ retail = 8, forever = 4 }),
                iconZoom = 0,
                borderSize = 2,
                showExpirationGlow = false,
                showMissingGlow = false,
                glowType = 2,
                glowSize = 2,
                clickable = true,
                clickableHighlight = true,
                showDescriptionTooltips = false,
            }

            -- Appearance, glow and interaction. Under an override, a value that differs from the
            -- All value stays, a value equal to it goes, and a nil value stores the fallback that
            -- the display drew. Without an override, the stored values never applied, so they go.
            -- A nil iconWidth meant a square icon, which squareIcon now holds.
            do
                ---@param key string
                ---@return any
                local function AllValue(key)
                    local value = profileDefaults[key]
                    if value == nil then
                        return OLD_DEFAULTS[key]
                    end
                    return value
                end

                local function Same(a, b)
                    if type(a) ~= "table" or type(b) ~= "table" then
                        return a == b
                    end
                    for k, v in pairs(a) do
                        if b[k] ~= v then
                            return false
                        end
                    end
                    for k in pairs(b) do
                        if a[k] == nil then
                            return false
                        end
                    end
                    return true
                end

                local allSquare = profileDefaults.iconWidth == nil
                if not allSquare then
                    profileDefaults.squareIcon = false
                end

                ---@param scope table
                ---@param on boolean The override of the keys was on
                ---@param keys string[]
                ---@param fallbacks table<string, any> The value that the display drew for a nil key
                ---@param allValue fun(key: string): any
                local function Settle(scope, on, keys, fallbacks, allValue)
                    for _, key in ipairs(keys) do
                        local old = scope[key]
                        if old == nil then
                            old = fallbacks[key]
                        end
                        if not on or old == nil or Same(old, allValue(key)) then
                            scope[key] = nil
                        else
                            scope[key] = old
                        end
                    end
                end

                ---@param scope table
                ---@param on boolean
                local function SettleShape(scope, on)
                    local square = scope.iconWidth == nil
                    if on and square ~= allSquare then
                        scope.squareIcon = square
                    end
                    if not on or square or (not allSquare and scope.iconWidth == profileDefaults.iconWidth) then
                        scope.iconWidth = nil
                    end
                end

                local appearanceKeys = {
                    "iconSize",
                    "countTextSize",
                    "missingTextSize",
                    "iconAlpha",
                    "textAlpha",
                    "textColor",
                    "spacing",
                    "iconZoom",
                    "borderSize",
                }
                local glowKeys = { "showExpirationGlow", "showMissingGlow" }
                for _, prefix in ipairs({ "glow", "missingGlow" }) do
                    for _, suffix in ipairs({
                        "Type",
                        "Color",
                        "Size",
                        "PixelLines",
                        "PixelFrequency",
                        "PixelLength",
                        "AutocastParticles",
                        "AutocastFrequency",
                        "AutocastScale",
                        "BorderFrequency",
                        "ProcDuration",
                        "ProcStartAnim",
                        "ProcUseCustomColor",
                        "XOffset",
                        "YOffset",
                    }) do
                        glowKeys[#glowKeys + 1] = prefix .. suffix
                    end
                end
                -- The display draws these where neither the scope nor the Defaults hold a glow value.
                local glowFallbacks = setmetatable({
                    missingGlowType = 1,
                    missingGlowSize = 2,
                    glowXOffset = 0,
                    glowYOffset = 0,
                    missingGlowXOffset = 0,
                    missingGlowYOffset = 0,
                    glowProcUseCustomColor = false,
                    missingGlowProcUseCustomColor = false,
                }, { __index = OLD_DEFAULTS })
                local function GlowAllValue(key)
                    local value = profileDefaults[key]
                    if value == nil then
                        return glowFallbacks[key]
                    end
                    return value
                end
                local interactionKeys = { "clickable", "clickableHighlight", "showDescriptionTooltips" }
                local interactionFallbacks =
                    { clickable = false, clickableHighlight = true, showDescriptionTooltips = false }

                -- The main frame drew the Defaults values and ignored its own. It owns its growth
                -- direction, which moves from the Defaults.
                local main = TableAt(categorySettings, "main")
                if main then
                    Settle(main, false, appearanceKeys, OLD_DEFAULTS, AllValue)
                    Settle(main, false, glowKeys, glowFallbacks, GlowAllValue)
                    Settle(main, false, interactionKeys, interactionFallbacks, AllValue)
                    main.iconWidth = nil
                end
                local direction = profileDefaults.growDirection
                if main or direction ~= nil then
                    EnsureTableAt(categorySettings, "main").layoutDirection = direction
                end
                profileDefaults.growDirection = nil

                for category, scope in pairs(categorySettings) do
                    if category ~= "main" and type(scope) == "table" then
                        local appearanceOn = scope.useCustomAppearance == true
                        Settle(scope, appearanceOn, appearanceKeys, OLD_DEFAULTS, AllValue)
                        SettleShape(scope, appearanceOn)
                        Settle(scope, scope.useCustomGlow == true, glowKeys, glowFallbacks, GlowAllValue)
                        Settle(
                            scope,
                            scope.useCustomInteraction == true,
                            interactionKeys,
                            interactionFallbacks,
                            AllValue
                        )
                        ClearKeys(scope, "useCustomAppearance", "useCustomGlow", "useCustomInteraction")
                    end
                end
                -- The login conversion writes each pending size back, so a cleared size drops its entry.
                for category, scope in pairs(pending and categorySettings or {}) do
                    for _, key in ipairs({ "countTextSize", "missingTextSize" }) do
                        if type(scope) == "table" and scope[key] == nil then
                            pending["categorySettings." .. tostring(category) .. "." .. key] = nil
                        end
                    end
                end

                -- The old tracker defaults, which applied under the override.
                local trackerFallbacks = { iconSize = 40, iconZoom = 0, borderSize = 2, iconAlpha = 1, spacing = 4 }
                local trackerKeys = { "iconSize", "iconZoom", "borderSize", "iconAlpha", "spacing" }
                local function TrackerAllValue(key)
                    if key == "spacing" then
                        return math.max(0, AllValue("spacing"))
                    end
                    return AllValue(key)
                end
                for _, scopeKey in ipairs({ "externals", "combatBuffs" }) do
                    local scope = TableAt(profile, scopeKey)
                    if scope then
                        local on = scope.useCustomAppearance == true
                        Settle(scope, on, trackerKeys, trackerFallbacks, TrackerAllValue)
                        SettleShape(scope, on)
                        scope.useCustomAppearance = nil
                    end
                end
            end

            -- Content visibility and the ready check choice. The All value of a leaf is the value
            -- of most of the seven categories that read it, and a category keeps a leaf only where
            -- it differs. The old data of custom and loadout never applied, so it goes.
            do
                local function Leaves(changes)
                    local leaves = {
                        openWorld = true,
                        dungeon = true,
                        scenario = true,
                        raid = true,
                        housing = false,
                        pvp = true,
                        hideInPvPMatch = true,
                    }
                    for key, value in pairs(changes) do
                        leaves[key] = value
                    end
                    return leaves
                end
                -- The old defaults, which filled each leaf that a category did not store.
                local OLD = {
                    raid = Leaves({ raidDifficulty = { lfr = false } }),
                    presence = Leaves({ raidDifficulty = { lfr = false } }),
                    targeted = Leaves({ openWorld = BR.ByClient({ retail = false, forever = true }) }),
                    self = Leaves({}),
                    utility = Leaves({}),
                    pet = Leaves({ hideInPvPMatch = false }),
                    consumable = Leaves({
                        openWorld = BR.ByClient({ retail = false, forever = true }),
                        pvpType = { arena = true, bg = true },
                        scenarioDifficulty = { delves = true, others = false },
                        dungeonDifficulty = {
                            normal = false,
                            heroic = false,
                            mythic = true,
                            mythicPlus = false,
                            timewalking = false,
                            follower = false,
                        },
                        raidDifficulty = {
                            lfr = false,
                            normal = true,
                            heroic = true,
                            mythic = true,
                            raid40 = true,
                            raid20 = true,
                        },
                    }),
                }
                local CATEGORIES = { "raid", "presence", "targeted", "self", "utility", "pet", "consumable" }
                local CONTENT = { "openWorld", "dungeon", "scenario", "raid", "housing", "pvp" }
                local DIFFICULTY_TABLES = { "pvpType", "scenarioDifficulty", "dungeonDifficulty", "raidDifficulty" }

                local oldVisibility = TableAt(profile, "categoryVisibility")

                ---@param values table<string, boolean> By category
                ---@return boolean
                local function Majority(values)
                    local on = 0
                    for _, category in ipairs(CATEGORIES) do
                        if values[category] then
                            on = on + 1
                        end
                    end
                    return on * 2 > #CATEGORIES
                end

                local all = {}
                local own = {} ---@type table<string, table> By category

                ---Write the value of most categories to All, and each value that differs from it to its category.
                ---@param values table<string, boolean> By category
                ---@param write fun(target: table, value: boolean) Writes the leaf into a visibility table
                local function Split(values, write)
                    local allValue = Majority(values)
                    write(all, allValue)
                    for _, category in ipairs(CATEGORIES) do
                        if values[category] ~= allValue then
                            own[category] = own[category] or {}
                            write(own[category], values[category])
                        end
                    end
                end

                for _, key in ipairs(CONTENT) do
                    local values = {}
                    for _, category in ipairs(CATEGORIES) do
                        local value = (TableAt(oldVisibility, category) or {})[key]
                        if value == nil then
                            value = OLD[category][key]
                        end
                        values[category] = value ~= false
                    end
                    Split(values, function(target, value)
                        target[key] = value
                    end)
                end

                local pvpValues = {}
                for _, category in ipairs(CATEGORIES) do
                    local value = (TableAt(oldVisibility, category) or {}).hideInPvPMatch
                    if value == nil then
                        value = OLD[category].hideInPvPMatch
                    end
                    pvpValues[category] = value and true or false
                end
                Split(pvpValues, function(target, value)
                    target.hideInPvPMatch = value
                end)

                -- A difficulty that no table stores is on, so All stores only an off difficulty. The
                -- union keeps the difficulties of the other client.
                for _, tableKey in ipairs(DIFFICULTY_TABLES) do
                    local difficulties = {}
                    local function Collect(source)
                        for difficulty in pairs(source or {}) do
                            if type(difficulty) == "string" then
                                difficulties[difficulty] = true
                            end
                        end
                    end
                    for _, category in ipairs(CATEGORIES) do
                        Collect(TableAt(TableAt(oldVisibility, category), tableKey))
                        Collect(OLD[category][tableKey])
                    end
                    for difficulty in pairs(difficulties) do
                        local values = {}
                        for _, category in ipairs(CATEGORIES) do
                            local raw = TableAt(TableAt(oldVisibility, category), tableKey)
                            local value = raw and raw[difficulty]
                            if value == nil then
                                local old = OLD[category][tableKey]
                                value = old and old[difficulty]
                            end
                            values[category] = value ~= false
                        end
                        Split(values, function(target, value)
                            if target ~= all or not value then
                                EnsureTableAt(target, tableKey)[difficulty] = value
                            end
                        end)
                    end
                end
                profileDefaults.contentVisibility = all

                local readyCheck = {}
                for _, category in ipairs(CATEGORIES) do
                    local settings = TableAt(categorySettings, category)
                    readyCheck[category] = settings ~= nil and settings.showOnlyOnReadyCheck == true
                end
                local allReadyCheck = Majority(readyCheck)
                profileDefaults.showOnlyOnReadyCheck = allReadyCheck

                for _, category in ipairs(CATEGORIES) do
                    local ownReadyCheck = nil
                    if readyCheck[category] ~= allReadyCheck then
                        ownReadyCheck = readyCheck[category]
                    end
                    local settings = TableAt(categorySettings, category)
                    if own[category] or ownReadyCheck ~= nil then
                        settings = EnsureTableAt(categorySettings, category)
                    end
                    if settings then
                        settings.contentVisibility = own[category]
                        settings.showOnlyOnReadyCheck = ownReadyCheck
                    end
                end
                ClearKeys(TableAt(categorySettings, "custom"), "showOnlyOnReadyCheck")
                ClearKeys(TableAt(categorySettings, "loadout"), "showOnlyOnReadyCheck")
                profile.categoryVisibility = nil
            end

            -- One choice replaces the two checkboxes for a consumable without bag items. The ready
            -- check choice is the default, so a profile that kept both checkboxes on stores nothing.
            if profileDefaults.showConsumablesWithoutItems == false then
                profileDefaults.missingItems = "never"
            elseif profileDefaults.showWithoutItemsOnlyOnReadyCheck == false then
                profileDefaults.missingItems = "always"
            end
            ClearKeys(profileDefaults, "showConsumablesWithoutItems", "showWithoutItemsOnlyOnReadyCheck")

            -- Seven labels per category replace the global text items: Count, Timer, Status word,
            -- Caption, Stack count, Item details and Badge. The timer and the status word take the
            -- size and the place of the count and of the old word, so nothing moves. Count, Stack
            -- count, Item details and Badge are keys of the categories that draw them.
            do
                -- The old defaults, which filled each field that the profile did not store.
                local OLD_POS = {
                    count = { zone = "INSIDE_C", offsetX = 0, offsetY = 0 },
                    buffReminder = { zone = "BELOW_C", offsetX = 0, offsetY = 0 },
                    petLabel = { zone = "BELOW_C", offsetX = 0, offsetY = 2 },
                }
                local OLD_PET = 11
                local OLD_CAPTION = 16
                local ZONES = {
                    INSIDE_TL = true,
                    INSIDE_T = true,
                    INSIDE_TR = true,
                    INSIDE_L = true,
                    INSIDE_C = true,
                    INSIDE_R = true,
                    INSIDE_BL = true,
                    INSIDE_B = true,
                    INSIDE_BR = true,
                    ABOVE_L = true,
                    ABOVE_C = true,
                    ABOVE_R = true,
                    BELOW_L = true,
                    BELOW_C = true,
                    BELOW_R = true,
                }
                local CATEGORIES =
                    { "raid", "presence", "targeted", "self", "pet", "consumable", "utility", "custom", "loadout" }
                local COUNT_CATS = { raid = true, consumable = true }
                local STACK_CATS = { consumable = true, utility = true, custom = true }
                local NO_WORD_CATS = { raid = true }

                local positions = TableAt(profileDefaults, "textPositions")
                local sizes = TableAt(profileDefaults, "textSizes")

                ---@param value any
                ---@return number?
                local function Size(value)
                    if type(value) == "number" and value > 0 then
                        return value
                    end
                    return nil
                end

                ---The placement that the old display used for an item.
                ---@param item string
                ---@return string zone, number x, number y
                local function OldPosition(item)
                    local stored = TableAt(positions, item) or {}
                    local old = OLD_POS[item]
                    local zone = ZONES[stored.zone] and stored.zone or old.zone
                    local x = type(stored.offsetX) == "number" and stored.offsetX or old.offsetX
                    local y = type(stored.offsetY) == "number" and stored.offsetY or old.offsetY
                    return zone, x, y
                end

                ---@param category string
                ---@return table
                local function Own(category)
                    return EnsureTableAt(categorySettings, category)
                end

                -- 1. Positions at the All level. Only the stored fields carry over. The count, the
                -- timer and the status word showed in one place.
                for item, labels in pairs({
                    count = { "count", "timer", "statusWord" },
                    stackCount = { "stackCount" },
                    statLabel = { "itemDetails" },
                    badge = { "badge" },
                    buffReminder = { "caption" },
                }) do
                    local stored = TableAt(positions, item)
                    if stored then
                        for _, label in ipairs(labels) do
                            if ZONES[stored.zone] then
                                profileDefaults[label .. "Zone"] = stored.zone
                            end
                            if type(stored.offsetX) == "number" then
                                profileDefaults[label .. "X"] = stored.offsetX
                            end
                            if type(stored.offsetY) == "number" then
                                profileDefaults[label .. "Y"] = stored.offsetY
                            end
                        end
                    end
                end

                -- 2. Sizes. An item size override wins over the shared item size.
                local itemSize = Size(profileDefaults.itemTextSize)
                profileDefaults.statusWordTextSize = Size(profileDefaults.missingTextSize)
                profileDefaults.timerTextSize = profileDefaults.countTextSize
                profileDefaults.stackCountTextSize = Size(sizes and sizes.stackCount) or itemSize
                profileDefaults.itemDetailsTextSize = Size(sizes and sizes.statLabel) or itemSize
                profileDefaults.badgeTextSize = Size(sizes and sizes.badge) or itemSize
                for category, settings in pairs(categorySettings) do
                    if type(settings) == "table" then
                        if not NO_WORD_CATS[category] then
                            settings.statusWordTextSize = Size(settings.missingTextSize)
                        end
                        if category ~= "loadout" then
                            settings.timerTextSize = settings.countTextSize
                        end
                        if not COUNT_CATS[category] then
                            settings.countTextSize = nil
                        end
                    end
                end

                -- 3. The old flag hid only the stat label.
                if profileDefaults.hideConsumableLabels == true then
                    profileDefaults.showItemDetails = false
                end

                -- 4. The old text toggle hid every text but a countdown.
                for _, category in ipairs(CATEGORIES) do
                    local settings = TableAt(categorySettings, category)
                    if settings and settings.showText == false then
                        if COUNT_CATS[category] then
                            settings.showCount = false
                            settings.showTimer = true
                        end
                        settings.showStatusWord = false
                        if STACK_CATS[category] then
                            settings.showStackCount = false
                        end
                        if category == "consumable" then
                            settings.showItemDetails = false
                            settings.showBadge = false
                        end
                    end
                end

                -- 5. The BUFF! text showed only on raid buffs.
                local raid = TableAt(categorySettings, "raid")
                if not raid or raid.showBuffReminder ~= false then
                    Own("raid").showCaption = true
                end

                -- 6. The rule name of a loadout reminder followed the text toggle.
                local loadout = TableAt(categorySettings, "loadout")
                if not loadout or loadout.showText ~= false then
                    Own("loadout").showCaption = true
                end

                -- 7. The pet labels had their own switch, size and position. A changed size or
                -- position carries over even while the labels are off. An unchanged one follows All.
                if profileDefaults.petLabels ~= false then
                    Own("pet").showCaption = true
                end
                local storedPet = Size(profileDefaults.petLabelSize)
                local petSize = storedPet or OLD_PET
                local captionSize = Size(profileDefaults.captionTextSize) or OLD_CAPTION
                local pendingPet = pending and pending["defaults.petLabelSize"]
                local pendingCaption = pending and pending["defaults.captionTextSize"]
                local petSizeChanged
                if pendingPet ~= nil then
                    petSizeChanged = pendingPet ~= OLD_PET
                elseif storedPet == nil then
                    petSizeChanged = false
                else
                    -- The login conversion scaled both old defaults by one unknown factor.
                    local low = math.max((petSize - 0.5) / OLD_PET, (captionSize - 0.5) / OLD_CAPTION)
                    local high = math.min((petSize + 0.5) / OLD_PET, (captionSize + 0.5) / OLD_CAPTION)
                    petSizeChanged = low > high
                end
                -- A size that the login conversion scales only on one side differs after it.
                if
                    petSizeChanged
                    and (
                        petSize ~= captionSize
                        or (pendingPet ~= nil) ~= (pendingCaption ~= nil)
                        or pendingPet ~= pendingCaption
                    )
                then
                    Own("pet").captionTextSize = petSize
                    if pendingPet ~= nil then
                        pending["categorySettings.pet.captionTextSize"] = pendingPet
                    end
                end
                if next(TableAt(positions, "petLabel") or {}) then
                    local allZone, allX, allY = OldPosition("buffReminder")
                    local petZone, petX, petY = OldPosition("petLabel")
                    if petZone ~= allZone then
                        Own("pet").captionZone = petZone
                    end
                    if petX ~= allX then
                        Own("pet").captionX = petX
                    end
                    if petY ~= allY then
                        Own("pet").captionY = petY
                    end
                end

                -- 8. The login conversion writes the old size paths back, so they move to the new keys.
                if pending then
                    local pendingItem = pending["defaults.itemTextSize"]
                    for item, key in pairs({
                        stackCount = "stackCountTextSize",
                        statLabel = "itemDetailsTextSize",
                        badge = "badgeTextSize",
                    }) do
                        local value = Size(pending["defaults.textSizes." .. item]) or pendingItem
                        if value ~= nil then
                            pending["defaults." .. key] = value
                        end
                    end
                    local oldPaths = {}
                    for path in pairs(pending) do
                        if
                            path == "defaults.itemTextSize"
                            or path == "defaults.petLabelSize"
                            or (type(path) == "string" and path:find("^defaults%.textSizes%."))
                            or (type(path) == "string" and path:find("%.missingTextSize$"))
                        then
                            oldPaths[#oldPaths + 1] = path
                        end
                    end
                    for _, path in ipairs(oldPaths) do
                        local wordPath = path:match("^(.*%.)missingTextSize$")
                        local category = path:match("^categorySettings%.([^.]+)%.")
                        if wordPath and not NO_WORD_CATS[category] then
                            pending[wordPath .. "statusWordTextSize"] = pending[path]
                        end
                        pending[path] = nil
                    end
                    pending["defaults.timerTextSize"] = pending["defaults.countTextSize"]
                    for category, settings in pairs(categorySettings) do
                        if type(settings) == "table" then
                            local path = "categorySettings." .. tostring(category) .. "."
                            if category ~= "loadout" then
                                pending[path .. "timerTextSize"] = pending[path .. "countTextSize"]
                            end
                            if not COUNT_CATS[category] then
                                pending[path .. "countTextSize"] = nil
                            end
                        end
                    end
                end

                -- 9. Clear the old keys.
                ClearKeys(
                    profileDefaults,
                    "textPositions",
                    "textSizes",
                    "itemTextSize",
                    "hideConsumableLabels",
                    "petLabels",
                    "petLabelSize",
                    "showText",
                    "showBuffReminder",
                    "missingTextSize"
                )
                for _, settings in pairs(categorySettings) do
                    ClearKeys(settings, "showText", "showBuffReminder", "missingTextSize")
                end

                -- 10. Each category that draws Count, Stack count, Item details or Badge takes the
                -- All value where it stores none, with its pending size.
                local CATEGORY_LABELS = {
                    {
                        categories = { "raid", "consumable" },
                        keys = { "showCount", "countTextSize", "countZone", "countX", "countY" },
                    },
                    {
                        categories = { "consumable", "utility", "custom" },
                        keys = {
                            "showStackCount",
                            "stackCountTextSize",
                            "stackCountZone",
                            "stackCountX",
                            "stackCountY",
                        },
                    },
                    {
                        categories = { "consumable" },
                        keys = {
                            "showItemDetails",
                            "itemDetailsTextSize",
                            "itemDetailsZone",
                            "itemDetailsX",
                            "itemDetailsY",
                        },
                    },
                    {
                        categories = { "consumable" },
                        keys = { "showBadge", "badgeTextSize", "badgeZone", "badgeX", "badgeY" },
                    },
                }
                for _, entry in ipairs(CATEGORY_LABELS) do
                    for _, key in ipairs(entry.keys) do
                        local value = profileDefaults[key]
                        for _, category in ipairs(entry.categories) do
                            local settings = TableAt(categorySettings, category)
                            if not settings or settings[key] == nil then
                                if value ~= nil then
                                    Own(category)[key] = value
                                end
                                local path = "categorySettings." .. category .. "." .. key
                                if pending and pending[path] == nil then
                                    pending[path] = pending["defaults." .. key]
                                end
                            end
                        end
                        profileDefaults[key] = nil
                        if pending then
                            pending["defaults." .. key] = nil
                        end
                    end
                end
            end
        end,
        -- [88] One group cast mode replaces the choice of each buff and the minimum. A profile
        -- that turned on any buff spends reagents on every buff.
        [88] = function()
            local groupCast = TableAt(profile, "groupCast")
            for _, on in pairs(groupCast or {}) do
                if on == true then
                    EnsureTableAt(profile, "defaults").groupCastMode = "always"
                    break
                end
            end
            profile.groupCast = nil
            ClearKeys(profile.defaults, "groupCastMin")
        end,
        -- [89] Each category that can open a row of alternatives stores its own side. A category
        -- without a side takes the old global side.
        [89] = function()
            local profileDefaults = TableAt(profile, "defaults")
            local side = profileDefaults and profileDefaults.subIconSide
            if side == nil then
                return
            end
            ---@type CategoryName[]
            local categories = BR.ByClient({
                retail = { "consumable", "pet" },
                forever = { "consumable", "pet", "raid", "self", "utility" },
            })
            local categorySettings = EnsureTableAt(profile, "categorySettings")
            for _, category in ipairs(categories) do
                local settings = EnsureTableAt(categorySettings, category)
                if settings.subIconSide == nil then
                    settings.subIconSide = side
                end
            end
            profileDefaults.subIconSide = nil
        end,

        -- [90] Mage food takes its content from the Where choice of each consumable. "all" was the old
        -- "Same as category".
        [90] = function()
            local profileDefaults = TableAt(profile, "defaults")
            local content = profileDefaults and profileDefaults.mageFoodContent
            if content == nil then
                return
            end
            if content == "dungeon" or content == "raid" then
                local consumableContent = EnsureTableAt(profile, "consumableContent")
                if consumableContent.mageFood == nil then
                    consumableContent.mageFood = content
                end
            end
            profileDefaults.mageFoodContent = nil
        end,

        -- [91] The mana gem takes its Show value from its own key, no longer from the Healthstone key. Only a mage
        -- sees the gem, so "casterOnly" showed it always.
        [91] = function()
            local profileDefaults = TableAt(profile, "defaults")
            local mode = profileDefaults and profileDefaults.healthstoneVisibility
            if mode == "always" or mode == "casterOnly" then
                profileDefaults.manaGemVisibility = "always"
            end
        end,

        -- [92] Forever raids lost the 40 and 20 sub-toggles, so the Raid toggle alone controls each raid.
        [92] = function()
            ---@param parent table?
            local function ClearRaidSizes(parent)
                local raidDifficulty = TableAt(parent, "raidDifficulty")
                if not raidDifficulty then
                    return
                end
                raidDifficulty.raid40 = nil
                raidDifficulty.raid20 = nil
                if next(raidDifficulty) == nil then
                    parent.raidDifficulty = nil
                end
            end
            local profileDefaults = TableAt(profile, "defaults")
            ClearRaidSizes(TableAt(profileDefaults, "contentVisibility"))
            ClearRaidSizes(TableAt(profileDefaults, "freeConsumableVisibility"))
            for _, settings in pairs(TableAt(profile, "categorySettings") or {}) do
                ClearRaidSizes(TableAt(settings, "contentVisibility"))
            end
            for _, buff in pairs(TableAt(profile, "customBuffs") or {}) do
                ClearRaidSizes(TableAt(buff, "loadConditions"))
            end
        end,

        -- [93] The sub-icons of a consumable draw their stack count and badge with own settings. Seed them
        -- from the main sizes and from the old badge toggle.
        [93] = function()
            local profileDefaults = TableAt(profile, "defaults")
            local consumable = EnsureTableAt(EnsureTableAt(profile, "categorySettings"), "consumable")
            if profileDefaults and profileDefaults.consumableBadgeOnSubIcons == true then
                consumable.showSubBadge = true
            end
            ClearKeys(profileDefaults, "consumableBadgeOnSubIcons")
            consumable.subStackCountTextSize = consumable.stackCountTextSize
            consumable.subBadgeTextSize = consumable.badgeTextSize
        end,

        -- [94] The login message toggle no longer exists.
        [94] = function()
            profile.showLoginMessages = nil
        end,

        -- [95] Groups replace the main frame, the own frame of a category and the frame of a detached
        -- icon. Each frame becomes one group, so the screen keeps its look. A key that the profile does
        -- not store had its old default, which AceDB did not save.
        [95] = function()
            local OLD_PRIORITY = {
                raid = 1,
                presence = 2,
                targeted = 3,
                self = 4,
                pet = 5,
                consumable = 6,
                custom = 7,
                loadout = 8,
                utility = 9,
            }
            local OLD_Y = {
                raid = 260,
                presence = 220,
                targeted = 180,
                self = 140,
                pet = 100,
                consumable = 60,
                custom = 20,
                loadout = -20,
                utility = -60,
            }
            -- The buffs that a player could detach, with the names of their groups. Frozen: a later buff never enters.
            ---@type table<string, table<string, string>> Category -> setting key -> name
            local DETACHABLE = {
                raid = {
                    attackPower = L["Buff.BattleShout"],
                    bronze = L["Buff.BlessingOfTheBronze"],
                    intellect = L["Buff.ArcaneIntellect"],
                    paladinBlessing = L["Buff.PaladinBlessing"],
                    shadowProtection = L["Buff.ShadowProtection"],
                    skyfury = L["Buff.Skyfury"],
                    spirit = L["Buff.DivineSpirit"],
                    stamina = L["Buff.PowerWordFortitude"],
                    versatility = L["Buff.MarkOfTheWild"],
                },
                presence = {
                    atrophicNumbingPoison = L["Buff.AtrophicNumbingPoison"],
                    devotionAura = L["Buff.DevotionAura"],
                    paladinAura = L["Buff.PaladinAura"],
                    soulstone = L["Buff.Soulstone"],
                },
                targeted = {
                    beacons = L["Group.Beacons"],
                    blisteringScales = L["Buff.BlisteringScales"],
                    earthShieldOthers = L["Buff.EarthShield"],
                    fearWard = L["Buff.FearWard"],
                    oathOfLight = L["Buff.OathOfLight"],
                    sourceOfMagic = L["Buff.SourceOfMagic"],
                    symbioticRelationship = L["Buff.SymbioticRelationship"],
                    thorns = L["Buff.Thorns"],
                    timelessness = L["Buff.Timelessness"],
                    weyrnstone = L["Buff.Weyrnstone"],
                },
                self = {
                    arcaneFamiliar = L["Buff.ArcaneFamiliar"],
                    burningRush = L["Buff.BurningRush"],
                    demonicSacrifice = L["Buff.DemonicSacrificeSoulLink"],
                    detectInvisibility = L["Buff.DetectInvisibility"],
                    dkRunes = L["Group.DKRunes"],
                    druidWrongForm = L["Buff.DruidForm"],
                    evokerAttunement = L["Buff.Attunement"],
                    grimoireOfSacrifice = L["Buff.GrimoireOfSacrifice"],
                    headmastersCharge = L["Buff.HeadmastersCharge"],
                    hunterAspect = L["Buff.HunterAspect"],
                    innerFire = L["Buff.InnerFire"],
                    lightningShield = L["Buff.WaterLightningShield"],
                    mageArmor = L["Buff.MageArmor"],
                    paladinRites = L["Group.PaladinRites"],
                    righteousFury = L["Buff.RighteousFury"],
                    roguePoisons = L["Buff.RoguePoisons"],
                    shadowform = L["Buff.Shadowform"],
                    shadowguard = L["Buff.Shadowguard"],
                    shamanImbue = L["Buff.ShamanImbue"],
                    shamanImbues = L["Group.ShamanImbues"],
                    shamanShields = L["Group.ShamanShields"],
                    skyborneAttunement = L["Buff.SkyborneAttunement"],
                    touchOfWeakness = L["Buff.TouchOfWeakness"],
                    trueshotAura = L["Buff.TrueshotAura"],
                    warlockArmor = L["Buff.WarlockArmor"],
                    warlockStone = L["Buff.WarlockStone"],
                    warriorWrongStance = L["Buff.WarriorStance"],
                },
                pet = {
                    petHappiness = L["Buff.PetHappiness"],
                    petPassive = L["Buff.PetPassive"],
                    pets = L["Group.Pets"],
                },
                consumable = {
                    conjuredFood = L["Buff.ConjuredFood"],
                    conjuredWater = L["Buff.ConjuredWater"],
                    delveFood = L["Buff.DelveFood"],
                    elixir = L["Buff.Elixir"],
                    flask = L["Buff.Flask"],
                    food = L["Buff.Food"],
                    healthstone = L["Buff.Healthstone"],
                    mageFood = L["Buff.MageFood"],
                    manaGem = L["Buff.ManaGem"],
                    misc = L["Buff.MiscConsumable"],
                    rune = L["Buff.AugmentRune"],
                    scroll = L["Buff.Scroll"],
                    soulstoneItem = L["Buff.SoulstoneItem"],
                    weaponBuff = L["Group.WeaponBuff"],
                },
                utility = {
                    camp = L["Buff.Camp"],
                    driveByBuffs = L["Buff.DriveByBuffs"],
                    lowAmmo = L["Buff.LowAmmo"],
                    lowReagents = L["Buff.LowReagents"],
                    refreshmentTable = L["Buff.RefreshmentTable"],
                    repairGear = L["Buff.RepairGear"],
                    sleepingBag = L["Buff.SleepingBag"],
                    soulwell = L["Buff.CreateSoulwell"],
                    tracking = L["Buff.Tracking"],
                },
            }
            local OLD_CATEGORIES = {
                { key = "raid", label = L["Category.Raid"] },
                { key = "presence", label = L["Category.Presence"] },
                { key = "targeted", label = L["Category.Targeted"] },
                { key = "self", label = L["Category.Self"] },
                { key = "pet", label = L["Category.Pet"] },
                { key = "consumable", label = L["Category.Consumable"] },
                { key = "utility", label = L["Category.Utility"] },
                { key = "custom", label = L["Category.Custom"] },
                { key = "loadout", label = L["Category.Loadout"] },
            }
            local GROUP_DEFAULTS = {
                enabled = true,
                sortMode = "fixed",
                layoutDirection = "CENTER",
                iconsPerRow = "off",
                wrapDirection = "forward",
                lineSpacing = 0,
                spacing = BR.ByClient({ retail = 8, forever = 4 }),
            }
            local LAYOUT_KEYS = { "layoutDirection", "iconsPerRow", "wrapDirection", "lineSpacing" }

            local categorySettings = EnsureTableAt(profile, "categorySettings")
            local mainSettings = TableAt(categorySettings, "main") or {}
            local profileDefaults = TableAt(profile, "defaults")
            local defaultSpacing = profileDefaults and tonumber(profileDefaults.spacing)
            local groups = EnsureTableAt(profile, "groups")

            local main = EnsureTableAt(groups, "main")
            for _, key in ipairs(LAYOUT_KEYS) do
                main[key] = mainSettings[key]
            end
            main.position = TableAt(mainSettings, "position")
            main.anchorFrame, main.anchorPoint = mainSettings.anchorFrame, mainSettings.anchorPoint
            main.spacing = defaultSpacing

            local count = 0
            ---@param name string
            ---@param member table
            ---@param position table
            ---@return table
            local function NewGroup(name, member, position)
                count = count + 1
                local group = { name = name, members = { member }, position = position }
                groups["g" .. count] = group
                return group
            end

            local mainCategories = {}
            for index, info in ipairs(OLD_CATEGORIES) do
                local category = info.key
                local settings = TableAt(categorySettings, category) or {}
                if settings.split == true then
                    local saved = TableAt(settings, "position") or {}
                    -- AceDB saved only the axes that differed from the old default.
                    local position = {
                        point = "CENTER",
                        x = tonumber(saved.x) or 0,
                        y = tonumber(saved.y) or OLD_Y[category],
                    }
                    local member = { kind = "category", key = category }
                    local group = NewGroup(info.label, member, position)
                    for _, key in ipairs(LAYOUT_KEYS) do
                        local value = settings[key]
                        if value == nil then
                            value = mainSettings[key]
                        end
                        group[key] = value
                    end
                    group.anchorFrame, group.anchorPoint = settings.anchorFrame, settings.anchorPoint
                    group.spacing = tonumber(settings.spacing) or defaultSpacing
                else
                    local priority = tonumber(settings.priority) or OLD_PRIORITY[category]
                    mainCategories[#mainCategories + 1] = { key = category, priority = priority, index = index }
                end
            end
            table.sort(mainCategories, function(a, b)
                if a.priority == b.priority then
                    return a.index < b.index
                end
                return a.priority < b.priority
            end)
            local mainMembers = {}
            for i, entry in ipairs(mainCategories) do
                mainMembers[i] = { kind = "category", key = entry.key }
            end
            main.members = mainMembers

            ---The category and the name of a detached setting key, or nil for a key that no buff has.
            ---@param key string
            ---@return string? category
            ---@return string? name
            local function DetachedBuff(key)
                for category, names in pairs(DETACHABLE) do
                    if names[key] then
                        return category, names[key]
                    end
                end
                for category, root in pairs({ custom = "customBuffs", loadout = "loadoutReminders" }) do
                    local entry = TableAt(TableAt(profile, root), key)
                    if entry then
                        return category, entry.name
                    end
                end
                return nil, nil
            end

            -- A detached icon showed its frames in one centered row, with the spacing of its category.
            local detached = TableAt(profile, "detachedIcons") or {}
            local detachedKeys = {}
            for key, entry in pairs(detached) do
                if type(key) == "string" and type(entry) == "table" then
                    detachedKeys[#detachedKeys + 1] = key
                end
            end
            table.sort(detachedKeys)
            for _, key in ipairs(detachedKeys) do
                local category, name = DetachedBuff(key)
                local saved = TableAt(detached[key], "position") or {}
                local position = { point = "CENTER", x = tonumber(saved.x) or 0, y = tonumber(saved.y) or 0 }
                if type(name) ~= "string" then
                    name = key
                end
                local group = NewGroup(name, { kind = "buff", key = key }, position)
                group.layoutDirection, group.iconsPerRow = "CENTER", "off"
                group.wrapDirection, group.lineSpacing = mainSettings.wrapDirection, mainSettings.lineSpacing
                local own = category and TableAt(categorySettings, category)
                group.spacing = defaultSpacing
                if own and tonumber(own.spacing) then
                    group.spacing = tonumber(own.spacing)
                end
            end

            for _, settings in pairs(categorySettings) do
                ClearKeys(
                    settings,
                    "split",
                    "priority",
                    "position",
                    "anchorFrame",
                    "anchorPoint",
                    "layoutDirection",
                    "iconsPerRow",
                    "wrapDirection",
                    "lineSpacing",
                    "spacing"
                )
            end
            for i = 1, count do
                local group = groups["g" .. i]
                for key, value in pairs(GROUP_DEFAULTS) do
                    if group[key] == nil then
                        group[key] = value
                    end
                end
            end

            -- An aura tracker with no own spacing drew the Defaults spacing, clamped at 0.
            if defaultSpacing then
                for _, scope in ipairs({ "externals", "combatBuffs" }) do
                    local tracker = EnsureTableAt(profile, scope)
                    if tracker.spacing == nil then
                        tracker.spacing = math.max(0, defaultSpacing)
                    end
                end
            end
            if profileDefaults then
                profileDefaults.spacing = nil
            end
            categorySettings.main = nil
            profile.detachedIcons = nil
        end,

        -- [96] A tracking mode override for a PvP match replaces the hide toggle of each category. A
        -- profile that turned the hide off everywhere keeps its mode in a match.
        [96] = function()
            local allVisibility = TableAt(TableAt(profile, "defaults"), "contentVisibility")
            local categorySettings = TableAt(profile, "categorySettings") or {}
            local hidesAnywhere = not allVisibility or allVisibility.hideInPvPMatch ~= false
            for _, settings in pairs(categorySettings) do
                local visibility = TableAt(settings, "contentVisibility")
                if visibility and visibility.hideInPvPMatch == true then
                    hidesAnywhere = true
                end
            end
            if not hidesAnywhere then
                profile.pvpMatchMode = "default"
            end
            if allVisibility then
                allVisibility.hideInPvPMatch = nil
            end
            for _, settings in pairs(categorySettings) do
                local visibility = TableAt(settings, "contentVisibility")
                if visibility then
                    visibility.hideInPvPMatch = nil
                end
            end
        end,

        -- [97] No code reads a root or an All categories position. The groups and the trackers keep their own.
        [97] = function()
            profile.position = nil
            local profileDefaults = TableAt(profile, "defaults")
            if profileDefaults then
                profileDefaults.position = nil
            end
        end,

        -- [98] The wait between chat requests is always on.
        [98] = function()
            profile.chatRequestCooldown = nil
        end,

        -- [99] Retail takes the spacing and the text sizes of WoW Forever as defaults. A retail profile
        -- keeps the old defaults where it stores no value.
        [99] = function()
            if BR.CLIENT ~= BR.ClientType.Retail then
                return
            end
            ---@param scope table
            ---@param key string
            ---@param value number
            local function Keep(scope, key, value)
                if scope[key] == nil then
                    scope[key] = value
                end
            end
            Keep(EnsureTableAt(EnsureTableAt(profile, "groups"), "main"), "spacing", 8)
            Keep(EnsureTableAt(profile, "externals"), "spacing", 8)
            Keep(EnsureTableAt(profile, "combatBuffs"), "spacing", 8)
            Keep(EnsureTableAt(profile, "defaults"), "statusWordTextSize", 12)
            local categorySettings = EnsureTableAt(profile, "categorySettings")
            for _, category in ipairs({ "consumable", "utility", "custom" }) do
                Keep(EnsureTableAt(categorySettings, category), "stackCountTextSize", 15)
            end
            local consumable = categorySettings.consumable
            Keep(consumable, "badgeTextSize", 15)
            Keep(consumable, "subStackCountTextSize", 15)
            Keep(consumable, "subBadgeTextSize", 15)
        end,

        -- [100] The side of the alternatives inherits from All categories. One side in every category
        -- becomes the shared value. Different sides stay as own values.
        [100] = function()
            ---@type CategoryName[]
            local categories = BR.ByClient({
                retail = { "consumable", "pet" },
                forever = { "consumable", "pet", "raid", "self", "utility" },
            })
            local categorySettings = TableAt(profile, "categorySettings")
            local function SideOf(category)
                local settings = TableAt(categorySettings, category)
                return settings and settings.subIconSide or "BOTTOM"
            end
            local shared = SideOf(categories[1])
            for _, category in ipairs(categories) do
                if SideOf(category) ~= shared then
                    shared = "BOTTOM"
                    break
                end
            end
            if shared ~= "BOTTOM" then
                EnsureTableAt(profile, "defaults").subIconSide = shared
            end
            for _, category in ipairs(categories) do
                if SideOf(category) == shared then
                    ClearKeys(TableAt(categorySettings, category), "subIconSide")
                end
            end
        end,

        -- [101] The Righteous Fury mode becomes one mode per talent group. Both groups keep the old mode.
        [101] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            if profileDefaults.righteousFuryShow == "always" then
                profileDefaults.righteousFuryShow = { spec1 = "always", spec2 = "always" }
            else
                profileDefaults.righteousFuryShow = nil
            end
        end,

        -- [102] The shared media name "None" becomes the saved form of "no sound" in each sound setting.
        [102] = function()
            local buffSounds = TableAt(profile, "buffSounds")
            for key, value in pairs(buffSounds or {}) do
                if value == "None" then
                    buffSounds[key] = nil
                end
            end
            local externals = TableAt(profile, "externals")
            if externals and externals.sound == "None" then
                externals.sound = nil
            end
            local sounds = TableAt(externals, "sounds")
            for key, value in pairs(sounds or {}) do
                if value == "None" then
                    sounds[key] = "__none"
                end
            end
        end,

        -- [103] Each paladin blessing gets its own chat request message, so no code reads the shared one.
        [103] = function()
            ClearKeys(profile.chatRequestMessages, "paladinBlessing")
        end,

        -- [104] A healthstone threshold of 0 replaces the low-stock toggle. An absent threshold meant 1.
        [104] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            if profileDefaults.healthstoneLowStock == true then
                profileDefaults.healthstoneThreshold = profileDefaults.healthstoneThreshold or 1
            else
                profileDefaults.healthstoneThreshold = nil
            end
            profileDefaults.healthstoneLowStock = nil
        end,

        -- [105] One place setting replaces the two reagent toggles. An absent toggle meant on.
        [105] = function()
            local profileDefaults = TableAt(profile, "defaults")
            if not profileDefaults then
                return
            end
            if profileDefaults.reagentRestedOnly == false then
                profileDefaults.reagentPlace = "always"
            elseif profileDefaults.reagentDropWarning == false then
                profileDefaults.reagentPlace = "rested"
            end
            ClearKeys(profileDefaults, "reagentRestedOnly", "reagentDropWarning")
        end,

        -- [106] Touch of Weakness and Shadowguard share one setting key. The settings of an enabled
        -- buff win over those of a disabled one, and Touch of Weakness wins a tie.
        [106] = function()
            local MERGED = "priestRacials"
            local oldKeys = { "touchOfWeakness", "shadowguard" }
            local enabledBuffs = TableAt(profile, "enabledBuffs")
            local sources = {}
            for _, key in ipairs(oldKeys) do
                if enabledBuffs and enabledBuffs[key] == true then
                    sources[#sources + 1] = key
                end
            end
            if #sources == 0 then
                sources = oldKeys
            end
            for _, root in ipairs({ "enabledBuffs", "buffSounds" }) do
                local values = TableAt(profile, root)
                if values then
                    for _, key in ipairs(sources) do
                        if values[MERGED] == nil then
                            values[MERGED] = values[key]
                        end
                    end
                    ClearKeys(values, unpack(oldKeys))
                end
            end

            local groups = TableAt(profile, "groups") or {}
            ---@param key string
            ---@return table? member
            local function MemberOf(key)
                for id in pairs(groups) do
                    for _, member in ipairs(TableAt(TableAt(groups, id), "members") or {}) do
                        if type(member) == "table" and member.kind == "buff" and member.key == key then
                            return member
                        end
                    end
                end
                return nil
            end
            for _, key in ipairs(sources) do
                local member = MemberOf(key)
                if member then
                    member.key = MERGED
                    break
                end
            end
            for id in pairs(groups) do
                local members = TableAt(TableAt(groups, id), "members") or {}
                for i = #members, 1, -1 do
                    local member = members[i]
                    if type(member) == "table" and member.kind == "buff" and tContains(oldKeys, member.key) then
                        table.remove(members, i)
                    end
                end
            end
        end,

        -- [107] The repair reminder always hides in combat.
        [107] = function()
            ClearKeys(profile.defaults, "repairHideInCombat")
        end,
    }

    for step = version + 1, BR.Migrations.DB_VERSION do
        if migrations[step] then
            migrations[step]()
        end
    end
    profile.dbVersion = BR.Migrations.DB_VERSION
end

-- Export strings carry exportVersion from this DB_VERSION on.
local FIRST_STAMPED_EXPORT = 59

---Migrate decoded profile import data and stamp it, as RunProfile does. An unstamped
---string comes from a DB_VERSION below 59 and runs every migration above the floor:
---[49]-[58] only clear or convert keys that a newer string does not carry.
---@param data table Decoded import data
---@param exportVersion number exportVersion of the string, 0 if absent
function BR.Migrations.RunImport(data, exportVersion)
    -- A NaN or infinite version comes only from a crafted string.
    if exportVersion ~= exportVersion or exportVersion == math.huge then
        exportVersion = 0
    end
    if exportVersion < FIRST_STAMPED_EXPORT then
        data.dbVersion = BR.Migrations.MIN_DB_VERSION
    else
        data.dbVersion = math.floor(exportVersion)
    end
    BR.Migrations.RunProfile(data, true)
end

---Migrate every raw profile below DB_VERSION, before AceDB:New. Each profile migrates
---on a copy, so an error keeps the saved original and the other profiles still migrate.
---@param profiles table? Raw BuffRemindersDB.profiles
function BR.Migrations.RunAllProfiles(profiles)
    if type(profiles) ~= "table" then
        return
    end
    for name, profile in pairs(profiles) do
        if type(profile) == "table" and (tonumber(profile.dbVersion) or 0) < BR.Migrations.DB_VERSION then
            -- xpcall runs the handler before the stack unwinds, so the report holds the migration stack.
            local ok, result = xpcall(function()
                local copy = CopyTable(profile)
                BR.Migrations.RunProfile(copy)
                return copy
            end, function(err)
                geterrorhandler()(("BuffReminders: migration of profile %q failed: %s"):format(name, tostring(err)))
            end)
            if ok then
                profiles[name] = result
            end
        end
    end
end
