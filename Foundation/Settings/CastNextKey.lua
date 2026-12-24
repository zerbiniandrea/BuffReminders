local _, ns = ...
---@class BR
local BR = ns

-- The keys of the "cast next missing buff" binding. The client saves them, not the profile.

local BUTTON_NAME = "BuffRemindersNextButton"
local BINDING = "CLICK " .. BUTTON_NAME .. ":LeftButton"

_G["BINDING_NAME_" .. BINDING] = BR.L["Binding.CastNext"]

---@class CastNextKey
local CastNextKey = { BUTTON_NAME = BUTTON_NAME }

-- XXX: With no context, the Gamepad UI of WoW Forever reads its own bindings, which lack this one.
local CONTEXT = Enum.BindingContext.None

---@return string[] keys The primary key first
function CastNextKey.Keys()
    -- The annotations lack the context parameter.
    ---@diagnostic disable-next-line: redundant-parameter
    return { GetBindingKey(BINDING, nil, CONTEXT) }
end

---@param key string
---@return boolean
function CastNextKey.IsGamepadKey(key)
    return IsBindingForGamePad(key) == true
end

---@alias KeyDevice "keyboard"|"gamepad" A mouse button counts as a keyboard key

---@param key string
---@return KeyDevice
local function DeviceOf(key)
    return CastNextKey.IsGamepadKey(key) and "gamepad" or "keyboard"
end

---@param keys string[]
---@param device KeyDevice
---@return integer? index The first key of the device
local function IndexOf(keys, device)
    for i, key in ipairs(keys) do
        if DeviceOf(key) == device then
            return i
        end
    end
    return nil
end

---@param device KeyDevice
---@return string? key The first key of the device
function CastNextKey.KeyOf(device)
    local keys = CastNextKey.Keys()
    local index = IndexOf(keys, device)
    return index and keys[index]
end

---Whether the client holds a second key for a device, for example from its own keybindings menu.
---@return boolean
function CastNextKey.HasExtraKey()
    local seen = {}
    for _, key in ipairs(CastNextKey.Keys()) do
        local device = DeviceOf(key)
        if seen[device] then
            return true
        end
        seen[device] = true
    end
    return false
end

---The device of the bound key that is down now.
---@return KeyDevice?
function CastNextKey.PressedDevice()
    for _, key in ipairs(CastNextKey.Keys()) do
        -- A chord ends with its key, for example "SHIFT-F". The minus key is itself a separator.
        if IsKeyDown(key:match("[^-]+$") or "-") then
            return DeviceOf(key)
        end
    end
    return nil
end

---The key of a device, else the primary key.
---@param device? KeyDevice nil: the device that the client reports
---@return string? key nil when no key is bound
function CastNextKey.DeviceKey(device)
    device = device or (BR.Client.IsGamepadUIOn() and "gamepad" or "keyboard")
    return CastNextKey.KeyOf(device) or CastNextKey.Keys()[1]
end

---@param keys string[]
---@return boolean ok
local function Bind(keys)
    local ok = true
    for _, key in ipairs(CastNextKey.Keys()) do
        SetBinding(key, nil, CONTEXT)
    end
    for _, key in ipairs(keys) do
        ok = SetBinding(key, BINDING, CONTEXT) and ok
    end
    return ok
end

---Bind a key in place of the first key of its device. Out of combat only.
---@param newKey string
---@return boolean ok false: the client refuses the key, and nothing changes
---@return string? result What the player must know: the refusal, or the action that lost the key
function CastNextKey.Set(newKey)
    ---@diagnostic disable-next-line: redundant-parameter
    local lostAction = GetBindingAction(newKey, false, CONTEXT)
    local oldKeys = CastNextKey.Keys()
    local keys = {}
    for _, key in ipairs(oldKeys) do
        if key ~= newKey then
            keys[#keys + 1] = key
        end
    end
    local index = IndexOf(oldKeys, DeviceOf(newKey))
    if index and oldKeys[index] ~= newKey then
        keys[index] = newKey
    else
        tinsert(keys, index or #keys + 1, newKey)
    end
    if not Bind(keys) then
        Bind(oldKeys)
        if lostAction ~= "" and lostAction ~= BINDING then
            SetBinding(newKey, lostAction, CONTEXT)
        end
        return false, BR.L["Binding.Refused"]
    end
    SaveBindings(GetCurrentBindingSet())
    if lostAction == "" or lostAction == BINDING then
        return true
    end
    return true, BR.L["Binding.TakenFrom"]:format(GetBindingName(lostAction))
end

---Unbind the first key of a device. Out of combat only.
---@param device KeyDevice
function CastNextKey.Clear(device)
    local keys = CastNextKey.Keys()
    local index = IndexOf(keys, device)
    if not index then
        return
    end
    table.remove(keys, index)
    Bind(keys)
    SaveBindings(GetCurrentBindingSet())
end

BR.CastNextKey = CastNextKey
