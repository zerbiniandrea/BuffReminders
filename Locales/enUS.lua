local _, ns = ...
---@class BR
local BR = ns

-- ============================================================================
-- LOCALIZATION (English - Default)
-- ============================================================================

local english = {}

local L = setmetatable({}, {
    __index = english,
})
---@type table<string, string>
BR.L = L

-- The toc loads SavedVariables before this file, so the saved language override
-- is readable here. Data files copy L strings at load time, so it cannot wait
-- for ADDON_LOADED.
local savedDB = BuffRemindersDB
local override = type(savedDB) == "table" and type(savedDB.global) == "table" and savedDB.global.language
---@type string
BR.locale = type(override) == "string" and override or GetLocale()

-- Locale code to the language name in that language. A locale file registers
-- here before its gate only when it carries a real translation.
---@type table<string, string>
BR.translatedLocales = {}

-- ============================================================================
-- CATEGORY LABELS
-- ============================================================================
english["Category.Raid"] = "Raid"
english["Category.Presence"] = "Presence"
english["Category.Targeted"] = "Targeted"
english["Category.Self"] = "Self"
english["Category.Pet"] = "Pet"
english["Category.Consumable"] = "Consumable"
english["Category.Utility"] = "Utility"
english["Category.Custom"] = "Custom"
english["Category.Loadout"] = "Loadout"

-- Long form (used in Options section headers)
english["Category.RaidBuffs"] = "Raid Buffs"
english["Category.TargetedBuffs"] = "Targeted Buffs"
english["Category.Consumables"] = "Consumables"
english["Category.UtilityReminders"] = "Utility Reminders"
english["Category.PresenceBuffs"] = "Presence Buffs"
english["Category.SelfBuffs"] = "Self Buffs"
english["Category.PetReminders"] = "Pet Reminders"
english["Category.CustomBuffs"] = "Custom Buffs"
english["Category.LoadoutReminders"] = "Loadout Reminders"

-- Category notes
english["Category.RaidNote"] = "(for the whole group)"
english["Category.TargetedNote"] = "(buffs on someone else)"
english["Category.ConsumableNote"] = "(flasks, food, runes, oils)"
english["Category.UtilityNote"] = "(chores and non-buff reminders)"
english["Category.PresenceNote"] = "(at least 1 person needs)"
english["Category.SelfNote"] = "(buffs strictly on yourself)"
english["Category.CustomNote"] = "(track any buff/glow by spell ID)"
english["Category.LoadoutNote"] = "(warns when your gear or talents don't fit the content)"
english["Category.LoadoutTLXNote"] = "Talent Loadout Ex loadouts show in the loadout picker."

-- Loadout reminders
english["Loadout.Add"] = "Add Loadout Reminder"
english["Loadout.Edit"] = "Edit Loadout Reminder"
english["Loadout.AddButton"] = "+ Add Loadout Reminder"
english["Loadout.Empty"] = "No loadout reminders yet."
english["Loadout.Expect"] = "EXPECT"
english["Loadout.Applies"] = "APPLIES TO"
english["Loadout.Content"] = "Content"
english["Loadout.Requirement"] = "Require"
english["Loadout.EquipmentSet"] = "Equipment set"
english["Loadout.TalentSpell"] = "Talent spell ID"
english["Loadout.NoSets"] = "No equipment sets. Create one in the Equipment Manager first."
english["Loadout.NoSetSelected"] = "Select an equipment set first."
english["Loadout.NoLoadouts"] = "No saved talent loadouts for this spec."
english["Loadout.NoLoadoutSelected"] = "Select a talent loadout first."
english["Loadout.TLXTag"] = "|cff9d9d9d(Loadout Ex)|r"
english["Loadout.InvalidSpell"] = "That spell ID does not exist."
english["Loadout.CombatBlocked"] = "Can't change gear or talents in combat."
english["Loadout.EquipFailed"] = "Could not equip the gear set. Make sure that you carry every item of the set."
english["Loadout.OpenTalentsFailed"] = "Could not open the talent window. Open it by hand to fix the reminder."
english["Loadout.Instances"] = "%d instances"
english["Loadout.LimitRaids"] = "Only specific raids"
english["Loadout.LimitDungeons"] = "Only specific dungeons"
-- Binding label: spec + class, e.g. "Protection Warrior" (reorder for your locale).
english["Loadout.SpecClass"] = "%s %s"
english["Loadout.Require.Gear"] = "Equipment set"
english["Loadout.Require.Talent"] = "Talent"
english["Loadout.Require.TalentOption"] = "Talent or known spell"
english["Loadout.Require.Loadout"] = "Talent loadout"
-- On-icon "what's wrong" tags (newline wraps them to two lines on the icon)
english["Loadout.Tag.Gear"] = "WRONG\nGEAR"
english["Loadout.Tag.Talent"] = "MISSING\nTALENT"
english["Loadout.Tag.Loadout"] = "WRONG\nBUILD"

-- ============================================================================
-- BUFF OVERLAY TEXT
-- ============================================================================
-- These must be kept very short (2-4 chars per line) to fit on small icons.
english["Overlay.NoDrPoison"] = "NO\nDR\nPOISON"
english["Overlay.NoAura"] = "NO\nAURA"
english["Overlay.Duplicate"] = "DUPE"
english["Overlay.NoStone"] = "NO\nSTONE"
english["Overlay.NoGem"] = "NO\nGEM"
english["Overlay.NoWater"] = "NO\nWATER"
english["Overlay.NoSoulstone"] = "NO\nSS"
english["Overlay.NoSoulstoneInBags"] = "NO SS\nIN BAGS"
english["Overlay.UseScroll"] = "USE\nSCROLL"
english["Overlay.UseStaff"] = "USE\nSTAFF"
english["Overlay.NoFaith"] = "NO\nFAITH"
english["Overlay.NoLight"] = "NO\nLIGHT"
english["Overlay.NoES"] = "NO\nES"
english["Overlay.NoSource"] = "NO\nSOURCE"
english["Overlay.NoScales"] = "NO\nSCALES"
english["Overlay.NoLink"] = "NO\nLINK"
english["Overlay.NoWeyrnstone"] = "NO\nWEYRN"
english["Overlay.NoTimeless"] = "NO\nTIMELESS"
english["Overlay.NoAttune"] = "NO\nATTUNE"
english["Overlay.NoFamiliar"] = "NO\nFAMILIAR"
english["Overlay.DropWell"] = "DROP\nWELL"
english["Overlay.DropTable"] = "DROP\nTABLE"
english["Overlay.Repair"] = "REPAIR\nGEAR"
english["Overlay.RepairLabel"] = "REPAIR"
english["Overlay.Reagents"] = "LOW\nREAG"
english["Overlay.ReagentLabel"] = "REAG"
english["Overlay.LowWater"] = "LOW\nWATER"
english["Overlay.WaterLabel"] = "WATER"
english["Overlay.Ammo"] = "LOW\nAMMO"
english["Overlay.AmmoLabel"] = "AMMO"
english["Overlay.EquipAmmo"] = "EQUIP\nAMMO"
english["Overlay.DriveBy"] = "BUFF\nTARGET"
english["Overlay.NoTracking"] = "NO\nTRACK"
english["Overlay.SleepingBag"] = "SLEEP\nBAG"
english["Overlay.CampSit"] = "SIT"
english["Overlay.CampUpgrade"] = "SIT?"
english["Overlay.CampKit"] = "CAMP"
english["Overlay.NoGrim"] = "NO\nGRIM"
english["Overlay.NoSacrifice"] = "NO\nSAC"
english["Overlay.BurningRush"] = "RUSH"
english["Overlay.NoRite"] = "NO\nRITE"
english["Overlay.ApplyPoison"] = "APPLY\nPOISON"
english["Overlay.NoForm"] = "NO\nFORM"
english["Overlay.NoEL"] = "NO\nEL"
english["Overlay.NoFT"] = "NO\nFT"
english["Overlay.NoTG"] = "NO\nTG"
english["Overlay.NoWF"] = "NO\nWF"
english["Overlay.NoSelfES"] = "NO\nSELF ES"
english["Overlay.NoShield"] = "NO\nSHIELD"
english["Overlay.NoImbue"] = "NO\nIMBUE"
english["Overlay.FindLeyline"] = "FIND\nLEYLINE"
english["Overlay.NoPet"] = "NO\nPET"
english["Overlay.PassivePet"] = "PASSIVE\nPET"
english["Overlay.WrongPet"] = "WRONG\nPET"
english["Overlay.FeedPet"] = "FEED\nPET"
english["Overlay.WrongStance"] = "WRONG\nSTANCE"
english["Overlay.WrongForm"] = "WRONG\nFORM"
english["Overlay.WrongAura"] = "WRONG\nAURA"
english["Overlay.NoAspect"] = "NO\nASPECT"
english["Overlay.NoArmor"] = "NO\nARMOR"
english["Overlay.NoRighteousFury"] = "NO\nFURY"
english["Overlay.NoInnerFire"] = "NO\nINNER\nFIRE"
english["Overlay.NoShadowguard"] = "NO\nSHADOW\nGUARD"
english["Overlay.NoDetectInvisibility"] = "NO\nDETECT\nINVIS"
english["Overlay.NoTouchOfWeakness"] = "NO\nTOUCH"
english["Overlay.NoThorns"] = "NO\nTHORNS"
english["Overlay.NoOath"] = "NO\nOATH"
english["Overlay.NoFireShield"] = "NO\nFIRE\nSHIELD"
english["Overlay.NoFearWard"] = "NO\nFEAR\nWARD"
english["Overlay.NoBuff"] = "NO\nBUFF"
english["Overlay.NoRune"] = "NO\nRUNE"
english["Overlay.DKWrongRune"] = "WRONG\nRUNE"
english["Overlay.DKWrongRuneOH"] = "WRONG\nOH\nRUNE"
english["Overlay.NoFlask"] = "NO\nFLASK"
english["Overlay.NoElixir"] = "NO\nELIXIR"
english["Overlay.NoMiscConsumable"] = "NO\nMISC\nBUFF"
english["Overlay.NoFood"] = "NO\nFOOD"
english["Overlay.NoMageFood"] = "MAGE\nFOOD"
english["Overlay.NoWeaponBuff"] = "NO\nWEAPON\nBUFF"
english["Overlay.Buff"] = "BUFF!"
english["Overlay.MinutesFormat"] = "%dm"
english["Overlay.LessThanOneMinute"] = "<1m"
english["Overlay.SecondsFormat"] = "%ds"

-- ============================================================================
-- CONSUMABLE STAT LABELS (icon overlays, keep very short)
-- ============================================================================
english["Label.Crit"] = "Crit"
english["Label.Haste"] = "Haste"
english["Label.Versatility"] = "Vers"
english["Label.Mastery"] = "Mast"
english["Label.Stamina"] = "Stam"
english["Label.Healing"] = "Heal"
english["Label.Random"] = "Rand"
english["Label.Speed"] = "Speed"
english["Label.Feast"] = "Feast"
english["Label.HasteShort"] = "H"
english["Label.VersatilityShort"] = "V"
english["Label.MasteryShort"] = "M"
english["Label.CritVers"] = "Crit/V"
english["Label.MasteryCrit"] = "M/Crit"
english["Label.MasteryVers"] = "M/V"
english["Label.MasteryHaste"] = "M/H"
english["Label.HasteCrit"] = "H/Crit"
english["Label.HasteVers"] = "H/V"
english["Label.StaminaStr"] = "Sta/Str"
english["Label.StaminaAgi"] = "Sta/Agi"
english["Label.StaminaInt"] = "Sta/Int"
english["Label.HighPrimary"] = "Hi 1st"
english["Label.HighSecondary"] = "Hi 2nd"
english["Label.MidPrimary"] = "Mid 1st"
english["Label.LowPrimary"] = "Lo 1st"
english["Label.LowSecondary"] = "Lo 2nd"
english["Label.Agility"] = "Agi"
english["Label.AgilityCrit"] = "Agi/Crit"
english["Label.AgilityIntellect"] = "Agi/Int"
english["Label.Armor"] = "Armor"
english["Label.AttackPower"] = "AP"
english["Label.Dodge"] = "Dodge"
english["Label.Fire"] = "Fire"
english["Label.Fishing"] = "Fish"
english["Label.Frost"] = "Frost"
english["Label.Health"] = "HP"
english["Label.HealthArmor"] = "HP/Arm"
english["Label.HealthRegen"] = "Hp5"
english["Label.Herbalism"] = "Herb"
english["Label.Hit"] = "Hit"
english["Label.Expertise"] = "Exp"
english["Label.Holy"] = "Holy"
english["Label.Intellect"] = "Int"
english["Label.IntellectCrit"] = "Int/Crit"
english["Label.IntellectSpirit"] = "Int/Spi"
english["Label.Mana"] = "Mana"
english["Label.ManaRegen"] = "Mp5"
english["Label.Nature"] = "Nature"
english["Label.Regeneration"] = "Regen"
english["Label.Resistance"] = "Res"
english["Label.Shadow"] = "Shadow"
english["Label.SpellPower"] = "SP"
english["Label.Spirit"] = "Spi"
english["Label.SpiritCrit"] = "Spi/Crit"
english["Label.StaminaSpirit"] = "Sta/Spi"
english["Label.Strength"] = "Str"
english["Label.StrengthAgility"] = "Str/Agi"
english["Label.StrengthCrit"] = "Str/Crit"
english["Label.WeaponDamage"] = "Dmg"
english["Badge.Hearty"] = "H"
english["Badge.Fleeting"] = "F"
english["Badge.Cauldron"] = "C"

-- ============================================================================
-- BUFF NAMES
-- ============================================================================
-- Raid
english["Buff.ArcaneIntellect"] = "Arcane Intellect"
english["Buff.BattleShout"] = "Battle Shout"
english["Buff.BlessingOfTheBronze"] = "Blessing of the Bronze"
english["Buff.MarkOfTheWild"] = "Mark of the Wild"
english["Buff.PowerWordFortitude"] = "Power Word: Fortitude"
english["Buff.Skyfury"] = "Skyfury"
english["Buff.DivineSpirit"] = "Divine Spirit"
english["Buff.ShadowProtection"] = "Shadow Protection"
-- Presence
english["Buff.AtrophicNumbingPoison"] = "Atrophic/Numbing Poison"
english["Buff.DevotionAura"] = "Devotion Aura"
english["Buff.Soulstone"] = "Soulstone"
-- Targeted
english["Buff.BeaconOfFaith"] = "Beacon of Faith"
english["Buff.BeaconOfLight"] = "Beacon of Light"
english["Buff.BlisteringScales"] = "Blistering Scales"
english["Buff.EarthShield"] = "Earth Shield"
english["Buff.SourceOfMagic"] = "Source of Magic"
english["Buff.SymbioticRelationship"] = "Symbiotic Relationship"
english["Buff.Timelessness"] = "Timelessness"
english["Buff.Weyrnstone"] = "Weyrnstone"
-- Self
english["Buff.ArcaneFamiliar"] = "Arcane Familiar"
english["Buff.Attunement"] = "Attunement"
english["Buff.CreateSoulwell"] = "Create Soulwell"
english["Buff.RefreshmentTable"] = "Refreshment Table"
english["Buff.RepairGear"] = "Repair Equipment"
english["Buff.LowReagents"] = "Low Reagents"
english["Buff.LowWater"] = "Low Water"
english["Buff.LowAmmo"] = "Low Ammo"
english["Buff.DriveByBuffs"] = "Drive-by Buffs"
english["Buff.Tracking"] = "Tracking"
english["Buff.SleepingBag"] = "Cozy Sleeping Bag"
english["Buff.Camp"] = "Camp Benefits"
english["Buff.DruidForm"] = "Druid Form"
english["Buff.DemonicSacrificeSoulLink"] = "Demonic Sacrifice & Soul Link"
english["Buff.WarlockStone"] = "Spellstone / Firestone"
english["Buff.Spellstone"] = "Spellstone"
english["Buff.Firestone"] = "Firestone"
english["Buff.GrimoireOfSacrifice"] = "Grimoire of Sacrifice"
english["Buff.BurningRush"] = "Burning Rush"
english["Buff.RiteOfAdjuration"] = "Rite of Adjuration"
english["Buff.RiteOfSanctification"] = "Rite of Sanctification"
english["Buff.RoguePoisons"] = "Rogue Poisons"
english["Buff.RuneforgeMH"] = "Runeforge (Main Hand)"
english["Buff.RuneforgeOH"] = "Runeforge (Off Hand)"
english["Buff.Shadowform"] = "Shadowform"
english["Buff.EarthlivingWeapon"] = "Earthliving Weapon"
english["Buff.FlametongueWeapon"] = "Flametongue Weapon"
english["Buff.TidecallersGuard"] = "Tidecaller's Guard"
english["Buff.WindfuryWeapon"] = "Windfury Weapon"
english["Buff.RockbiterWeapon"] = "Rockbiter Weapon"
english["Buff.FrostbrandWeapon"] = "Frostbrand Weapon"
english["Buff.EarthShieldSelf"] = "Earth Shield (Self)"
english["Buff.WaterLightningShield"] = "Water/Lightning Shield"
english["Buff.ShieldNoTalent"] = "Shield (No Talent)"
-- Pet
english["Buff.PetPassive"] = "Pet Passive"
english["Buff.HunterPet"] = "Hunter Pet"
english["Buff.PetHappiness"] = "Pet Happiness"
english["Buff.UnholyGhoul"] = "Unholy Ghoul"
english["Buff.WarlockDemon"] = "Warlock Demon"
english["Buff.WrongDemon"] = "Wrong Demon"
english["Buff.WarriorStance"] = "Warrior Stance"
english["Buff.PaladinAura"] = "Paladin Aura"
english["Buff.PaladinBlessing"] = "Paladin Blessing"
english["Buff.HunterAspect"] = "Hunter Aspect"
english["Buff.TrueshotAura"] = "Trueshot Aura"
english["Buff.MageArmor"] = "Frost/Ice/Mage Armor"
english["Buff.RighteousFury"] = "Righteous Fury"
english["Buff.InnerFire"] = "Inner Fire"
english["Buff.Shadowguard"] = "Shadowguard"
english["Buff.TouchOfWeakness"] = "Touch of Weakness"
english["Buff.ShamanImbue"] = "Shaman Imbue"
english["Buff.MageImbueScroll"] = "Mage Imbue Scroll"
english["Buff.SkyborneAttunement"] = "Attuned / Charged (Skyborne)"
english["Buff.WarlockArmor"] = "Demon Skin/Armor"
english["Buff.DetectInvisibility"] = "Detect Invisibility"
english["Buff.Thorns"] = "Thorns"
english["Buff.OathOfLight"] = "Oath of Light"
english["Buff.FireShield"] = "Fire Shield"
english["Buff.FearWard"] = "Fear Ward"
-- Consumable
english["Buff.AugmentRune"] = "Augment Rune"
english["Buff.Flask"] = "Flask"
english["Buff.Elixir"] = "Elixir"
english["Buff.MiscConsumable"] = "Other Consumables"
english["Buff.DelveFood"] = "Delve Food"
english["Buff.Food"] = "Food"
english["Buff.MageFood"] = "Mage Food"
english["Buff.Healthstone"] = "Healthstone"
english["Buff.ManaGem"] = "Mana Gem"
english["Buff.ConjuredFood"] = "Conjured Food"
english["Buff.ConjuredWater"] = "Conjured Water"
english["Buff.SoulstoneItem"] = "Soulstone (in bags)"
english["Buff.Scroll"] = "Scrolls"
english["Buff.HeadmastersCharge"] = "Headmaster's Charge"
english["Buff.Weapon"] = "Weapon"
english["Buff.WeaponOH"] = "Weapon (OH)"

-- ============================================================================
-- BUFF GROUP DISPLAY NAMES
-- ============================================================================
english["Group.Beacons"] = "Beacons"
english["Group.DKRunes"] = "Runeforges"
english["Group.ShamanImbues"] = "Shaman Imbues"
english["Group.PaladinRites"] = "Paladin Rites"
english["Group.Pets"] = "Pets"
english["Group.ShamanShields"] = "Shaman Shields"
english["Group.WeaponBuff"] = "Weapon Buff"

-- ============================================================================
-- BUFF INFO TOOLTIPS
-- ============================================================================
english["Tooltip.MayShowExtraIcon"] = "May Show Extra Icon"
english["Tooltip.MayShowExtraIcon.Desc"] =
    "Until you cast this, you might see both this and the Water/Lightning Shield reminder. I can't tell if you want Earth Shield on yourself, or Earth Shield on an ally + Water/Lightning Shield on yourself."
english["Tooltip.PaladinDuplicate"] = "Duplicate Check"
english["Tooltip.PaladinAuraDuplicate.Desc"] =
    "Warns when another paladin already gives you the same aura type. If the content row has a backup aura, the reminder asks for it."
english["Tooltip.DriveBy.Desc"] =
    "Out of combat, shows when your target is a friendly player outside your group who lacks one of the buffs you selected. Click to cast the best rank for them."
english["Tooltip.SleepingBag.Desc"] = "Shows only below max level. Hidden in combat, in cities and in inns. Warns before Well-Rested ends. While you rest in the bag, the icon counts down to the next stack of Well-Rested. At 3 stacks, it counts down to the next refresh."
english["Tooltip.InstanceEntryReminder"] = "Instance Entry Reminder"
english["Tooltip.InstanceEntryReminder.Desc"] =
    "Briefly shown when entering a dungeon as a reminder to drop a Soulwell. Dismissed after casting or after 30 seconds."
english["Tooltip.HealersOnly"] = "Healers Only"
english["Tooltip.HealersOnly.Desc"] = "Only shown while you're playing a healer"
english["Tooltip.TankHint"] = "(tank)"
english["Tooltip.TankTarget"] = "Tank Target"
english["Tooltip.ThornsTank.Desc"] =
    "Checks your tanks, or you if there is no tank. An Imp's Fire Shield also counts."
english["Tooltip.FireShieldTank.Desc"] =
    "Shows while your Imp is out. Checks your tanks, or you if there is no tank. Thorns also counts."
english["Tooltip.DemonSetup"] = "Demon Setup"
english["Tooltip.DemonSetup.Desc"] =
    "Shows the next step of your demon setup. With Soul Link, link your demon. With Demonic Pact, sacrifice a demon, summon a different one, then link it."
english["BuffTooltip.ProvidedBy"] = "Provided by %s"

-- ============================================================================
-- GLOW TYPE NAMES
-- ============================================================================
english["Glow.Pixel"] = "Pixel"
english["Glow.AutoCast"] = "AutoCast"
english["Glow.Border"] = "Border"
english["Glow.Proc"] = "Proc"

-- ============================================================================
-- CORE
-- ============================================================================
english["Core.Any"] = "Any"
english["Core.TalentGroup.Primary"] = "Primary"
english["Core.TalentGroup.Secondary"] = "Secondary"

-- ============================================================================
-- PROFILES
-- ============================================================================
english["Profile.SwitchQueued"] = "Profile switch queued until combat ends."
english["Profile.Switched"] = "Switched to profile '%s'."

-- ============================================================================
-- MOVERS
-- ============================================================================
english["Mover.SetPosition"] = "Set Position"
english["Groups.Main"] = "Main"
english["Mover.AnchorFrame"] = "Anchor frame"
english["Mover.AnchorPoint"] = "Anchor point"
english["Mover.Screen"] = "Screen"
english["Mover.Apply"] = "Apply"
english["Mover.GroupEmpty"] = "%s (empty)"
english["Mover.DragTooltip"] = "Drag to move"
english["Mover.DragHint"] = "Drag a box to move its reminders."

-- ============================================================================
-- GROUPS PAGE
-- ============================================================================
english["Groups.Note"] =
    "A group is a set of icons with its own place and layout on your screen. To show some reminders somewhere else, move them to a new group."
english["Groups.New"] = "New group"
english["Groups.DefaultName"] = "Group %d"
english["Groups.Rename"] = "Rename"
english["Groups.Manage"] = "Manage"
english["Groups.RenameEntry"] = "Rename..."
english["Groups.DuplicateLayout"] = "New group with this layout"
english["Groups.DeleteEntry"] = "Delete group..."
english["Groups.CopyName"] = "%s copy"
english["Groups.Show"] = "Show"
english["Groups.Show.Desc"] = "Off hides every icon of this group. Its reminders stay in the group."
english["Groups.Hidden"] = "Hidden"
english["Groups.HiddenSummary"] = "Hidden: %s"
english["Groups.Sort"] = "Icon order"
english["Groups.Sort.Fixed"] = "As listed"
english["Groups.Sort.Missing"] = "Missing first"
english["Groups.Sort.Expiring"] = "Expiring first"
english["Groups.Sort.Ties"] = "Ties keep the order of the list below."
english["Groups.Empty"] = "No reminders yet. Use Move to on a row of another group."
english["Groups.MoveUp"] = "Move up"
english["Groups.MoveDown"] = "Move down"
english["Groups.MoveTo"] = "Move to"
english["Groups.MoveTo.Desc"] =
    "Moves the buffs of %s that have no group of their own. To move one buff, set Group in its settings on the Reminders page."
english["Groups.MoveTo.UserDesc"] = "Moves every reminder of %s."
english["Groups.BuffOf"] = "%s buff"
english["Groups.BuffOfOff"] = "%s buff, off"
english["Groups.CategoryShowsIn"] = "Its category shows in %s."
english["Groups.BuffElsewhere"] = "1 buff in %s"
english["Groups.BuffsElsewhere"] = "%d buffs in %s"
english["Groups.BuffsElsewhereMany"] = "%d buffs in other groups"
english["Groups.BuffInGroup"] = "%s: %s"
english["Groups.WithCategory"] = "With its category (%s)"
english["Groups.Here"] = "%s (here)"
english["Groups.Off"] = "%s (off)"
english["Groups.NewGroupEntry"] = "New group..."
english["Groups.PerRow"] = "%d per row"
english["Groups.OneRow"] = "One row"
english["Groups.SummaryPart"] = "%s: %s"
english["Groups.CustomAnchors"] = "Custom anchors"
english["Groups.NoAnchorFrame"] = "Pick an anchor frame first."
english["Groups.Group"] = "Group"
english["Groups.Group.BuffDesc"] = "Pick a group to show this buff apart from its category."
english["Groups.EditLink"] = "Edit group"
-- %s is the group name
english["BuffRow.Glyph.Group"] = "Group: %s"
-- %s is the group name
english["BuffRow.Glyph.GroupOff"] = "%s is off, so this buff does not show."
english["Dialog.RenameGroup"] = 'New name for the group "%s":'
english["Dialog.DeleteGroup"] =
    'Delete group "%s"? Its categories move to Main, and its buffs go back to the group of their category.'

-- ============================================================================
-- CAST KEY
-- ============================================================================
english["Binding.CastNext"] = "Cast missing buffs"
english["Binding.CastNext.Desc"] =
    "Works only out of combat. A tap never asks for a buff in chat. To ask, hold the key and choose the icon.\n\nThe game saves this key, so every profile shares it."
english["Binding.CastNext.Desc.Gamepad"] =
    "A controller button keeps its normal action while no buff is missing, in combat and in menus."
english["Binding.SecondKey"] =
    "You bound more keys in the keybindings of the game. They work too, but you can only change them there."
english["Binding.TakenFrom"] = "Taken from: %s"
english["Binding.Refused"] = "The game does not allow this key."
english["KeyDevice.Keyboard"] = "Keyboard"
english["KeyDevice.Controller"] = "Controller"
english["KeyPrompt.Tap"] = "Tap"
english["KeyPrompt.Hold"] = "Hold"
english["KeyPrompt.CastNext"] = "Cast next"
english["KeyPrompt.Choose"] = "Choose"
english["KeyPrompt.Move"] = "Move"
english["KeyPrompt.Arrows"] = "Arrows"
english["KeyPrompt.Cast"] = "Cast"
english["KeyPrompt.Ask"] = "Ask in chat"
english["KeyPrompt.Select"] = "Select"
english["ControllerMenu.NotSet"] = "Not set"
-- %s is the picture of a controller button
english["ControllerMenu.ChooseButton"] = "Press %s to choose a button"
english["ControllerMenu.TapHold"] = "Tap: cast next. Hold: choose one."
english["ControllerMenu.Change"] = "Change or remove"
english["ControllerMenu.Listening"] = "Press a controller button"
-- %s is the picture of a controller button
english["ControllerMenu.PressAgain"] = "Press %s again to remove it."
-- %d is a number of seconds
english["ControllerMenu.CancelsIn"] = "Cancels in %d"
english["ControllerMenu.OpenAll"] = "Open all options"
english["ControllerMenu.OpenAll.Note"] = "Needs a mouse"
english["ControllerMenu.Combat"] = "The controller menu opens only out of combat."

-- ============================================================================
-- DISPLAY
-- ============================================================================
english["Display.BindController"] =
    "Playing with a controller? Bind one button: tap it to cast missing buffs, hold it to choose one. Type |cFFFFD100/br|r to pick the button."
english["Display.FramesLocked"] = "Frames locked."
english["Display.FramesUnlocked"] = "Frames unlocked."
english["Display.MinimapHidden"] = "Minimap icon hidden."
english["Display.MinimapShown"] = "Minimap icon shown."
english["Display.Description"] = "Track missing buffs at a glance."
english["Display.OpenOptions"] = "Open Options"
english["Display.SlashCommands"] =
    "Slash commands: /br, /br lock, /br unlock, /br test, /br minimap, /br snooze, /br auras"
english["Display.MinimapLeftClick"] = "|cFFCFCFCFLeft click|r: Options"
english["Display.MinimapRightClick"] = "|cFFCFCFCFRight click|r: Test mode"
english["Display.SnoozeChat.Loading"] = "%s: snoozed until the next loading screen. Type /br snooze to show all reminders again."
english["Display.SnoozeChat.Rest"] = "%s: snoozed until you leave this rest area. Type /br snooze to show all reminders again."
english["Display.UnsnoozeChat"] = "Snoozed reminders show again."
english["Display.LoginFirstInstall"] =
    "Thanks for installing! Type |cFFFFD100/br unlock|r to move the buff display, or use the button at the bottom of the |cFFFFD100/br|r options panel."

-- ============================================================================
-- OPTIONS: NAVIGATION LABELS
-- ============================================================================
-- Sidebar groups
english["Sidebar.AddonSettings"] = "Addon Settings"
english["Sidebar.Buffs"] = "Buffs"
english["Sidebar.LookBehavior"] = "Look & Behavior"
-- Externals (present-based display)
english["Externals.Title"] = "External Buffs"
english["CombatBuffs.Title"] = "Combat Buffs"
english["CombatBuffs.Note"] = "These buffs show only in combat."
-- %s: the name of a saved sound that the game or another addon no longer has
english["Sound.NotAvailable"] = "%s (not available)"
english["Externals.Sound"] = "Sound alert"
english["Externals.Sound.Tooltip"] =
    "Plays when a tracked buff lands on you. A change during a boss fight applies when the fight ends."
english["Externals.Sound.Hint"] = "Each buff can override this from its row."
english["Externals.Sound.Link"] = "Sound"
english["Externals.Sound.Silent"] = "Silent"
english["Externals.Sound.Plays"] = "The game plays %s when this buff lands on you."
english["Externals.Sound.Silenced"] = "This buff plays no sound."
english["Externals.Sound.NotAvailable"] =
    "This buff plays no sound, because its sound is not available. Turn on the addon that adds it, or select another sound."
english["Externals.Sound.SilentByDefault"] = "This buff lands too often for the shared sound. Override it to add one."
english["Externals.Sound.NoAlert"] = "No sound alert is set. Click to give this buff its own sound."
english["Externals.Sound.Override.Desc"] =
    "Give this buff its own sound. While this is off, the buff plays the sound alert of the page."
english["DisabledReason.SoundOverride"] = "Turn on Override to select a sound for this buff."
english["Externals.SelectAll"] = "All"
english["Externals.SelectAll.Tooltip"] = "Track every buff in this group."
english["Externals.SelectNone"] = "None"
english["Externals.SelectNone.Tooltip"] = "Stop tracking every buff in this group."
english["Externals.PersonalDefensives"] = "Defensives on You"
english["Externals.GroupDefensives"] = "Group Defensives"
english["Externals.MinorGroupDefensives"] = "Minor Group Defensives"
english["Externals.Boosts"] = "Damage & Mana"
english["Externals.Movement"] = "Movement"
english["Externals.Aggro"] = "Threat Redirects"
english["Externals.Augmentation"] = "Augmentation"
english["Tracker.Countdown"] = "Countdown"
english["Tracker.ShowSwipe"] = "Show duration swipe"
english["Tracker.ShowTooltips.Desc"] = "The icons stay click-through."
english["Tracker.CasterName"] = "Caster name"
english["Tracker.CasterName.Desc"] = "Who cast the buff, in class color."
english["Externals.Sound.Claimed"] = "%s already plays a sound for this spell ID."
-- Aura trackers: the player's own entries
english["Tracker.Custom"] = "Your Buffs"
english["Tracker.Custom.Delete"] = "Delete this buff"
english["Tracker.Custom.Empty"] = "No buffs of your own yet."
english["Tracker.Custom.RemoveID"] = "Remove this spell ID"
english["Tracker.Custom.Hint"] =
    "Use the aura ID, not the ability ID. Commas put several IDs on one icon."
english["Tracker.Custom.Unknown"] = "Unknown ID %d"
english["Tracker.Custom.AlreadyIn"] = "already in %s"
english["Tracker.Custom.RowTooltip"] = "Spell IDs: %s"
english["Tracker.Custom.Grab"] = "my buffs"
english["Tracker.Custom.GrabTitle"] = "Buffs on you now"
english["Tracker.Custom.Grab.Tooltip"] = "Pick a buff that is on you now."
english["Tracker.Custom.GrabEmpty"] =
    "No new buffs on you. The game hides your buffs in combat, in boss fights and in keystone runs."
english["Tracker.Custom.GrabMore"] = "and %d more"
english["Tracker.Custom.MinStacks"] = "Show at stacks"
english["Tracker.Custom.MinStacks.Desc"] =
    "Below this count, the icon is invisible but keeps its place in the row. It shows no tooltip."
english["Tracker.Custom.MinStacks.Any"] = "Any"

-- Page titles
english["Page.General"] = "General"
english["Page.Addon"] = "Addon"
english["Page.Visibility"] = "Visibility"
english["Page.Groups"] = "Groups"
english["Page.Categories"] = "Categories"
english["Band.Look"] = "Look"
english["Band.Behavior"] = "Behavior"
english["Scope.AllCategories"] = "All categories"
english["Scope.Status.All"] = "Every category follows these values"
english["Scope.Status.Follows"] = "Follows All categories"
english["Scope.Status.Own"] = "%d own values"
english["Scope.Status.Own.One"] = "1 own value"
english["Page.Profiles"] = "Profiles"
english["Page.Reminders"] = "Reminders"

-- Per-category page section headers
english["Section.Tracking"] = "Tracking"
english["Section.TrackingOverrides"] = "Tracking Overrides"
english["Section.TrackingOverrides.Desc"] = "If two apply, the strictest wins."

-- ============================================================================
-- OPTIONS: SOUND ALERTS
-- ============================================================================
english["Options.Sound.Preview"] = "Preview"
english["Options.Preview"] = "Preview"
english["Options.Preview.Sample"] = "%s: %s"
english["Options.Preview.SampleGiver"] = "%s: %s, %s"
english["Options.Preview.GivenByYou"] = "given by you"
english["Options.Preview.GivenByOthers"] = "given by others"
english["Options.Preview.Missing"] = "Missing"
english["Options.Preview.Expiring"] = "Expiring"
english["Options.Preview.Count"] = "Count"
english["Options.Preview.Scaled"] = "Scaled to %d%%"
english["Options.Preview.Scale.Desc"] = "The icons are larger than the preview."

-- ============================================================================
-- OPTIONS: GLOBAL DEFAULTS
-- ============================================================================
english["Options.Default"] = "Default"
english["Options.Font"] = "Font"
english["Options.TextOutline"] = "Outline"
english["Options.TextOutline.Outline"] = "Outline"
english["Options.TextOutline.Thick"] = "Thick Outline"
english["Options.TextOutline.Monochrome"] = "Monochrome"
english["Options.TextOutline.OutlineMono"] = "Outline + Monochrome"
english["Options.TextOutline.ThickMono"] = "Thick + Monochrome"
english["Options.SlugOutline"] = "Smooth outline"
english["Options.SlugOutline.Desc"] = "Smoother edges, but the outline can look a bit thicker."

-- ============================================================================
-- OPTIONS: GLOW SETTINGS
-- ============================================================================
english["Options.GlowReminderIcons.CpuWarning"] = "Glow animates every frame, so it costs CPU while an icon shows."
english["Options.ExpiringGlow"] = "Expiring glow"
english["Options.MissingGlow"] = "Missing glow"
english["Options.GlowMissingPets"] = "Glow missing pets"
english["Options.ExpiringBounce"] = "Expiring bounce"
english["Options.MissingBounce"] = "Missing bounce"
english["Options.BounceMissingPets"] = "Bounce missing pets"
english["Options.Expiration"] = "Expiration"
english["Options.Glow"] = "Glow"
english["Options.Bounce"] = "Bounce"
english["Options.Alerts"] = "Alerts"
english["Options.Alerts.WhenMissing"] = "When missing"
english["Options.Alerts.WhenExpiring"] = "When expiring"
english["Options.Alerts.WhenExpiringOrRunningLow"] = "When expiring or running low"
english["Options.Alerts.LowStock.Desc"] = "Also when a consumable runs low on charges, for example a Healthstone."
english["Options.Alerts.LowStock.Desc.Forever"] = "Also when your conjured water runs low."
english["Options.UseCustomColor"] = "Use Custom Color"
english["Options.UseCustomColor.Desc"] =
    "Recolors the proc glow. It looks less vibrant than the default."
english["Options.ExpirationReminder"] = "Expiration Reminder"
english["Options.ExpirationWarning"] = "Warn when under"
english["Options.ExpirationWarning.Desc"] =
    "Long buffs warn at this time. Short buffs warn at a share of their duration (General page, Advanced). Buffs of 5 min or less show only when missing. Custom buffs keep their own time."
english["Options.ExpirationAdvanced"] = "Advanced"
english["Options.ExpirationShare"] = "Share of duration"
english["Options.ExpirationShare.Note"] =
    "Warns when about %d%% of a buff is left, at most %s before it ends (the All categories value)."
english["Options.ExpirationShare.Example"] = "%s buff: %s."
english["Options.ExpirationShare.Off"] = "Expiration warnings are off in All categories."
english["Options.ExpirationPreview.Header"] = "Warning time by buff duration:"
english["Options.ExpirationPreview.Line"] = "%s: %s"
english["Options.ExpirationPreview.OrMore"] = "%s or more"
english["Options.CountdownStyle"] = "Last Minute"
english["Options.CountdownStyle.Desc"] = "What the timer shows in the last minute of a buff."
english["Options.CountdownStyle.Minutes"] = "Show <1m"
english["Options.CountdownStyle.Seconds"] = "Count seconds"
english["Options.RoundMinutesUp"] = "Round minutes up"
english["Options.RoundMinutesUp.Desc"] =
    "On: 4:30 left shows 5m, like the Blizzard buff frame. Off: it shows 4m, the full minutes left."
english["Options.PreKeyThreshold"] = "Pre-Key Threshold"
english["Options.PreKeyThreshold.Desc"] =
    "In a Mythic 0 dungeon before the key starts, warn at least this long before a buff ends."

-- Glow params
english["Options.Glow.Size"] = "Size"
english["Options.GlowColor"] = "Color"
english["Options.Glow.ResetTuning"] = "Reset these values"
english["DisabledReason.GlowTuningFollows"] = "These values follow All categories."
english["DisabledReason.GlowTuningDefaults"] = "These values use their defaults."
english["Options.Glow.Duration"] = "Duration"
english["Options.Glow.Frequency"] = "Frequency"
english["Options.Glow.Length"] = "Length"
english["Options.Glow.Lines"] = "Lines"
english["Options.Glow.Particles"] = "Particles"
english["Options.Glow.Scale"] = "Scale"
english["Options.Glow.Speed"] = "Speed"
english["Options.Glow.StartAnimation"] = "Start Animation"
english["Options.Glow.XOffset"] = "X Offset"
english["Options.Glow.YOffset"] = "Y Offset"

-- ============================================================================
-- OPTIONS: CONTENT VISIBILITY
-- ============================================================================
english["Options.ReadyCheckOnly"] = "Show only on ready check"
english["Options.ReadyCheckOnly.Desc"] = "For 15 seconds after a ready check starts."
english["Options.Visibility"] = "Visibility"

-- ============================================================================
-- OPTIONS: HEALTHSTONE
-- ============================================================================
english["Options.Healthstone.Threshold.Desc"] =
    "Warns when your healthstone has this many charges or fewer."
english["Options.ConjuredWater.Threshold.Desc"] =
    "Warns when you have this many or fewer. Counts conjured water of every rank."
english["Options.Repair.Threshold"] = "Warn below"
english["Options.LowWater.Threshold"] = "Warn below"
english["Options.LowWater.Threshold.Desc"] =
    "Counts every drink that suits your level, conjured ones too. Weaker drinks do not count."
english["Options.LowWater.Specs"] = "Remind in each talent group:"
english["Options.Reagent.Note"] = "Warn below this many."
english["Options.Reagent.RestedOnly"] = "Only in rested areas"
english["Options.Reagent.DropWarning"] = "Show for %d seconds when a count drops"
english["Options.Reagent.DropWarning.Desc"] =
    "Outside inns and cities. In combat, it waits until combat ends."
english["DisabledReason.ReagentDropWarning"] = "Turn on Only in rested areas. Without it, the warning always shows."
english["Options.Camp.LightFire"] = "Remind to place a campfire"
english["Options.Camp.LightFire.Desc"] =
    "Shows CAMP when no campfire is near and you carry a usable Campfire Kit. A click places the best kit."
english["Options.Camp.OfferUpgrade"] = "Also remind while Camp Benefits is active"
english["Options.Camp.OfferUpgrade.Desc"] =
    "Shows SIT? at a campfire, because its camp can give better benefits. It hides after you gain the benefits there."
english["Options.Ammo.Threshold"] = "Hunters (stacks)"
english["Options.Ammo.Threshold.Desc"] =
    "A hunter is warned below this many stacks (200 each) of equipped ammo."
english["Options.Ammo.Shots"] = "Others (shots)"
english["Options.Ammo.Shots.Desc"] = "Warriors and rogues pull with a bow or gun. They are warned below this many shots."

-- ============================================================================
-- OPTIONS: SOULSTONE
-- ============================================================================
english["Options.Soulstone.HideCooldown"] = "Hide when on cooldown (warlock)"
english["Options.Soulstone.PinnedTarget"] = "Always cast on"
english["Tooltip.PinNotInGroup"] = "(not in group)"
english["Tooltip.NoneInRange"] = "nobody in range"
english["Tooltip.Subgroup"] = "G%d"
english["Tooltip.TargetLine"] = "Casts on: %s"
english["Tooltip.Next"] = "Next:"
english["Tooltip.ChoiceSpell"] = "· %s"
english["Tooltip.ReagentCounts"] = "Reagents:"

-- ============================================================================
-- OPTIONS: FREE CONSUMABLES
-- ============================================================================
english["Options.FreeConsumables"] = "Free consumables"
english["Options.FreeConsumables.Separate"] = "Separate filters for free consumables"
english["Options.FreeConsumables.Separate.Desc"] =
    "Off: they follow Show in above, also outside a ready check.\nOn: the bar on this row replaces Show in for them."
english["Options.FreeConsumables.Items"] = "Healthstones and permanent augment runes."
english["Options.ConsumableWhere.Note"] = "Some consumables are limited further on the Reminders page. %s"

-- ============================================================================
-- OPTIONS: ICONS
-- ============================================================================
english["Options.Icons"] = "Icons"
english["Options.IconStyle"] = "Icon style"
english["Options.IconStyle.Desc"] = "Modern: flat icons with a border you can adjust.\nBlizzard: framed like your action buttons."
english["Options.IconStyle.Modern"] = "Modern"
english["Options.IconStyle.Blizzard"] = "Blizzard"
-- The name of a label, for example "Caption".
english["DisabledReason.TurnOnLabel"] = 'Turn on "%s" first.'
-- The name of a display mode option, the mode, then the name of the section that holds the option.
english["DisabledReason.DisplayMode"] = 'Set "%s" to "%s" under %s first.'
-- A display mode option and its category, two times, then the mode.
english["DisabledReason.NoAlternatives"] =
    'No category shows alternatives now. Set "%s" (%s) or "%s" (%s) to "%s" first.'
-- The name of the Use Custom Color option, then the name of the link that opens it.
english["DisabledReason.GlowProcArt"] = 'Proc uses its own colors. Turn on "%s" under %s first.'
english["DisabledReason.SquareIcon"] = "The icon is square. To set a width, click the chain icon between Width and Height."
english["DisabledReason.IconStyleFrame"] = 'This icon style has its own frame. For a border, set Icon style to "%s" (General page).'
english["DisabledReason.IconStyleMasque"] = "Masque styles the icons. Disable the BuffReminders group in Masque to use this."
english["DisabledReason.IconStyleNoArt"] = "This game client lacks the button art. Icons stay Modern."
english["Options.ShowMissingCountOnly"] = "Show missing count only"
english["Options.ShowMissingCountOnly.Desc"] = 'Shows "1" in place of "19/20".'

-- ============================================================================
-- OPTIONS: TEXT POSITIONS
-- ============================================================================
english["Options.TextPositions.Offset"] = "Offset"
english["Options.TextPositions.Size"] = "Size"
english["Options.TextPositions.OffsetX.Desc"] = "Positive moves right."
english["Options.TextPositions.OffsetY.Desc"] = "Positive moves up."
english["Options.Labels"] = "Labels"
-- The name of a label, then one of its settings, as the keep bar names them.
english["Options.Labels.Unit.Shown"] = "%s shown"
english["Options.Labels.Unit.Size"] = "%s size"
english["Options.Labels.Unit.Spot"] = "%s spot"
english["Options.Labels.Unit.Offset"] = "%s offset"
-- A tooltip line of a label row, in the quotation marks of the language. %s is a value that the label shows.
english["Options.Labels.Sample"] = 'Sample: "%s"'
-- The name of the dropdown that picks what the caption shows.
english["Options.Labels.Content"] = "Content"
english["Options.Labels.Alternatives"] = "Alternatives"
english["Options.Labels.OnAlternatives"] = "%s on alternatives"
english["Options.Labels.Alternatives.Desc"] = "On the small icons of your other items, beside the consumable icon."
-- A tooltip line in All categories. %s is the name of the one category whose icons lack the label.
english["Options.Labels.NotIn"] = "Not drawn in %s."
english["Options.Labels.OneAtATime"] = "Count, Timer and Status word never show at once, so they can share a spot."
english["Options.Labels.ResetOffset"] = "Reset offset"
-- A sample caption of a loadout reminder. It stands for the name of an equipment set.
english["Options.Preview.Sample.Loadout"] = "Raid gear"
english["Options.Preview.Sample.Custom"] = "Custom buff"
english["Options.TextPositions.OffsetX"] = "Offset X"
english["Options.TextPositions.OffsetY"] = "Offset Y"
-- Two parts of a printed value, for example "12 px" and "Below".
english["Options.SummaryJoin"] = "%s, %s"
english["Options.TextPositions.Zone.AboveLeft"] = "Above left"
english["Options.TextPositions.Zone.Above"] = "Above"
english["Options.TextPositions.Zone.AboveRight"] = "Above right"
english["Options.TextPositions.Zone.TopLeft"] = "Top left"
english["Options.TextPositions.Zone.TopRight"] = "Top right"
english["Options.TextPositions.Zone.BottomLeft"] = "Bottom left"
english["Options.TextPositions.Zone.BottomRight"] = "Bottom right"
english["Options.TextPositions.Zone.BelowLeft"] = "Below left"
english["Options.TextPositions.Zone.Below"] = "Below"
english["Options.TextPositions.Zone.BelowRight"] = "Below right"
english["Options.TextPositions.Count"] = "Count"
english["Options.TextPositions.Timer"] = "Timer"
english["Options.TextPositions.StatusWord"] = "Status word"
english["Options.TextPositions.StatusWord.Desc"] = "The word that a missing buff shows in place of the count, for example NO FOOD."
english["Options.TextPositions.Caption"] = "Caption"
english["Options.TextPositions.Caption.Desc"] = "A short text on the icon, for example the name of the buff or the pet."
english["Options.CaptionContent.Name"] = "Buff name"
english["Options.CaptionContent.OwnBuff"] = "BUFF! on buffs you give"
english["Options.CaptionContent.OwnBuff.Desc"] = "BUFF! shows only while you are in a group."
english["Options.TextPositions.StackCount"] = "Stack count"
english["Options.TextPositions.StackCount.Desc"] = "The number of items in your bags, or a progress like 1/3."
english["Options.TextPositions.ItemDetails"] = "Item details"
english["Options.TextPositions.ItemDetails.Desc"] = "The stat of the item."
english["Options.TextPositions.Badge"] = "Quality badge"
english["Options.TextPositions.Badge.Desc"] = 'The quality letter of the item in color, like "H" for Hearty.'

-- ============================================================================
-- OPTIONS: CLICK TO CAST
-- ============================================================================
english["Options.Interaction"] = "Interaction"
english["Options.Mouse"] = "Mouse"
english["Options.KeyboardController"] = "Keyboard & controller"
english["Options.ShowCastKey"] = "Show the key or button on the next icon"
english["Options.ShowCastKey.Desc"] =
    "Off: the icon has no mark, but a tap and a hold still work. While you choose an icon, its button always shows."
english["Options.PerCategory"] = "Per category"
english["Options.PerCategory.Desc"] =
    "Click to cast, the hover highlight and tooltips have a value for each category. Opens All categories."
english["Options.TextOverlays"] = "Text & overlays"
english["Options.ItemFilters"] = "Items"
english["Options.Direction.Desc"] = "The way the icons of this group grow from its anchor."
english["Options.IconsPerRow"] = "Icons per row"
english["Options.IconsPerRow.Desc"] = "A full line of icons starts a new line. Off keeps all icons on one line."
english["Options.WrapDirection"] = "Wrap direction"
english["Options.WrapDirection.Desc"] = "Where each new line of icons goes."
english["Options.LineSpacing"] = "Line spacing"
english["Options.LineSpacing.Desc"] = "Extra space between lines of icons, on top of the room for labels."
english["DisabledReason.IconsPerRowOff"] = 'Set "Icons per row" to a number first.'
english["Options.ClickToCast"] = "Click to cast"
english["Options.ClickToCast.DescFull"] = "A click casts the spell or uses the item. Out of combat only."
english["Options.HoverHighlight"] = "Hover highlight"
english["Options.ClickToCast.Custom.Desc"] =
    "Enables the right-click menu and the hover highlight. A buff with its own click action stays clickable."
english["Options.RightClickMenu"] = "Right-click: snooze and settings menu"
english["Options.RightClickMenu.Desc"] =
    "Out of combat, right-click opens a menu to snooze or open settings. Off: right-click acts like left-click.\n\nA snooze ends at the next loading screen, or when you leave the city or inn where it started. |cFFFFD100/br snooze|r snoozes all reminders, and again shows them."
english["Options.SubIconReveal"] = "Alternatives appear"
english["Options.SubIconReveal.Desc"] =
    "Small icons for the alternatives: other consumables, blessings, tracking, camp features, or the other version of a raid buff. A click uses one if Click to cast is on for the category."
english["Options.RequestBuffInChat"] = "Left-click: ask for missing buffs in chat"
english["Options.RequestBuffInChat.Tooltip"] =
    "On a buff that your class can't cast. On other icons, a left-click casts, if Click to cast is on for the category."
english["Options.ChatRequest.ResetMessages"] = "Reset messages"
english["ChatRequests.Customize.Desc"] = "The message of each buff."
english["ChatRequests.Messages.Custom"] = "Custom: %s"
english["ChatRequests.DialogTitle"] = "Chat requests"
english["ChatRequests.Restore"] = "Restore: %s"
english["DisabledReason.ChatRequestsOff"] = 'Turn on "Left-click: ask for missing buffs in chat" first (General page).'
english["DisabledReason.NoCustomMessages"] = "No custom messages."
-- Chat request messages
-- EU/US translators: leave untranslated so chat messages stay in English.
-- Asian translators: translate these so chat messages match your locale.
english["ChatRequest.intellect"] = "Arcane Intellect pls"
english["ChatRequest.attackPower"] = "Battle Shout pls"
english["ChatRequest.bronze"] = "Blessing of the Bronze pls"
english["ChatRequest.versatility"] = "Mark of the Wild pls"
english["ChatRequest.stamina"] = "Power Word: Fortitude pls"
english["ChatRequest.shadowProtection"] = "Shadow Protection pls"
english["ChatRequest.skyfury"] = "Skyfury pls"
english["ChatRequest.atrophicNumbingPoison"] = "Atrophic/Numbing Poison pls"
english["ChatRequest.devotionAura"] = "Devotion Aura pls"
english["ChatRequest.soulstone"] = "Soulstone on someone pls"
english["ChatRequest.healthstone"] = "Healthstone pls"
english["ChatRequest.mageFood"] = "Mage table pls"
english["ChatRequest.conjuredWater"] = "Mage water pls"
english["ChatRequest.conjuredFood"] = "Mage food pls"
english["ChatRequest.thorns"] = "Thorns pls"
english["ChatRequest.paladinAura"] = "Paladin aura pls"
english["ChatRequest.paladinBlessing"] = "%s pls"

-- ============================================================================
-- OPTIONS: PET
-- ============================================================================
english["Options.PetSpecIcon"] = "Show hunter pet spec icon on hover"
english["Options.PetSpecIcon.Desc"] = "Shows Cunning, Ferocity or Tenacity in place of the pet icon."
english["Options.GroupCast"] = "Group version"
english["Options.GroupCast.Desc"] =
    "A click casts the group version, such as Arcane Brilliance, when 2 members of one party lack the buff or need it soon. A Greater Blessing needs 2 members of one class who want the same blessing, and no member of that class who wants another. Reagent Economy removes the reagent cost. Hover the icon to pick the other version for one cast."
english["Options.GroupCast.Free"] = "With Reagent Economy"
english["Options.GroupCast.Always"] = "With Reagent Economy or reagents"
english["Options.ShowDescriptionTooltips.Desc"] =
    "Shows the spell or item of the icon, or which class gives a missing buff. Not in combat."
english["Options.TooltipModifier"] = "Tooltips appear"
english["Options.TooltipModifier.Desc"] = 'For each category with "%s" on.'
-- A list of category names.
english["Options.TooltipModifier.OffIn"] = "Off now: %s."
-- The name of the tooltip option, then the scope that holds it.
english["DisabledReason.NoTooltips"] = 'Turn on "%s" in %s first.'
english["Options.TooltipModifier.Shift"] = "Shift + hover"
english["Options.TooltipModifier.Ctrl"] = "Ctrl + hover"
english["Options.TooltipModifier.Alt"] = "Alt + hover"
english["Menu.Snooze"] = "Snooze %s"
english["Menu.SnoozeAll"] = "Snooze all reminders"
english["Menu.UnsnoozeAll"] = "Unsnooze all reminders"
english["Menu.AllReminders"] = "All reminders"
english["Menu.Settings"] = "Settings..."
english["Options.PetPassiveCombat"] = "Pet passive only in combat"
english["Options.FelDomination"] = "Use Fel Domination before summoning"
english["Options.FelDomination.Desc"] =
    "On cooldown, the summon goes ahead without it. Needs the Fel Domination talent."

-- ============================================================================
-- OPTIONS: PET DISPLAY
-- ============================================================================
english["Options.PetDisplay.Mode"] = "Other pets"
english["Options.PetDisplay.IconOnlyDesc"] = "Shows the pet to summon"
english["Options.PetDisplay.SubIconsDesc"] =
    "The other pets show as small icons next to the main icon. \"Alternatives appear\" on the General page sets when they show."
english["Options.PetDisplay.ExpandedDesc"] = "Each pet summon spell as its own icon"
english["Options.CaptionClasses"] = "Caption for"

-- ============================================================================
-- OPTIONS: CONSUMABLE DISPLAY
-- ============================================================================
english["Options.ShowQualityIcon"] = "Show quality icon"
english["Options.ShowQualityIcon.Desc"] = "The crafted quality tier of the item, in the bottom-left corner."
english["Options.DisplayMode.IconOnly"] = "Hidden"
english["Options.ItemDisplay.IconOnlyDesc"] = "Shows the item with the highest count"
english["Options.DisplayMode.SubIcons"] = "Alternative icons"
english["Options.ItemDisplay.SubIconsDesc"] =
    "The other items show as small icons next to the main icon. \"Alternatives appear\" on the General page sets when they show."
english["Options.DisplayMode.Expanded"] = "Expanded"
english["Options.ItemDisplay.ExpandedDesc"] = "Each item variant as a full-sized icon"
english["Options.ItemDisplay.Mode"] = "Other items"
english["Options.ItemDisplay.Mode.Desc"] = "For items with several variants, like flask types."
english["Options.SubIconSide"] = "Alternatives side"
english["Options.SubIconSide.Desc"] = "The side of the reminder icon where the small icons of your other choices open."
-- A list of category names.
english["Options.SubIconSide.UsedBy"] = "Used by: %s."
-- A list of category names.
english["Options.SubIconSide.ClosedIn"] = "No alternatives now: %s."
english["Options.MissingItems"] = "Show when not in bags"
english["Options.MissingItems.Desc"] = "Shows the reminder of a consumable that you do not carry, with a gray icon."
english["Options.MissingItems.ReadyCheck"] = "During a ready check"
english["Options.DelveFoodOnly"] = "Only delve food in delves"
english["Options.HideLegacyConsumables"] = "Hide legacy consumables"
english["Options.HideLegacyConsumables.Desc"] =
    "Hide food, flasks and runes from past expansions. Keep them for Timewalking or old raids."
english["Options.PreferReusableRunes"] = "Prefer reusable augment runes"
english["Options.PreferReusableRunes.Desc"] =
    "If you have a reusable augment rune, show only that one. If you have none, show the other runes."
english["Options.PlaceAtPlayer"] = "Drop feasts and cauldrons at your feet"
english["Options.PlaceAtPlayer.Desc"] =
    "When off, you click the ground to place it."
english["Options.PlacedItemOrder"] = "Feasts and cauldrons"
english["Options.PlacedItemOrder.Desc"] = "Whether a click uses a feast or a cauldron before or after your own food and flasks."
english["Options.PlacedItemOrder.First"] = "Use first"
english["Options.PlacedItemOrder.Last"] = "Use last"

-- ============================================================================
-- OPTIONS: DK RUNEFORGE PREFERENCES
-- ============================================================================
english["Options.RuneTwoHanded"] = "Two-Handed"
english["Options.RuneDualWield"] = "Dual Wield"

-- ============================================================================
-- OPTIONS: ROGUE POISON PREFERENCES
-- ============================================================================
english["Options.RoguePoisonNote"] =
    "The top poison comes first. An unchecked poison is never cast or reminded."
english["Options.PoisonLethal"] = "Lethal"
english["Options.PoisonNonLethal"] = "Non-Lethal"
english["Options.PoisonMoveUp"] = "Move up in priority"
english["Options.PoisonMoveDown"] = "Move down in priority"
english["Options.PoisonChoiceRow"] = "Show other poisons as choices"
english["Options.PoisonChoiceRow.Desc"] =
    "The reminder icon opens a row with the other checked poisons in your bags. Click one to apply it to the same weapon."
english["DisabledReason.CategoryClickToCast"] = 'Turn on "Click to cast" under %s first.'

-- ============================================================================
-- OPTIONS: BUFF SETTINGS GEAR ICONS
-- ============================================================================
english["Options.DruidIgnoreTravelForm"] = "Ignore while traveling"
english["Options.DruidIgnoreTravelForm.Desc"] =
    "Hide the wrong-form reminder in Travel Form, Mount Form or while mounted."
english["Options.DelveFoodTimer"] = "Auto-hide after 30 seconds"
english["Options.DelveFoodTimer.Desc"] =
    "Counts from when you enter a delve."

-- ============================================================================
-- OPTIONS: WHAT'S NEW
-- ============================================================================
english["WhatsNew.Tag"] = "NEW"

-- ============================================================================
-- FIRST-USE HINTS
-- ============================================================================
english["Hint.Move"] = "Drag this box to place your reminders."
english["Hint.Move.Later"] = "Later: /br unlock to move, /br for options."
english["Hint.Unlock"] = "Click here to move your reminders."
english["Hint.Scope"] = "Pick a category to see its own look and options."

-- ============================================================================
-- OPTIONS: LAYOUT
-- ============================================================================
english["Options.Layout"] = "Layout"

-- Groups page
english["Layout.FrameNotFound"] = "Not found now. It shows in the anchor menus once its addon creates it."

-- Buff panel
english["BuffPanel.SettingsLink"] = "Settings"
english["BuffRow.Extras"] = "Extras"
-- The tooltip of the Extras link while it is orange.
english["BuffRow.Extras.Warn"] = "Nothing is chosen in Extras, so this reminder cannot show."
english["BuffRow.Option.Poisons"] = "Poisons"
english["FoodMacro.Name"] = "Food Macro"
english["FoodMacro.Before"] = "Before eating"
english["FoodMacro.After"] = "After eating"
english["FoodMacro.Preview"] = "Macro that a click runs"
english["FoodMacro.FoodLine"] = "/use <your food>"
english["BuffRow.Option.Runeforge"] = "Runeforge"
english["BuffRow.Option.Reagents"] = "Reagents"
-- Row state glyphs
english["BuffRow.Glyph.Sound"] = "Sound alert"
english["Options.SearchReminders"] = "Search reminders"
english["Options.SearchReminders.Desc"] = "Find a reminder by its name, a spell name, or a class name."
-- %d is the number of matching reminders
english["Options.SearchCount"] = "%d found"
english["Options.SearchEmpty"] = "No reminder matches this search."
english["Options.PanelZoom"] = "Panel zoom"
english["Options.ZoomIn"] = "Zoom in"
english["Options.ZoomOut"] = "Zoom out"
-- %d is the lowest zoom and %d the highest, in percent
english["Options.PanelZoom.AtLimit"] = "Panel zoom runs from %d%% to %d%%."
english["Options.PanelZoom.AtFit"] = "The panel already fills the screen."
-- %s is the option name
english["BuffPanel.EditOption"] = "Edit %s"
english["BuffPanel.TrackedItems"] = "Tracked items"
english["BuffPanel.TrackedItems.Ignored"] = "Tracked items (%d ignored)"
english["ConsumableItems.Note"] = "The addon never suggests, uses or counts an unchecked item."
english["ConsumableItems.NoMatch"] = "No item matches the search."
english["BuffPanel.Show"] = "Show"
english["BuffPanel.Where"] = "Where"
english["BuffPanel.Where.Category"] = "Same as category"
english["BuffPanel.Where.Dungeon"] = "Dungeons only"
english["BuffPanel.Where.Raid"] = "Raids only"
english["BuffPanel.Where.Desc"] = "Limits this reminder to the content that you pick. Show in of the Consumables category still applies, difficulties included, so this can only narrow it."
english["BuffPanel.Where.Current"] = "Show in of Consumables now: %s"
english["BuffPanel.Where.Empty"] = "Never shows: Show in of Consumables hides this content."
english["BuffPanel.ManaGem.Mode"] = "When"
english["BuffPanel.ManaGem.Mode.Any"] = "I have no gem"
english["BuffPanel.ManaGem.Mode.Each"] = "A selected gem is missing"
-- The name of the mana gem dropdown, then the option to select.
english["DisabledReason.ManaGemMode"] = 'Set "%s" to "%s" first.'
english["DisabledReason.ManaGemLast"] = "At least one gem stays selected. Select another gem first."
english["BuffPanel.ShamanImbue.Hint"] =
    "A click casts the selected imbue. An empty row casts the first known imbue."
english["BuffPanel.WarlockStone.Hint"] = "An empty row accepts either stone."
english["BuffPanel.DriveBy.Offers.Hint"] = "The icon offers the selected buffs. The alternatives show the others too."
english["BuffPanel.DriveBy.AllowPvP"] = "Allow PvP-flagged targets"
english["BuffPanel.DriveBy.AllowPvP.Desc"] =
    "Buffing a PvP-flagged player flags you too. When off, flagged players are ignored unless you are flagged."
english["BuffPanel.DriveBy.Greeting"] = "Greeting"
english["BuffPanel.DriveBy.Greeting.Desc"] =
    "Once per player per session, after your buff lands. Not in combat."
english["BuffPanel.DriveBy.Tokens"] = "{name} = player name, {spell} = buff"
english["BuffPanel.DriveBy.Greeting.None"] = "Nothing"
english["BuffPanel.DriveBy.Greeting.Whisper"] = "Whisper"
english["BuffPanel.DriveBy.Greeting.Emote"] = "Emote"
english["BuffPanel.DriveBy.Whisper"] = "Text"
english["BuffPanel.DriveBy.Emote"] = "Emote"
english["BuffPanel.DriveBy.Emote.Wave"] = "Wave"
english["BuffPanel.DriveBy.Emote.Hello"] = "Hello"
english["BuffPanel.DriveBy.Emote.Bow"] = "Bow"
english["BuffPanel.DriveBy.Emote.Salute"] = "Salute"
english["BuffPanel.DriveBy.Emote.Smile"] = "Smile"
english["BuffPanel.DriveBy.Emote.Cheer"] = "Cheer"
english["BuffPanel.DriveBy.Emote.Custom"] = "Custom emote..."
english["DriveBy.WhisperDefault"] = "Buffed you with {spell}, have fun!"
english["DriveBy.EmoteDefault"] = "buffs {name} with {spell}. Have fun!"
english["BuffPanel.WarlockDemon.Warn"] = "Warn when a different demon is out"
english["BuffPanel.WarlockDemon.Hint"] = "An empty row allows any demon."
english["BuffPanel.SacrificeDemon.Hint"] =
    "A click summons and sacrifices the selected demon."
english["BuffPanel.SacrificeDemon.None"] = "No sacrifice"
english["BuffPanel.WarlockDemon.World"] = "World"
english["BuffPanel.WarlockDemon.Dungeon.Desc"] = "Also covers scenarios and Delves."
english["BuffPanel.WarlockDemon.Felguard"] = "Demonology always summons Felguard if talented."
english["BuffPanel.WarriorStance.Hint"] =
    "Select the stances to allow in each talent group. An empty row shows no reminder."
english["BuffPanel.DruidForm.Hint"] = "Select the forms to allow in each talent group. An empty row shows no reminder."
english["BuffPanel.DruidForm.Caster"] = "Caster (no form)"
english["BuffPanel.Blessing.Give"] = "Give"
english["BuffPanel.Blessing.IfTaken"] = "If taken"
english["BuffPanel.Blessing.InGive"] = "in Give"
english["BuffPanel.Blessing.InBackup"] = "in If taken"
english["BuffPanel.Blessing.NotLearnedShort"] = "not learned"
english["BuffPanel.Blessing.Clear"] = "Clear"
english["BuffPanel.Blessing.NotLearned"] = "Not learned. You give %s instead."
english["BuffPanel.Blessing.NotLearnedNone"] = "Not learned. Skipped."
english["BuffPanel.Blessing.None"] = "No blessing"
english["BuffPanel.Blessing.None.Desc"] = "This class gets no reminder."
english["BuffPanel.Blessing.AddBackup"] = "Add a backup"
english["DisabledReason.BlessSelfOnly"] = 'Off while "Only bless myself" is on.'
english["DisabledReason.BlessingDefaults"] = "All classes use their defaults."
english["BuffPanel.BlessSelfOnly"] = "Only bless myself"
english["BuffPanel.Tracking.PvP"] = "In PvP"
english["BuffPanel.Tracking.PvP.Class"] = "Class tracking only"
english["BuffPanel.Tracking.PvP.Desc"] =
    "Battlegrounds and arenas. Class tracking counts only the spells selected in the Class row, Track Humanoids first."
english["BuffPanel.Tracking.Profession"] = "Profession"
english["BuffPanel.Tracking.Racial"] = "Racial"
english["BuffPanel.PaladinAura.Hint"] = "A resistance aura always counts."
english["BuffPanel.PaladinAura.Run"] = "Run"
english["BuffPanel.PaladinAura.InRun"] = "in Run"
english["BuffPanel.PaladinAura.NotLearned"] = "Not learned. You run %s instead."
english["BuffPanel.PaladinAura.None"] = "No aura"
english["BuffPanel.PaladinAura.None.Desc"] = "Any aura counts."
english["DisabledReason.AuraDefaults"] = "All content rows use their defaults."
english["BuffPanel.ThornsRequest"] = "Tanks can ask for Thorns"
english["BuffPanel.ThornsRequest.Desc"] =
    "Shows when you tank with neither Thorns nor an Imp's Fire Shield, if a druid is in your group. A click asks for Thorns in chat."
english["BuffPanel.BattleShoutWithoutRage"] = "Without rage"
english["BuffPanel.BattleShoutWithoutRage.Hide"] = "Hide"
english["BuffPanel.BattleShoutWithoutRage.Combat"] = "Show in combat"
english["BuffPanel.BattleShoutWithoutRage.Show"] = "Show"
english["BuffPanel.BattleShoutWithoutRage.Desc"] =
    "What the reminder does while you lack the rage to cast Battle Shout."
english["BuffPanel.BattleShoutSeconds"] = "Warn at seconds left"
english["BuffPanel.BattleShoutSeconds.Desc"] =
    'Also shows in combat, even with "Hide expiring buffs in combat" on.'
english["BuffPanel.SleepingBagMinutes"] = "Warn at minutes left"
english["BuffPanel.SleepingBagMinutes.Inherited"] = "Inherited"
english["BuffPanel.SleepingBagMinutes.Desc"] =
    "The reminder shows when your Well-Rested has this many minutes left. At Inherited, the expiration warning of the category applies."
english["BuffPanel.RighteousFuryShow.Hint"] = "When to show it in each talent group."
english["BuffPanel.RighteousFuryShow.Tank"] = "With the Tank role"
english["BuffPanel.RighteousFuryShow.Group"] = "In any group"
english["BuffPanel.RighteousFuryShow.Always"] = "Always, also solo"
english["BuffPanel.MageArmor.Mage"] = "Mage Armor"
english["BuffPanel.MageArmor.Ice"] = "Frost/Ice Armor"
english["BuffPanel.MageArmor.Hint"] =
    "A click casts the selected armor. Any armor counts."
english["BuffPanel.Sound"] = "Sound"
english["BuffPanel.Show.ReadyCheck"] = "Only at ready checks"
english["BuffPanel.Show.ReadyCheckSolo"] = "Ready checks, and when solo"
english["BuffPanel.Show.Caster"] = "Always for warlocks"
english["BuffPanel.Show.Caster.Desc"] = "others see it only during a ready check."
english["BuffPanel.Show.Rested"] = "In rested areas"
english["BuffPanel.Show.RestedOrDrop"] = "Rested areas + on a drop"
english["BuffPanel.Show.RestedOrDrop.Desc"] =
    "elsewhere, it shows for %d seconds when you drop below your number. In combat, it waits until combat ends."
english["BuffPanel.Show.Always"] = "Always, for everyone"
english["BuffPanel.Show.Others"] = "Others"
english["BuffPanel.ConjuredWater.Others.Desc"] =
    "Other mana users, while a mage is in the group. A click asks the mage for water."
english["BuffPanel.Show.Instance.Desc"] = "also shows during a ready check."
english["BuffPanel.ConjuredWater.Hint"] = "Mages see it whenever they have no water."
english["BuffPanel.ConjuredFood.Others.Desc"] =
    "Other players, while a mage is in the group. A click asks the mage for food."
english["BuffPanel.ConjuredFood.Hint"] = "Mages see it whenever they have no food."

-- ============================================================================
-- OPTIONS: APPEARANCE
-- ============================================================================
english["Options.Appearance"] = "Appearance"
english["Options.Override"] = "Override"
english["Options.Override.Inherited"] = "Inherited from Defaults"
english["Override.Mark"] = "Own value"
-- The arguments are the scope that the click follows, then the value that it gives, as the control shows it.
english["Override.Mark.Follow"] = "Click to follow %s (%s)."
-- The arguments are the scope that the click follows, then a list with one value per line.
english["Override.Mark.FollowList"] = "Click to follow %s:\n%s"
-- The values that a reset removes, in the words of the control.
english["Override.Mark.OwnValues"] = "Own values: %s"
-- The section count on hover. The argument is the wider scope.
english["Override.Section.Follow"] = "Follow %s"
-- One own value in the tooltip of the section count: the name of the control, then its value.
english["Override.Section.Value"] = "%s: %s"
english["Keep.Message"] = "%s is now %s in %d categories."
english["Keep.Message.Trackers"] = "%s is now %s in %d categories and trackers."
english["Keep.Message.One"] = "%s is now %s in %s."
english["Keep.Button"] = "Keep %s for:"
-- For a setting whose value is too long for the keep bar.
english["Keep.Changed"] = "%s changed in %d categories."
english["Keep.Changed.Trackers"] = "%s changed in %d categories and trackers."
english["Keep.Changed.One"] = "%s changed in %s."
english["Keep.Button.Old"] = "Keep old value for:"
-- The scopes that keep their own value of a setting.
english["Keep.Own"] = "%s keep their own value."
english["Keep.Own.One"] = "%s keeps its own value."
-- The name of the edited setting, then Keep.Own.
english["Keep.Own.Bar"] = "%s: %s"
-- These join the scope names of the list in Keep.Own.
english["Keep.Own.And"] = "%s and %s"
english["Keep.Own.Separator"] = ", "
english["Keep.Follow"] = "Make them follow"
english["Keep.Follow.One"] = "Make it follow"
english["Options.Override.Overriding"] = "Overriding defaults"
english["Options.Customize"] = "Customize"
-- A line of a "Customize" tooltip: a changed setting and its value, for example "Lines: 12".
english["Options.TunedValue"] = "%s: %s"
english["Options.ResetPosition"] = "Reset position"
english["Options.MasqueNote"] = "Masque styles the icons. Disable the BuffReminders group in Masque to change this."

-- ============================================================================
-- OPTIONS: SETTINGS TAB
-- ============================================================================
english["Options.ShowMinimapButton"] = "Show minimap button"
english["Options.Language"] = "Language"
english["Options.Language.Auto"] = "Auto (game client)"
english["Options.Language.Desc"] = "Untranslated text shows in English."
-- Each language names itself, so a reader finds their own language in any locale.
-- Do not translate this.
english["Language.enUS"] = "English"

-- Hide when section
english["Options.HideWhen"] = "Hide when"
english["Options.HideWhen.Alone"] = "Alone"
english["Options.HideWhen.Resting"] = "Resting"
english["Options.HideWhen.Resting.Desc"] = "Hide buff reminders while in inns or capital cities"
english["Options.HideWhen.Combat"] = "In combat"
english["Options.HideWhen.Expiring"] = "Expiring in combat"
english["Options.HideWhen.Expiring.Desc"] = "Missing buffs still show."
english["Options.HideWhen.Expiring.Desc.Forever"] =
    "Missing buffs still show. Battle Shout still warns before it ends, timed from your own cast."
english["Options.HideWhen.Vehicle"] = "In vehicle"
english["Options.HideWhen.Vehicle.Desc"] =
    "Other categories always hide in a vehicle. This also hides raid and presence buffs."
english["Options.HideWhen.Mounted"] = "Mounted"
english["Options.HideWhen.Taxi"] = "On flight path"
english["Options.HideWhen.Legacy"] = "In legacy instances"
english["Options.HideWhen.Legacy.Desc"] =
    "Hide all buff reminders in trivially old instances (where legacy loot is enabled)"
english["Options.HideWhen.Leveling"] = "Leveling"

-- ============================================================================
-- OPTIONS: BUFF TRACKING MODE
-- ============================================================================
english["Options.BuffTracking"] = "Buff tracking"
english["Options.BuffTracking.All"] = "All buffs, all players"
english["Options.BuffTracking.All.Desc"] =
    "Show all raid and presence buffs for every class, tracking full group coverage."
english["Options.BuffTracking.MyBuffs"] = "Only my buffs, all players"
english["Options.BuffTracking.MyBuffs.Desc"] =
    "Only show buffs your class can provide. Still tracks full group coverage."
english["Options.BuffTracking.OnlyMine"] = "All buffs, just on me"
english["Options.BuffTracking.OnlyMine.Desc"] =
    "Show all buff types, but only check whether you personally have them. No group counts. Buffs you cast on others, such as Beacon of Light, still show."
english["Options.BuffTracking.SelfOnly"] = "Only my buffs, just on me"
english["Options.BuffTracking.SelfOnly.Desc"] =
    "Only show buffs your class can provide, and only check whether you personally have them. No group counts, no buffs you cast on others."
english["Options.BuffTracking.Smart"] = "Smart"
english["Options.BuffTracking.Smart.Desc"] =
    "Buffs your class provides track full group coverage. Other class buffs only check you personally."
english["Options.BuffTracking.Smart.Desc.Forever"] =
    "Buffs your class provides track allies in range. Other class buffs only check you personally."
english["Options.BuffTracking.Mode.Desc"] =
    "Controls which raid and presence buffs are shown, and whether they track the full group or only you."
english["Options.BuffTracking.Override.Default"] = "Default (use mode above)"
english["Options.BuffTracking.Override.OutsideInstances"] = "Outside dungeons & raids"
english["Options.BuffTracking.Override.OutsideInstances.Desc"] = "Scenarios and PvP also keep the mode above."
english["Options.BuffTracking.Override.Combat"] = "In combat"
english["Options.BuffTracking.Override.Combat.Desc"] =
    "In combat, the addon tracks only buffs that the game does not hide from addons."
english["Options.BuffTracking.Override.PvPMatch"] = "In a PvP match"
english["Options.BuffTracking.Override.PvPMatch.Desc"] =
    "In an arena or a battleground, after the preparation phase ends. Players spread out, so most cannot buff you or take your buffs."
english["Options.BuffTracking.Override.Leveling"] = "While leveling"

-- ============================================================================
-- OPTIONS: PROFILES TAB
-- ============================================================================
english["Options.ActiveProfile"] = "Active Profile"
english["Options.ActiveProfile.Desc"] = "Each character can use a different profile."
english["Options.SelectProfile"] = "Select a profile"
english["Options.Profile"] = "Profile"
english["Options.CopyFrom"] = "Copy From"
english["Options.Delete"] = "Delete"
english["Options.PerSpecProfiles"] = "Per-Specialization Profiles"
english["Options.PerSpecProfiles.Enable"] = "Enable per-specialization profiles"

-- ============================================================================
-- OPTIONS: IMPORT/EXPORT
-- ============================================================================
english["Options.ExportSettings"] = "Export Settings"
english["Options.ExportSettings.Desc"] = "Click Export, then copy the string to share it."
english["Options.ImportSettings"] = "Import Settings"
english["Options.ProfileImport.Title"] = "Import Profile"
english["Options.ProfileImport.Replace"] = "Replace active profile (%s)"
english["Options.ProfileImport.New"] = "Create new profile"
english["Options.ProfileImport.NameDisabled"] = "Select Create new profile first."
english["Options.ProfileImport.NameRequired"] = "Enter a name for the new profile."
english["Options.ProfileImport.NameExists"] = "A profile with this name already exists."
english["Options.ProfileImport.Commit"] = "Import & Reload"
english["Options.FailedExport"] = "Failed to export"
english["Options.UnknownError"] = "Unknown error"

-- ============================================================================
-- OPTIONS: DIALOGS
-- ============================================================================
english["Dialog.Cancel"] = "Cancel"
english["Dialog.DeleteCustomBuff"] = 'Delete custom buff "%s"?'
english["Dialog.DeleteProfile"] = 'Delete profile "%s"? You cannot undo this.'
english["Dialog.DeleteLoadout"] = 'Delete loadout reminder "%s"?'
english["Dialog.ResetProfile"] = "Reset the active profile to defaults? This reloads the UI."
english["Dialog.Reset"] = "Reset"
english["Dialog.Reload"] = "Reload"
english["Dialog.ReloadLanguage"] = "The new language applies after a UI reload.\nReload now?"
english["Dialog.NewProfilePrompt"] = "Name the new profile. It starts with the default settings."
english["Dialog.Create"] = "Create"
english["Dialog.DiscordPrompt"] = "Join the BuffReminders Discord!\nCopy the URL below (Ctrl+C):"
english["Dialog.KofiPrompt"] = "Thank you for supporting BuffReminders!\nCopy the URL below (Ctrl+C):"
english["Dialog.Close"] = "Close"

-- ============================================================================
-- OPTIONS: TEST / LOCK
-- ============================================================================
english["Options.LockUnlock"] = "Lock / Unlock"
english["Options.LockUnlock.Desc"] =
    "Unlock to show a box for each group and aura tracker. While unlocked, a click on a reminder casts nothing."
english["Options.TestAppearance.Desc"] =
    "Shows your selected buffs with fake values so you can preview their appearance."
english["Options.Test"] = "Test"
english["Options.StopTest"] = "Stop Test"
english["Options.Lock"] = "Lock"
english["Options.Unlock"] = "Unlock to move"

-- ============================================================================
-- OPTIONS: CUSTOM BUFF DIALOG
-- ============================================================================
english["CustomBuff.Edit"] = "Edit Custom Buff"
english["CustomBuff.Add"] = "Add Custom Buff"
english["CustomBuff.AddButton"] = "+ Add Custom Buff"
english["CustomBuff.Empty"] = "No custom buffs yet."
english["CustomBuff.RestrictedNote"] =
    "WoW blocks aura reads in combat, boss fights and Mythic+. Glow tracking still works."
english["CustomBuff.AddSpellID"] = "+ Add Spell ID"
english["CustomBuff.AddItemID"] = "+ Add Item ID"
english["CustomBuff.PickFromAuras"] = "Pick from my buffs"

english["AuraPicker.Title"] = "Auras and Spell IDs"
english["AuraPicker.PickTitle"] = "Pick a Buff"
english["AuraPicker.Buffs"] = "Buffs"
english["AuraPicker.Debuffs"] = "Debuffs"
english["AuraPicker.Refresh"] = "Refresh"
english["AuraPicker.CopyHint"] = "Click a row or a copy icon, then press Ctrl+C."
english["AuraPicker.Stacks"] = "Stacks"
english["AuraPicker.Source"] = "Source"
english["AuraPicker.Time"] = "Time"
english["AuraPicker.CopyRow"] = "Copy row"
english["AuraPicker.CopyField"] = "Copy"
english["AuraPicker.CopyAll"] = "Copy All"
english["AuraPicker.ShowList"] = "Back to List"
english["AuraPicker.CopyAllHint"] = "Press Ctrl+C, then Esc to go back."
english["AuraPicker.SelectedHint"] = "Press Ctrl+C to copy."
english["AuraPicker.Copied"] = "Copied."
english["AuraPicker.PickHint"] = "Click a buff to add its spell ID."
english["AuraPicker.Restricted"] =
    "WoW hides aura data in combat, boss fights, Mythic+ and PvP. Open this list again outside them."
english["AuraPicker.NoUnit"] = "This unit does not exist. Usage: /br auras [unit], for example /br auras target."
english["CustomBuff.Text"] = "Overlay text"
english["CustomBuff.LineBreakHint"] = "Type \\n for a line break."

-- Custom buff dialog tabs
english["CustomBuff.Tab.Buff"] = "Buff"
english["CustomBuff.Tab.Use"] = "Use"
english["CustomBuff.Tab.When"] = "When"

-- Custom buff dialog section headers
english["CustomBuff.Section.Track"] = "Spells"
english["CustomBuff.Section.ShowIcon"] = "Display"
english["CustomBuff.Section.Who"] = "Character"
english["CustomBuff.Section.Items"] = "Items"
english["CustomBuff.Section.Where"] = "Where it shows"
english["CustomBuff.Section.OnClick"] = "Click action"

-- Custom buff dialog header
english["CustomBuff.NamePlaceholder"] = "Name this reminder"
english["CustomBuff.NoSpellYet"] = "No spell yet"

-- Custom buff mode toggles
english["CustomBuff.WhenActive"] = "When active"
english["CustomBuff.WhenMissing"] = "When missing"
english["CustomBuff.OnlyIfSpellKnown"] = "Only if spell known"
english["CustomBuff.ShowWhen"] = "Show"
english["CustomBuff.Expiration.Disabled"] = 'Set Show to "When missing" first.'

-- Custom buff class dropdown
english["Class.Any"] = "Any"
english["Class.DeathKnight"] = "Death Knight"
english["Class.DemonHunter"] = "Demon Hunter"
english["Class.Druid"] = "Druid"
english["Class.Evoker"] = "Evoker"
english["Class.Hunter"] = "Hunter"
english["Class.Mage"] = "Mage"
english["Class.Monk"] = "Monk"
english["Class.Paladin"] = "Paladin"
english["Class.Priest"] = "Priest"
english["Class.Rogue"] = "Rogue"
english["Class.Shaman"] = "Shaman"
english["Class.Warlock"] = "Warlock"
english["Class.Warrior"] = "Warrior"

-- Custom buff fields
english["CustomBuff.Spec"] = "Spec"
english["CustomBuff.ItemCooldown"] = "Cooldown"
english["CustomBuff.ItemCooldown.Any"] = "Any"
english["CustomBuff.ItemCooldown.OffCooldown"] = "Off cooldown"
english["CustomBuff.ItemCooldown.OnCooldown"] = "On cooldown"
english["CustomBuff.ItemGate"] = "Needs item"
english["CustomBuff.ItemGate.Owned"] = "In bags or equipped"
english["CustomBuff.ItemGate.Equipped"] = "Equipped"
english["CustomBuff.ItemGate.Bags"] = "In bags"
english["CustomBuff.ItemGate.Always"] = "Not needed"
english["CustomBuff.ItemGate.Desc"] =
    "The icon shows only if you have at least one item from the list in this place. A click on Item uses that item."
english["CustomBuff.ItemGate.Disabled"] = "Add an item ID first."

-- Bar glow options
english["CustomBuff.BarGlow.WhenGlowing"] = "Detect when glowing"
english["CustomBuff.BarGlow.WhenNotGlowing"] = "Detect when not glowing"
english["CustomBuff.BarGlow.Disabled"] = "Disabled"
english["CustomBuff.BarGlow"] = "Bar glow"
english["CustomBuff.BarGlow.Desc"] =
    "Where WoW hides buffs (combat, Mythic+, PvP), the addon reads the spell glow on your action bars instead."

-- Ready check / level
english["CustomBuff.ReadyCheckOnly"] = "Only on ready check"
english["CustomBuff.Level"] = "Level"
english["CustomBuff.Level.Any"] = "Any level"
english["CustomBuff.Level.Max"] = "Max level only"
english["CustomBuff.Level.BelowMax"] = "Below max level"
english["CustomBuff.Content"] = "Content"

-- Click action
english["CustomBuff.Action.TrackedSpell"] = "Tracked spell"
english["CustomBuff.Action.Spell"] = "Spell"
english["CustomBuff.Action.Item"] = "Item"
english["CustomBuff.Action.Macro"] = "Macro"
english["CustomBuff.Action.OnClick"] = "Runs"
english["CustomBuff.Action.MacroHint"] = "e.g. /use item:12345\n/use 13"
english["CustomBuff.ItemIDs"] = "Item IDs"
english["CustomBuff.Action.MacroText"] = "Macro"
english["CustomBuff.Action.SpellHint"] = "This can differ from the tracked spell."
english["CustomBuff.Action.ItemHint"] = "A click uses the first item from the Items list that you have."

-- Save/Cancel/Delete
english["CustomBuff.Save"] = "Save"
english["CustomBuff.ValidateError"] = "Add one valid spell ID to save."

-- Share one custom buff
english["CustomBuff.Share.ExportTitle"] = "Export Custom Buff"
english["CustomBuff.Share.ExportDesc"] = "Copy the string below and give it to another player."
english["CustomBuff.Share.ImportTitle"] = "Import Custom Buff"
english["CustomBuff.Share.ImportDesc"] = "Paste a custom buff string below. The import adds a new entry."
english["CustomBuff.Share.Invalid"] = "This is not a custom buff string."
english["CustomBuff.Share.ImportDisabled"] = "Paste a valid custom buff string."
english["CustomBuff.Share.MacroWarning"] = "A click on this buff runs the macro above. Import it only from a source you trust."
english["CustomBuff.Share.Spells"] = "Spells:"
english["CustomBuff.Share.Runs"] = "Click runs:"
english["CustomBuff.Share.Items"] = "Items:"

-- Custom buff status
english["CustomBuff.NotFound"] = "Not found"
english["CustomBuff.NotFoundRetry"] = "Not found (try again)"
english["CustomBuff.Error"] = "Error:"

-- ============================================================================
-- OPTIONS: DISCORD
-- ============================================================================
english["Options.JoinDiscord"] = "Join Discord"
english["Options.JoinDiscord.Desc"] = "Feedback, requests and bug reports."

-- ============================================================================
-- OPTIONS: KO-FI
-- ============================================================================
english["Options.SupportKofi"] = "Support on Ko-fi"

-- ============================================================================
-- OPTIONS: CUSTOM ANCHOR FRAMES
-- ============================================================================
english["Options.CustomAnchorFrames.Desc"] =
    "Frames named here show in the anchor menus. Type a global frame name, for example MyAddon_PlayerFrame."
english["Options.CustomAnchorFrames.Empty"] = "No frames added."
english["Options.New"] = "New"
english["Options.ResetToDefaults"] = "Reset to Defaults"

-- ============================================================================
-- OPTIONS: MISC
-- ============================================================================
english["Options.Min"] = "min"

-- ============================================================================
-- COMPONENTS
-- ============================================================================
-- Content filter tooltip
english["Content.ClickToFilter"] = "Click to filter by %s difficulty"
english["Content.ClickToToggleVisibility"] = "Click to toggle visibility in %s"

-- Width and height link
english["DimensionLink.Link"] = "Link width and height"
english["DimensionLink.Unlink"] = "Unlink width and height"
english["DimensionLink.Desc"] = "When linked, changing one updates both."

-- Mover labels
-- Anchor dropdown: "%s %s" takes the owner (Blizzard, Cell, ...) and the role.
-- "%s (%s)" takes the role and the frame's own name, for a discovered unit frame.
english["Mover.AnchorFrameEntry"] = "%s %s"
english["Mover.UnitFrameEntry"] = "%s (%s)"
english["Mover.Role.Player"] = "Player Frame"
english["Mover.Role.Target"] = "Target Frame"
english["Mover.Role.Focus"] = "Focus Frame"
english["Mover.Role.Pet"] = "Pet Frame"
english["Mover.Role.Party"] = "Party Frames"
english["Mover.Role.Raid"] = "Raid Frames"
english["Mover.Role.Boss"] = "Boss Frame"
english["Mover.Frame.Minimap"] = "Minimap"
english["Mover.Frame.ObjectiveTracker"] = "Objective Tracker"
english["Mover.PickFrame"] = "Pick"
english["Mover.PickHint"] = "Point at a frame and click it. Right click or press Escape to cancel."
english["Mover.PickNone"] = "No frame under the cursor"
english["Mover.Frame.EssentialCooldowns"] = "Essential Cooldowns"
english["Mover.Frame.UtilityCooldowns"] = "Utility Cooldowns"
english["Mover.Frame.TrackedBuffIcons"] = "Tracked Buff Icons"
english["Mover.Frame.TrackedBuffBars"] = "Tracked Buff Bars"
english["Mover.AnchorHidden"] = "(hidden)"
english["Mover.AnchorNotFound"] = "(not found)"

-- Pet labels
english["Pet.Revive"] = "Revive Pet"
english["Pet.Felguard"] = "Felguard"
english["Pet.Imp"] = "Imp"
english["Pet.Voidwalker"] = "Voidwalker"
english["Pet.Felhunter"] = "Felhunter"
english["Pet.Sayaad"] = "Sayaad"
english["Pet.Succubus"] = "Succubus"
english["Pet.Incubus"] = "Incubus"
english["Pet.Ghoul"] = "Ghoul"
english["Pet.WaterElemental"] = "Water Elemental"
english["Pet.SpiritBeast"] = "Spirit Beast"

-- Appearance grid labels
english["Appearance.Width"] = "Width"
english["Appearance.Height"] = "Height"
english["Appearance.Zoom"] = "Zoom"
english["Appearance.Border"] = "Border"
english["Appearance.Spacing"] = "Spacing"
english["Appearance.Alpha"] = "Alpha"
english["Appearance.TextColor"] = "Text color"
english["Appearance.TextOpacity"] = "Text opacity"

-- Slider tooltip
english["Component.AdjustValue"] = "Adjust value"
english["Component.AdjustValue.Desc"] = "Click to type a value. Use the - and + buttons to step. Hold Shift for bigger steps."
english["Component.AdjustValue.ClickHint"] = "Click the number to input a specific value"

-- Dropdown menu search
english["Component.Dropdown.NoMatch"] = "No option matches."

-- Key field
english["Component.KeyField.Listening"] = "Press a key or button (Esc cancels)"

-- Disabled-control explanations
-- The title of the disabled reason of a control with no name.
english["Component.DisabledReason.Title"] = "Disabled"
english["DisabledReason.CombatOverride"] =
    '"In combat" is checked under Hide when, so nothing shows in combat. Uncheck it to use this.'
english["DisabledReason.PerSpecProfiles"] = 'Turn on "Enable per-specialization profiles" first.'
english["DisabledReason.LevelingOverride"] =
    '"Leveling" is checked under Hide when above, so nothing shows while leveling. Uncheck it to use this.'
english["DisabledReason.ExpiringInCombat"] =
    '"In combat" hiding is enabled, so everything is already hidden during combat.'
english["DisabledReason.KeybindingCombat"] = "Can't change keybindings in combat."
english["DisabledReason.ClickToCast"] = 'Turn on "Click to cast" first.'

-- Common words
english["Common.Add"] = "Add"
english["Common.OnHover"] = "On hover"
english["Common.Edit"] = "Edit"
english["Common.Export"] = "Export"
english["Common.Import"] = "Import"
english["Common.Search"] = "Search"
english["Common.Name"] = "Name"
english["Common.SpellID"] = "Spell ID"
english["Common.SpellIDs"] = "Spell IDs"
english["Common.Class"] = "Class"
english["Common.None"] = "None"
english["Common.On"] = "On"
english["Common.Off"] = "Off"
english["Common.WarnWhenLow"] = "Warn when low"
english["Common.Always"] = "Always"
english["Common.Never"] = "Never"
english["Common.ResetToDefault"] = "Reset to default"
english["Common.RestedAreas.Desc"] =
    'If "Resting" is on under "Hide when" (Visibility page), the warning does not show in rested areas.'
english["Common.HideInCombat"] = "Hide in combat"
english["Common.ShowTooltips"] = "Show tooltips"
english["Common.MainHand"] = "Main Hand"
english["Common.OffHand"] = "Off Hand"
english["Common.AlreadyFirst"] = "Already first."
english["Common.AlreadyLast"] = "Already last."

-- Direction labels
english["Direction.Left"] = "Left"
english["Direction.Center"] = "Center"
english["Direction.Right"] = "Right"
english["Direction.Up"] = "Up"
english["Direction.Down"] = "Down"
english["Direction.Top"] = "Top"
english["Direction.Bottom"] = "Bottom"
english["Direction.Label"] = "Direction"

-- Content visibility
english["Content.ShowIn"] = "Show in:"
-- A content type, then the difficulties that it shows in.
english["Content.WithDifficulties"] = "%s: %s"

-- Content toggle definitions
english["Content.OpenWorld"] = "Open World"
english["Content.Housing"] = "Housing"
english["Content.Scenarios"] = "Scenarios (Delves, Torghast, etc.)"
english["Content.Dungeons"] = "Dungeons (including M+)"
english["Content.AnyDungeon"] = "Dungeons"
english["Content.Dungeon"] = "Dungeon"
english["Content.Raids"] = "Raids"
english["Content.Raid"] = "Raid"
english["Content.DungeonsAndRaids"] = "Dungeons and raids"
english["Content.PvP"] = "PvP"

-- Scenario difficulty
english["Content.Delves"] = "Delves"
english["Content.Delve"] = "Delve"
english["Content.OtherScenarios"] = "Other Scenarios (Torghast, etc.)"

-- Dungeon difficulty
english["Content.NormalDungeons"] = "Normal Dungeons"
english["Content.HeroicDungeons"] = "Heroic Dungeons"
english["Content.MythicDungeons"] = "Mythic Dungeons"
english["Content.MythicPlus"] = "Mythic+ Keystones"
english["Content.TimewalkingDungeons"] = "Timewalking Dungeons"
english["Content.FollowerDungeons"] = "Follower Dungeons"

-- Raid difficulty
english["Content.LFR"] = "Looking for Raid"
english["Content.NormalRaids"] = "Normal Raids"
english["Content.HeroicRaids"] = "Heroic Raids"
english["Content.MythicRaids"] = "Mythic Raids"

-- PvP types
english["Content.Arena"] = "Arena"
english["Content.Battleground"] = "Battleground"
english["Content.Battlegrounds"] = "Battlegrounds"
