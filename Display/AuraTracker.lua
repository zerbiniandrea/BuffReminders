local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- EXTERNALS
-- ============================================================================
-- A present-based display: it shows the defensives and buffs that the player
-- RECEIVES, for example Power Infusion, Bloodlust and Prescience, while they are
-- active. Blizzard's AuraContainer filters and renders, so the display works for
-- auras that the addon cannot read.
--
-- Each spec of SPECS gets its own container, mover and AuraGroup. One AuraGroup holds
-- every enabled spell ID of its scope. Blizzard packs the visible buttons:
-- with five buffs enabled and one active, the row shows one icon, not four gaps.

local min = math.min
local floor = math.floor
local format = string.format
local ipairs = ipairs
local pcall = pcall
local UnitCanAssist = UnitCanAssist
local InVehicle = UnitUsingVehicle or UnitInVehicle

local L = BR.L
local Plain = BR.Secret.Plain
local TEXCOORD_INSET = BR.TEXCOORD_INSET
local GetAspectCropInsets = BR.GetAspectCropInsets

local GetEntries = BR.GetTrackerEntries
local IsScopeEnabled = BR.IsTrackerEnabled
-- Appearance reads go through the resolver, which inherits from the global defaults.
local GetSetting = BR.GetTrackerSetting

local GROUP_KEY = "externals"
-- Blizzard allocates aura frames in batches of 10. This caps how many can be
-- visible at once, not how many can be enabled.
local MAX_FRAMES = 20
-- Test mode cap: enough frames to judge spacing and growth direction, few enough
-- that a player with dozens of buffs does not preview a wall of icons.
local TEST_MODE_CAP = 3
-- Matches the category movers' label size in Movers.lua.
local MOVER_LABEL_SIZE = 11

---@class AuraTrackerSpec
---@field scope AuraTrackerScope
---@field frameName string Global name of the anchor frame
---@field moverKey string Key in the shared mover coordinate popup. Must not equal a buff category key
---@field title string
---@field combatOnly boolean Shows only in combat, while the frames are unlocked, or in test mode

---@type AuraTrackerSpec[]
local SPECS = {
    {
        scope = "externals",
        frameName = "BuffRemindersExternals",
        moverKey = "externals",
        title = L["Externals.Title"],
        combatOnly = false,
    },
    {
        scope = "combatBuffs",
        frameName = "BuffRemindersCombatBuffs",
        moverKey = "combatBuffs",
        title = L["CombatBuffs.Title"],
        combatOnly = true,
    },
}

-- Test mode previews through the REAL container with no spell-ID filter, so the
-- current buffs of the player render, capped low. Fake icons cannot match the
-- packing of Blizzard, because button geometry is secret.
local testMode = false

---A suffix-free countdown formatter, built once and handed to SetDurationText.
---
---Blizzard's DefaultAuraDurationFormatter is a SecondsFormatter, which always names
---its unit. Its "abbreviation" setting only picks the form ("13 Seconds", "13 sec",
---"13 s"). A NumericRuleFormatter takes raw format strings, so this one renders a
---bare number under a minute and m:ss above it.
local function BuildDurationFormatter()
    local ok, formatter = pcall(function()
        local f = C_StringUtil.CreateNumericRuleFormatter()
        f:SetBreakpoints({
            {
                threshold = 0,
                format = "%d",
                step = 1,
                -- Round up, so a buff with 0.4s left reads "1" rather than "0".
                rounding = Enum.NumericRuleFormatRounding.Up,
            },
            {
                threshold = 60,
                format = "%d:%02d",
                components = {
                    { div = 60, step = 1, rounding = Enum.NumericRuleFormatRounding.Down },
                    { mod = 60, step = 1, rounding = Enum.NumericRuleFormatRounding.Down },
                },
            },
        })
        return f
    end)
    return ok and formatter or nil
end

local durationFormatter

---@class CasterNameSide
---@field from string
---@field to string
---@field justify JustifyHorizontal
---@field dx number
---@field dy number

-- dx/dy point away from the icon and scale the gap.
---@type table<IconSide, CasterNameSide>
local CASTER_NAME_SIDES = {
    TOP = { from = "BOTTOM", to = "TOP", justify = "CENTER", dx = 0, dy = 1 },
    BOTTOM = { from = "TOP", to = "BOTTOM", justify = "CENTER", dx = 0, dy = -1 },
    LEFT = { from = "RIGHT", to = "LEFT", justify = "RIGHT", dx = -1, dy = 0 },
    RIGHT = { from = "LEFT", to = "RIGHT", justify = "LEFT", dx = 1, dy = 0 },
}
local CASTER_NAME_GAP = 2

local function Round(value)
    return floor(value + 0.5)
end

-- Flow-layout state per growth direction. `corner` is the fixed start point of the
-- run. `vertical` puts the flow's primary axis on the vertical, which is what makes
-- UP and DOWN stack a column. The cross-axis direction only picks the side a wrapped
-- line goes to, and no maximum line size is set, so every icon stays on one line.
local GROWTH = {
    RIGHT = { corner = "TOPLEFT", h = "Right", v = "Down" },
    LEFT = { corner = "TOPRIGHT", h = "Left", v = "Down" },
    DOWN = { corner = "TOPLEFT", h = "Right", v = "Down", vertical = true },
    UP = { corner = "BOTTOMLEFT", h = "Right", v = "Up", vertical = true },
}

-- ============================================================================
-- ASSISTABILITY GATE
-- ============================================================================
-- AuraContainerUtil.CanApplyIdentityCandidateFilters applies includeSpellIDs to a
-- helpful aura only while UnitCanAssist holds, and the check fails OPEN: the aura
-- then passes on its filter string alone, so this group renders every buff on the
-- player wearing the tracked buffs' styling. Membership is cached per aura instance
-- and UNIT_AURA re-parses only what changed, so the wrong set outlives the window
-- that caused it.

-- Period, minimum wait and give-up point of the settle watch. The restore lands a
-- measurable moment after the event that ends the window, so a probe taken on the
-- event itself still reads degraded.
local SETTLE_PERIOD = 0.1
local SETTLE_MIN_TICKS = 5
local SETTLE_MAX_TICKS = 20

---True while the engine honors this group's spell-ID filters.
---
---UnitUsingVehicle over UnitInVehicle: it also reads true across the boarding and
---exiting transitions, where the filters are already degraded.
---
---An unreadable UnitCanAssist counts as assistable, against the addon's usual
---fail-closed default. This display exists to run in combat, so a secret return
---must not blank it for a whole fight.
---@return boolean
local function IsAssistable()
    if InVehicle("player") then
        return false
    end
    local ok, canAssist = pcall(UnitCanAssist, "player", "player")
    return not (ok and Plain(canAssist) == false)
end

-- Every event that ends a restricted context or a degraded window. A denied restyle
-- otherwise stays stale until the next settings change, and a degraded parse sticks
-- until something forces a rebuild.
local liftWatcher = CreateFrame("Frame")
BR.Client.RegisterEvent(liftWatcher, "PLAYER_REGEN_ENABLED")
BR.Client.RegisterEvent(liftWatcher, "ENCOUNTER_END")
BR.Client.RegisterEvent(liftWatcher, "PLAYER_ENTERING_WORLD")
BR.Client.RegisterEvent(liftWatcher, "ZONE_CHANGED_NEW_AREA")
-- Cinematics drop the player's assistability, and UNIT_FACTION on the player is the
-- only edge that an in-world cutscene fires. UNIT_FLAGS does not fire. CINEMATIC_STOP and
-- STOP_MOVIE cover the skip paths, whose faction restore can order ahead of it.
BR.Client.RegisterEvent(liftWatcher, "CINEMATIC_STOP")
BR.Client.RegisterEvent(liftWatcher, "STOP_MOVIE")
BR.Client.RegisterEvent(liftWatcher, "UNIT_FACTION", "player")
-- A ride keeps assistability down from the BOARDING transition to well past the
-- exit, so ENTERING counts as an edge of its own.
BR.Client.RegisterEvent(liftWatcher, "UNIT_ENTERING_VEHICLE", "player")
BR.Client.RegisterEvent(liftWatcher, "UNIT_ENTERED_VEHICLE", "player")
BR.Client.RegisterEvent(liftWatcher, "UNIT_EXITED_VEHICLE", "player")

local RECOVERY_EVENTS = {
    CINEMATIC_STOP = true,
    STOP_MOVIE = true,
    UNIT_FACTION = true,
    UNIT_ENTERING_VEHICLE = true,
    UNIT_ENTERED_VEHICLE = true,
    UNIT_EXITED_VEHICLE = true,
}

-- ============================================================================
-- BUTTON LOOK
-- ============================================================================
-- Shared by the real buttons and the preview samples, so that the preview draws the same look.

---@class TrackerRegions
---@field border Texture
---@field icon Texture
---@field cooldown Cooldown
---@field textHost Frame
---@field duration FontString
---@field count FontString
---@field casterHost Frame
---@field casterName FontString

---@return NumericRuleFormatter|false formatter false when the client rejects it
local function DurationFormatter()
    if durationFormatter == nil then
        durationFormatter = BuildDurationFormatter() or false
    end
    return durationFormatter
end

---Icon dimensions from config. A button reports its size as secret numbers, and
---arithmetic on them throws.
---@param scope AuraTrackerScope
---@return number width
---@return number height
local function IconDimensions(scope)
    local height = GetSetting(scope, "iconSize")
    if GetSetting(scope, "squareIcon") then
        return height, height
    end
    return GetSetting(scope, "iconWidth") or height, height
end

---@param button Frame
---@param cooldownCounts boolean True: the cooldown draws the countdown, so no Lua writes it
---@return TrackerRegions
local function CreateRegions(button, cooldownCounts)
    local border = button:CreateTexture(nil, "BACKGROUND")
    border:SetColorTexture(0, 0, 0, 1)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(button)

    -- The radial sweep over the icon. CooldownFrameTemplate carries the swipe
    -- texture, and a bare Cooldown frame draws nothing. Reverse: the swipe UNCOVERS
    -- the icon as the time runs out.
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate") --[[@as Cooldown]]
    cooldown:SetAllPoints(icon)
    cooldown:SetDrawEdge(false)
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(not cooldownCounts)

    -- The swipe is a child FRAME, so it draws over every region of the button
    -- itself. Text goes on a carrier above it, or the sweep covers the countdown.
    local textHost = CreateFrame("Frame", nil, button)
    textHost:SetAllPoints(button)
    textHost:SetFrameLevel(cooldown:GetFrameLevel() + 1)
    -- The button owns the mouse for the tooltip. A carrier that takes motion sits
    -- between the cursor and the button and eats it.
    textHost:EnableMouse(false)

    local duration ---@type FontString
    if cooldownCounts then
        duration = cooldown:GetCountdownFontString()
        local formatter = DurationFormatter()
        if formatter then
            cooldown:SetCountdownFormatter(formatter)
        end
    else
        duration = textHost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        duration:SetPoint("CENTER", button, "CENTER", 0, 0)
        duration:SetJustifyH("CENTER")
    end

    local count = textHost:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)

    local casterHost = CreateFrame("Frame", nil, textHost)
    casterHost:SetAllPoints(button)
    local casterName = casterHost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    casterName:SetWordWrap(false)

    ---@type TrackerRegions
    return {
        border = border,
        icon = icon,
        cooldown = cooldown,
        textHost = textHost,
        duration = duration,
        count = count,
        casterHost = casterHost,
        casterName = casterName,
    }
end

---The offset of the caster name from the side of the icon that it sits on.
---@param scope AuraTrackerScope
---@return CasterNameSide anchor
---@return number x
---@return number y
local function CasterNameOffset(scope)
    local anchor = CASTER_NAME_SIDES[GetSetting(scope, "casterNamePosition")]
    local x = anchor.dx * CASTER_NAME_GAP + GetSetting(scope, "casterNameOffsetX")
    local y = anchor.dy * CASTER_NAME_GAP + GetSetting(scope, "casterNameOffsetY")
    return anchor, x, y
end

---Apply the look of a scope to the regions of a button.
---@param scope AuraTrackerScope
---@param button Frame
---@param regions TrackerRegions
local function StyleRegions(scope, button, regions)
    local width, height = IconDimensions(scope)
    local borderSize = GetSetting(scope, "borderSize")

    button:SetSize(width, height)

    -- The base crop hides texture edge artifacts, and iconZoom adds to it. The insets
    -- follow the aspect, so a non-square icon shows a centered slice and does not
    -- stretch. Blizzard's per-aura update only calls SetTexture, so the crop
    -- survives every icon swap.
    local inset = TEXCOORD_INSET + GetSetting(scope, "iconZoom") / 100
    local artWidth = math.max(1, width - 2 * borderSize)
    local artHeight = math.max(1, height - 2 * borderSize)
    local xInset, yInset = GetAspectCropInsets(inset, artWidth, artHeight)
    regions.icon:SetTexCoord(xInset, 1 - xInset, yInset, 1 - yInset)
    regions.icon:SetAlpha(GetSetting(scope, "iconAlpha"))

    -- The call stores nothing on the region, because per-button state on this subtree goes forbidden.
    BR.DisplayFonts.ApplyPixels(regions.duration, GetSetting(scope, "durationSize"))

    -- SetDrawSwipe, not Hide: Blizzard calls SetCooldown on this frame on every
    -- aura refresh, and that call re-shows the frame. Swipe drawing is persistent
    -- cooldown style, which SetCooldown leaves alone. The frame must also stay
    -- registered: it is the button's duration SOURCE, so an unregister takes the
    -- countdown text away with the swipe.
    if regions.cooldown.SetDrawSwipe then
        regions.cooldown:SetDrawSwipe(GetSetting(scope, "showSwipe"))
    end

    -- The border lies inside the button, the same as on the reminder icons.
    regions.icon:ClearAllPoints()
    if borderSize > 0 then
        regions.icon:SetPoint("TOPLEFT", borderSize, -borderSize)
        regions.icon:SetPoint("BOTTOMRIGHT", -borderSize, borderSize)
        regions.border:ClearAllPoints()
        regions.border:SetAllPoints()
        regions.border:Show()
    else
        regions.icon:SetAllPoints()
        regions.border:Hide()
    end

    -- Blizzard writes the caster, whose identity is secret in restricted contexts.
    local casterName = regions.casterName
    local anchor, x, y = CasterNameOffset(scope)
    BR.DisplayFonts.ApplyPixels(casterName, GetSetting(scope, "casterNameSize"))
    casterName:ClearAllPoints()
    if anchor.dy ~= 0 then
        -- Two anchors cap the name at the icon width, and the missing word wrap
        -- truncates it, so it never covers a neighbor in a row.
        casterName:SetPoint(anchor.from .. "LEFT", button, anchor.to .. "LEFT", x, y)
        casterName:SetPoint(anchor.from .. "RIGHT", button, anchor.to .. "RIGHT", x, y)
    else
        casterName:SetPoint(anchor.from, button, anchor.to, x, y)
    end
    casterName:SetJustifyH(anchor.justify)
    regions.casterHost:SetShown(GetSetting(scope, "showCasterName"))
end

---@class AuraTracker
---@field Refresh fun()
---@field SetUnlocked fun(unlocked: boolean)
---@field OnLiftEvent fun(event: string)
---@field ApplyVisibility fun()

---@param spec AuraTrackerSpec
---@return AuraTracker
local function CreateTracker(spec)
    local scope = spec.scope
    local moverKey = spec.moverKey

    local function Entries()
        return GetEntries(scope)
    end

    local function IsEnabled()
        return IsScopeEnabled(scope)
    end

    local function Setting(key)
        return GetSetting(scope, key)
    end

    local anchorFrame, container
    -- Regions the addon creates, per button. State lives here, never on the button.
    -- Weak keys: Blizzard owns the buttons' lifetime.
    ---@type table<Frame, TrackerRegions>
    local buttonRegions = setmetatable({}, { __mode = "k" })
    -- Set when a reconfigure or restyle was denied, so the lift watcher retries.
    local applyPending = false

    ---Union of the spell IDs of every enabled entry.
    ---
    ---The second return is the ENTRY count, not the spell-ID count: it sizes the frame
    ---pool, and the IDs of one entry are mutually exclusive in practice (one Bloodlust
    ---variant at a time), so an ID count over-allocates.
    ---@return table<number, boolean> map
    ---@return number entryCount
    local function BuildSpellIDMap()
        local enabled = BR.profile[scope].entries
        local map, entryCount = {}, 0
        if not enabled then
            return map, entryCount
        end

        for _, entry in ipairs(Entries()) do
            if enabled[entry.key] then
                entryCount = entryCount + 1
                for _, spellID in ipairs(entry.spellIDs) do
                    map[spellID] = true
                end
            end
        end

        return map, entryCount
    end

    ---Apply the configured look to one button. The call is legal at frame creation only.
    ---While auras are secret, the whole button subtree is forbidden, the addon's own
    ---regions included. So a later call is denied, and callers pcall it.
    local function StyleButton(button)
        local regions = buttonRegions[button]
        if not regions then
            return
        end

        StyleRegions(scope, button, regions)

        -- Last, because these are the calls most likely to be denied: a denial must not
        -- cost the styling above. The engine draws the tooltip for an aura the addon
        -- cannot read, and it needs mouse motion on the button. Clicks stay off in both
        -- states, so the icons never take a click away from what is under them.
        button:SetMouseClickEnabled(false)
        button:SetMouseMotionEnabled(Setting("showTooltips") == true)
    end

    ---The one window where addon code can decorate a button: the frame provider calls
    ---this before applying the access restriction that forbids the subtree.
    local function InitializeButton(button)
        -- The addon owns the countdown text, so the swipe must not print a second one.
        local regions = CreateRegions(button, false)
        buttonRegions[button] = regions

        button:SetIcon(regions.icon)
        button:SetDurationCooldown(regions.cooldown)

        -- SetDurationText stamps SecretAspect.Text/Alpha/VertexColor on this
        -- fontstring. Blizzard writes and counts it down, and the addon must never read it
        -- back. That timer is the one piece of data the addon cannot obtain in a
        -- restricted context, so it is not optional.
        --
        -- The addon owns the placement and the font, and Blizzard owns the string. The
        -- `textFormatter` option decides how it renders. If the client rejects the
        -- formatter or the option, the stock "42 s" formatter applies.
        local formatter = DurationFormatter()
        if
            not (
                formatter
                and pcall(button.SetDurationText, button, regions.duration, {
                    textFormatter = formatter,
                })
            )
        then
            button:SetDurationText(regions.duration)
        end

        button:SetApplicationCount(regions.count)
        -- Registered once, like the countdown. The setting toggles the carrier, because
        -- Blizzard owns the fontstring's own visibility once it writes the name.
        button:SetCasterName(regions.casterName, { useClassColors = true })

        StyleButton(button)
    end

    ---The frame this display is attached to, chosen in the mover coordinate popup.
    ---@return Region? frame, string? point nil when unset, or when the frame does not exist
    local function ResolveAnchor()
        local frame = BR.ResolveAnchorFrame(BR.profile[scope].anchorFrame)
        if frame then
            return frame, BR.profile[scope].anchorPoint or "CENTER"
        end
        return nil, nil
    end

    ---The corner of this display that meets the anchor frame's point. Growth has no
    ---centered value, so the CENTER column of the map never applies.
    ---@param point string Anchor point on the anchor frame
    ---@return string
    local function SelfPoint(point)
        local map = BR.EXT_DIRECTION_ANCHORS[point]
        return map and map[BR.profile[scope].growDirection] or point
    end

    ---Where the display sits now, in the coordinates it is saved in: relative to the
    ---anchor frame when one is set, otherwise to the center of the screen.
    ---@return number? x, number? y, string? selfPoint, table? parent, string? parentPoint
    local function ComputeCoords()
        local parent, point = ResolveAnchor()
        if parent and point then
            local selfPoint = SelfPoint(point)
            local x, y = BR.Movers.AnchoredOffsets(anchorFrame, selfPoint, parent, point)
            if not x or not y then
                -- The anchor frame has no laid-out rect yet. The next refresh then saves
                -- screen coordinates against the anchor, which moves the display.
                return nil
            end
            return x, y, selfPoint, parent, point
        end
        local cx, cy = anchorFrame:GetCenter()
        local px, py = UIParent:GetCenter()
        if not cx or not px then
            return nil
        end
        return Round(cx - px), Round(cy - py)
    end

    ---Persist the position after a drag. An anchored display keeps its anchor: the
    ---offsets are recomputed against the anchor frame, so a nudge never converts the
    ---display back to screen coordinates.
    local function SavePosition()
        local x, y, selfPoint, parent, point = ComputeCoords()
        if not x or not y then
            return
        end
        -- Screen placement is stored center-relative, like every category frame, so the
        -- coordinates typed in the popup mean the same thing on both.
        BR.profile[scope].position = { point = "CENTER", x = x, y = y }
        anchorFrame:ClearAllPoints()
        if parent then
            anchorFrame:SetPoint(selfPoint, parent, point, x, y)
        else
            anchorFrame:SetPoint("CENTER", UIParent, "CENTER", x, y)
        end
        BR.Movers.SyncPopupCoords(moverKey, x, y)
    end

    local function ApplyPosition()
        local position = BR.profile[scope].position
        local x, y = position.x or 0, position.y or 0
        local parent, point = ResolveAnchor()
        anchorFrame:ClearAllPoints()
        if parent and point then
            anchorFrame:SetPoint(SelfPoint(point), parent, point, x, y)
        else
            -- Older saves carry the screen point the drag left behind, so it still
            -- drives both sides of the anchor.
            local screenPoint = position.point or "CENTER"
            anchorFrame:SetPoint(screenPoint, UIParent, screenPoint, x, y)
        end
    end

    ---Caption under the mover, matching the category movers.
    local function UpdateMoverCaption()
        local mover = anchorFrame and anchorFrame.mover
        if not mover then
            return
        end
        local settings = BR.profile[scope]
        local dir = settings.growDirection
        local label = BR.Movers.AnchorFrameLabel(settings.anchorFrame)
        mover.anchorText:SetText(
            label and format(L["Mover.AnchorGrowthFrame"], dir, label) or format(L["Mover.AnchorGrowth"], dir)
        )
    end

    ---Growth is flow-layout state of the container, and unlike per-button styling it is
    ---public. The setters are SetFlowLayout* since 68914 and SetAuraLayout* before, so
    ---each call resolves the name. Direction values are AnchorUtil.FlowDirection
    ---members, and no centered growth exists. The flow layout places buttons from its
    ---INTERNAL anchor point (default TOPLEFT), apart from the container's own anchor.
    ---The same corner must feed both, or the first icon lands on the wrong side of the mover.
    local function ApplyGrowth(settings)
        local growth = GROWTH[settings.growDirection]
        container:ClearAllPoints()
        container:SetPoint(growth.corner, anchorFrame, growth.corner)

        local setAnchor = container.SetFlowLayoutAnchorPoint or container.SetAuraLayoutAnchorPoint
        if setAnchor then
            setAnchor(container, growth.corner)
        end

        -- SetFlowLayoutAxis has no pre-68914 name. Without it the primary axis stays
        -- horizontal, so UP and DOWN degrade to a row instead of faulting.
        local axes = AnchorUtil and AnchorUtil.FlowLayoutAxis
        if axes and container.SetFlowLayoutAxis then
            container:SetFlowLayoutAxis(growth.vertical and axes.Vertical or axes.Horizontal)
        end

        local directions = AnchorUtil and AnchorUtil.FlowDirection
        local setGrowth = container.SetFlowLayoutGrowthDirection or container.SetAuraLayoutGrowthDirection
        if directions and setGrowth then
            setGrowth(container, directions[growth.h], directions[growth.v])
        end
    end

    local settleTicker
    local recoveryPending = false
    local WatchForSettle, ScheduleRecovery

    ---True while the display must stay hidden. Test mode drops the spell-ID filter
    ---entirely, so it has nothing to degrade.
    ---@return boolean
    local function IsSuppressed()
        return not testMode and not IsAssistable()
    end

    ---True while a combat-only display waits for combat. The frames still show while
    ---unlocked, so the mover stays draggable.
    ---@return boolean
    local function IsWaitingForCombat()
        return spec.combatOnly and not testMode and not BR.GameContext.IsInCombat() and BR.Display.IsFrameLocked()
    end

    ---Hide or show without touching the container's config. A reparse taken while
    ---assistability is down re-bakes the unfiltered set.
    local function ApplyVisibility()
        if anchorFrame then
            anchorFrame:SetShown(IsEnabled() and not IsSuppressed() and not IsWaitingForCombat())
        end
    end

    local function StopSettleWatch()
        if settleTicker then
            settleTicker:Cancel()
            settleTicker = nil
        end
    end

    ---Push the current config into the container. Every button-touching call here can
    ---be denied while auras are secret. A denial is flagged and retried on the next lift.
    ---The client cannot remove an AuraGroup, so an entry change reconfigures the filters.
    local function ApplyConfig()
        if not container then
            return
        end

        local settings = BR.profile[scope]
        local map, entryCount = BuildSpellIDMap()
        local width, height = IconDimensions(scope)

        -- The Hide/Show pair around the reconfigure is what makes a filter change take
        -- effect: a live group keeps serving the set it parsed, and
        -- AuraContainerPrivateMixin:OnShow_Intrinsic is the call that forces a full
        -- reparse. Without it, ticking a buff that is already on the player shows
        -- nothing until the aura is reapplied.
        local ok = pcall(function()
            container:Hide()
            if testMode then
                -- No candidate filters at all: any HELPFUL aura on the player qualifies,
                -- so the preview has something to show regardless of what is enabled.
                container:SetAuraGroupCandidateFilters(GROUP_KEY, {})
                container:SetAuraGroupMaxFrameCount(GROUP_KEY, TEST_MODE_CAP)
            else
                container:SetAuraGroupCandidateFilters(GROUP_KEY, { includeSpellIDs = map })
                container:SetAuraGroupMaxFrameCount(GROUP_KEY, min(entryCount, MAX_FRAMES))
            end
            -- elementWidth/Height feed only the flow math (packing, spacing). StyleButton's
            -- SetSize gives the visible size. The two must agree.
            container:SetAuraGroupLayout(GROUP_KEY, {
                elementSpacing = Setting("spacing"),
                elementWidth = width,
                elementHeight = height,
            })
            ApplyGrowth(settings)
        end)

        -- Outside the pcall above: a denial part-way through the reconfigure must not
        -- leave the container hidden for the rest of the session.
        if not pcall(container.Show, container) then
            ok = false
        end

        for button in pairs(buttonRegions) do
            if not pcall(StyleButton, button) then
                ok = false
            end
        end

        applyPending = not ok
    end

    ---The green drag box, matching the category movers in Movers.lua. A frame of its own
    ---rather than a texture on the anchor: it needs HIGH strata to sit above the icons,
    ---and HIGH strata on the anchor drags the container's whole subtree up with it.
    local function CreateMover()
        local mover = CreateFrame("Frame", nil, anchorFrame)
        mover:SetAllPoints()
        mover:SetFrameStrata("HIGH")
        mover:EnableMouse(true)
        mover:RegisterForDrag("LeftButton")

        local bg = mover:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0.7, 0, 0.6)

        local label = mover:CreateFontString(nil, "OVERLAY")
        label:SetPoint("BOTTOM", mover, "TOP", 0, 4)
        mover.label = label

        local anchorText = mover:CreateFontString(nil, "OVERLAY")
        anchorText:SetPoint("TOP", mover, "BOTTOM", 0, -4)
        mover.anchorText = anchorText

        -- The mover is built once, so font setting changes must be pushed to its
        -- labels explicitly. The frame belongs to the addon, not to a forbidden
        -- button subtree, so the apply is safe.
        function mover:UpdateFont()
            BR.DisplayFonts.Apply(self.label, MOVER_LABEL_SIZE)
            BR.DisplayFonts.Apply(self.anchorText, MOVER_LABEL_SIZE)
        end
        -- Must run before SetText: SetText on a font-less FontString raises an error.
        mover:UpdateFont()

        label:SetTextColor(0.4, 1, 0.4, 1)
        label:SetText(spec.title)
        anchorText:SetTextColor(0.4, 1, 0.4, 1)

        BR.SetupTooltip(mover, spec.title, L["Mover.DragTooltip"])

        local function FinishDrag()
            mover.isDragging = false
            mover:SetScript("OnUpdate", nil)
            anchorFrame:StopMovingOrSizing()
            SavePosition()
        end

        mover:SetScript("OnDragStart", function(self)
            GameTooltip:Hide()
            self.isDragging = true
            anchorFrame:StartMoving()
            self:SetScript("OnUpdate", function()
                local x, y = ComputeCoords()
                if x then
                    BR.Movers.SyncPopupCoords(moverKey, x, y)
                end
            end)
        end)
        mover:SetScript("OnDragStop", FinishDrag)
        mover:SetScript("OnHide", function(self)
            if self.isDragging then
                FinishDrag()
            end
        end)

        mover:SetScript("OnMouseUp", function(self, button)
            if self.isDragging or button ~= "LeftButton" then
                return
            end
            if BR.Movers.ShownCoordinatePopupFor(moverKey) then
                BR.Movers.HideCoordinatePopup(moverKey)
            else
                BR.Movers.ShowCoordinatePopup(moverKey, self)
            end
        end)

        mover:Hide()
        return mover
    end

    local function EnsureFrames()
        if container then
            return true
        end

        -- Guarded separately from the container: if the container ever fails to build,
        -- this is retried from the lift watcher and from VisualsRefresh, and a second
        -- anchor orphans the previous one under the same global name (WoW frames are
        -- never collected) along with its textures and fontstring.
        if not anchorFrame then
            -- The container's parent is a plain frame that the addon owns: the mover must
            -- live OUTSIDE the button subtree, and a frame anchored *to* a container
            -- inherits its layout restrictions.
            anchorFrame = CreateFrame("Frame", spec.frameName, UIParent)
            anchorFrame:SetSize(IconDimensions(scope))
            anchorFrame:SetMovable(true)
            anchorFrame:SetClampedToScreen(true)
            ApplyPosition()
        end

        -- Its own step, so a mover that failed to build is retried on the next refresh
        -- instead of leaving the anchor permanently moverless (every later refresh then
        -- faults on it, and the display stays undraggable for the session).
        if not anchorFrame.mover then
            anchorFrame.mover = CreateMover()
        end

        local ok = pcall(function()
            container = CreateFrame("AuraContainer", nil, anchorFrame, "CustomAuraContainerTemplate")
            container:SetSize(1, 1)
            ApplyGrowth(BR.profile[scope])
            container:AddAuraGroup(GROUP_KEY, "HELPFUL", {
                maxFrameCount = MAX_FRAMES,
                candidateFilters = { includeSpellIDs = BuildSpellIDMap() },
                initializeFrame = InitializeButton,
                layout = { elementSpacing = Setting("spacing") },
            })
            container:SetUnit("player")
            container:UpdateAllAuras()
        end)

        if not ok then
            container = nil
            applyPending = true
        end
        return container ~= nil
    end

    ---Show the mover with the global frame lock. Hidden, it takes no mouse input, so
    ---the display never eats clicks while locked.
    local function SetUnlocked(unlocked)
        -- The frame lock owns every category, so this must not fault before the display
        -- is built, or when its mover failed to build.
        local mover = anchorFrame and anchorFrame.mover
        if not mover then
            return
        end
        local shown = unlocked and IsEnabled()
        mover:SetShown(shown)
        ApplyVisibility()
        if not shown then
            BR.Movers.HideCoordinatePopup(moverKey)
        end
    end

    local function Refresh()
        if not IsEnabled() then
            StopSettleWatch()
            if anchorFrame then
                anchorFrame:Hide()
            end
            BR.Movers.HideCoordinatePopup(moverKey)
            return
        end

        if not EnsureFrames() then
            return
        end

        ApplyPosition()
        anchorFrame:SetSize(IconDimensions(scope))
        anchorFrame.mover:UpdateFont()
        UpdateMoverCaption()
        ApplyConfig()
        local suppressed = IsSuppressed()
        anchorFrame:SetShown(not suppressed and not IsWaitingForCombat())
        if suppressed then
            -- The display restores itself from here, whichever path suppressed it:
            -- nothing else announces the moment assistability comes back.
            WatchForSettle()
        end
        -- Re-sync the handle: the display can be created or enabled while the frames
        -- are already unlocked, in which case SetFrameLocked fired long before.
        SetUnlocked(not BR.Display.IsFrameLocked())
    end

    ---Wait out a restore that no event announces. Armed only while suppressed, and it
    ---self-cancels on the first clean probe. A watch that times out leaves the display
    ---hidden. The next trigger edge re-arms it.
    function WatchForSettle()
        if settleTicker then
            return
        end
        local ticks = 0
        settleTicker = C_Timer.NewTicker(SETTLE_PERIOD, function()
            ticks = ticks + 1
            if ticks < SETTLE_MIN_TICKS or not IsAssistable() then
                if ticks >= SETTLE_MAX_TICKS then
                    StopSettleWatch()
                end
                return
            end
            StopSettleWatch()
            ScheduleRecovery()
        end)
    end

    ---Repair the display after a window that degraded the filters. Deferred one tick so
    ---the transition ends first, and coalesced so a start-and-end burst costs one pass.
    function ScheduleRecovery()
        if recoveryPending then
            return
        end
        recoveryPending = true
        C_Timer.After(0, function()
            recoveryPending = false
            if not (container and IsEnabled()) then
                return
            end
            if IsSuppressed() then
                -- A reconfigure taken now re-bakes the unfiltered set. If this was the
                -- last trigger edge, nothing else repairs it.
                ApplyVisibility()
                WatchForSettle()
                return
            end
            StopSettleWatch()
            Refresh()
        end)
    end

    ---@param event string
    local function OnLiftEvent(event)
        if RECOVERY_EVENTS[event] then
            if container and IsEnabled() then
                -- Hide on the event, repair on the next tick. Deferring the hide too
                -- reads as a visible flash of the full buff set.
                ApplyVisibility()
                ScheduleRecovery()
            end
            return
        end
        -- PLAYER_ENTERING_WORLD doubles as first-run creation: the profile is seeded by
        -- then, and creating out of combat keeps the initial styling out of the deferred path.
        if event == "PLAYER_ENTERING_WORLD" or (applyPending and IsEnabled()) then
            -- A loading screen can land mid-transition (teleported out of a vehicle) with
            -- no later edge guaranteed. Refresh arms the settle watch when it suppresses,
            -- so this doubles as the safety net for a missed exit.
            Refresh()
        end
    end

    -- Anchor assignment happens in the shared mover coordinate popup, the same place
    -- every category is anchored from. This display keeps its own settings table, so
    -- the popup drives it through these calls instead of writing categorySettings.
    BR.Movers.RegisterTarget(moverKey, {
        -- Live coordinates, not the stored ones: a save that predates the anchor option
        -- holds offsets from whatever screen point the drag left behind, and the popup
        -- writes center-relative ones. Reading the frame keeps both in the same space.
        GetPosition = function()
            if anchorFrame then
                local x, y = ComputeCoords()
                if x then
                    return { x = x, y = y }
                end
            end
            return BR.profile[scope].position
        end,
        SetPosition = function(x, y)
            BR.profile[scope].position = { point = "CENTER", x = x, y = y }
            if anchorFrame then
                ApplyPosition()
            end
        end,
        GetAnchor = function()
            local settings = BR.profile[scope]
            return settings.anchorFrame, settings.anchorPoint
        end,
        SetAnchorFrame = function(name)
            BR.profile[scope].anchorFrame = name
        end,
        SetAnchorPoint = function(point)
            BR.profile[scope].anchorPoint = point
            if anchorFrame then
                ApplyPosition()
            end
        end,
        UpdateLabel = UpdateMoverCaption,
    })

    return {
        Refresh = Refresh,
        SetUnlocked = SetUnlocked,
        OnLiftEvent = OnLiftEvent,
        ApplyVisibility = ApplyVisibility,
    }
end

---@type AuraTracker[]
local trackers = {}
for _, spec in ipairs(SPECS) do
    trackers[#trackers + 1] = CreateTracker(spec)
end

local function RefreshAll()
    for _, tracker in ipairs(trackers) do
        tracker.Refresh()
    end
end

liftWatcher:SetScript("OnEvent", function(_, event)
    for _, tracker in ipairs(trackers) do
        tracker.OnLiftEvent(event)
    end
end)

local function ApplyAllVisibility()
    for _, tracker in ipairs(trackers) do
        tracker.ApplyVisibility()
    end
end

-- GameContext flips its combat flag on these events, and the next frame reads the new value.
local combatWatcher = CreateFrame("Frame")
BR.Client.RegisterEvent(combatWatcher, "PLAYER_REGEN_DISABLED")
BR.Client.RegisterEvent(combatWatcher, "PLAYER_REGEN_ENABLED")
BR.Client.RegisterEvent(combatWatcher, "ENCOUNTER_START")
BR.Client.RegisterEvent(combatWatcher, "ENCOUNTER_END")
BR.Client.RegisterEvent(combatWatcher, "PLAYER_ENTERING_WORLD")
combatWatcher:SetScript("OnEvent", function()
    C_Timer.After(0, ApplyAllVisibility)
end)

BR.CallbackRegistry:RegisterCallback("AuraTrackersRefresh", RefreshAll)
-- The duration text uses the addon's global font face and outline, which live under
-- `defaults` and fire VisualsRefresh. A change to them must restyle these buttons
-- too. Refresh does nothing while the display is disabled.
BR.CallbackRegistry:RegisterCallback("VisualsRefresh", RefreshAll)
-- A denied reconfigure (toggled during combat) is retried by the lift watcher.
BR.CallbackRegistry:RegisterCallback("TestModeChanged", function(_, enabled)
    testMode = enabled == true
    RefreshAll()
end)
-- The tracker displays have no category mover, but they share the global frame lock.
BR.CallbackRegistry:RegisterCallback("FrameLockChanged", function(_, locked)
    for _, tracker in ipairs(trackers) do
        tracker.SetUnlocked(not locked)
    end
end)

-- ============================================================================
-- PREVIEW SAMPLES
-- ============================================================================
-- Plain frames that the preview strip of the options panel draws in the look of a scope.
-- They are not aura buttons, so the addon writes their texts and runs their countdown.

---@alias TrackerSampleRole "countdown"|"caster"|"stacks"

---@class TrackerSample: Frame
---@field regions TrackerRegions
---@field tooltip string

---In the order of the growth.
---@type TrackerSampleRole[]
local SAMPLE_ROLES = { "countdown", "caster", "stacks" }
---@type table<TrackerSampleRole, string>
local SAMPLE_ROLE_NAMES = {
    countdown = L["Tracker.Countdown"],
    caster = L["Tracker.CasterName"],
    stacks = L["Options.TextPositions.StackCount"],
}
local SAMPLE_DURATION = 20
local SAMPLE_STACKS = "3"
-- Power Infusion, Innervate and Blessing of Protection exist on both clients.
local SAMPLE_FALLBACK_SPELLS = { 10060, 29166, 1022 }
local SAMPLE_FALLBACK_TEXTURE = 134400 -- The question mark icon

---@type table<AuraTrackerScope, string>
local SCOPE_TITLES = {}
for _, spec in ipairs(SPECS) do
    SCOPE_TITLES[spec.scope] = spec.title
end

---@type table<Frame, TrackerSample[]>
local previewSamples = setmetatable({}, { __mode = "k" })

---The spells of the samples: the tracked entries first, then the others, then the fallbacks.
---@param scope AuraTrackerScope
---@return number[]
local function SampleSpells(scope)
    local tracked = BR.profile[scope].entries
    local spells = {}
    for pass = 1, 2 do
        for _, entry in ipairs(GetEntries(scope)) do
            if #spells < #SAMPLE_ROLES and (tracked[entry.key] ~= nil) == (pass == 1) then
                spells[#spells + 1] = entry.spellIDs[1]
            end
        end
    end
    for _, spellID in ipairs(SAMPLE_FALLBACK_SPELLS) do
        if #spells < #SAMPLE_ROLES then
            spells[#spells + 1] = spellID
        end
    end
    return spells
end

---@param canvas Frame
---@return TrackerSample
local function CreateSample(canvas)
    local sample = CreateFrame("Frame", nil, canvas) --[[@as TrackerSample]]
    sample.regions = CreateRegions(sample, true)
    sample:SetMouseClickEnabled(false)
    sample:SetMouseMotionEnabled(true)
    sample:SetScript("OnEnter", function(self)
        BR.ShowTooltip(self, self.tooltip, nil, "ANCHOR_TOP")
    end)
    sample:SetScript("OnLeave", BR.HideTooltip)
    return sample
end

---Write the content of a role into a styled sample.
---@param sample TrackerSample
---@param role TrackerSampleRole
---@return number? countdown Seconds of the countdown. nil for a sample without one
local function FillSample(sample, role)
    local regions = sample.regions
    local countdown ---@type number?
    if role == "countdown" then
        countdown = SAMPLE_DURATION
        regions.cooldown:SetCooldown(GetTime(), countdown)
    else
        regions.cooldown:Clear()
    end
    regions.count:SetText(role == "stacks" and SAMPLE_STACKS or "")
    regions.casterName:SetText(role == "caster" and UnitName("player") or "")
    local color = BR.Classes.Color(BR.GameContext.PLAYER_CLASS)
    if color then
        regions.casterName:SetTextColor(color.r, color.g, color.b)
    end
    return countdown
end

---The rect of the caster name of a sample, from the bottom left corner of its icon.
---@param scope AuraTrackerScope
---@param casterName FontString
---@param width number Of the icon
---@param height number Of the icon
---@return number left, number bottom, number right, number top
local function CasterNameRect(scope, casterName, width, height)
    local anchor, x, y = CasterNameOffset(scope)
    local nameWidth, nameHeight = BR.DisplayFonts.GetStringSize(casterName)
    if anchor.dy ~= 0 then
        local edge = anchor.dy > 0 and height + y or y
        local bottom = anchor.dy > 0 and edge or edge - nameHeight
        return x, bottom, width + x, bottom + nameHeight
    end
    local edge = anchor.dx > 0 and width + x or x
    local left = anchor.dx > 0 and edge or edge - nameWidth
    local middle = height / 2 + y
    return left, middle - nameHeight / 2, left + nameWidth, middle + nameHeight / 2
end

---Show the preview samples of a scope on a canvas, in the look and the growth of its tracker.
---@param canvas Frame
---@param scope? AuraTrackerScope nil hides the samples
---@return number width Canvas units. 0 for no sample
---@return number height Canvas units
---@return number? restartIn Seconds until the countdown ends
local function ShowPreview(canvas, scope)
    local samples = previewSamples[canvas]
    if not scope then
        for _, sample in ipairs(samples or {}) do
            sample:Hide()
        end
        return 0, 0, nil
    end
    if not samples then
        samples = {}
        previewSamples[canvas] = samples
    end

    local width, height = IconDimensions(scope)
    local spacing = GetSetting(scope, "spacing")
    local growth = GROWTH[GetSetting(scope, "growDirection")]
    local stepX = growth.vertical and 0 or (growth.h == "Right" and 1 or -1) * (width + spacing)
    local stepY = growth.vertical and (growth.v == "Up" and 1 or -1) * (height + spacing) or 0
    local showName = GetSetting(scope, "showCasterName")
    local spells = SampleSpells(scope)
    local title = SCOPE_TITLES[scope]

    local xs, ys = {}, {}
    local left, bottom, right, top = 0, 0, 0, 0
    local restartIn ---@type number?
    for i, role in ipairs(SAMPLE_ROLES) do
        local sample = samples[i] or CreateSample(canvas)
        samples[i] = sample
        local regions = sample.regions
        StyleRegions(scope, sample, regions)
        regions.icon:SetTexture(C_Spell.GetSpellTexture(spells[i]) or SAMPLE_FALLBACK_TEXTURE)
        restartIn = FillSample(sample, role) or restartIn
        sample.tooltip = L["Options.Preview.Sample"]:format(title, SAMPLE_ROLE_NAMES[role])

        local x, y = (i - 1) * stepX, (i - 1) * stepY
        xs[i], ys[i] = x, y
        left, bottom = math.min(left, x), math.min(bottom, y)
        right, top = math.max(right, x + width), math.max(top, y + height)
        if showName and role == "caster" then
            local nameLeft, nameBottom, nameRight, nameTop = CasterNameRect(scope, regions.casterName, width, height)
            left, bottom = math.min(left, x + nameLeft), math.min(bottom, y + nameBottom)
            right, top = math.max(right, x + nameRight), math.max(top, y + nameTop)
        end
    end

    for i, sample in ipairs(samples) do
        sample:ClearAllPoints()
        sample:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", xs[i] - left, ys[i] - bottom)
        sample:Show()
    end
    return right - left, top - bottom, restartIn
end

BR.AuraTracker = {
    ShowPreview = ShowPreview,
}
