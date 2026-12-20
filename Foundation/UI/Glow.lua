local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- GLOW MODULE
-- ============================================================================
-- Glow primitives for expiration warnings and consumable rebuff borders.

local LCG = LibStub("LibCustomGlow-1.0")

BR.Glow = {}

BR.Glow.Type = {
    Pixel = 1,
    AutoCast = 2,
    Border = 3,
    Proc = 4,
}

local GlowType = BR.Glow.Type

-- Matches the LibCustomGlow default color.
BR.Glow.DEFAULT_COLOR = { 0.95, 0.95, 0.32, 1 }

local EXPIRATION_KEY = "BR_expiration"

---@class PendingGlow
---@field typeIndex number
---@field color RGBA|nil
---@field size number
---@field xOff number
---@field yOff number
---@field params? GlowParams

---@class ExpirationGlow : PendingGlow
---@field showing boolean
---@field started boolean

---@class GlowHost : Frame
---@field _brGlowPending? table<string, PendingGlow> Starts that wait for a size, by glow key
---@field _brSizeRetryHooked? true
---@field _brExpiration? ExpirationGlow

-- All glow state lives on a child frame with a fixed parent. On release, the LCG pool clears
-- GetParent()[frame.name], so a target that changes parent between Start and Stop throws
-- "doesn't belong to this pool".
local glowHosts = setmetatable({}, { __mode = "k" }) ---@type table<Frame, GlowHost>

---@param frame Frame
---@return GlowHost
local function GetHost(frame)
    local host = glowHosts[frame]
    if not host then
        host = CreateFrame("Frame", nil, frame) --[[@as GlowHost]]
        host:SetAllPoints(frame)
        glowHosts[frame] = host
    end
    return host
end

-- ============================================================================
-- PULSING BORDER (shared primitive)
-- ============================================================================

---@param frame Frame
---@param key string Namespaces the border state on the frame
---@param color RGBA|nil nil for DEFAULT_COLOR
---@param thickness? number In pixels
---@param xOffset? number Outward offset on each side
---@param yOffset? number Outward offset on each side
---@param animDuration? number Pulse duration in seconds
local function PulsingBorderStart(frame, key, color, thickness, xOffset, yOffset, animDuration)
    color = color or BR.Glow.DEFAULT_COLOR
    local cr, cg, cb, ca = color[1] or 1, color[2] or 1, color[3] or 1, color[4] or 1
    local host = GetHost(frame)
    local stateKey = "_pulsingBorder_" .. key
    local state = host[stateKey]
    thickness = thickness or 2
    xOffset = xOffset or 0
    yOffset = yOffset or 0
    animDuration = animDuration or 0.6

    if not state then
        local holder = CreateFrame("Frame", nil, host)
        holder:SetPoint("TOPLEFT", -xOffset, yOffset)
        holder:SetPoint("BOTTOMRIGHT", xOffset, -yOffset)
        holder:SetFrameLevel(host:GetFrameLevel() + 5)
        local t = holder:CreateTexture(nil, "OVERLAY")
        t:SetPoint("TOPLEFT")
        t:SetPoint("TOPRIGHT")
        t:SetHeight(thickness)
        t:SetColorTexture(cr, cg, cb, ca)
        local b = holder:CreateTexture(nil, "OVERLAY")
        b:SetPoint("BOTTOMLEFT")
        b:SetPoint("BOTTOMRIGHT")
        b:SetHeight(thickness)
        b:SetColorTexture(cr, cg, cb, ca)
        local l = holder:CreateTexture(nil, "OVERLAY")
        l:SetPoint("TOPLEFT")
        l:SetPoint("BOTTOMLEFT")
        l:SetWidth(thickness)
        l:SetColorTexture(cr, cg, cb, ca)
        local r = holder:CreateTexture(nil, "OVERLAY")
        r:SetPoint("TOPRIGHT")
        r:SetPoint("BOTTOMRIGHT")
        r:SetWidth(thickness)
        r:SetColorTexture(cr, cg, cb, ca)
        local ag = holder:CreateAnimationGroup()
        ag:SetLooping("BOUNCE")
        local fade = ag:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0.3)
        fade:SetDuration(animDuration)
        fade:SetSmoothing("IN_OUT")
        state = {
            holder = holder,
            anim = ag,
            fade = fade,
            edges = { t, b, l, r },
            color = { cr, cg, cb, ca },
            thickness = thickness,
            xOffset = xOffset,
            yOffset = yOffset,
            animDuration = animDuration,
        }
        host[stateKey] = state
    else
        local prev = state.color
        if prev[1] ~= cr or prev[2] ~= cg or prev[3] ~= cb or prev[4] ~= ca then
            for _, edge in ipairs(state.edges) do
                edge:SetColorTexture(cr, cg, cb, ca)
            end
            state.color = { cr, cg, cb, ca }
        end
        if state.thickness ~= thickness or state.xOffset ~= xOffset or state.yOffset ~= yOffset then
            state.holder:SetPoint("TOPLEFT", -xOffset, yOffset)
            state.holder:SetPoint("BOTTOMRIGHT", xOffset, -yOffset)
            state.edges[1]:SetHeight(thickness)
            state.edges[2]:SetHeight(thickness)
            state.edges[3]:SetWidth(thickness)
            state.edges[4]:SetWidth(thickness)
            state.thickness = thickness
            state.xOffset = xOffset
            state.yOffset = yOffset
        end
        if state.animDuration ~= animDuration then
            state.fade:SetDuration(animDuration)
            state.animDuration = animDuration
            state.anim:Stop()
            state.anim:Play()
        end
    end
    state.holder:Show()
    if not state.anim:IsPlaying() then
        state.anim:Play()
    end
end

---@param frame Frame
---@param key string Must match the key used in PulsingBorderStart
local function PulsingBorderStop(frame, key)
    local host = glowHosts[frame]
    if not host then
        return
    end
    local state = host["_pulsingBorder_" .. key]
    if state then
        state.anim:Stop()
        state.holder:Hide()
    end
end

-- ============================================================================
-- GLOW TYPES (Pixel, AutoCast, Border, Proc)
-- ============================================================================
-- The profile stores the BR.Glow.Type value that keys each record.
-- Start and Stop look up LCG at call time. If another addon loads a newer LCG, LibStub upgrades
-- the shared table in place, and a load-time reference would stop a glow on the old pool.
-- lcgFrameKey plus the glow key is the parent field where LCG stores its pool frame.

local L = BR.L

---The advanced params of a glow, by param name. nil: the setting is unset, and the type default applies.
---@class GlowParams
---@field lines? number
---@field frequency? number
---@field length? number
---@field particles? number
---@field scale? number
---@field duration? number
---@field startAnim? boolean

---The glow look of a category and an alert kind.
---@class GlowSettings
---@field typeIndex number A BR.Glow.Type value
---@field color? RGBA nil for the library color
---@field size number
---@field params? GlowParams
---@field glowXOffset number
---@field glowYOffset number

-- Read-only, shared by every Start call.
---@type GlowParams
local EMPTY_PARAMS = {}

local Types = {
    [GlowType.Pixel] = {
        name = L["Glow.Pixel"],
        lcgFrameKey = "_PixelGlow",
        Start = function(f, color, key, size, xOff, yOff, params)
            local p = params or EMPTY_PARAMS
            LCG.PixelGlow_Start(f, color, p.lines, p.frequency, p.length or 10, size, xOff, yOff, false, key)
        end,
        Stop = function(f, key)
            LCG.PixelGlow_Stop(f, key)
        end,
    },
    [GlowType.AutoCast] = {
        name = L["Glow.AutoCast"],
        lcgFrameKey = "_AutoCastGlow",
        Start = function(f, color, key, size, xOff, yOff, params)
            local p = params or EMPTY_PARAMS
            LCG.AutoCastGlow_Start(f, color, p.particles, p.frequency, p.scale or (size / 2), xOff, yOff, key)
        end,
        Stop = function(f, key)
            LCG.AutoCastGlow_Stop(f, key)
        end,
    },
    [GlowType.Border] = {
        name = L["Glow.Border"],
        Start = function(f, color, key, size, xOff, yOff, params)
            local p = params or EMPTY_PARAMS
            PulsingBorderStart(f, key, color, size, xOff, yOff, p.frequency)
        end,
        Stop = function(f, key)
            PulsingBorderStop(f, key)
        end,
    },
    [GlowType.Proc] = {
        name = L["Glow.Proc"],
        lcgFrameKey = "_ProcGlow",
        Start = function(f, color, key, _, xOff, yOff, params)
            local p = params or EMPTY_PARAMS
            LCG.ProcGlow_Start(f, {
                color = color,
                key = key,
                duration = p.duration or 1,
                startAnim = p.startAnim or false,
                xOffset = xOff,
                yOffset = yOff,
            })
        end,
        Stop = function(f, key)
            LCG.ProcGlow_Stop(f, key)
        end,
    },
}

BR.Glow.Types = Types

---The glow type of a kind, its color, and whether the type draws its own art in place of the color.
---@param read fun(key: string): any The value of a glow key, nil where unset
---@param prefix GlowKeyPrefix
---@return integer typeIndex A BR.Glow.Type value
---@return RGBA? color Nil while the type draws its own art, or while no color is set
---@return boolean ownArt
function BR.Glow.ResolveLook(read, prefix)
    local typeFallback = prefix == "missingGlow" and GlowType.Pixel or BR.defaults.defaults.glowType
    local typeIndex = read(prefix .. "Type") or typeFallback
    if not Types[typeIndex] then
        typeIndex = typeFallback
    end
    if typeIndex == GlowType.Proc and not read(prefix .. "ProcUseCustomColor") then
        return typeIndex, nil, true
    end
    return typeIndex, read(prefix .. "Color"), false
end

-- If Glow.Start runs before the host rect resolves, LCG sizes every glow texture to 0x0.
-- Glow.Start then stores the request on the host, and OnSizeChanged dispatches it.
local function FlushPending(host)
    if host:GetWidth() < 1 or host:GetHeight() < 1 then
        return
    end
    local pending = host._brGlowPending
    if not pending then
        return
    end
    for key, req in pairs(pending) do
        local def = Types[req.typeIndex]
        if def then
            def.Start(host, req.color, key, req.size, req.xOff, req.yOff, req.params)
            -- SetExpiration dispatches again on the next render until state.started is true.
            if key == EXPIRATION_KEY then
                local state = host._brExpiration
                if state then
                    state.started = true
                end
            end
        end
        pending[key] = nil
    end
end

local function EnsureSizeRetry(host)
    if host._brSizeRetryHooked then
        return
    end
    host._brSizeRetryHooked = true
    host:HookScript("OnSizeChanged", FlushPending)
end

---@param frame Frame
---@param typeIndex number A BR.Glow.Type value
---@param color RGBA|nil nil for the library color
---@param key string Unique per glow instance on the frame
---@param size number Thickness or scale, by type
---@param xOffset? number Outward offset on each side
---@param yOffset? number Outward offset on each side
---@param params? GlowParams
---@return boolean started False for an unknown type, or when the host has no size and the start waits
function BR.Glow.Start(frame, typeIndex, color, key, size, xOffset, yOffset, params)
    xOffset = xOffset or 0
    yOffset = yOffset or 0
    local def = Types[typeIndex]
    if not def then
        return false
    end
    local host = GetHost(frame)
    -- GetWidth forces the client to resolve the rect.
    if not host:IsRectValid() then
        host:GetWidth()
    end
    if host:GetWidth() < 1 or host:GetHeight() < 1 then
        local pending = host._brGlowPending
        if not pending then
            pending = {}
            host._brGlowPending = pending
        end
        pending[key] = {
            typeIndex = typeIndex,
            color = color,
            size = size,
            xOff = xOffset,
            yOff = yOffset,
            params = params,
        }
        EnsureSizeRetry(host)
        return false
    end
    if host._brGlowPending then
        host._brGlowPending[key] = nil
    end
    def.Start(host, color, key, size, xOffset, yOffset, params)
    return true
end

---@param frame Frame
---@param typeIndex number A BR.Glow.Type value
---@param key string Must match the key used in Start
function BR.Glow.Stop(frame, typeIndex, key)
    local host = glowHosts[frame]
    if not host then
        return
    end
    if host._brGlowPending then
        host._brGlowPending[key] = nil
    end
    local def = Types[typeIndex]
    if def then
        -- A stale LCG pool or a frame reclaimed elsewhere throws "doesn't belong to this pool".
        pcall(def.Stop, host, key)
        local lcgKey = def.lcgFrameKey
        if lcgKey then
            host[lcgKey .. (key or "")] = nil
        end
    end
end

---For a caller that does not know the active glow type.
---@param frame Frame
---@param key string Must match the key used in Start
function BR.Glow.StopAll(frame, key)
    for typeIndex in pairs(Types) do
        BR.Glow.Stop(frame, typeIndex, key)
    end
end

-- ============================================================================
-- HIGH-LEVEL GLOW FUNCTIONS
-- ============================================================================

---@param a RGBA|nil
---@param b RGBA|nil
---@return boolean
local function ColorsEqual(a, b)
    if a == b then
        return true
    end
    if not a or not b then
        return false
    end
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]
end

---@param a table|nil
---@param b table|nil
---@return boolean
local function ShallowEqual(a, b)
    if a == b then
        return true
    end
    if not a or not b then
        return false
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

-- Per glow type: the param name that the Types starters read, mapped to the setting key suffix.
local ADVANCED_PARAM_SUFFIXES = {
    [GlowType.Pixel] = { lines = "PixelLines", frequency = "PixelFrequency", length = "PixelLength" },
    [GlowType.AutoCast] = { particles = "AutocastParticles", frequency = "AutocastFrequency", scale = "AutocastScale" },
    [GlowType.Border] = { frequency = "BorderFrequency" },
    [GlowType.Proc] = { duration = "ProcDuration", startAnim = "ProcStartAnim" },
}

---@type table<GlowKeyPrefix, table<number, table<string, string>>>
local ADVANCED_PARAM_KEYS = { glow = {}, missingGlow = {} }
for prefix, byType in pairs(ADVANCED_PARAM_KEYS) do
    for typeIndex, suffixes in pairs(ADVANCED_PARAM_SUFFIXES) do
        local keys = {}
        for param, suffix in pairs(suffixes) do
            keys[param] = prefix .. suffix
        end
        byType[typeIndex] = keys
    end
end

-- The keys that style the glow of one alert kind, after its enable key: type, color, size, the advanced
-- params of every type, and the offsets.
---@type table<GlowKeyPrefix, string[]>
local STYLE_KEYS = {}
for prefix in pairs(ADVANCED_PARAM_KEYS) do
    local keys = { prefix .. "Type", prefix .. "Color", prefix .. "Size" }
    for _, suffixes in pairs(ADVANCED_PARAM_SUFFIXES) do
        for _, suffix in pairs(suffixes) do
            keys[#keys + 1] = prefix .. suffix
        end
    end
    keys[#keys + 1] = prefix .. "ProcUseCustomColor"
    keys[#keys + 1] = prefix .. "XOffset"
    keys[#keys + 1] = prefix .. "YOffset"
    STYLE_KEYS[prefix] = keys
end

---The setting keys that style the glow of one alert kind. The caller must not change the list.
---@param keyPrefix GlowKeyPrefix
---@return string[]
function BR.Glow.GetStyleKeys(keyPrefix)
    return STYLE_KEYS[keyPrefix]
end

---The setting key of each advanced param of a glow type, by param name.
---@param typeIndex number
---@param keyPrefix? GlowKeyPrefix
---@return table<string, string>? keys Nil for an unknown type
function BR.Glow.GetAdvancedKeys(typeIndex, keyPrefix)
    return ADVANCED_PARAM_KEYS[keyPrefix or "glow"][typeIndex]
end

---@param t table Glow settings with prefixed keys, for example db.defaults
---@param typeIndex number
---@param keyPrefix? GlowKeyPrefix
---@return GlowParams? params Nil when no advanced setting is set
function BR.Glow.BuildAdvancedParams(t, typeIndex, keyPrefix)
    local keys = ADVANCED_PARAM_KEYS[keyPrefix or "glow"][typeIndex]
    if not keys then
        return nil
    end
    local params
    for param, key in pairs(keys) do
        local value = t[key]
        if value ~= nil then
            params = params or {}
            params[param] = value
        end
    end
    return params
end

---@param frame Frame
---@param show boolean
---@param cachedSettings? GlowSettings Nil reads the glow settings from db.defaults
function BR.Glow.SetExpiration(frame, show, cachedSettings)
    local host = glowHosts[frame]
    local state = host and host._brExpiration

    if show then
        local typeIndex, color, size, params, xOff, yOff
        if cachedSettings then
            typeIndex = cachedSettings.typeIndex
            color = cachedSettings.color
            size = cachedSettings.size
            params = cachedSettings.params
            xOff = cachedSettings.glowXOffset or 0
            yOff = cachedSettings.glowYOffset or 0
        else
            local d = BR.profile.defaults
            typeIndex, color = BR.Glow.ResolveLook(function(key)
                return d[key]
            end, "glow")
            size = d.glowSize
            params = BR.Glow.BuildAdvancedParams(d, typeIndex)
            xOff = d.glowXOffset or 0
            yOff = d.glowYOffset or 0
        end

        -- A restart resets the animation. A deferred request keeps started false, and the host
        -- OnSizeChanged retry owns its dispatch.
        if
            state
            and state.showing
            and state.started
            and state.typeIndex == typeIndex
            and state.size == size
            and state.xOff == xOff
            and state.yOff == yOff
            and ColorsEqual(state.color, color)
            and ShallowEqual(state.params, params)
        then
            return
        end

        if state and state.showing then
            BR.Glow.Stop(frame, state.typeIndex, EXPIRATION_KEY)
        end

        local started = BR.Glow.Start(frame, typeIndex, color, EXPIRATION_KEY, size, xOff, yOff, params)
        GetHost(frame)._brExpiration = {
            showing = true,
            started = started,
            typeIndex = typeIndex,
            size = size,
            color = color,
            xOff = xOff,
            yOff = yOff,
            params = params,
        }
    else
        if state and state.showing then
            BR.Glow.Stop(frame, state.typeIndex, EXPIRATION_KEY)
            state.showing = false
            state.started = false
        end
    end
end
