local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- Versioned SavedVariables migrations. They run on raw profile tables before
-- AceDB:New, so a key with a default reads nil and a nested table can be absent.
--
-- The runner runs each migration in (profile.dbVersion, DB_VERSION] in order,
-- then stamps DB_VERSION. A profile below MIN_DB_VERSION resets to empty.
-- Add a migration as a new numbered entry at the end and increase DB_VERSION.
-- Never renumber an entry. To raise the floor, set MIN_DB_VERSION and delete
-- the migrations at or below it.
-- ============================================================================

BR.Migrations = {}

BR.Migrations.DB_VERSION = 86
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

---Run the pending migrations on one raw profile table and stamp it. A profile below
---MIN_DB_VERSION resets to empty. A profile above DB_VERSION comes from a newer build
---and stays untouched.
---@param profile table Raw profile table
---@param isImport? boolean The profile comes from an import string
function BR.Migrations.RunProfile(profile, isImport)
    local version = tonumber(profile.dbVersion) or 0
    if version > BR.Migrations.DB_VERSION then
        return
    end
    if version < BR.Migrations.MIN_DB_VERSION then
        wipe(profile)
        profile.dbVersion = BR.Migrations.DB_VERSION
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
