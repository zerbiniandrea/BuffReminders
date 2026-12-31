---@meta
-- Type definitions for LuaLS. WoW does not load this file.

-- ============================================================================
-- LIBRARY AND FRAME EXTENSIONS
-- ============================================================================

-- AceDB creates profile and global on a live database. The library type marks them optional.
---@class BRAceDB: AceDBObject-3.0
---@field profile BRProfile
---@field global BRGlobal
---@field char BRCharDB
-- LibDualSpec:EnhanceDatabase adds the dual-spec methods.
---@field IsDualSpecEnabled? fun(self: BRAceDB): boolean
---@field SetDualSpecEnabled? fun(self: BRAceDB, enabled: boolean)
---@field GetDualSpecProfile? fun(self: BRAceDB, spec?: number): string?
---@field SetDualSpecProfile? fun(self: BRAceDB, profileName: string, spec?: number)

---The pet that the caption of a pet icon names.
---@class PetLabel
---@field key string
---@field label string
---@field petFamily? string Hunter only: the pet specialization, for example "Ferocity"
---@field petSpiritBeast? boolean

-- Cooldown text addons skip a cooldown with this flag.
---@class Cooldown
---@field noCooldownCount? boolean
---@field SetCountdownFormatter fun(self: Cooldown, formatter?: NumericRuleFormatter)

-- The annotation library lacks the cursor color of an edit box.
---@class EditBox
---@field SetCursorColor? fun(self: EditBox, r: number, g: number, b: number)

-- The annotation library lacks the engine formatter of countdown numbers.
---@class NumericRuleFormatter
---@field SetBreakpoints fun(self: NumericRuleFormatter, breakpoints: NumericRuleBreakpoint[])

---@class NumericRuleBreakpoint
---@field threshold number
---@field format string
---@field rounding? number A value of Enum.NumericRuleFormatRounding
---@field step? number
---@field components? { div: number }[]

-- The annotation library lacks the setters of an aura button.
---@class TrackerAuraButton: Frame
---@field SetIcon fun(self: TrackerAuraButton, icon: Texture)
---@field SetDurationCooldown fun(self: TrackerAuraButton, cooldown: Cooldown)
---@field SetDurationText fun(self: TrackerAuraButton, text: FontString, options?: { textFormatter: NumericRuleFormatter })
---@field SetApplicationCount fun(self: TrackerAuraButton, text: FontString)
---@field SetApplicationBar fun(self: TrackerAuraButton, bar: StatusBar, options: { minApplications: number, maxApplications: number })
---@field SetCasterName fun(self: TrackerAuraButton, text: FontString, options: { useClassColors: boolean })

-- ============================================================================
-- SHARED ALIASES
-- ============================================================================

---A desc function that gives nil shows no tooltip.
---@alias TooltipText {title: string, desc?: (string|fun(): string?), atlas?: string}
---@alias SpellID number|number[]
---@alias RGBA [number, number, number, number?] Red, green, blue and an optional alpha, 0 to 1
---@alias SpellSink fun(spellID: number)
---@alias ClassName "WARRIOR"|"PALADIN"|"HUNTER"|"ROGUE"|"PRIEST"|"DEATHKNIGHT"|"SHAMAN"|"MAGE"|"WARLOCK"|"MONK"|"DRUID"|"DEMONHUNTER"|"EVOKER"
---@alias RoleType "TANK"|"HEALER"|"DAMAGER"
---@alias ContentType "openWorld"|"dungeon"|"scenario"|"raid"|"housing"|"pvp"
---@alias AlertKind "expiring"|"missing"
---@alias GlowKeyPrefix "glow"|"missingGlow" Setting key prefix of the expiring glow and of the missing glow
---@alias IconSide "TOP"|"BOTTOM"|"LEFT"|"RIGHT"
-- What one cast of the buff covers: the party of the caster, or the whole raid.
---@alias BuffReach "party"|"raid"
-- How the reminder tests that a click reaches a member. "spell": the range of the rank that the
-- click casts. nil: visibility alone decides. BuffReach sets the group scope.
---@alias BuffRangeCheck "spell"
-- Who receives the buff. The category gives the default.
--   group: every member who benefits needs a copy (raid default)
--   anyone: one copy on any member covers the group (presence default)
--   self: only the player
--   ally: one unit that the caster picks. Needs a group (targeted default). "Just on me" modes hide it
--   allyOrSelf: one unit that the caster picks, the player included. Also shown solo
--   tankOrSelf: each tank (TANK role or Main Tank mark), one cast at a time. With no tank, the player
---@alias BuffTarget "group"|"anyone"|"self"|"ally"|"allyOrSelf"|"tankOrSelf"
-- Which copies satisfy the caster: the copy of any caster, or only the copy of the player.
-- A viewer of another class always counts any copy. The category gives the default.
---@alias BuffCopies "any"|"own"
-- Whose spellbook holds the spell. nil: the spellbook of the player.
---@alias SpellCaster "pet"
-- When a ready-check reminder shows. readyCheckSolo: also while solo. casterOnly: also for a player of the caster
-- class. casterInstance: also for a player of the caster class, and for others in dungeons and raids.
---@alias ReadyCheckMode "readyCheck"|"readyCheckSolo"|"casterOnly"|"casterInstance"|"always"
---@alias CasterReadyCheckMode "readyCheck"|"casterOnly"|"always"
---@alias CasterInstanceMode "casterOnly"|"casterInstance"|"always"
---@alias ReadyCheckSettingKey
---| "healthstoneVisibility"
---| "soulstoneVisibility"
---| "manaGemVisibility"
---| "conjuredWaterVisibility"
---| "conjuredFoodVisibility"
-- When a consumable shows while the bags hold none of its items.
---@alias MissingItemsMode "always"|"readyCheck"|"never"
---@alias CombatVisibility "hideInCombat"|"onlyInCombat"
-- When the expiring state of a buff shows. never: only the missing state shows, for example for a permanent enchant
-- or a short buff. inCombat: also under the combat hide, for a buff that gets recast in combat. nil: the expiration
-- settings decide.
---@alias ExpiryWarning "never"|"inCombat"
-- A gate of a consumable on its own content, so the Where choice of the drawer does not apply. delve: it shows only
-- in delves. reusable: a permanent item makes it a free consumable. restock: its detect decides the place, because the
-- category hides in cities by default on retail.
---@alias OwnContentGate "delve"|"reusable"|"restock"
-- Where a stock reminder shows. restedOrDrop: in rested areas, and for a short time elsewhere after the count drops
-- below the threshold.
---@alias StockReminderPlace "rested"|"restedOrDrop"|"always"
---@alias StockPlaceSettingKey "lowWaterPlace"|"reagentPlace"
-- A key of the profile defaults that holds a warning lead in seconds. A nil value: the expiration settings decide.
---@alias LeadSettingKey "battleShoutSeconds"|"sleepingBagSeconds"
-- When the recorded state of the buff on the player stands in for its secret aura. always: in every group.
-- soleCaster: only while no other group member has the class of the buff, because their cast refreshes the copy of the
-- player unseen. nil: never.
---@alias CastMemoryTrust "always"|"soleCaster"
-- Action bar glow fallback while auras are restricted. nil: no fallback.
---@alias GlowMode "whenGlowing"|"whenNotGlowing"
-- The short time after the player enters the content. The reminder shows only in it.
---@alias EntryWindow "dungeon"|"delve"
---@alias BeneficiaryKey "intellect"|"attackPower"|"spirit"
---@alias BuffBeneficiaries table<BeneficiaryKey, table<ClassName, boolean?>?>
---@alias SpecBeneficiaries table<string, table<SpecId, boolean>>

-- ============================================================================
-- BUFF DEFINITIONS
-- ============================================================================

---Set exactly one of `textures` and `spells` for the static side, and at most one of `dynamic` and
---`byRole` for the runtime side. Menus show the static side, and it is the default texture of the
---frame. The runtime side replaces that texture at render time. nil: `spellID` gives the texture.
---@class IconSpec
---@field textures? number[] Texture IDs
---@field spells? number[] Spell IDs, resolved to their textures
---@field dynamic? fun(): number? Texture of each render
---@field byRole? table<RoleType, number> Spell ID per role. It also picks the click-to-cast spell

---@class RaidBuff
---@field spellID SpellID
---@field castSpellID? number Click-to-cast spell when different from spellID
---@field classSpellIDs? table<ClassName, number> The entry of spellID for each class. A scan queries only that entry
---on a member
---@field key string
---@field name string
---@field class ClassName
---@field reach BuffReach In a raid, "party" counts only the subgroup of the player
---@field icons? IconSpec
---@field levelRequired? number
---@field playersOnly? boolean Exclude NPCs from the count, for a buff that NPCs have a variant of
---@field npcSpellID? number The entry of spellID that follower NPCs cast. A restricted read needs it only where
---follower NPCs join the group
---@field defaultEnabled? boolean false: the buff ships disabled, and the user opts in
---@field chatRequestable? boolean A click asks for the buff in chat, for a player who cannot provide it
---@field castOnMissing? boolean The cast takes one target: the click casts on a member who lacks the buff
---@field rangeCheck? BuffRangeCheck
---@field rankedSpell? RankedChoice nil for a buff with classChoices, whose choices are the ranked spells
---@field requiresKnownSpell? boolean Only a player who knows one of the spells sees it, except a chatRequestChoices
---requester. The talents of other members are unreadable
---@field chatRequestChoices? ChatRequestChoices A player of another class asks for these choices, one at a time. That
---player checks only their own auras, out of combat
---@field visibilityCondition? fun(isRestricted: boolean): boolean false hides the buff
---@field combatVisibility? CombatVisibility|fun(): CombatVisibility?
---@field castMemory? CastMemoryTrust
---@field assumedDuration? number Seconds that a cast gives until a live read of the aura. nil: the buff never ends
---@field expiryLead? LeadSettingKey The setting of the warning lead
---@field expiryWarning? ExpiryWarning
---@field classChoices? ClassChoiceGrid Each member wants a choice of their class list. The click casts the choice of
---the largest class set. Needs subChoices, whose pick casts the choice
---@field target? BuffTarget|fun(): BuffTarget A function reads a user setting. Default "group"
---@field subChoices? SubChoiceRow Choice icons beside the reminder
---@field infoTooltip? TooltipText
---@field tooltipLines? fun(tooltip: GameTooltip) Adds lines at the end of the description tooltip

---@class RankedSpell
---@field spellIDs number[] Single-target ranks, highest first
---@field auraIDs number[] Every rank, single-target or group. Each counts as the buff
---@field groupCast? GroupCastRank[] Group ranks that use a reagent, highest first
---@field castBlocked fun(unit: string): boolean True when an aura or the level of the unit makes every cast fail.
---That unit counts as buffed
---@field renewBlocked fun(unit: string): boolean True when the copy on the unit is stronger than the cast. The copy
---then gives the caster no warning
---@field blockerAuras fun(add: SpellSink) Passes add each aura ID that castBlocked and renewBlocked read

---@class GroupCastRank
---@field spellID number
---@field reagent number Item ID that the cast uses

---@class PresenceBuff
---@field spellID SpellID
---@field key string
---@field name string
---@field class ClassName
---@field reach BuffReach In a raid, "party" counts only the subgroup of the player
---@field levelRequired? number
---@field overlayText string
---@field groupId? string Shared setting key. nil: key
---@field icons? IconSpec
---@field infoTooltip? TooltipText
---@field expiryWarning? ExpiryWarning
---@field readyCheckMode? ReadyCheckMode
---@field readyCheckSetting? ReadyCheckSettingKey The setting in defaults that gives the mode, in place of readyCheckMode
---@field target? BuffTarget Default "anyone"
---@field copies? BuffCopies Default "any"
---@field pinnedTarget? "soulstonePinnedTarget" Key in the defaults settings of the name that the user pinned
---@field fallbackRole? RoleType With no pin and no remembered target, the click casts on the first member with this
---role
---@field click? ClickSpec.Item|ClickSpec.Spell nil: the click casts castSpellID
---@field glowMode? GlowMode
---@field groupOnly? boolean Show only in a group
---@field suppressedByEntry? string Hide while the entry with this key is visible, also while it is snoozed
---@field chatRequestable? boolean A click asks for the buff in chat, for a player who cannot provide it
---@field castReady? fun(isRestricted: boolean): boolean?, number? For a caster of the class. false hides the missing
---reminder. The number is the seconds until ready
---@field castSpellID? number|number[] Click-to-cast spell when different from spellID. A list casts the first known
---spell
---@field casterCheck? fun(isRestricted: boolean): string?, boolean? For a player of the class, replaces the group
---scan. Returns the overlay text (nil: no reminder) and true when a click must cast nothing
---@field choiceOrder? ChoiceOrderGrid The user lists the buff choices per content row. An empty row accepts any

---@class ClickSpec.Item
---@field kind "item"
---@field item fun(): number? Item that the click uses on the cast target, or on the player for a consumable.
---A nil result: the click casts
---@field slot? HandSlot Hand that the item applies to

---@class ClickSpec.PlaceItem
---@field kind "placeItem"
---@field item fun(): number? Item that the click places at the player. A nil result: the click casts

---@class ClickSpec.Spell
---@field kind "spell"
---@field spell fun(): number? Spell that the click casts, read at each resolve and at click time. A nil result or an
---unknown spell gives no cast
---@field unit? string Unit that the click casts on. nil: default targeting

---@class ClickSpec.MacroAtClick
---@field kind "macroAtClick"
---@field text fun(): string? Macro text, read at click time and not at each resolve. A nil result casts nothing
---@field subject? fun(): TooltipSubjectKind?, number? Spell or item that the tooltip names, read at hover time

---@alias TooltipSubjectKind "spell"|"item"

---@class ClickSpec.Macro
---@field kind "macro"
---@field text fun(): string? Macro text, read at each resolve. A nil result gives no click
---@field subject? fun(): TooltipSubjectKind?, number? Spell or item that the tooltip names, read at hover time
---@field pausesCastNext? boolean A press pauses the buff for the cast-next key, as an item does

---For a spell that CastSpellByID cannot toggle.
---@class ClickSpec.None
---@field kind "none"

---@class TargetedBuff
---@field spellID SpellID
---@field key string
---@field name string
---@field class ClassName
---@field overlayText string
---@field groupId? string
---@field beneficiaryRole? RoleType
---@field excludeSpellIDs? SpellID Hide when the player knows any of these spells
---@field castBy? SpellCaster
---@field coveredBy? number[] Auras that count as the buff on a unit
---@field icons? IconSpec
---@field requireSpecId? number
---@field infoTooltip? TooltipText
---@field defaultEnabled? boolean false: the buff ships disabled, and the user opts in
---@field casterBuffId? number Buff that the check reads on the caster in place of a group scan
---@field glowMode? GlowMode
---@field target? BuffTarget Default "ally"
---@field copies? BuffCopies Default "own"
---@field rangeCheck? BuffRangeCheck
---@field targetHint? string Gray text after the remembered target name in the icon tooltip
---@field fallbackRole? RoleType With no remembered target, the click casts on the first member with this role
---@field levelRequired? number A caster in the group must have this level to count
---@field expiryWarning? ExpiryWarning
---@field chatRequestable? boolean A click asks for the buff in chat, for a player who cannot provide it
---@field visibilityCondition? fun(isRestricted: boolean): boolean false hides the buff
---@field castReady? fun(isRestricted: boolean): boolean?, number? For the caster. false hides the missing
---reminder. The number is the seconds until ready

---Remaining seconds, the spell that ends first, and the full duration, which sets the warning lead.
---@alias ExpiryReader fun(): number?, number?, number?

---@class SelfDetect.Aura
---@field kind "aura"
---@field auraIDs SpellID Auras of the buff, when different from spellID
---@field expiry? ExpiryReader nil: the auras time the warning

---@class SelfDetect.Enchant
---@field kind "enchant"
---@field enchantID number|table<number, true> One enchant ID, or a set of accepted IDs
---@field duration? number Full duration in seconds. It sets the warning lead

---The buff needs both. The enchant times the warning.
---@class SelfDetect.EnchantAndAura
---@field kind "enchantAndAura"
---@field enchantID number
---@field auraID number

---@class CustomDetect
---@field kind "custom"
---@field isMissing fun(isRestricted: boolean): boolean? nil: the check does not apply

---@class SelfDetect.Custom : CustomDetect
---@field auraIDs? SpellID Auras that must be readable for isMissing to run. nil: it always runs
---@field expiry? ExpiryReader nil: the auras time the warning
---@field duration? number Full duration in seconds, for an expiry that reads none. It sets the warning lead

---@alias SelfDetect SelfDetect.Aura|SelfDetect.Enchant|SelfDetect.EnchantAndAura|SelfDetect.Custom

---@class SelfBuff
---@field spellID? SpellID
---@field key string
---@field name string
---@field class? ClassName
---@field overlayText string
---@field groupId? string
---@field defaultEnabled? boolean false: the buff ships disabled, and the user opts in
---@field visibilityCondition? fun(isRestricted: boolean): boolean false hides the buff
---@field castSpellID? number|number[] Click-to-cast spell when different from spellID. A list casts the first known
---spell
---@field click? ClickSpec.Item|ClickSpec.Spell|ClickSpec.MacroAtClick|ClickSpec.Macro|ClickSpec.None nil: the click casts
---@field subChoices? SubChoiceRow Choice icons beside the reminder
---@field pickGrid? PickGrid The player picks what the click casts in each row
---@field requireSpecId? number Show only when the spec of the player has this spec ID
---@field requiresSpellID? SpellID Show only when the player knows any of these spells
---@field excludeSpellIDs? SpellID Hide when the player knows any of these spells
---@field icons? IconSpec
---@field infoTooltip? TooltipText
---@field detect? SelfDetect nil: the auras of spellID
---@field getPetActions? fun(): PetActionList? Replaces the pet actions of the click
---@field petSacrifice? PetSacrifice The player can sacrifice the pet for a buff
---@field suppressedByEntry? string Hide while the entry with this key is visible, also while it is snoozed
---@field glowMode? GlowMode
---@field combatVisibility? CombatVisibility|fun(): CombatVisibility?
---@field showWhenPresent? boolean Show the icon while the buff is on the player, not while it is missing
---@field overlayTextFn? fun(): string Live overlay text, wins over overlayText
---@field tooltipItemID? fun(): number? Item that the description tooltip shows, read at hover time
---@field tooltipLines? fun(tooltip: GameTooltip) Adds lines at the end of the description tooltip
---@field expiryWarning? ExpiryWarning
---@field castMemory? CastMemoryTrust
---@field assumedDuration? number Seconds that a cast gives until a live read of the aura. nil: the buff never ends

---A known sacrifice spell hides the reminder while a sacrifice buff is up. If a restricted
---context makes the buffs unreadable, the reminder hides unless keepsPet is true.
---@class PetSacrifice
---@field spellID number
---@field auraIDs number[] Buffs that the sacrifice gives
---@field keepsPet fun(): boolean Whether the player keeps the pet out in place of the sacrifice

-- Returns the end of a countdown that replaces the label, the sweep length, the progress text and an icon.
---@alias Countdown fun(): number?, number?, string?, number?

---Any aura with the icon counts as the buff, beside the auras of spellID. Detection only: the displayed icon still
---needs icons.textures.
---@class ConsumableDetect.Icon
---@field kind "icon"
---@field iconID number

---Any temporary enchant on the hand: an oil, a stone or an imbue.
---@class ConsumableDetect.WeaponSlot
---@field kind "weaponSlot"
---@field slot HandSlot
---@field duration? number Full duration in seconds. It sets the warning lead

---The player must carry one of the items. The reminder shows while the bags hold none.
---@class ConsumableDetect.Item
---@field kind "item"
---@field itemIDs number[]
---@field hasCharges? boolean Count charges live: charges change with no bag event to invalidate a cache

---@alias ConsumableDetect
---| ConsumableDetect.Icon
---| ConsumableDetect.WeaponSlot
---| ConsumableDetect.Item
---| CustomDetect

---A setting in defaults: the highest count at which a consumable warns about a low stock. 0 never warns.
---@alias LowStockSettingKey "healthstoneThreshold"|"conjuredWaterThreshold"

---@class ConsumableBuff
---@field spellID? SpellID
---@field key string
---@field name string
---@field overlayText string
---@field overlayTextFn? fun(): string Live overlay text, wins over overlayText
---@field groupId? string
---@field detect? ConsumableDetect nil: the auras of spellID
---@field excludeSpellIDs? SpellID Hide when the player knows any of these spells
---@field icons? IconSpec
---@field itemMaxCharges? number Charges on a full item, for the low-stock count text
---@field lowStockSetting? LowStockSettingKey nil: only an empty bag shows the reminder
---@field readyCheckMode? ReadyCheckMode
---@field readyCheckSetting? ReadyCheckSettingKey The setting in defaults that gives the mode, in place of readyCheckMode
---@field casterClass? ClassName The group must hold a member of this class. Every player sees the reminder
---@field infoTooltip? TooltipText
---@field visibilityCondition? fun(isRestricted: boolean): boolean false hides the buff
---@field combatVisibility? CombatVisibility|fun(): CombatVisibility?
---@field glowMode? GlowMode
---@field consumableCategory? ConsumableCategory Key of the item list in BR.ConsumableData.items that the bag scan reads. nil: no
---bag items
---@field stackSlots? table<number, ConsumableStackSlot[]> Aura spell ID to the slots that the aura takes. Set: the
---items of the category stack, and the reminder shows while the bags hold an item whose slots no active aura takes
---@field outrankedBy? table<number, number[]> Item use spell ID to the auras that leave the item with no effect.
---Such an aura blocks only the items listed for it, so it takes no stack slot
---@field freeConsumable? boolean Gated by the free consumable filters where the client has them
---@field ownContentGate? OwnContentGate nil: the Where choice of the drawer can narrow the content
---@field suppressedByEntry? string Hide while the entry with this key is visible, also while it is snoozed
---@field defaultEnabled? boolean false: the buff ships disabled, and the user opts in
---@field entryWindow? EntryWindow|fun(): EntryWindow?
---@field disabledInCompetitivePvP? boolean Hide in arenas and rated battlegrounds, where the item is unusable
---@field ignoresReadyCheckFilter? boolean Ignore the ready-check-only filter of the consumable category. The content
---gates still apply
---@field expiryWarning? ExpiryWarning
---@field newTagExpires? string Last day of the what's-new tag on the row, as YYYY-MM-DD
---@field chatRequestable? boolean A click asks for the buff in chat, for a player who cannot provide it
---@field castSpellID? number|number[] Spell that the click casts, when the bags hold no item of the category. A list
---casts the first known spell
---@field click? ClickSpec.Item|ClickSpec.Spell Used when the bags hold no item of the category
---@field conjures? ConjureRow

---@alias ManaGemKey "ruby"|"citrine"|"jade"|"agate"

---"any": one gem in the bags is enough. "each": the reminder asks for every selected gem.
---@alias ManaGemMode "any"|"each"

---@class ConjureItem
---@field itemID number
---@field spellID number The spell that conjures the item

---@class ManaGem : ConjureItem
---@field key ManaGemKey

---Items that the player conjures one by one.
---@class ConjureRow
---@field choices ManaGem[] The items that the options offer, best first
---@field missing fun(): ConjureItem[] The items to conjure, best first. The main icon shows the first
---@field sample fun(): ConjureItem[] The items that test mode shows

---@class BuffGroup
---@field displayName string

---@alias ClickAction "spell"|"item"|"macro"

---@class LoadConditions
---@field openWorld? boolean
---@field dungeon? boolean
---@field scenario? boolean
---@field raid? boolean
---@field housing? boolean
---@field pvp? boolean
---@field readyCheckOnly? boolean
---@field levelFilter? "maxLevel"|"belowMaxLevel"
---@field scenarioDifficulty? table<string, boolean>
---@field dungeonDifficulty? table<string, boolean>
---@field raidDifficulty? table<string, boolean>

---@alias ItemCooldownCondition "offCooldown"|"onCooldown"

---@class CustomBuff
---@field spellID SpellID
---@field key string
---@field name string
---@field overlayText? string
---@field class? ClassName
---@field requireSpecId? number
---@field requireSpellKnown? boolean Show only when the player knows one of the tracked spells
---@field showWhenPresent? boolean Show the icon while the buff is on the player
---@field glowMode? GlowMode
---@field clickAction? ClickAction nil: cast the tracked spell
---@field castSpellID? number Spell that the click casts, when different from the tracked aura
---@field castMacro? string Raw macro text of the click
---@field itemIDs? number|number[] Items of the reminder: an "item" click uses the first one found, itemGate checks them
---@field itemGate? "always"|"equipped"|"bags" When itemIDs show the icon. nil: one is in the bags or equipped
---@field itemCooldownCondition? ItemCooldownCondition Gate on the cooldown of the found item. nil: ignore the
---cooldown
---@field expirationThreshold? number Expiration threshold in minutes. 0: off
---@field loadConditions? LoadConditions Content visibility. nil: show everywhere

---@alias LoadoutRequire "gear"|"talent"|"loadout"

---@class LoadoutRuleBase
---@field key string
---@field name string
---@field overlayText? string
---@field icon? number Fallback file ID of the icon, when no live icon resolves
---@field class? ClassName Class of the character that made the rule. It sets the color of the binding label
---@field when? LoadoutWhen nil: everywhere
---@field clickToFix? boolean A click equips the set, loads the loadout, or opens the talent UI

---@class LoadoutRule.Gear: LoadoutRuleBase
---@field require "gear"
---@field gear? { setID: number, name?: string }
---@field character? string Character binding ("Name - Realm")

---@class LoadoutRule.Talent: LoadoutRuleBase
---@field require "talent"
---@field spellID? number
---@field specID? number Spec binding

---@class LoadoutRule.Loadout: LoadoutRuleBase
---@field require "loadout"
---@field specID? number Spec binding
---@field character? string Character binding ("Name - Realm")
---@field loadout? { name: string, configID?: number, source?: "tlex" } "tlex": a Talent Loadout Ex entry

---A loadout reminder that the user defines. It shows when the setup of the player does not
---match the rule for the current content. BR.profile.loadoutReminders stores the rules, and
---BR.BuffData.buffTables.loadout mirrors them at runtime. A check of `require` narrows the variant.
---@alias LoadoutRule LoadoutRule.Gear|LoadoutRule.Talent|LoadoutRule.Loadout

---Content scope for a loadout rule. `scope` is a content tier that the player sees.
---@alias LoadoutInstanceKind "dungeon"|"raid"

---`instances` narrows the rule to dungeons or raids by name. nil or empty: any.
---@class LoadoutWhen
---@field scope? string
---@field readyCheckOnly? boolean
---@field instances? LoadoutInstance[]

---@class LoadoutInstance
---@field id number
---@field mapID? number
---@field name string
---@field kind LoadoutInstanceKind

---@class ChoreRenewal
---@field auraID number Aura that the chore gives
---@field isPossible fun(isRestricted: boolean): boolean Whether the player can do the chore now. false: no warning

---@class ChoreUpgrade
---@field text string Overlay text of the offer
---@field isOffered fun(): boolean Runs only while aura reads are unrestricted

---@class DrinkTier
---@field level number The level that the drinks need
---@field conjured? number The drink that the mage reminder of the client asks for
---@field items number[] The other drinks

---A utility reminder is a chore, not an aura. It never tracks an aura and never shows
---the expiration glow.
---@class UtilityBuff
---@field key string
---@field name string
---@field spellID? SpellID Icon, and the click-to-cast fallback
---@field groupId? string Shared setting key. nil: key
---@field class? ClassName Show only to this class
---@field overlayText? string
---@field overlayTextFn? fun(): string Live overlay text, wins over overlayText
---@field icons? IconSpec
---@field infoTooltip? TooltipText
---@field castSpellID? number Click-to-cast spell. nil: spellID
---@field click? ClickSpec.PlaceItem|ClickSpec.Spell|ClickSpec.Macro nil: the click casts
---@field subChoices? SubChoiceRow Choice icons beside the reminder
---@field entryWindow? EntryWindow|fun(): EntryWindow?
---@field combatVisibility? CombatVisibility|fun(): CombatVisibility?
---@field visibilityCondition? fun(isRestricted: boolean): boolean?
---@field detect CustomDetect
---@field countdown? Countdown A running countdown shows the reminder
---@field renew? ChoreRenewal While the chore is done, the reminder warns before the aura of the chore ends
---@field upgrade? ChoreUpgrade While the chore is done, the reminder offers to do it again. The expiry warning wins
---@field expiryLead? LeadSettingKey The setting of the warning lead
---@field newTagExpires? string Last day of the what's-new tag on the row, as YYYY-MM-DD

---@class BuffTables
---@field raid RaidBuff[]
---@field presence PresenceBuff[]
---@field targeted TargetedBuff[]
---@field self SelfBuff[]
---@field pet SelfBuff[]
---@field custom CustomBuff[]
---@field loadout LoadoutRule[]
---@field consumable ConsumableBuff[]
---@field utility UtilityBuff[]

---@alias BuffDef RaidBuff|PresenceBuff|TargetedBuff|SelfBuff|ConsumableBuff|UtilityBuff|CustomBuff|LoadoutRule
---@alias GroupBuff RaidBuff|PresenceBuff|TargetedBuff

-- ============================================================================
-- CHOICE GRIDS
-- ============================================================================

---@class PickChoice
---@field key string Saved-variable key in the grid rows
---@field spellIDs? number[] Highest rank first. The lowest rank gives the name and the texture
---@field labelSpellID? number Spell that gives the name in place of spellIDs
---@field label? string Name of a choice when no spell gives one
---@field iconSpellID? number Spell that gives the texture in place of the name spell
---@field icon? number Texture file ID, in place of a spell texture

---"atMostOne": a click on the selected choice clears the row. "exactlyOne": a click on it does nothing.
---@alias GridPickMode "atMostOne"|"exactlyOne"

---@class PickGrid
---@field setting string Key of the grid in profile.defaults
---@field hint string
---@field choices PickChoice[] In grid order
---@field rows "content"|"talentGroup"
---@field pick? GridPickMode nil: a row holds any number of choices

---@class StanceGrid : PickGrid
---@field choices StanceChoice[] In grid order. The click prefers the first allowed choice

---@class StanceChoice : PickChoice
---@field spellIDs number[] Empty for the caster choice (no form)
---@field resistance? boolean A paladin resistance aura: it reaches the whole raid and suits one boss

---@class ChatRequestChoices
---@field choices RankedChoice[] Every choice that has a chat message
---@field pending fun(): RankedChoice[] What the player lacks, the next request first. The list is reused

---@class ChoiceOrderGrid
---@field setting string Key in profile.defaults: row key -> choice keys in priority order, false in an unused slot
---@field choices StanceChoice[] The choices that a slot can hold
---@field rows string[] Row keys in grid order
---@field slots integer Slots per row: the main choice, then the backups
---@field castID fun(choice: StanceChoice): number? Highest known single-target rank of the choice
---@field clusterEnds? table<string, boolean> Rows that end a cluster. A gap follows each one

---@alias RankedBuffKey "versatility"|"intellect"|"might"|"wisdom"|"kings"|"stamina"|"spirit"|"shadowProtection"

---@class RankedChoice : StanceChoice, RankedSpell
---@field key RankedBuffKey

---@class ClassChoiceGrid : ChoiceOrderGrid
---@field choices RankedChoice[] The choices that a slot can hold
---@field forClass fun(class: string): RankedChoice[] Known choices of the class list in priority order. The list is
---reused

---@class SubChoiceRow
---@field pick fun(def: table): number?, string? Spell and unit of the main click. A click macro ignores them. nil: no
---row, and no cast for a buff without a click macro
---@field others fun(def: table, unit: string, spellID: number): SubChoice[] The other choices for the unit. The list
---is reused
---@field choiceUnit? fun(def: table): string Target of the choice buttons. nil: the unit of the main click
---@field pickItem? fun(def: table): number? Item that the main click uses. A self pick shows its tooltip

---@class SubChoiceItem
---@field itemID number Item that the choice button uses
---@field slot? HandSlot Weapon that the item applies to

---@class SubChoiceSpell
---@field spellID number Spell that the choice button casts as is, with no rank fit

---@alias SubChoice number[]|SubChoiceItem|SubChoiceSpell A rank list, highest rank first, an item, or one spell

---@class StanceRule
---@field allowed fun(): table<number, boolean>? Allowed stance spells. BR.NO_STANCE: no stance. nil: no reminder
---@field castID fun(): number? Stance spell that the click casts. BR.NO_STANCE: cancel the current form
---@field grid? StanceGrid Allowed choices per talent group

-- ============================================================================
-- CLIENT DATA EXPORTS
-- ============================================================================

-- Each client exports the same typed table from its file of the same name in Foundation/Data/Retail
-- and Foundation/Data/Forever. A field must not accept nil: LuaLS skips the missing-field check on a nil-able field.

-- The export of Externals.lua is BR.EXTERNALS, a TrackerEntry[]. Within a section, the
-- entries are ordered by their English name, because the options page renders them unsorted.

---@alias ExternalSection "personal"|"groupDefensives"|"minorGroupDefensives"|"boosts"|"movement"|"aggro"|"augmentation"

---@class TrackerEntry
---@field key string
---@field spellIDs number[]
---@field section? ExternalSection Options heading. A player's own entry has none
---@field labelSpellID? number Names the entry after the granting ability, when the aura's own name misleads
---@field labelSpellIDs? number[] Joins several names, for an effect the game names once per faction
---@field name? string The player's own label
---@field defaultSound? false
---@field soundThrottle? number Seconds before the same spell ID plays again. AddAuraSound refuses a value above 5
---@field custom? true
---@field minStacks? number The icon shows from this stack count on. nil = at any count

---@class BuffData
---@field buffTables BuffTables
---@field dkRuneforges DKRuneforge[]
---@field instanceContent InstanceContent
---@field petSpells PetSpells
---@field stanceRules table<string, StanceRule>
---@field poisonDefaults table<string, PoisonPreference[]> Default poison order per column
---@field poisonColumns PoisonColumn[]
---@field repairSources RepairSources
---@field healthstoneCasts number[] Spells that make a healthstone or a soulwell

---@class DKRuneforge
---@field enchantID number Permanent enchant ID, parsed from the weapon item link
---@field spellID number Spell ID for the icon
---@field key string

---@class InstanceContent
---@field contentTypes ContentType[] Segments of the content visibility bar, in bar order
---@field difficulties table<string, string[]> Sub-toggle keys per content type, in bar order. No entry: no sub-row
---@field difficultyIDs table<string, table<number, string>> Difficulty key per GetInstanceInfo difficultyID
---@field titles? table<string, string> Content segment titles that replace the shared titles
---@field legacyLoot boolean Old instances can run in legacy loot mode
---@field keystones boolean Dungeons can run as Mythic Keystones

---@class PetSpells
---@field callPet number[] Call Pet spells, one per stable slot
---@field stableSlots? boolean Each Call Pet spell summons the pet of its stable slot
---@field demonFlyout? number Flyout that holds the demon summons
---@field demonSummons? number[] Demon summon spells, for a client without the flyout
---@field demonPreference WarlockDemon[] Demons in the order that the summon click prefers
---@field felguard? number
---@field unbreakableBond? number
---@field isSacrificeFodderOut? fun(): boolean Whether the current demon is out to be sacrificed. Reads auras
---@field felDomination number

---@class PoisonPreference
---@field spellID number
---@field enabled boolean

---Key of a poison column list in roguePoisonPreferences: lethal and nonLethal on retail, a hand on WoW Forever.
---@alias PoisonColumnKey "lethal"|"nonLethal"|"mainHand"|"offHand"

---@class PoisonColumn
---@field key PoisonColumnKey
---@field label string

---@class RepairSources
---@field mounts number[] Mounts that summon a repair vendor, in preference order
---@field items number[] Items that repair on the spot, in preference order

---@class ConsumableData
---@field items table<string, table<number, ConsumableItemInfo|boolean>>
---@field unrememberedFlasks table<number, boolean> Flasks that never become the remembered flask choice
---@field badgeColors table<string, RGBA> The color of each quality letter of an item
---@field previewItems ConsumablePreviewItems Sample bag items of the previews in the options, in click order
---@field features ConsumableFeatures

---@alias ConsumableCategory "flask"|"food"|"weapon"|"rune"|"elixir"|"misc"

---@alias ConsumablePreviewItems table<ConsumableCategory, BagItem[]>

---@class ConsumableFeatures Consumable options that apply only to the item data of the client
---@field itemVariants boolean The items come in crafted quality tiers and badged forms, such as fleeting
---@field delveFood boolean
---@field legacyItems boolean
---@field placedItems boolean

---A stacking group of consumable auras: a stat, or a named group. Two auras that take the same slot do not stack.
---@alias ConsumableStackSlot "agility"|"strength"|"stamina"|"intellect"|"spirit"|"crit"|"maxHealth"|"armor"|"resistance"|"dodge"|"healing"|"healthRegen"|"manaRegen"|"physicalDamage"|"spellDamage"|"fireDamage"|"frostDamage"|"natureDamage"|"shadowDamage"|"holyDamage"|"firewater"|"jujuPower"|"zanza"|"alcohol"|"giftOfArthas"

---@alias WeaponClass "edged"|"blunt"

---@class ConsumableItemInfo
---@field label? string Stat abbreviation drawn on the icon
---@field badge? string Bottom-left overlay text
---@field priority? number Sort order. The lowest number sorts first
---@field legacy? boolean Item of a prior expansion. The hideLegacyConsumables setting hides it
---@field permanent? boolean A use does not consume the item. The icon shows no stack count
---@field placed? boolean A feast or cauldron placed on the ground. The placeAtPlayer setting drops it at the player
---@field weaponClass? WeaponClass The weapon item fits only this class of weapon. nil: any weapon
---@field beneficiaries? BeneficiaryKey Key in BR.BuffBeneficiaries of the classes that the item helps. nil: every class

---What the Battle Shout reminder does while the player lacks the rage to cast it. combat: shows only in combat.
---@alias BattleShoutWithoutRage "hide"|"combat"|"show"

---The tracking spells that the tracking reminder offers in PvP. class: only those of the kind "class".
---@alias TrackingPvPMode "always"|"class"|"never"

---When a click casts the group rank of a buff. free: only while the cast spends no reagent.
---@alias GroupCastMode "off"|"free"|"always"
