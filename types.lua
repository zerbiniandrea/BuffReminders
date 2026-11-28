---@meta
-- Type definitions for LuaLS. WoW does not load this file.

-- AceDB creates profile and global on a live database. The schema type marks them optional.
---@class BRAceDB: AceDBObject-3.0
---@field profile table
---@field global table
-- LibDualSpec:EnhanceDatabase adds the dual-spec methods.
---@field IsDualSpecEnabled? fun(self: BRAceDB): boolean
---@field SetDualSpecEnabled? fun(self: BRAceDB, enabled: boolean)
---@field GetDualSpecProfile? fun(self: BRAceDB, spec?: number): string?
---@field SetDualSpecProfile? fun(self: BRAceDB, profileName: string, spec?: number)

-- Cooldown text addons skip a cooldown with this flag.
---@class Cooldown
---@field noCooldownCount? boolean

---@alias BuffDef RaidBuff|PresenceBuff|TargetedBuff|SelfBuff|ConsumableBuff|UtilityBuff|CustomBuff|LoadoutRule
---@alias GroupBuff RaidBuff|PresenceBuff|TargetedBuff

---@alias TooltipText {title: string, desc?: (string|fun(): string), atlas?: string}
---@alias SpellID number|number[]
---@alias ClassName "WARRIOR"|"PALADIN"|"HUNTER"|"ROGUE"|"PRIEST"|"DEATHKNIGHT"|"SHAMAN"|"MAGE"|"WARLOCK"|"MONK"|"DRUID"|"DEMONHUNTER"|"EVOKER"
---@alias RoleType "TANK"|"HEALER"|"DAMAGER"
---@alias ContentType "openWorld"|"dungeon"|"scenario"|"raid"|"housing"|"pvp"
---@alias GlowKind "expiring"|"missing"
---@alias IconSide "TOP"|"BOTTOM"|"LEFT"|"RIGHT"
-- group: refresh only the entries that depend on the state of group members.
---@alias RefreshMode "full"|"group"
-- What one cast of the buff covers: the caster's party, or the whole raid.
---@alias BuffReach "party"|"raid"
-- Who receives the buff. The category gives the default.
--   group: every member who benefits needs a copy (raid default)
--   anyone: one copy on any member covers the group (presence default)
--   self: only the player
--   ally: one unit that the caster picks. Needs a group (targeted default). "Just on me" modes hide it
--   allyOrSelf: one unit that the caster picks, the player included. Also shown solo
--   tankOrSelf: each tank (TANK role or Main Tank mark), one cast at a time. With no tank, the player
---@alias BuffTarget "group"|"anyone"|"self"|"ally"|"allyOrSelf"|"tankOrSelf"
-- Which copies satisfy the caster: any caster's copy, or only the player's own.
-- A viewer of another class always counts any copy. The category gives the default.
---@alias BuffCopies "any"|"own"
-- When the Soulstone reminder shows. readyCheckSolo: at a ready check, and always while solo.
---@alias SoulstoneVisibility "readyCheck"|"readyCheckSolo"|"casterOnly"|"always"
---@alias BuffBeneficiaries table<string, table<ClassName, boolean>>
---@alias SpecBeneficiaries table<string, table<SpecId, boolean>>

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

-- Each client exports the same typed table from its file of the same name in Data/Retail and
-- Data/Forever. A field must not accept nil: LuaLS skips the missing-field check on a nil-able field.

---@class PoisonPreference
---@field spellID number
---@field enabled boolean

---@class RepairSources
---@field mounts number[] Mounts that summon a repair vendor, in preference order
---@field items number[] Items that repair on the spot, in preference order

---@class BuffData
---@field buffTables BuffTables
---@field dkRuneforges DKRuneforge[]
---@field instanceContent InstanceContent
---@field petSpells PetSpells
---@field stanceRules table<string, StanceRule>
---@field poisonDefaults table<string, PoisonPreference[]> Default poison order per column
---@field poisonColumns PoisonColumn[]
---@field repairSources RepairSources
---@field isRestingInBag fun(): boolean

---@class ConsumablePreviewTextures
---@field flask number[]
---@field food number[]
---@field oil number

---@class ConsumableFeatures Consumable options that apply only to the item data of the client
---@field itemLabels boolean
---@field delveFood boolean
---@field legacyItems boolean

---@class ConsumableData
---@field items table<string, table<number, ConsumableItemInfo|boolean>>
---@field unrememberedFlasks table<number, boolean> Flasks that never become the remembered flask choice
---@field previewTextures ConsumablePreviewTextures Sample icons for the item display preview in the options
---@field features ConsumableFeatures
