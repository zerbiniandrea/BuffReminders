local _, ns = ...
---@class BR
local BR = ns

-- The action that the display wires for a click: a spell, an item, a macro, or a chat request.

local AsSpellList = BR.GameContext.Spells.AsList
local FirstOwnedItem = BR.GameContext.Items.FirstOwned
local ItemCooldownState = BR.GameContext.Items.CooldownState
local ChatRequest = BR.ChatRequest
local IsCategoryClickable = BR.Config.IsCategoryClickable
local IsCountdownEntry = BR.Reminders.IsCountdownEntry
local PLAYER_CLASS = BR.GameContext.PLAYER_CLASS
local CustomItemMode = BR.CustomCategory.ItemMode
local GetClickItems = BR.ConsumableCategory.GetClickItems
local IsKnown = BR.GameContext.Spells.IsKnown
local RepairUsesItem = BR.GameContext.Equipment.RepairUsesItem
local ClickTargets = BR.ClickTargets
local GetCastableSpell = ClickTargets.GetCastableSpell
local GetTarget = ClickTargets.GetTarget
local PickDefCast = ClickTargets.PickDefCast
local wipe = wipe

---@class ClickActions
local ClickActions = {}

---The item that a click on the custom buff uses.
---@param buff CustomBuff
---@return number?
local function GetCustomItem(buff)
    local items = buff.itemIDs
    if not items then
        return nil
    end
    return FirstOwnedItem(items, CustomItemMode(buff)) or AsSpellList(items)[1]
end

---The known spell that a click on the custom buff casts. A caller resolves macro and item actions first.
---@param buff CustomBuff
---@return number?
local function GetCustomSpell(buff)
    if buff.clickAction == "spell" then
        if buff.castSpellID and IsKnown(buff.castSpellID) then
            return buff.castSpellID
        end
        return nil
    end
    local spellID = buff.spellID
    if type(spellID) == "table" then
        spellID = spellID[1]
    end
    if spellID and IsKnown(spellID) then
        return spellID
    end
    return nil
end

---Click to cast governs casting. A chat request and a custom buff with its own click action
---answer their own settings, so both stay clickable where click-to-cast is off.
---@param category string?
---@param def BuffDef?
---@param hasChatRequest boolean
---@return boolean
function ClickActions.KeepsClickWhenCastOff(category, def, hasChatRequest)
    if hasChatRequest then
        return true
    end
    return category == "custom" and def ~= nil and def.clickAction ~= nil
end

local FEL_DOMINATION_ID = BR.BuffData.petSpells.felDomination
-- An unresolved spell name at login is not cached, so the next display cycle retries it.
---@type table<string, string>
local petSummonMacros = {}

---The macro that casts Fel Domination before a pet summon, nil when the summon casts alone.
---@param spellName string
---@return string?
local function PetSummonMacro(spellName)
    if not BR.profile.defaults.useFelDomination or not IsKnown(FEL_DOMINATION_ID) then
        return nil
    end
    local macro = petSummonMacros[spellName]
    if macro then
        return macro
    end
    local felDomName = C_Spell.GetSpellName(FEL_DOMINATION_ID)
    if not felDomName then
        return nil
    end
    macro = "/cast " .. felDomName .. "\n/cast " .. spellName
    petSummonMacros[spellName] = macro
    return macro
end

---Macro lines that run before and after a click uses the item of a buff.
---@param key string Buff key
---@return string? before
---@return string? after
local function GetItemMacroLines(key)
    if key ~= "food" then
        return nil, nil
    end
    local defaults = BR.profile.defaults
    local before, after = defaults.foodMacroBefore, defaults.foodMacroAfter
    return before ~= "" and before or nil, after ~= "" and after or nil
end

-- ============================================================================
-- SECURE ACTIONS
-- ============================================================================
---@alias SecureActionKind "macro"|"item"|"spell"|"none"

---@class BRSecureAction
---@field kind SecureActionKind "none": the left click does nothing
---@field tag string Namespace for the dirty gate. Two actions of one kind from
---different sources must not compare equal.
---@field id any Identity within the tag
---@field macrotext string? Macro text, when it does not depend on live state
---@field itemID number? Item behind the action, also for tooltips and click memory
---@field slot HandSlot? Weapon slot the macro applies the item to
---@field atPlayer boolean? The macro uses the item at the player location
---@field before string? Macro lines that run before the item use
---@field after string? Macro lines that run after the item use
---@field spellID number? kind == "spell"
---@field spellName string? The cast writes this name in place of spellID, because a pet summon does not cast by ID
---@field unit string? Cast target (nil = default targeting)
---@field macroFn function? Builds the macro text, also re-run by PreClick
---@field macroSpellID number? Argument for macroFn
---@field prefix string? Chat channel command in front of chatMsg
---@field chatKey string? Buff key when the action is a chat request
---@field chatMsg string? Request text without the channel prefix
---@field pickDef RaidBuff? PreClick picks the spell and the unit for this buff
---@field spellFn (fun(): number?)? PreClick writes the spell that this function returns
---@field tipSpellID number? Spell that the hover tooltip names, for a macro
---@field tipItemID number? Item that the hover tooltip names, for a macro. With tipSpellID: the repair item

-- Every action constructor fills this one table, and a caller copies what it keeps
-- before the next fill. A resolve runs for every shown frame on every display cycle, so
-- it must not allocate.
local scratchAction = {}

---@param kind SecureActionKind
---@param tag string
---@param id any
---@return BRSecureAction
local function NewAction(kind, tag, id)
    wipe(scratchAction)
    scratchAction.kind = kind
    scratchAction.tag = tag
    scratchAction.id = id
    return scratchAction
end

---A macro action that depends on live state carries its inputs, not its text, so a
---resolve never pays the concat. The write path builds the text.
---@param action BRSecureAction
---@return string?
function ClickActions.MacroText(action)
    if action.macroFn then
        return action.macroFn(action.macroSpellID)
    end
    if action.prefix then
        return action.prefix .. action.chatMsg
    end
    local use
    if action.slot then
        use = "/use item:" .. action.itemID .. "\n/use " .. action.slot
    elseif action.atPlayer then
        use = "/use [@player] item:" .. action.itemID
    elseif action.before or action.after then
        use = "/use item:" .. action.itemID
    else
        return action.macrotext
    end
    if action.before then
        use = action.before .. "\n" .. use
    end
    if action.after then
        use = use .. "\n" .. action.after
    end
    return use
end

---@param itemID number? nil gives an item action that uses nothing
---@param slot HandSlot? nil for a buff that is not a weapon buff
---@param tag string? Overrides the dirty-gate namespace
---@param unit string? Use target (nil = default targeting)
---@param before string? Macro lines that run before the item use
---@param after string? Macro lines that run after the item use
---@return BRSecureAction
local function ItemAction(itemID, slot, tag, unit, before, after)
    local asMacro = slot or before or after
    local action = NewAction(asMacro and "macro" or "item", tag or (asMacro and "macroitem" or "item"), itemID)
    action.itemID = itemID
    action.slot = slot
    action.unit = unit
    action.before = before
    action.after = after
    return action
end
ClickActions.ItemAction = ItemAction

---@param spellID number
---@param unit string? Cast target (nil = default targeting)
---@return BRSecureAction
local function SpellAction(spellID, unit)
    local action = NewAction("spell", "spell", spellID)
    action.spellID = spellID
    action.unit = unit
    return action
end
ClickActions.SpellAction = SpellAction

---A macro the resolver can spell out in full. The text is then also the identity,
---unless a smaller `id` describes it.
---@param tag string
---@param macrotext string
---@param id any?
---@return BRSecureAction
local function MacroAction(tag, macrotext, id)
    local action = NewAction("macro", tag, id or macrotext)
    action.macrotext = macrotext
    return action
end

---Place an item at the player location, because a ground target needs a second click.
---@param itemID number
---@param before string? Macro lines that run before the item use
---@param after string? Macro lines that run after the item use
---@return BRSecureAction
local function PlacedItemAction(itemID, before, after)
    local action = NewAction("macro", "placeditem", itemID)
    action.itemID = itemID
    action.atPlayer = true
    action.before = before
    action.after = after
    return action
end

---A bag item from the consumable scan. A feast or cauldron drops at the player location when
---the placeAtPlayer setting is on.
---@param item BagItem
---@param def BuffDef
---@return BRSecureAction
local function ConsumableItemAction(item, def)
    local before, after = GetItemMacroLines(def.key)
    if item.placed and BR.profile.defaults.placeAtPlayer then
        return PlacedItemAction(item.itemID, before, after)
    end
    return ItemAction(item.itemID, def.weaponSlot, nil, nil, before, after)
end
ClickActions.ConsumableItemAction = ConsumableItemAction

---Summon a pet, wrapped in Fel Domination when the warlock has the option on.
---@param pet PetAction
---@return BRSecureAction
local function PetSummonAction(pet)
    local felMacro = PetSummonMacro(pet.spellName)
    if felMacro then
        return MacroAction("petmacro", felMacro)
    end
    local action = NewAction("spell", "petspell", pet.spellName)
    action.spellID = pet.spellID
    action.spellName = pet.spellName
    return action
end
ClickActions.PetSummonAction = PetSummonAction

---Cast a spell of the pet on the unit, through a macro.
---@param spellID number
---@param unit string?
---@return BRSecureAction? action nil when the spell has no name
local function PetCastAction(spellID, unit)
    local name = BR.GetSpellName(spellID)
    if not name then
        return nil
    end
    return MacroAction("petcast", unit and ("/cast [@" .. unit .. "] " .. name) or ("/cast " .. name))
end

---Run a macro whose text depends on state that PreClick reads at click time, such
---as the weapon slot a poison applies to. The identity is the spell, because
---PreClick rebuilds the text on every click.
---@param macroFn function Builds the macro text from a spell ID
---@param spellID number
---@return BRSecureAction
local function ClickMacroAction(macroFn, spellID)
    local action = NewAction("macro", "clickmacro", spellID)
    action.macroFn = macroFn
    action.macroSpellID = spellID
    return action
end

---What a resolve reads from the icon, beside its buff and category.
---@class ClickRequest
---@field key string Buff key of the icon
---@field pet? PetAction Pet that the icon summons
---@field isPlayerBuff? boolean The player gives the buff, so a click never asks the group for it
---@field displayName? string Buff name for the chat request

-- Resolve fills this one table, so a resolve does not allocate.
---@type ClickRequest
local request = { key = "" }

---Ask the group for a buff the player cannot cast.
---@param req ClickRequest
---@return BRSecureAction? action nil when the buff resolves no request text
local function ChatAction(req)
    local msg = ChatRequest.ResolveMessage(req.key, req.displayName)
    if not msg then
        return nil
    end
    -- The prefix is compared, not folded into the identity: a group change must
    -- rewrite the macro, and the concat belongs on the write path.
    local action = NewAction("macro", "chat", msg)
    action.prefix = ChatRequest.GetPrefix()
    action.chatKey = req.key
    action.chatMsg = msg
    return action
end

---The cast of a resolved spell, else a chat request. The branch order is the action priority.
---@param req ClickRequest
---@param def BuffDef
---@param category CategoryName
---@param db BRProfile
---@param castableID number?
---@param pet PetAction? Pet to summon, in place of castableID
---@return BRSecureAction? action nil when the icon has no click action
local function ResolveCastAction(req, def, category, db, castableID, pet)
    if (castableID or pet) and not def.noClickToCast then
        if pet then
            return PetSummonAction(pet)
        end
        if castableID then
            if def.clickMacro then
                return ClickMacroAction(def.clickMacro, castableID)
            end
            if def.clickSpell then
                local action = SpellAction(castableID, def.castUnit)
                action.spellFn = def.clickSpell
                return action
            end
            -- A pin blocks only a cast that takes a target, so Create Soulstone still casts.
            local unit, blocked = GetTarget(def, category)
            if def.castBy == "pet" then
                if blocked then
                    return NewAction("none", "pinblocked", true)
                end
                return PetCastAction(castableID, unit)
            end
            if blocked and C_Spell.SpellHasRange(castableID) then
                return NewAction("none", "pinblocked", true)
            end
            return SpellAction(castableID, unit)
        end
    end

    if db.requestBuffInChat and def.chatRequestable and not req.isPlayerBuff then
        return ChatAction(req)
    end
    return nil
end

---The macro that summons the vendor mount where it can be summoned, and uses the
---repair item everywhere else. The conditions exclude each other, so one click never
---spends both.
---@return BRSecureAction? action nil when the player owns neither
local function RepairAction()
    local sources = BR.GameContext.Equipment.GetRepairSources()
    local mountName = sources.mountSpellID and BR.GetSpellName(sources.mountSpellID)
    local itemID = sources.itemID
    local macro, tipSpellID, tipItemID
    if mountName and itemID then
        -- Where the mount is blocked, the item takes the whole macro: an area
        -- can block mounts and still read as outdoors, and the conditional
        -- would send the click to a cast that fails.
        tipItemID = itemID
        if BR.GameContext.Equipment.IsRepairMountUsable() then
            macro = "/use [indoors] item:" .. itemID .. "\n/cast [outdoors] " .. mountName
            tipSpellID = sources.mountSpellID
        else
            macro = "/use item:" .. itemID
        end
    elseif mountName then
        macro = "/cast " .. mountName
        tipSpellID = sources.mountSpellID
    elseif itemID then
        macro = "/use item:" .. itemID
        tipItemID = itemID
    else
        return nil
    end
    local action = MacroAction("repair", macro)
    action.tipSpellID = tipSpellID
    action.tipItemID = tipItemID
    return action
end

---@alias ClickResolver fun(req: ClickRequest, def: BuffDef, category: CategoryName, db: BRProfile): BRSecureAction?, BagItem[]?

---The click resolver of a category with no entry in CLICK_RESOLVERS.
---@type ClickResolver
local function ResolveBuffAction(req, def, category, db)
    if req.key == "petPassive" then
        return MacroAction("petassist", "/petassist")
    end

    if req.key == "repairGear" then
        return RepairAction()
    end

    if def.clickMacroText then
        local macrotext = def.clickMacroText()
        return macrotext and MacroAction("clickmacrotext", macrotext) or nil
    end

    local clickItem = def.clickItem
    if clickItem then
        local itemID = clickItem()
        if itemID then
            if def.clickItemAt == "player" then
                return PlacedItemAction(itemID)
            end
            local unit, blocked = GetTarget(def, category)
            if blocked then
                return NewAction("none", "pinblocked", true)
            end
            return ItemAction(itemID, def.weaponSlot, nil, unit)
        end
    end

    local pet = req.pet
    if pet then
        return ResolveCastAction(req, def, category, db, nil, pet)
    end
    return ResolveCastAction(req, def, category, db, GetCastableSpell(def))
end

---@type table<CategoryName, ClickResolver>
local CLICK_RESOLVERS = {
    ---@param def ConsumableBuff
    consumable = function(req, def, _, db)
        local actionItems = GetClickItems(def)
        if actionItems then
            return ConsumableItemAction(actionItems[1], def), actionItems
        end
        -- Nothing in the bags. Cast the creation spell if the player knows one.
        if not def.casterClass or def.casterClass == PLAYER_CLASS then
            if def.clickMacro then
                return ClickMacroAction(def.clickMacro, def.castSpellID)
            end
            if def.castSpellID then
                return SpellAction(def.castSpellID)
            end
        end
        -- The player cannot create the consumable and carries none. Ask the
        -- provider class in chat, as raid and presence buffs do.
        if def.chatRequestable and db.requestBuffInChat then
            return ChatAction(req)
        end
        return nil
    end,
    ---@param def CustomBuff
    custom = function(req, def, category, db)
        local clickAction = def.clickAction
        if clickAction == "macro" then
            local castMacro = def.castMacro
            if castMacro and castMacro ~= "" then
                return MacroAction("custommacro", castMacro)
            end
            return nil
        end
        if clickAction == "item" then
            if def.itemIDs then
                return ItemAction(GetCustomItem(def), nil, "customitem")
            end
            return nil
        end
        return ResolveCastAction(req, def, category, db, GetCustomSpell(def))
    end,
    ---@param def RaidBuff
    raid = function(req, def, category, db)
        local castableID = GetCastableSpell(def)
        -- The stored unit is the current pick, for the hover highlight. PreClick
        -- picks again at click time, because the group can change in between.
        if castableID and def.castOnMissing then
            local _, pickUnit, blocked = PickDefCast(def, castableID)
            local action = SpellAction(castableID, not blocked and (pickUnit or "player") or nil)
            action.pickDef = def
            return action
        end
        return ResolveCastAction(req, def, category, db, castableID)
    end,
}

---The click action of a buff icon. Reads buff data and settings only: no frame
---writes, no secure API. The action is the shared scratch table.
---@param key string Buff key of the icon
---@param def BuffDef?
---@param category CategoryName
---@param pet PetAction? Pet that the icon summons
---@param isPlayerBuff boolean? The player gives the buff, so a click never asks the group for it
---@param displayName string? Buff name for the chat request
---@return BRSecureAction? action nil when the icon has no click action
---@return BagItem[]? actionItems Consumable items behind the action (consumable category only)
function ClickActions.Resolve(key, def, category, pet, isPlayerBuff, displayName)
    -- A click must not spend again the item that started the countdown.
    local entry = BR.Reminders.entries[key]
    if entry and IsCountdownEntry(entry) then
        return nil
    end
    if not def then
        return nil
    end
    request.key = key
    request.pet = pet
    request.isPlayerBuff = isPlayerBuff
    request.displayName = displayName
    return (CLICK_RESOLVERS[category] or ResolveBuffAction)(request, def, category, BR.profile)
end

---Whether the icons of a category can resolve a click action. A category with click-to-cast
---off still resolves when it can host a chat request: only the resolver knows whether a given
---icon lands on one. A custom buff resolves its own click action.
---@param category CategoryName
---@return boolean
function ClickActions.MayResolve(category)
    return IsCategoryClickable(category) or category == "custom" or ChatRequest.WantsCategory(category)
end

---Whether a press on the icon runs the action now. Out of combat only.
---@param key string Buff key of the icon
---@param action BRSecureAction
---@return boolean
function ClickActions.CanRunNow(key, action)
    if action.kind == "none" then
        return false
    end
    local entry = BR.Reminders.entries[key]
    if entry and entry.noClick then
        return false
    end
    -- An unknown cooldown passes, because the use then only fails.
    if action.itemID and ItemCooldownState(action.itemID, true) == "cooling" then
        return false
    end
    if action.pickDef then
        local spellID, _, blocked = PickDefCast(action.pickDef, action.spellID)
        return spellID ~= nil and not blocked
    end
    return true
end

---@alias TooltipSubjectKind "spell"|"item"

---The spell or item that a resolved click action uses.
---@param action BRSecureAction
---@return TooltipSubjectKind? kind nil for a chat request, which asks for the buff itself
---@return number? id
local function ActionSubject(action)
    if action.chatKey then
        return nil
    end
    if action.tipSpellID and not (action.tipItemID and RepairUsesItem()) then
        return "spell", action.tipSpellID
    end
    local itemID = action.tipItemID or action.itemID
    if itemID then
        return "item", itemID
    end
    local spellID = action.macroSpellID or action.spellID
    if action.pickDef then
        spellID = PickDefCast(action.pickDef, spellID)
    elseif action.spellFn then
        spellID = action.spellFn()
    end
    if spellID then
        return "spell", spellID
    end
    return nil
end

---The spell or item that the tooltip of an icon names: what a click uses, else the spell
---that the icon shows. Out of combat only: the click resolvers read unit state, which
---combat can make secret.
---@param def BuffDef?
---@param action BRSecureAction? The resolved click action of the icon
---@param item BagItem? The consumable item that an extra icon shows
---@param pet PetAction? The pet that the icon summons
---@return TooltipSubjectKind? kind
---@return number? id
function ClickActions.Subject(def, action, item, pet)
    if item then
        return "item", item.itemID
    end
    if pet then
        return "spell", pet.spellID
    end
    if not def then
        return nil
    end
    local tooltipItemID = def.tooltipItemID and def.tooltipItemID()
    if tooltipItemID then
        return "item", tooltipItemID
    end
    if action then
        local kind, id = ActionSubject(action)
        if kind then
            return kind, id
        end
    end
    local spellID = GetCastableSpell(def)
    if not spellID then
        local shown = def.spellID
        if type(shown) == "table" then
            spellID = shown[1]
        else
            spellID = shown
        end
    end
    if spellID then
        return "spell", spellID
    end
    return nil
end

BR.ClickActions = ClickActions
