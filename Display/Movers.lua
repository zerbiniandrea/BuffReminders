local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- MOVER FRAME SYSTEM
-- Draggable positioning frames that show while the addon is unlocked. Each group
-- has its own mover, keyed by its group id.
-- ============================================================================

local floor = math.floor
local format = string.format
local strfind = string.find
local tinsert = table.insert
local wipe = wipe

local L = BR.L
local DIRECTION_ANCHORS = BR.DIRECTION_ANCHORS
local Groups = BR.Groups

local Plain = BR.Secret.Plain
local ResolveAnchorFrame = BR.ResolveAnchorFrame

local IconDimensions = BR.Display.IconDimensions
local BySettingKey = BR.BuffIndex.BySettingKey
local ContainerAnchor = BR.Display.ContainerAnchor
local ANCHOR_POINT_OPTIONS = BR.Components.ANCHOR_POINT_OPTIONS

local BORDER_R, BORDER_G, BORDER_B = unpack(BR.Colors.Border)

local MOVER_BODY = BR.Theme.mover.body
local MOVER_EDGE = BR.Theme.mover.edge
local MOVER_TEXT = BR.Theme.mover.text
local MOVER_EDGE_SIZE = 2
local MOVER_FONT_SIZE = 11
-- Room for a coordinate button that is wider than its box.
local POPUP_GAP = 24
local POPUP_WIDTH = 240

local function AddMoverEdge(mover, color)
    local sides = {
        { "TOPLEFT", "TOPRIGHT", nil, MOVER_EDGE_SIZE },
        { "BOTTOMLEFT", "BOTTOMRIGHT", nil, MOVER_EDGE_SIZE },
        { "TOPLEFT", "BOTTOMLEFT", MOVER_EDGE_SIZE, nil },
        { "TOPRIGHT", "BOTTOMRIGHT", MOVER_EDGE_SIZE, nil },
    }
    for _, side in ipairs(sides) do
        local line = mover:CreateTexture(nil, "BORDER")
        BR.SetThemeColorTexture(line, color)
        line:SetPoint(side[1], 0, 0)
        line:SetPoint(side[2], 0, 0)
        if side[3] then
            line:SetWidth(side[3])
        else
            line:SetHeight(side[4])
        end
    end
end

local ANCHOR_COORD_FN = {
    LEFT = function(m, px, py)
        return m:GetLeft() - px, select(2, m:GetCenter()) - py
    end,
    RIGHT = function(m, px, py)
        return m:GetRight() - px, select(2, m:GetCenter()) - py
    end,
    TOP = function(m, px, py)
        return select(1, m:GetCenter()) - px, m:GetTop() - py
    end,
    BOTTOM = function(m, px, py)
        return select(1, m:GetCenter()) - px, m:GetBottom() - py
    end,
    TOPLEFT = function(m, px, py)
        return m:GetLeft() - px, m:GetTop() - py
    end,
    TOPRIGHT = function(m, px, py)
        return m:GetRight() - px, m:GetTop() - py
    end,
    BOTTOMLEFT = function(m, px, py)
        return m:GetLeft() - px, m:GetBottom() - py
    end,
    BOTTOMRIGHT = function(m, px, py)
        return m:GetRight() - px, m:GetBottom() - py
    end,
}

local moverFrames = {} ---@type table<string, MoverBox> By group id
local boxes = {} ---@type table<string, MoverBox> The movers of the groups and of the registered targets
local lastDirection = {} -- Previous layout direction per group id, for the position conversion
-- Shared coordinate popup, shown on the active mover
---@type CoordinatePopup?
local coordPopup

-- Displays that are not groups but share the coordinate popup, keyed in the namespace
-- of the group ids. Each adapter owns its own settings table and its own
-- repositioning, so the popup stays the single place anchors are assigned.
---@class MoverTarget
---@field GetPosition fun(): {x: number, y: number}
---@field SetPosition fun(x: number, y: number)
---@field GetAnchor fun(): string?, string?
---@field SetAnchorFrame fun(name?: string)
---@field SetAnchorPoint fun(point: string)

---@type table<string, MoverTarget>
local moverTargets = {}

-- Offset from anchor edge to frame center, in units of iconSize
local ANCHOR_TO_CENTER = {
    LEFT = { x = 0.5, y = 0 },
    RIGHT = { x = -0.5, y = 0 },
    TOP = { x = 0, y = -0.5 },
    BOTTOM = { x = 0, y = 0.5 },
    CENTER = { x = 0, y = 0 },
    TOPLEFT = { x = 0.5, y = -0.5 },
    TOPRIGHT = { x = -0.5, y = -0.5 },
    BOTTOMLEFT = { x = 0.5, y = 0.5 },
    BOTTOMRIGHT = { x = -0.5, y = 0.5 },
}

-- InitializeMovers sets these at runtime.
local ResolveAnchorParent

local EDIT_MODE_DIM_ALPHA = 0.3

local function RoundCoord(x)
    return floor(x + 0.5)
end

-- Convert saved position from one anchor to another so the frame stays in place
local function ConvertPosition(oldAnchor, newAnchor, x, y, width, height)
    local o, n = ANCHOR_TO_CENTER[oldAnchor], ANCHOR_TO_CENTER[newAnchor]
    return RoundCoord(x + (o.x - n.x) * width), RoundCoord(y + (o.y - n.y) * height)
end

---@param key string A group id, or a registered target
---@return {x: number, y: number}
local function GetSavedPosition(key)
    local target = moverTargets[key]
    if target then
        return target.GetPosition()
    end
    return Groups.Get(key).position
end

local PositionMoverFrame

-- Click overlays sit at screen coordinates, so each move of a container must sync them.
local function ScheduleOverlaySync()
    if BR.SecureButtons then
        BR.SecureButtons.ScheduleSecureSync("mover")
    end
end

---Save a position for a group or a registered target. The write of a group moves its frames in
---the GroupsChanged handler.
---@param key string A group id, or a registered target
---@param x number
---@param y number
local function SavePosition(key, x, y)
    local target = moverTargets[key]
    if target then
        target.SetPosition(x, y)
        return
    end
    BR.Config.Set("groups." .. key .. ".position", { point = "CENTER", x = x, y = y })
end

---Move the container and the mover of a group to its saved position.
---@param groupId string
local function RepositionGroup(groupId)
    local frames = BR.Display.groupFrames
    local container = frames and frames[groupId]
    if container then
        local pos = Groups.Get(groupId).position
        BR.Display.AnchorContainer(container, groupId, pos.x, pos.y)
    end
    PositionMoverFrame(groupId)
    ScheduleOverlaySync()
end

---The name of a group on its mover. An empty group says so, because it has no icon to show.
---@param groupId string
---@return string
local function MoverLabel(groupId)
    local name = Groups.Name(groupId)
    if #Groups.Members(groupId) == 0 then
        return format(L["Mover.GroupEmpty"], name)
    end
    return name
end

local function DimContainer(groupId)
    local container = BR.Display.groupFrames[groupId]
    if container then
        container:SetAlpha(EDIT_MODE_DIM_ALPHA)
    end
end

local function RestoreContainer(groupId)
    local container = BR.Display.groupFrames[groupId]
    if container then
        container:SetAlpha(1)
    end
end

---Absolute screen coordinates (scale-normalized) of a named point on a frame.
---@param frame Region
---@param point string Anchor point name (TOPLEFT, CENTER, BOTTOMRIGHT, ...)
---@return number? x, number? y nil when the frame has no laid-out rect yet
local function GetPointCoords(frame, point)
    -- Plain on every read: the anchor can be any frame the user picked, and an
    -- aura-owned one hands back secret geometry that throws on arithmetic.
    local left, bottom = Plain(frame:GetLeft()), Plain(frame:GetBottom())
    local w, h = Plain(frame:GetWidth()), Plain(frame:GetHeight())
    local scale = Plain(frame:GetEffectiveScale())
    if not (left and bottom and w and h and scale) then
        return nil, nil
    end
    local x = strfind(point, "LEFT") and left or (strfind(point, "RIGHT") and (left + w) or (left + w / 2))
    local y = strfind(point, "TOP") and (bottom + h) or (strfind(point, "BOTTOM") and bottom or (bottom + h / 2))
    return x * scale, y * scale
end

---Offsets of a frame's `selfPoint` from `parent`'s `parentPoint`, in UI units.
---@return number? x, number? y nil when either frame has no laid-out rect yet
local function AnchoredOffsets(frame, selfPoint, parent, parentPoint)
    local fx, fy = GetPointCoords(frame, selfPoint)
    local px, py = GetPointCoords(parent, parentPoint)
    if not fx or not px then
        return nil, nil
    end
    local scale = frame:GetEffectiveScale()
    return RoundCoord((fx - px) / scale), RoundCoord((fy - py) / scale)
end

---@param key string
---@return CoordinatePopup? popup nil unless the coordinate popup is open for this key
local function ShownPopupFor(key)
    local popup = coordPopup
    if popup and popup:IsShown() and popup.key == key then
        return popup
    end
    return nil
end

---Write coordinates into the popup while its own display moves.
local function SyncPopupCoords(key, x, y)
    local popup = ShownPopupFor(key)
    if popup then
        popup.xEdit:SetText(tostring(x))
        popup.yEdit:SetText(tostring(y))
    end
end

---A lit button marks the box whose coordinate popup is open.
local function RefreshCoordButtons()
    for _, box in pairs(boxes) do
        box.coordButton:Refresh()
    end
end

local function HidePopupFor(key)
    local popup = ShownPopupFor(key)
    if popup then
        popup:Hide()
    end
end

---The saved position of a group mover at its current place. A drag keeps the anchor
---frame, so the offsets are relative to it. Only the coordinate popup clears an anchor.
---@return number x
---@return number y
---@return string point
---@return Region relativeTo
---@return string relativePoint
local function GroupMoverOffsets(mover, groupId)
    local extAnchor, extFrame, extPoint = ContainerAnchor(groupId)
    if extFrame and extPoint then
        local x, y = AnchoredOffsets(mover, extAnchor, extFrame, extPoint)
        if x and y then
            return x, y, extAnchor, extFrame, extPoint
        end
    end
    local anchor = DIRECTION_ANCHORS[Groups.Get(groupId).layoutDirection]

    -- With no anchor frame, or one with no rect, the offsets are relative to UIParent.
    local px, py = UIParent:GetCenter()
    local x, y
    local coordFn = ANCHOR_COORD_FN[anchor]
    if coordFn then
        x, y = coordFn(mover, px, py)
    else -- CENTER
        local cx, cy = mover:GetCenter()
        x, y = cx - px, cy - py
    end
    return RoundCoord(x), RoundCoord(y), anchor, UIParent, "CENTER"
end

local function SaveMoverPosition(mover, groupId)
    local x, y, point, relativeTo, relativePoint = GroupMoverOffsets(mover, groupId)
    mover:ClearAllPoints()
    mover:SetPoint(point, relativeTo, relativePoint, x, y)
    SavePosition(groupId, x, y)
    RestoreContainer(groupId)
end

-- The anchor targets that the dropdown always offers. Any other frame reaches the
-- dropdown through a pick from the screen, which adds it to the custom anchor list.
-- So this list stays short and needs no update for a new interface.
---An entry names its frame by a locale key, or by the addon and the role of the frame.
---@class StaticAnchorFrame
---@field name string
---@field labelKey? string
---@field source? string
---@field role? string

---@type StaticAnchorFrame[]
local STATIC_ANCHOR_FRAMES = {
    { name = "PlayerFrame", source = "Blizzard", role = "player" },
    { name = "TargetFrame", source = "Blizzard", role = "target" },
    { name = "PartyFrame", source = "Blizzard", role = "party" },
    { name = "CompactRaidFrameContainer", source = "Blizzard", role = "raid" },
    { name = "Minimap", labelKey = "Mover.Frame.Minimap" },
    { name = "ObjectiveTrackerFrame", labelKey = "Mover.Frame.ObjectiveTracker" },
    { name = "EssentialCooldownViewer", labelKey = "Mover.Frame.EssentialCooldowns" },
    { name = "UtilityCooldownViewer", labelKey = "Mover.Frame.UtilityCooldowns" },
    { name = "BuffIconCooldownViewer", labelKey = "Mover.Frame.TrackedBuffIcons" },
    { name = "BuffBarCooldownViewer", labelKey = "Mover.Frame.TrackedBuffBars" },
    { name = "CellAnchorFrame", source = "Cell", role = "raid" },
    { name = "Grid2LayoutFrame", source = "Grid2", role = "raid" },
    { name = "Vd1", source = "VuhDo", role = "raid" },
}

local ROLE_LABELS = {
    player = L["Mover.Role.Player"],
    target = L["Mover.Role.Target"],
    focus = L["Mover.Role.Focus"],
    pet = L["Mover.Role.Pet"],
    party = L["Mover.Role.Party"],
    raid = L["Mover.Role.Raid"],
    boss = L["Mover.Role.Boss"],
}

-- The unit a frame reports, mapped to the words a player uses for it. Only these
-- units get a role in a label. Every other unit reads as a plain frame name.
local UNIT_ROLE_LABEL = {
    player = ROLE_LABELS.player,
    target = ROLE_LABELS.target,
    focus = ROLE_LABELS.focus,
    pet = ROLE_LABELS.pet,
    party1 = ROLE_LABELS.party,
    boss1 = ROLE_LABELS.boss,
}

local FMT_ANCHOR_ENTRY = L["Mover.AnchorFrameEntry"]
local FMT_UNIT_ENTRY = L["Mover.UnitFrameEntry"]
local TAG_ANCHOR_HIDDEN = L["Mover.AnchorHidden"]
local TAG_ANCHOR_MISSING = L["Mover.AnchorNotFound"]

local STATIC_BY_NAME = {}
for _, desc in ipairs(STATIC_ANCHOR_FRAMES) do
    STATIC_BY_NAME[desc.name] = desc
end

---@param desc StaticAnchorFrame
---@return string
local function DescriptorLabel(desc)
    if desc.labelKey then
        return L[desc.labelKey]
    end
    return format(FMT_ANCHOR_ENTRY, desc.source, ROLE_LABELS[desc.role] or desc.role)
end

---Whether a frame is on screen: true, false, or nil when the client answers with
---a secret. Aura-owned frames report their state as secret values, and a boolean
---test on one throws, so every read on a frame the addon does not own goes through
---Plain.
---@return boolean? shown
local function FrameVisibility(frame)
    if frame.IsVisible == nil then
        return nil
    end
    return Plain(frame:IsVisible())
end

---A forbidden frame raises on every method an addon calls, so this comes before
---any other question about a frame. A secret answer counts as forbidden: a frame
---the addon cannot ask about is one it must not touch.
local function IsForbidden(frame)
    if frame.IsForbidden == nil then
        return false
    end
    return Plain(frame:IsForbidden()) ~= false
end

---The unit a frame stands for, or nil when it is not a unit frame. Two sources,
---because neither alone covers the field: Blizzard's frames and the oUF-based
---addons keep a `unit` field, and secure unit buttons carry the `unit` attribute.
---The field comes first, through rawget, because it costs no client call. Both
---reads pass through Plain, so a secret never reaches a table lookup.
---@return string?
local function UnitOfFrame(frame)
    local unit = Plain(rawget(frame, "unit"))
    if type(unit) ~= "string" and frame.RegisterForClicks and frame.GetAttribute then
        unit = Plain(frame:GetAttribute("unit"))
    end
    return type(unit) == "string" and unit or nil
end

---Anchorable name of a frame: it must resolve back through _G, because the anchor
---is stored as a name. The addon's own frames are excluded, because an anchor of the
---display to itself is not a position.
---@return string?
local function AnchorableName(frame)
    local name = Plain(frame.GetName and frame:GetName())
    if type(name) ~= "string" or _G[name] ~= frame or strfind(name, "^BuffReminders") then
        return nil
    end
    return name
end

---Label for one anchor target: its role when the frame reports a unit, and its
---own name otherwise. Costs one client call per entry, and only the entries the
---dropdown is about to draw.
---@return string
local function EntryLabel(name, frame)
    local desc = STATIC_BY_NAME[name]
    if desc then
        return DescriptorLabel(desc)
    end
    local unit = frame and UnitOfFrame(frame)
    local role = unit and UNIT_ROLE_LABEL[unit]
    return role and format(FMT_UNIT_ENTRY, role, name) or name
end

---@class AnchorFrameEntry
---@field name string
---@field label string With the hidden tag
---@field hidden boolean

---Anchor targets for the dropdown: the offered list, then every frame the user
---picked or typed. A frame that exists but is hidden stays on the list, tagged
---and last: hidden means idle as often as it means replaced (a party frame while
---solo), and only the player can tell which.
---@return AnchorFrameEntry[]
local function ScanAnchorFrames()
    local visible, hidden = {}, {}
    local seen = {}

    local function Add(name)
        local frame = ResolveAnchorFrame(name)
        if not frame or seen[frame] then
            return
        end
        seen[frame] = true
        local isHidden = FrameVisibility(frame) == false
        local label = EntryLabel(name, frame)
        if isHidden then
            label = label .. " " .. TAG_ANCHOR_HIDDEN
        end
        local entry = { name = name, label = label, hidden = isHidden }
        local bucket = isHidden and hidden or visible
        bucket[#bucket + 1] = entry
    end

    for _, desc in ipairs(STATIC_ANCHOR_FRAMES) do
        Add(desc.name)
    end
    local db = BR.profile
    if db.customAnchorFrames then
        for _, name in ipairs(db.customAnchorFrames) do
            Add(name)
        end
    end

    for i = 1, #hidden do
        visible[#visible + 1] = hidden[i]
    end
    return visible
end

---Keep a picked frame one click away, on this profile, for good. The custom
---anchor list is the surface that already lists, flags and removes these names,
---so a pick writes there rather than into a store of its own.
local function RememberAnchorFrame(name)
    if not name or STATIC_BY_NAME[name] then
        return
    end
    local db = BR.profile
    local names = db.customAnchorFrames
    if not names then
        names = {}
        db.customAnchorFrames = names
    end
    for i = 1, #names do
        if names[i] == name then
            return
        end
    end
    tinsert(names, name)
    BR.CallbackRegistry:TriggerEvent("CustomAnchorsChanged")
end

-- ============================================================================
-- FRAME PICKER
-- ============================================================================
-- The player points at a frame and clicks it. This is how a target that no list can
-- name, such as a container, a bar or a frame from any interface, reaches the
-- dropdown: a pick goes into the custom anchor list.
--
-- Each tick asks the client for the frame under the pointer and polls the button state.
-- Nothing captures the mouse, so the click also reaches the frame under it. A full-screen
-- catcher frame would become the frame under the pointer, and to hide it from that query
-- needs a call that combat forbids.

---@class PickHint : Frame, BackdropTemplate
---@field name FontString
---@field text FontString

local pickHighlight, pickHint, pickKeys
local pickChain, pickIndex = {}, 1
local pickCallback, pickTicker
local shownPickFrame
-- The click that starts the mode is still down when the first tick runs. Picking
-- arms itself once the button comes up.
local pickArmed

-- The pointer cannot cross a frame boundary in a tenth of a second of play, and
-- each tick costs one client call.
local PICK_INTERVAL = 0.1

---The frame under the pointer plus its anchorable ancestors, innermost first, and
---which one of them a pick takes.
local function BuildPickChain()
    wipe(pickChain)
    local unitIndex
    local foci = GetMouseFoci()
    local frame = foci and foci[1]
    while frame do
        if IsForbidden(frame) then
            break
        end
        if AnchorableName(frame) then
            pickChain[#pickChain + 1] = frame
            -- A unit button is what a player means by "the player frame", so the
            -- chain opens there rather than on the texture holder under the pointer.
            if not unitIndex and UnitOfFrame(frame) then
                unitIndex = #pickChain
            end
        end
        frame = Plain(frame.GetParent and frame:GetParent())
        if frame == UIParent or frame == nil then
            break
        end
    end
    -- A unit button when the pointer is on one, otherwise the outermost frame it is
    -- inside: the whole frame rather than the icon or bar within it, which is what a
    -- player means by pointing at something.
    pickIndex = unitIndex or #pickChain
end

local function UpdatePickVisuals()
    local frame = pickChain[pickIndex]
    if frame == shownPickFrame then
        return
    end
    shownPickFrame = frame
    if not frame then
        pickHighlight:Hide()
        pickHint.name:SetText(L["Mover.PickNone"])
        return
    end
    pickHighlight:ClearAllPoints()
    pickHighlight:SetAllPoints(frame)
    pickHighlight:Show()
    local name = AnchorableName(frame)
    local unit = UnitOfFrame(frame)
    local role = unit and UNIT_ROLE_LABEL[unit]
    pickHint.name:SetText(role and format(FMT_UNIT_ENTRY, role, name) or name)
end

local StopPicking

local function PickTick()
    -- A picking session must never survive into a fight.
    if InCombatLockdown() then
        StopPicking(nil)
        return
    end
    -- A throw here leaves the mode running, and it then errors on every tick. The
    -- chain reads frames of unknown origin, which is where that risk lives.
    if not pcall(BuildPickChain) then
        StopPicking(nil)
        return
    end
    UpdatePickVisuals()
    local left, right = IsMouseButtonDown("LeftButton"), IsMouseButtonDown("RightButton")
    if not left and not right then
        pickArmed = true
    elseif pickArmed then
        if right then
            StopPicking(nil)
        else
            local frame = pickChain[pickIndex]
            StopPicking(frame and AnchorableName(frame) or nil)
        end
    end
end

local function CreatePickFrames()
    pickKeys = CreateFrame("Frame", nil, UIParent)
    pickKeys:SetSize(1, 1)
    pickKeys:SetPoint("CENTER")
    pickKeys:Hide()

    pickHighlight = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    pickHighlight:SetFrameStrata("TOOLTIP")
    pickHighlight:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    })
    pickHighlight:SetBackdropBorderColor(unpack(BR.Colors.Accent))
    pickHighlight:EnableMouse(false)
    pickHighlight:Hide()

    pickHint = CreateFrame("Frame", nil, UIParent, "BackdropTemplate") --[[@as PickHint]]
    pickHint:SetSize(460, 60)
    pickHint:SetPoint("TOP", UIParent, "TOP", 0, -120)
    BR.RegisterScaledFrame(pickHint)
    pickHint:SetFrameStrata("TOOLTIP")
    BR.SetThemeBackdrop(pickHint, {
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    pickHint:SetBackdropColor(0.1, 0.1, 0.1, 0.95)
    pickHint:SetBackdropBorderColor(BORDER_R, BORDER_G, BORDER_B, 1)
    pickHint:EnableMouse(false)
    pickHint:Hide()

    pickHint.name = pickHint:CreateFontString(nil, "OVERLAY")
    pickHint.name:SetPoint("TOP", 0, -8)
    pickHint.text = pickHint:CreateFontString(nil, "OVERLAY")
    pickHint.text:SetPoint("TOP", pickHint.name, "BOTTOM", 0, -6)
    pickHint.text:SetWidth(430)
    pickHint.text:SetJustifyH("CENTER")

    BR.CloseOnEscape(pickKeys, function()
        StopPicking(nil)
    end)
end

---End picking. `name` is the chosen frame, or nil when the user canceled.
StopPicking = function(name)
    if pickTicker then
        pickTicker:Cancel()
        pickTicker = nil
    end
    if pickKeys then
        pickKeys:Hide()
        pickHighlight:Hide()
        pickHint:Hide()
    end
    BR.MoveBar.SetBlocked("pick", false)

    wipe(pickChain)
    shownPickFrame = nil
    local callback = pickCallback
    pickCallback = nil
    if callback then
        callback(name)
    end
end

---Start picking a frame from the screen. The callback receives the chosen global
---name, or nil when the user cancels.
---@param callback fun(name: string?)
local function StartPicking(callback)
    -- Nothing the picker calls is combat-restricted. The guard exists so the mode
    -- cannot outlive a pull. The callback still runs, so a caller that stepped aside
    -- for the pick comes back.
    if InCombatLockdown() then
        callback(nil)
        return
    end
    if not pickKeys then
        CreatePickFrames()
    end
    BR.MoveBar.SetBlocked("pick", true)
    pickCallback = callback
    pickArmed = false
    BR.DisplayFonts.Apply(pickHint.name, 13)
    BR.DisplayFonts.Apply(pickHint.text, 11)
    pickHint.name:SetTextColor(unpack(BR.Colors.Accent))
    pickHint.name:SetText(L["Mover.PickNone"])
    pickHint.text:SetTextColor(0.8, 0.8, 0.8, 1)
    pickHint.text:SetText(L["Mover.PickHint"])
    pickHint:Show()
    pickKeys:Show()
    PickTick()
    pickTicker = C_Timer.NewTicker(PICK_INTERVAL, PickTick)
end

---Display name of a saved anchor, tagged when the frame is missing or hidden. A
---hidden frame still holds the anchor, so the tag reads as state, not as an error.
---@param name string? Saved global frame name
---@return string? label nil when no anchor is set
local function AnchorFrameLabel(name)
    if not name or name == "" then
        return nil
    end
    local desc = STATIC_BY_NAME[name]
    local label = desc and DescriptorLabel(desc) or name
    local obj = ResolveAnchorFrame(name)
    if not obj then
        return label .. " " .. TAG_ANCHOR_MISSING
    elseif FrameVisibility(obj) == false then
        -- Only a definite "no" earns the tag. An unknown answer is not a fault to report.
        return label .. " " .. TAG_ANCHOR_HIDDEN
    end
    return label
end

---@class TrackedFont
---@field obj FontString|EditBox
---@field size number
---@field outline? string nil follows the shared outline setting

-- Movers and the coordinate popup are built once, so RefreshFonts pushes a font setting change to them.

---@param list TrackedFont[]
---@param obj FontString|EditBox
---@param size number
---@param outline? string explicit outline override
local function TrackFont(list, obj, size, outline)
    BR.DisplayFonts.Apply(obj, size, outline)
    list[#list + 1] = { obj = obj, size = size, outline = outline }
end

---@param list TrackedFont[]
local function RefreshFonts(list)
    local ApplyFont = BR.DisplayFonts.Apply
    for i = 1, #list do
        local tracked = list[i]
        ApplyFont(tracked.obj, tracked.size, tracked.outline)
    end
end

---Write the saved anchor of a key into the coordinate popup.
---@param popup CoordinatePopup
---@param key string A group id, or a registered target
local function PaintPopupAnchor(popup, key)
    local target = moverTargets[key]
    local anchorName, anchorPoint
    if target then
        anchorName, anchorPoint = target.GetAnchor()
    else
        local group = Groups.Get(key)
        anchorName, anchorPoint = group.anchorFrame, group.anchorPoint
    end
    popup.anchorText:SetText(AnchorFrameLabel(anchorName) or L["Mover.Screen"])
    local point = anchorPoint or "CENTER"
    popup.pointText:SetText(BR.Components.OptionLabel(ANCHOR_POINT_OPTIONS, point) or point)
    local hasAnchor = anchorName ~= nil and anchorName ~= ""
    popup.pointBtn:SetEnabled(hasAnchor)
    if hasAnchor then
        popup.pointText:SetTextColor(1, 1, 1, 1)
        popup.pointArrow:SetVertexColor(0.6, 0.6, 0.6, 1)
    else
        popup.pointText:SetTextColor(0.4, 0.4, 0.4, 1)
        popup.pointArrow:SetVertexColor(BORDER_R, BORDER_G, BORDER_B, 1)
    end
end

---@param key string A group id, or a registered target
local function RepaintPopupAnchor(key)
    local popup = ShownPopupFor(key)
    if popup then
        PaintPopupAnchor(popup, key)
    end
end

---Anchor a group or a registered target to a frame, at offset 0, 0 from it.
---@param key string A group id, or a registered target
---@param frameName? string nil places the frame on the screen
local function SetAnchorFrame(key, frameName)
    local target = moverTargets[key]
    if not target then
        Groups.SetAnchor(key, frameName)
        return
    end
    target.SetAnchorFrame(frameName)
    SavePosition(key, 0, 0)
    SyncPopupCoords(key, 0, 0)
    RepaintPopupAnchor(key)
end

---@class CoordinatePopup: BandedFrame, BackdropTemplate
---@field key? string
---@field xEdit EditBox
---@field yEdit EditBox
---@field anchorText FontString
---@field anchorBtn Button|BackdropTemplate
---@field anchorMenu Frame|BackdropTemplate
---@field pointText FontString
---@field pointBtn Button|BackdropTemplate
---@field pointArrow Texture
---@field pointMenu Frame|BackdropTemplate
---@field RefreshFonts fun(self: CoordinatePopup)

-- Coordinate popup: shared singleton for typing exact X/Y positions and anchor settings
local function CreateCoordinatePopup()
    local popupFonts = {} ---@type TrackedFont[]
    local function ApplyFont(obj, size, outline)
        TrackFont(popupFonts, obj, size, outline)
    end
    local popup = CreateFrame("Frame", nil, UIParent, "BackdropTemplate") --[[@as CoordinatePopup]]
    popup:SetSize(POPUP_WIDTH, 210)
    BR.RegisterScaledFrame(popup, "compact")
    popup:SetFrameStrata("FULLSCREEN")
    -- The movers share the strata.
    popup:SetFrameLevel(100)
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup:SetMovable(true)
    BR.SetThemeBackdrop(popup, {
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    popup:SetBackdropColor(0.1, 0.1, 0.1, 0.95)
    popup:SetBackdropBorderColor(BORDER_R, BORDER_G, BORDER_B, 1)

    local titleBar = CreateFrame("Frame", nil, popup)
    titleBar:SetHeight(22)
    titleBar:SetPoint("TOPLEFT", 0, 0)
    titleBar:SetPoint("TOPRIGHT", 0, 0)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        popup:StartMoving()
    end)
    titleBar:SetScript("OnDragStop", function()
        popup:StopMovingOrSizing()
    end)

    local title = popup:CreateFontString(nil, "OVERLAY")
    ApplyFont(title, 11)
    title:SetPoint("TOP", 0, -8)
    title:SetText(L["Mover.SetPosition"])
    title:SetTextColor(unpack(BR.Colors.Accent))

    local LABEL_X = 12
    local EDIT_WIDTH = 155
    local MENU_WIDTH = EDIT_WIDTH + 16

    local xLabel = popup:CreateFontString(nil, "OVERLAY")
    ApplyFont(xLabel, 11)
    xLabel:SetPoint("TOPLEFT", LABEL_X, -30)
    xLabel:SetText("X")
    xLabel:SetTextColor(1, 1, 1, 1)

    local xEdit = CreateFrame("EditBox", nil, popup)
    xEdit:SetSize(EDIT_WIDTH, 20)
    ApplyFont(xEdit, 11, "")
    xEdit:SetAutoFocus(false)
    local xContainer = BR.StyleEditBox(xEdit)
    xContainer:SetSize(EDIT_WIDTH, 20)
    xContainer:SetPoint("LEFT", xLabel, "RIGHT", 8, 0)

    local yLabel = popup:CreateFontString(nil, "OVERLAY")
    ApplyFont(yLabel, 11)
    yLabel:SetPoint("TOPLEFT", LABEL_X, -56)
    yLabel:SetText("Y")
    yLabel:SetTextColor(1, 1, 1, 1)

    local yEdit = CreateFrame("EditBox", nil, popup)
    yEdit:SetSize(EDIT_WIDTH, 20)
    ApplyFont(yEdit, 11, "")
    yEdit:SetAutoFocus(false)
    local yContainer = BR.StyleEditBox(yEdit)
    yContainer:SetSize(EDIT_WIDTH, 20)
    yContainer:SetPoint("LEFT", yLabel, "RIGHT", 8, 0)

    local sep = popup:CreateTexture(nil, "ARTWORK")
    sep:SetSize(216, 1)
    sep:SetPoint("TOPLEFT", LABEL_X, -82)
    BR.SetThemeColorTexture(sep, { BORDER_R, BORDER_G, BORDER_B, 1 })

    local anchorLabel = popup:CreateFontString(nil, "OVERLAY")
    ApplyFont(anchorLabel, 10)
    anchorLabel:SetPoint("TOPLEFT", LABEL_X, -90)
    anchorLabel:SetText(L["Mover.AnchorFrame"])
    anchorLabel:SetTextColor(0.7, 0.7, 0.7, 1)

    local anchorBtn = CreateFrame("Button", nil, popup, "BackdropTemplate")
    anchorBtn:SetSize(MENU_WIDTH, 20)
    anchorBtn:SetPoint("TOPLEFT", LABEL_X, -104)
    BR.SetThemeBackdrop(anchorBtn, {
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    anchorBtn:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
    anchorBtn:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)

    local anchorText = anchorBtn:CreateFontString(nil, "OVERLAY")
    ApplyFont(anchorText, 11, "")
    anchorText:SetPoint("LEFT", 6, 0)
    anchorText:SetPoint("RIGHT", -20, 0)
    anchorText:SetJustifyH("LEFT")
    anchorText:SetWordWrap(false)
    anchorText:SetTextColor(1, 1, 1, 1)

    local anchorArrow = BR.Components.Chevron(anchorBtn, BR.Components.CHEVRON_FIELD, "down")
    anchorArrow:SetPoint("RIGHT", -4, 0)
    anchorArrow:SetVertexColor(0.6, 0.6, 0.6, 1)

    -- A click outside the dropdown menus closes them. The strata sits above the
    -- popup and below the TOOLTIP menus.
    local clickAway = CreateFrame("Button", nil, UIParent)
    clickAway:SetFrameStrata("FULLSCREEN_DIALOG")
    clickAway:SetAllPoints(UIParent)
    clickAway:Hide()

    local function HideAllMenus()
        if popup.anchorMenu then
            popup.anchorMenu:Hide()
        end
        if popup.pointMenu then
            popup.pointMenu:Hide()
        end
        clickAway:Hide()
    end
    clickAway:SetScript("OnClick", HideAllMenus)

    local ITEM_HEIGHT = 18
    local MAX_VISIBLE_ITEMS = 12

    local anchorMenu = CreateFrame("Frame", nil, anchorBtn, "BackdropTemplate")
    anchorMenu:SetFrameStrata("TOOLTIP")
    BR.SetThemeBackdrop(anchorMenu, {
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    anchorMenu:SetBackdropColor(0.12, 0.12, 0.12, 0.98)
    anchorMenu:SetBackdropBorderColor(BORDER_R, BORDER_G, BORDER_B, 1)
    anchorMenu:SetPoint("TOP", anchorBtn, "BOTTOM", 0, -2)
    anchorMenu:SetClampedToScreen(true)
    anchorMenu:EnableMouse(true)
    anchorMenu:Hide()
    anchorMenu:SetScript("OnHide", function()
        if not popup.pointMenu or not popup.pointMenu:IsShown() then
            clickAway:Hide()
        end
    end)

    local anchorScroll = CreateFrame("ScrollFrame", nil, anchorMenu)
    anchorScroll:SetPoint("TOPLEFT", 1, -1)
    anchorScroll:SetPoint("BOTTOMRIGHT", -1, 1)

    local anchorScrollChild = CreateFrame("Frame", nil, anchorScroll)
    anchorScroll:SetScrollChild(anchorScrollChild)

    anchorMenu:SetScript("OnMouseWheel", function(_, delta)
        local maxScroll = anchorScrollChild:GetHeight() - anchorScroll:GetHeight()
        local newScroll = anchorScroll:GetVerticalScroll() - delta * ITEM_HEIGHT * 3
        anchorScroll:SetVerticalScroll(math.max(0, math.min(newScroll, math.max(0, maxScroll))))
    end)

    local anchorMenuItems = {}

    ---@param frameName? string
    local function PickAnchorFrame(frameName)
        anchorMenu:Hide()
        if popup.key then
            SetAnchorFrame(popup.key, frameName)
        end
    end

    -- Sits beside the dropdown, because pointing at the frame is the answer when
    -- the player cannot tell which name in the list is the frame on their screen.
    local pickBtn = BR.CreateButton(popup, L["Mover.PickFrame"], function()
        HideAllMenus()
        popup:Hide()
        StartPicking(function(name)
            -- A lock during the pick hides the box of the popup.
            popup:SetShown(not BR.Display.IsFrameLocked())
            if name then
                RememberAnchorFrame(name)
                PickAnchorFrame(name)
            end
        end)
    end)
    pickBtn:SetSize(44, 20)
    pickBtn:SetPoint("TOPLEFT", anchorBtn, "TOPRIGHT", 6, 0)

    local function GetOrCreateMenuItem(index)
        if anchorMenuItems[index] then
            return anchorMenuItems[index]
        end
        local item = CreateFrame("Button", nil, anchorScrollChild, "BackdropTemplate")
        item:SetSize(MENU_WIDTH - 2, ITEM_HEIGHT)
        item:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
        item:SetBackdropColor(0, 0, 0, 0)
        item.text = item:CreateFontString(nil, "OVERLAY")
        ApplyFont(item.text, 11, "")
        item.text:SetPoint("LEFT", 6, 0)
        item.text:SetPoint("RIGHT", -6, 0)
        item.text:SetJustifyH("LEFT")
        item.text:SetWordWrap(false)
        item.text:SetTextColor(1, 1, 1, 1)
        item:SetScript("OnEnter", function()
            item:SetBackdropColor(0.2, 0.4, 0.6, 1)
        end)
        item:SetScript("OnLeave", function()
            item:SetBackdropColor(0, 0, 0, 0)
        end)
        anchorMenuItems[index] = item
        return item
    end

    local function PopulateAnchorMenu()
        local frames = ScanAnchorFrames()
        local totalItems = #frames + 1 -- +1 for "None" option

        for i = 1, totalItems do
            local item = GetOrCreateMenuItem(i)
            item:SetPoint("TOPLEFT", 1, -(i - 1) * ITEM_HEIGHT)
            if i == 1 then
                item.text:SetText(L["Mover.Screen"])
                item.text:SetTextColor(0.6, 0.6, 0.6, 1)
                item:SetScript("OnClick", function()
                    PickAnchorFrame(nil)
                end)
            else
                local entry = frames[i - 1]
                item.text:SetText(entry.label)
                if entry.hidden then
                    item.text:SetTextColor(0.6, 0.6, 0.6, 1)
                else
                    item.text:SetTextColor(1, 1, 1, 1)
                end
                item:SetScript("OnClick", function()
                    PickAnchorFrame(entry.name)
                end)
            end
            item:Show()
        end
        for i = totalItems + 1, #anchorMenuItems do
            anchorMenuItems[i]:Hide()
        end

        local visibleItems = math.min(totalItems, MAX_VISIBLE_ITEMS)
        anchorMenu:SetSize(MENU_WIDTH, visibleItems * ITEM_HEIGHT + 2)
        anchorScrollChild:SetSize(MENU_WIDTH - 2, totalItems * ITEM_HEIGHT)
        anchorScroll:SetVerticalScroll(0)
    end

    anchorBtn:SetScript("OnClick", function()
        if anchorMenu:IsShown() then
            anchorMenu:Hide()
        else
            if popup.pointMenu then
                popup.pointMenu:Hide()
            end
            PopulateAnchorMenu()
            anchorMenu:Show()
            clickAway:Show()
        end
    end)

    local pointLabel = popup:CreateFontString(nil, "OVERLAY")
    ApplyFont(pointLabel, 10)
    pointLabel:SetPoint("TOPLEFT", LABEL_X, -130)
    pointLabel:SetText(L["Mover.AnchorPoint"])
    pointLabel:SetTextColor(0.7, 0.7, 0.7, 1)

    local pointBtn = CreateFrame("Button", nil, popup, "BackdropTemplate")
    pointBtn:SetSize(MENU_WIDTH, 20)
    pointBtn:SetPoint("TOPLEFT", LABEL_X, -144)
    BR.SetThemeBackdrop(pointBtn, {
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    pointBtn:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
    pointBtn:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)

    local pointText = pointBtn:CreateFontString(nil, "OVERLAY")
    ApplyFont(pointText, 11, "")
    pointText:SetPoint("LEFT", 6, 0)
    pointText:SetTextColor(1, 1, 1, 1)

    local pointArrow = BR.Components.Chevron(pointBtn, BR.Components.CHEVRON_FIELD, "down")
    pointArrow:SetPoint("RIGHT", -4, 0)
    pointArrow:SetVertexColor(0.6, 0.6, 0.6, 1)

    local pointMenu = CreateFrame("Frame", nil, pointBtn, "BackdropTemplate")
    pointMenu:SetFrameStrata("TOOLTIP")
    BR.SetThemeBackdrop(pointMenu, {
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    pointMenu:SetBackdropColor(0.12, 0.12, 0.12, 0.98)
    pointMenu:SetBackdropBorderColor(BORDER_R, BORDER_G, BORDER_B, 1)
    pointMenu:SetPoint("TOP", pointBtn, "BOTTOM", 0, -2)
    pointMenu:EnableMouse(true)
    pointMenu:Hide()
    pointMenu:SetScript("OnHide", function()
        if not anchorMenu:IsShown() then
            clickAway:Hide()
        end
    end)

    for i, option in ipairs(ANCHOR_POINT_OPTIONS) do
        local pt = option.value
        local item = CreateFrame("Button", nil, pointMenu, "BackdropTemplate")
        item:SetSize(MENU_WIDTH - 2, ITEM_HEIGHT)
        item:SetPoint("TOPLEFT", 1, -(i - 1) * ITEM_HEIGHT - 1)
        item:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
        })
        item:SetBackdropColor(0, 0, 0, 0)
        local itemText = item:CreateFontString(nil, "OVERLAY")
        ApplyFont(itemText, 11, "")
        itemText:SetPoint("LEFT", 6, 0)
        itemText:SetText(option.label)
        itemText:SetTextColor(1, 1, 1, 1)
        item:SetScript("OnEnter", function()
            item:SetBackdropColor(0.2, 0.4, 0.6, 1)
        end)
        item:SetScript("OnLeave", function()
            item:SetBackdropColor(0, 0, 0, 0)
        end)
        item:SetScript("OnClick", function()
            pointText:SetText(option.label)
            pointMenu:Hide()
            local key = popup.key
            local target = key and moverTargets[key]
            if target then
                target.SetAnchorPoint(pt)
            elseif key then
                BR.Config.Set("groups." .. key .. ".anchorPoint", pt)
            end
        end)
    end
    pointMenu:SetSize(MENU_WIDTH, #ANCHOR_POINT_OPTIONS * ITEM_HEIGHT + 2)

    pointBtn:SetScript("OnClick", function()
        if pointMenu:IsShown() then
            pointMenu:Hide()
        else
            anchorMenu:Hide()
            pointMenu:Show()
            clickAway:Show()
        end
    end)

    ---Save the typed coordinates. Text that is not a number reverts to the saved position.
    ---@return boolean saved
    local function ApplyCoords()
        local key = popup.key
        if not key then
            return false
        end
        local xVal = tonumber(xEdit:GetText())
        local yVal = tonumber(yEdit:GetText())
        if not xVal or not yVal then
            local pos = GetSavedPosition(key)
            SyncPopupCoords(key, pos.x, pos.y)
            return false
        end
        SavePosition(key, RoundCoord(xVal), RoundCoord(yVal))
        return true
    end

    local applyBtn = BR.CreateButton(popup, L["Mover.Apply"], function()
        if ApplyCoords() then
            popup:Hide()
        end
    end)
    applyBtn:SetPoint("BOTTOM", 0, 8)

    local closeBtn = BR.AddCloseButton(popup)
    closeBtn:SetFrameLevel(titleBar:GetFrameLevel() + 1)

    -- Enter keeps the popup open, so the user can adjust and check in steps.
    local function OnEnterPressed(self)
        ApplyCoords()
        self:ClearFocus()
    end
    local function OnEscapePressed(self)
        self:ClearFocus()
        popup:Hide()
    end
    xEdit:SetScript("OnEnterPressed", OnEnterPressed)
    yEdit:SetScript("OnEnterPressed", OnEnterPressed)
    xEdit:SetScript("OnEscapePressed", OnEscapePressed)
    yEdit:SetScript("OnEscapePressed", OnEscapePressed)
    xEdit:SetScript("OnTabPressed", function()
        yEdit:SetFocus()
    end)
    yEdit:SetScript("OnTabPressed", function()
        xEdit:SetFocus()
    end)

    BR.CloseOnEscape(popup)

    popup.xEdit = xEdit
    popup.yEdit = yEdit
    popup.anchorText = anchorText
    popup.anchorBtn = anchorBtn
    popup.anchorMenu = anchorMenu
    popup.pointText = pointText
    popup.pointBtn = pointBtn
    popup.pointArrow = pointArrow
    popup.pointMenu = pointMenu
    function popup:RefreshFonts()
        RefreshFonts(popupFonts)
    end
    popup:SetScript("OnHide", function()
        HideAllMenus()
        RefreshCoordButtons()
    end)
    popup:HookScript("OnShow", RefreshCoordButtons)
    popup:Hide()
    return popup
end

---Point the popup at a box, below its name, on the side that has room.
---@param popup CoordinatePopup
---@param box MoverBox
local function AttachPopup(popup, box)
    popup.key = box.key
    popup:ClearAllPoints()
    local right = GetPointCoords(box, "RIGHT")
    local room = POPUP_GAP * box:GetEffectiveScale() + POPUP_WIDTH * popup:GetEffectiveScale()
    if right and right + room > UIParent:GetRight() * UIParent:GetEffectiveScale() then
        popup:SetPoint("TOPRIGHT", box, "TOPLEFT", -POPUP_GAP, 0)
    else
        popup:SetPoint("TOPLEFT", box, "TOPRIGHT", POPUP_GAP, 0)
    end
    PaintPopupAnchor(popup, box.key)
    RefreshCoordButtons()
end

---@param box MoverBox
local function ToggleCoordinatePopup(box)
    if ShownPopupFor(box.key) then
        HidePopupFor(box.key)
        return
    end
    local popup = coordPopup
    if not popup then
        popup = CreateCoordinatePopup()
        coordPopup = popup
    end
    popup:RefreshFonts()
    AttachPopup(popup, box)

    local pos = GetSavedPosition(box.key)
    popup.xEdit:SetText(tostring(pos.x))
    popup.yEdit:SetText(tostring(pos.y))

    popup.anchorMenu:Hide()
    popup.pointMenu:Hide()

    popup:Show()
end

---@class MoverBoxConfig
---@field key string A group id, or a registered target
---@field size? fun(): number, number The box stands alone and moves itself. nil: it covers its parent and moves the parent
---@field coords fun(): number?, number? The position that a drop at the current place saves
---@field onDragStart? fun()
---@field onDrop fun() Saves the position

---@class MoverBox : Frame
---@field key string
---@field label FontString
---@field coordButton CoordinateButton
---@field isDragging boolean
---@field UpdateStyle fun(self: MoverBox) Applies the font and the size again

---The box that the player drags to place a display, with its name and its coordinates. It starts
---hidden, and the caller writes the name.
---@param parent Frame
---@param config MoverBoxConfig
---@return MoverBox
local function CreateBox(parent, config)
    local ApplyFont = BR.DisplayFonts.Apply
    local key, size, coords = config.key, config.size, config.coords

    local box = CreateFrame("Frame", nil, parent) --[[@as MoverBox]]
    box.key = key
    box.isDragging = false
    -- Above the options panel, which opens over the default position.
    box:SetFrameStrata("FULLSCREEN")
    box:EnableMouse(true)
    box:RegisterForDrag("LeftButton")
    local moved = parent
    if size then
        moved = box
        box:SetClampedToScreen(true)
        box:SetMovable(true)
    else
        box:SetAllPoints()
    end

    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    BR.SetThemeColorTexture(bg, MOVER_BODY)
    AddMoverEdge(box, MOVER_EDGE)

    box.label = box:CreateFontString(nil, "OVERLAY")
    box.label:SetPoint("BOTTOM", box, "TOP", 0, 4)

    function box:UpdateStyle()
        if size then
            self:SetSize(size())
        end
        ApplyFont(self.label, MOVER_FONT_SIZE)
    end
    -- SetText on a FontString with no font raises an error.
    box:UpdateStyle()
    BR.SetThemeTextColor(box.label, MOVER_TEXT)

    box.coordButton = BR.Components.CoordinateButton(box, {
        label = L["Mover.SetPosition"],
        isOpen = function()
            return ShownPopupFor(key) ~= nil
        end,
        onClick = function()
            ToggleCoordinatePopup(box)
        end,
    })
    box.coordButton:SetPoint("TOP", box, "BOTTOM", 0, -4)
    box.coordButton:SetClampedToScreen(true)

    BR.SetupTooltip(box, L["Mover.DragTooltip"])

    local function SyncCoords()
        local x, y = coords()
        if x and y then
            box.coordButton:SetCoords(x, y)
            SyncPopupCoords(key, x, y)
        end
    end

    local function FinishDrag()
        box.isDragging = false
        moved:StopMovingOrSizing()
        SyncCoords()
        config.onDrop()
        local popup = ShownPopupFor(key)
        if popup then
            AttachPopup(popup, box)
        end
    end

    box:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        if config.onDragStart then
            config.onDragStart()
        end
        local popup = coordPopup
        if popup and popup:IsShown() then
            AttachPopup(popup, self)
        end
        self.isDragging = true
        moved:StartMoving()
    end)
    box:SetScript("OnDragStop", FinishDrag)
    box:SetScript("OnHide", function(self)
        if self.isDragging then
            FinishDrag()
        end
        BR.HideTooltipOf(self)
        BR.HideTooltipOf(self.coordButton)
    end)
    box:SetScript("OnUpdate", function(self)
        if self.isDragging then
            SyncCoords()
        else
            local pos = GetSavedPosition(key)
            self.coordButton:SetCoords(RoundCoord(pos.x), RoundCoord(pos.y))
        end
    end)
    box:SetScript("OnMouseUp", function(self, button)
        if not self.isDragging and button == "LeftButton" then
            ToggleCoordinatePopup(self)
        end
    end)

    box:Hide()
    boxes[key] = box
    return box
end

---The icon size of the first member of a group, so that the mover covers the first icon. An empty
---group takes the size of All categories.
---@param groupId string
---@return number width
---@return number height
local function MoverSize(groupId)
    local member = Groups.Members(groupId)[1]
    local category ---@type CategoryName?
    if member and member.kind == "category" then
        category = member.key
    elseif member then
        local entry = BySettingKey(member.key)
        category = entry and entry.category
    end
    return IconDimensions(category)
end

---@param groupId string
---@return MoverBox
local function CreateMoverFrame(groupId)
    local mover ---@type MoverBox
    mover = CreateBox(UIParent, {
        key = groupId,
        size = function()
            return MoverSize(groupId)
        end,
        coords = function()
            local x, y = GroupMoverOffsets(mover, groupId)
            return x, y
        end,
        onDragStart = function()
            DimContainer(groupId)
            -- The sub-icon buttons sit at screen coordinates and do not follow the drag.
            if BR.SecureButtons then
                BR.SecureButtons.HideSecureFramesForGroup(groupId)
            end
        end,
        onDrop = function()
            SaveMoverPosition(mover, groupId)
        end,
    })
    return mover
end

PositionMoverFrame = function(groupId)
    local mover = moverFrames[groupId]
    if not mover or mover.isDragging then
        return
    end
    local pos = Groups.Get(groupId).position
    local point, extFrame, extPoint = ContainerAnchor(groupId)
    mover:ClearAllPoints()
    mover:SetPoint(point, extFrame or UIParent, extPoint or "CENTER", pos.x, pos.y)
    if coordPopup and not coordPopup.xEdit:HasFocus() and not coordPopup.yEdit:HasFocus() then
        -- Keep the text that the user edits.
        SyncPopupCoords(groupId, pos.x, pos.y)
    end
end

local function InitializeMovers()
    ResolveAnchorParent = BR.Display.ResolveAnchorParent
    for _, groupId in ipairs(Groups.Ids()) do
        moverFrames[groupId] = CreateMoverFrame(groupId)
        PositionMoverFrame(groupId)
        lastDirection[groupId] = Groups.Get(groupId).layoutDirection
    end
end

-- ClearAllPoints cancels an active StartMoving() drag, so PositionMoverFrame returns
-- early while mover.isDragging is true. Never bypass that guard.
local function UpdateAnchor()
    if not BR.Display.groupFrames then
        return
    end

    local unlocked = not BR.Display.IsFrameLocked()
    local shown = {}
    for _, groupId in ipairs(Groups.Ids()) do
        if unlocked and Groups.Get(groupId).enabled then
            local mover = moverFrames[groupId]
            if not mover then
                mover = CreateMoverFrame(groupId)
                moverFrames[groupId] = mover
                lastDirection[groupId] = Groups.Get(groupId).layoutDirection
            end
            mover.label:SetText(MoverLabel(groupId))
            mover:UpdateStyle()
            PositionMoverFrame(groupId)
            mover:Show()
            shown[groupId] = true
        end
    end
    for groupId, mover in pairs(moverFrames) do
        if not shown[groupId] then
            mover:Hide()
        end
    end
end

local function HideAllMovers()
    if coordPopup then
        coordPopup:Hide()
    end
    for _, mover in pairs(moverFrames) do
        mover:Hide()
    end
end

local function ConvertDirectionPositions()
    for _, groupId in ipairs(Groups.Ids()) do
        local dir = Groups.Get(groupId).layoutDirection
        local oldDir = lastDirection[groupId]
        -- The offset of an anchored display is relative to the anchor, so it needs no conversion.
        if oldDir and oldDir ~= dir and not ResolveAnchorParent(groupId) then
            local oldAnchor = DIRECTION_ANCHORS[oldDir]
            local newAnchor = DIRECTION_ANCHORS[dir]
            local pos = Groups.Get(groupId).position
            local w, size = MoverSize(groupId)
            local nx, ny = ConvertPosition(oldAnchor, newAnchor, pos.x, pos.y, w, size)
            SavePosition(groupId, nx, ny)
        end
        lastDirection[groupId] = dir
    end
end

---Let a display that is not a buff category use the coordinate popup.
---@param key string Popup key, in the namespace of the group ids
---@param adapter MoverTarget
local function RegisterTarget(key, adapter)
    moverTargets[key] = adapter
end

BR.CallbackRegistry:RegisterCallback("GroupsChanged", function(_, groupId, key)
    if not groupId then
        return
    end
    local group = Groups.Get(groupId)
    if key == "" then
        -- A new group can reuse the id of a deleted one.
        lastDirection[groupId] = group and group.layoutDirection
        if not group then
            HidePopupFor(groupId)
            if moverFrames[groupId] then
                moverFrames[groupId]:Hide()
            end
        end
        return
    end
    if key == "position" or key == "anchorFrame" then
        RepositionGroup(groupId)
    end
    if key == "anchorFrame" or key == "anchorPoint" then
        RepaintPopupAnchor(groupId)
    end
end)

-- The popup key can name a group that the new profile lacks. A direction of the old profile
-- would make ConvertDirectionPositions move a position that kept its direction.
BR.CallbackRegistry:RegisterCallback("ProfileChanged", function()
    if coordPopup then
        coordPopup:Hide()
    end
    wipe(lastDirection)
end)

BR.Display.AnchorChoices = ScanAnchorFrames
BR.Display.AnchorFrameLabel = AnchorFrameLabel

BR.Movers = {
    Initialize = InitializeMovers,
    UpdateAnchor = UpdateAnchor,
    HideAll = HideAllMovers,
    RegisterTarget = RegisterTarget,
    PickFrame = StartPicking,
    RememberAnchorFrame = RememberAnchorFrame,
    CreateBox = CreateBox,
    HideCoordinatePopup = HidePopupFor,
    AnchoredOffsets = AnchoredOffsets,
    GetMoverFrames = function()
        return moverFrames
    end,
    ConvertDirectionPositions = ConvertDirectionPositions,
}
