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
english["Category.PetNote"] = "(pet summon reminders)"
english["Category.CustomNote"] = "(track any buff/glow by spell ID)"
english["Category.LoadoutNote"] = "(remind me when my gear or talents don't match the content)"
english["Category.LoadoutTLXNote"] = "Talent Loadout Ex detected - its loadouts appear in the talent loadout picker."

-- Loadout reminders
english["Loadout.Add"] = "Add Loadout Reminder"
english["Loadout.Edit"] = "Edit Loadout Reminder"
english["Loadout.AddButton"] = "+ Add Loadout Reminder"
english["Loadout.Empty"] = "No loadout reminders yet. Add one below."
english["Loadout.Name"] = "Name"
english["Loadout.Expect"] = "EXPECT"
english["Loadout.Applies"] = "APPLIES TO"
english["Loadout.Content"] = "Content"
english["Loadout.Requirement"] = "Require"
english["Loadout.EquipmentSet"] = "Equipment set"
english["Loadout.TalentSpell"] = "Talent spell ID"
english["Loadout.NoSets"] = "No equipment sets found. Create one from the character sheet (Equipment Manager) first."
english["Loadout.NoSetSelected"] = "Select an equipment set first."
english["Loadout.NoLoadouts"] = "No saved talent loadouts for this spec."
english["Loadout.NoLoadoutSelected"] = "Select a talent loadout first."
english["Loadout.TLXTag"] = "|cff9d9d9d(Loadout Ex)|r"
english["Loadout.InvalidSpell"] = "That spell ID doesn't exist. Use a talent's spell ID."
english["Loadout.CombatBlocked"] = "Can't change gear or talents in combat."
english["Loadout.EquipFailed"] = "Could not equip the gear set. Make sure that you carry every item of the set."
english["Loadout.OpenTalentsFailed"] = "Could not open the talent window. Open it by hand to fix the reminder."
english["Loadout.Instances"] = "%d instances"
english["Loadout.LimitRaids"] = "Only specific raids"
english["Loadout.LimitDungeons"] = "Only specific dungeons"
english["Loadout.Scope.OpenWorld"] = "Open World"
english["Loadout.Scope.Raid"] = "Raid"
english["Loadout.Scope.Dungeon"] = "Dungeon"
english["Loadout.Scope.Delve"] = "Delve"
english["Loadout.Scope.Arena"] = "Arena"
english["Loadout.Scope.Battleground"] = "Battleground"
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
english["Overlay.NoSoulstone"] = "NO\nSS"
english["Overlay.NoSoulstoneInBags"] = "NO SS\nIN BAGS"
english["Overlay.UseScroll"] = "USE\nSCROLL"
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
english["Overlay.Ammo"] = "LOW\nAMMO"
english["Overlay.AmmoLabel"] = "AMMO"
english["Overlay.EquipAmmo"] = "EQUIP\nAMMO"
english["Overlay.DriveBy"] = "BUFF\nTARGET"
english["Overlay.NoTracking"] = "NO\nTRACK"
english["Overlay.SleepingBag"] = "SLEEP\nBAG"
english["Overlay.CampSit"] = "SIT"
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
english["Overlay.NoFearWard"] = "NO\nFEAR\nWARD"
english["Overlay.NoRune"] = "NO\nRUNE"
english["Overlay.DKWrongRune"] = "WRONG\nRUNE"
english["Overlay.DKWrongRuneOH"] = "WRONG\nOH\nRUNE"
english["Overlay.NoFlask"] = "NO\nFLASK"
english["Overlay.NoElixir"] = "NO\nELIXIR"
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
english["Label.PvP"] = "PvP"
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
english["Label.StaminaStr"] = "Stam/Str"
english["Label.StaminaAgi"] = "Stam/Agi"
english["Label.StaminaInt"] = "Stam/Int"
english["Label.HighPrimary"] = "Hi 1st"
english["Label.HighSecondary"] = "Hi 2nd"
english["Label.MidPrimary"] = "Mid 1st"
english["Label.LowPrimary"] = "Lo 1st"
english["Label.LowSecondary"] = "Lo 2nd"
english["Label.RevivePet"] = "Revive Pet"
english["Label.Felguard"] = "Felguard"
english["Label.Imp"] = "Imp"
english["Label.Voidwalker"] = "Voidwalker"
english["Label.Felhunter"] = "Felhunter"
english["Label.Sayaad"] = "Sayaad"
english["Label.Succubus"] = "Succubus"
english["Label.Incubus"] = "Incubus"
english["Label.Ghoul"] = "Ghoul"
english["Label.WaterElemental"] = "Water Elemental"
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
english["Buff.WaterElemental"] = "Water Elemental"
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
english["Buff.SkyborneAttunement"] = "Attuned / Charged (Skyborne)"
english["Buff.WarlockArmor"] = "Demon Skin/Armor"
english["Buff.DetectInvisibility"] = "Detect Invisibility"
english["Buff.Thorns"] = "Thorns"
english["Buff.OathOfLight"] = "Oath of Light"
english["Buff.FearWard"] = "Fear Ward"
-- Consumable
english["Buff.AugmentRune"] = "Augment Rune"
english["Buff.Flask"] = "Flask"
english["Buff.Elixir"] = "Elixir"
english["Buff.DelveFood"] = "Delve Food"
english["Buff.Food"] = "Food"
english["Buff.MageFood"] = "Mage Food"
english["Buff.Healthstone"] = "Healthstone"
english["Buff.ManaGem"] = "Mana Gem"
english["Buff.SoulstoneItem"] = "Soulstone (in bags)"
english["Buff.Scroll"] = "Scrolls"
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
english["Group.Flask"] = "Flask"
english["Group.Food"] = "Food"
english["Group.DelveFood"] = "Delve Food"
english["Group.Healthstone"] = "Healthstone"
english["Group.AugmentRune"] = "Augment Rune"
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
    "Out of combat, shows when your target is a friendly player outside your group who lacks one of your buffs. Click to cast the best rank for them."
english["Tooltip.SleepingBag.Desc"] = "Shows only below max level. Hidden in combat, in cities and in inns. Warns before Well-Rested ends. While you rest in the bag, the icon counts down to the next stack of Well-Rested. At 3 stacks, it counts down to the next refresh."
english["Tooltip.Scroll.Desc"] = "Shows when your bags hold a scroll that your class uses, and you lack its buff. A class buff that replaces the scroll, such as Arcane Intellect, hides it."
english["Tooltip.InstanceEntryReminder"] = "Instance Entry Reminder"
english["Tooltip.InstanceEntryReminder.Desc"] =
    "Briefly shown when entering a dungeon as a reminder to drop a Soulwell. Dismissed after casting or after 30 seconds."
english["Tooltip.MageFood"] = "Healers Only"
english["Tooltip.MageFood.Desc"] = "Only shown while you're playing a healer"
english["Tooltip.TankOnly"] = "Tank Check"
english["Tooltip.RighteousFuryTank.Desc"] =
    "Shows only while you tank (Tank role or Main Tank). To always show it, set Show to Always in its settings."
english["Tooltip.TankHint"] = "(tank)"
english["Tooltip.TankTarget"] = "Tank Target"
english["Tooltip.ThornsTank.Desc"] =
    "In a group, checks your tanks (Tank role or Main Tank) and a click casts Thorns on them. Solo or with no tank, it checks you."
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

-- ============================================================================
-- PROFILES
-- ============================================================================
english["Profile.SwitchQueued"] = "Profile switch queued until combat ends."
english["Profile.Switched"] = "Switched to profile '%s'."

-- ============================================================================
-- MOVERS
-- ============================================================================
english["Mover.SetPosition"] = "Set Position"
english["Mover.AnchorFrame"] = "Anchor Frame"
english["Mover.AnchorPoint"] = "Anchor Point"
english["Mover.NoneScreenCenter"] = "None (Screen Center)"
english["Mover.Apply"] = "Apply"
english["Mover.BuffAnchor"] = "Buff Anchor"
english["Mover.DragTooltip"] = "Drag to reposition\nClick to toggle coordinate editor"
english["Mover.MainEmpty"] = "Main (empty)"
english["Mover.MainAll"] = "Main (all)"
english["Mover.Detached"] = "Detached"

-- ============================================================================
-- DISPLAY
-- ============================================================================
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
english["Display.LoginSnooze"] =
    "Right-click a reminder icon to snooze it or to open its settings. Type |cFFFFD100/br snooze|r to snooze all reminders, or to end all snoozes."
english["Display.LoginCasterName"] =
    "External Buffs can now show who cast each buff. Turn it on in |cFFFFD100/br|r > Categories > External Buffs."
english["Display.LoginSmartMode"] =
    "Smart tracking is now the default. It shows the buffs you can cast on allies in range. To change it, open |cFFFFD100/br|r > Visibility > Tracking."

-- ============================================================================
-- OPTIONS: NAVIGATION LABELS
-- ============================================================================
english["Tab.DisplayBehavior"] = "Display/Behavior"

-- Sidebar groups
english["Sidebar.AddonSettings"] = "Addon Settings"
english["Sidebar.Buffs"] = "Buffs"
english["Sidebar.Appearance"] = "Appearance"
english["Sidebar.Display"] = "Display"
english["Sidebar.Alerts"] = "Alerts"
-- Externals (present-based display)
english["Externals.Title"] = "External Buffs"
english["CombatBuffs.Title"] = "Combat Buffs"
english["CombatBuffs.Note"] =
    "These buffs show only in combat. Use the row for a buff that you want to see in a fight, or for one that you must not keep in a fight."
english["CombatBuffs.NoneTracked"] = "Track at least one buff on the Buffs > Combat Buffs page first."
english["Externals.NoneTracked"] = "Track at least one buff on the Buffs > External Buffs page first."
english["Externals.Sound"] = "Sound alert"
english["Externals.Sound.Tooltip"] =
    "Every buff you track plays this sound when it lands on you. Select None for silence.|nTo give one buff its own sound, click the link at the end of its row.|nA change during a boss fight applies when the fight ends."
english["Externals.Sound.Hint"] = "Each buff can override this from its row."
english["Externals.Sound.Link"] = "Sound"
english["Externals.Sound.Silent"] = "Silent"
english["Externals.Sound.Change"] = "Click to change it."
english["Externals.Sound.Plays"] = "The game plays %s when this buff lands on you."
english["Externals.Sound.Silenced"] = "This buff plays no sound."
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
english["Tracker.AppearanceNote"] =
    "Changes made in combat apply as soon as you leave it. Unlock the frames to drag the row."
english["Tracker.ShowSwipe"] = "Show duration swipe"
english["Tracker.ShowSwipe.Desc"] =
    "Draw a dark sweep over the icon. The sweep uncovers the icon as the buff runs out."
english["Tracker.ShowTooltips"] = "Show tooltips"
english["Tracker.ShowTooltips.Desc"] =
    "Show the game's buff tooltip when the mouse is on an icon. The icons never take clicks, only mouse movement."
english["Tracker.CasterName"] = "Caster name"
english["Tracker.CasterName.Desc"] =
    "Show who cast the buff next to the icon, in class color."
english["Externals.Sound.Claimed"] = "%s already plays a sound for this spell ID."
-- Aura trackers: the player's own entries
english["Tracker.Custom"] = "Your Buffs"
english["Tracker.Custom.SpellID"] = "Spell ID"
english["Tracker.Custom.Name"] = "Name"
english["Tracker.Custom.Add"] = "Add"
english["Tracker.Custom.Edit"] = "Edit"
english["Tracker.Custom.Delete"] = "Delete this buff"
english["Tracker.Custom.Empty"] = "No buffs of your own yet."
english["Tracker.Custom.SpellIDs"] = "Spell IDs"
english["Tracker.Custom.RemoveID"] = "Remove this spell ID"
english["Tracker.Custom.Hint"] =
    "Use the aura ID from the buff tooltip, not the ability ID. Commas group several IDs into one icon."
english["Tracker.Custom.Unknown"] = "Unknown ID %d"
english["Tracker.Custom.AlreadyIn"] = "already in %s"
english["Tracker.Custom.RowTooltip"] = "Spell IDs: %s"
english["Tracker.Custom.Grab"] = "my buffs"
english["Tracker.Custom.GrabTitle"] = "Buffs on you now"
english["Tracker.Custom.Grab.Tooltip"] =
    "Pick from the buffs on you now that no entry covers. The one you pick fills the field."
english["Tracker.Custom.GrabEmpty"] =
    "No new buffs on you. The game hides your buffs in combat, in boss fights and in keystone runs."
english["Tracker.Custom.GrabMore"] = "and %d more"

-- Page titles
english["Page.General"] = "General"
english["Page.Defaults"] = "Defaults"
english["Page.Visibility"] = "Visibility"
english["Page.ChatRequests"] = "Chat Requests"
english["Page.Layout"] = "Layout"
english["Page.Categories"] = "Categories"
english["Page.Profiles"] = "Profiles"
english["Page.Reminders"] = "Reminders"
english["Page.CustomAnchors"] = "Custom Anchors"

-- Per-category page section headers
english["Section.Tracking"] = "Tracking"
english["Section.TrackingOverrides"] = "Tracking Overrides"
english["Section.TrackingOverrides.Desc"] =
    "Narrow the tracking mode for one situation. Default keeps the mode above. If two apply, the strictest wins."
english["DisabledReason.PvPDisabled"] = "This category is hidden in PvP entirely (see the Visibility page)."

-- ============================================================================
-- OPTIONS: SOUND ALERTS
-- ============================================================================
english["Options.Sound.Preview"] = "Preview"
english["Options.Preview"] = "Preview"

-- ============================================================================
-- OPTIONS: GLOBAL DEFAULTS
-- ============================================================================
english["Options.GlobalDefaults.Note"] = "(All categories inherit these unless overridden with a custom appearance)"
english["Options.Default"] = "Default"
english["Options.Text"] = "Text"
english["Options.AppliesEverywhere"] = "Applies to every category. A category cannot override it."
english["Options.Font"] = "Font"
english["Options.TextOutline"] = "Outline"
english["Options.TextOutline.None"] = "None"
english["Options.TextOutline.Outline"] = "Outline"
english["Options.TextOutline.Thick"] = "Thick Outline"
english["Options.TextOutline.Monochrome"] = "Monochrome"
english["Options.TextOutline.OutlineMono"] = "Outline + Monochrome"
english["Options.TextOutline.ThickMono"] = "Thick + Monochrome"
english["Options.SlugOutline"] = "Smooth outline"
english["Options.SlugOutline.Desc"] =
    "Draws the outline with the client's Slug text renderer. The edges are smoother, but the outline can look slightly thicker."
english["Options.SlugOutline.Disabled"] = 'Only applies to the "Outline" and "Thick Outline" styles.'

-- ============================================================================
-- OPTIONS: GLOW SETTINGS
-- ============================================================================
english["Options.GlowReminderIcons.Title"] = "Glow Reminder Icons"
english["Options.GlowReminderIcons.CpuWarning"] =
    "Glow animates every frame, so it costs CPU for as long as an icon is up. Off by default."
english["Options.GlowKind.Expiring"] = "Expiring"
english["Options.GlowKind.Missing"] = "Missing"
english["Options.ExpiringGlow"] = "Expiring glow"
english["Options.ExpiringGlow.Desc"] = "Glow icons whose buff is still active but running out soon."
english["Options.MissingGlow"] = "Missing glow"
english["Options.MissingGlow.Desc"] = "Glow icons whose buff is completely missing."
english["Options.GlowSettings.Expiring"] = "Glow Settings - Expiring"
english["Options.GlowSettings.Missing"] = "Glow Settings - Missing"
english["Options.Glow.Enabled"] = "Enabled"
english["Options.GlowMissingPets"] = "Glow missing pets"
english["Options.Expiration"] = "Expiration"
english["Options.Glow"] = "Glow"
english["Options.UseCustomColor"] = "Use Custom Color"
english["Options.UseCustomColor.Desc"] =
    "When enabled, the proc glow is desaturated and recolored.\nThis looks less vibrant than the default proc glow."
english["Options.ExpirationReminder"] = "Expiration Reminder"
english["Options.ExpirationWarning"] = "Warn when under"
english["Options.ExpirationWarning.Note"] = "Short buffs warn earlier, in proportion to their duration. Hover for examples."
english["Options.ExpirationWarning.Desc"] =
    "Long buffs warn at this time. Short buffs warn at a share of their duration (see Advanced). Buffs of 5 min or less show only when missing. Custom buffs keep their own time."
english["Options.ExpirationAdvanced"] = "Advanced"
english["Options.ExpirationShare"] = "Share of duration"
english["Options.ExpirationShare.Note"] = "Warns when about %d%% of the buff is left, but never more than %s before it ends."
english["Options.ExpirationShare.Example"] = "%s buff: %s."
english["Options.ExpirationShare.Formula"] = "Warning time = min(%d%% x duration, %s), rounded down to whole minutes"
english["Options.ExpirationShare.Off"] = "Expiration warnings are off."
english["Options.ExpirationPreview.Header"] = "Warning time by buff duration:"
english["Options.ExpirationPreview.Line"] = "%s: %s"
english["Options.ExpirationPreview.OrMore"] = "%s or more"
english["Options.Override.Expiration.Desc"] =
    "Set a warning time for this category. While off, the time from the Defaults page applies."
english["Options.CountdownStyle"] = "Last Minute"
english["Options.CountdownStyle.Desc"] =
    "What an expiring buff shows in its last minute.\n\nShow <1m: <1m until the buff ends.\nCount seconds: 59s, 58s, and so on."
english["Options.CountdownStyle.Minutes"] = "Show <1m"
english["Options.CountdownStyle.Seconds"] = "Count seconds"
english["Options.RoundMinutesUp"] = "Round minutes up"
english["Options.RoundMinutesUp.Desc"] =
    "On: 4:30 left shows 5m, like the Blizzard buff frame. Off: it shows 4m, the full minutes left."
english["Options.PreKeyThreshold"] = "Pre-Key Threshold"
english["Options.PreKeyThreshold.Desc"] =
    "Use a longer expiration threshold when inside a Mythic dungeon (M0) before a keystone is inserted.\nHelps ensure your buffs are fresh before the key goes in."

-- Glow params
english["Options.Glow.Type"] = "Type:"
english["Options.Glow.Size"] = "Size:"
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
english["Options.HidePvPMatchStart"] = "Hide when PvP match starts"
english["Options.HidePvPMatchStart.Title"] = "Hide When PvP Match Starts"
english["Options.HidePvPMatchStart.Desc"] =
    "Hide this category once a PvP match begins (after prep phase ends).\n\nMost buffs that the game hides from addons in PvP do not show, whatever this setting."
english["Options.ReadyCheckOnly"] = "Show only on ready check"
english["Options.ReadyCheckOnly.Desc"] = "Only show this category's buffs for 15 seconds after a ready check starts"
english["Options.Visibility"] = "Visibility"

-- ============================================================================
-- OPTIONS: HEALTHSTONE
-- ============================================================================
english["Options.Healthstone.LowStock"] = "Warn when low"
english["Options.Healthstone.LowStock.Desc"] =
    "Show a soft warning when your healthstone has few charges left. A missing healthstone always shows. This setting does not change that."
english["Options.Healthstone.Threshold"] = "Warn at charges"
english["Options.Healthstone.Threshold.Desc"] =
    "Show the low-stock warning when your healthstone has this many charges or fewer.\n\n|cffffcc001:|r Warn on the last charge.\n|cffffcc002:|r Warn on the last two charges."
english["Options.Repair.Threshold"] = "Warn below"
english["Options.Repair.Threshold.Desc"] =
    "Show the repair reminder when any equipped item's durability drops below this percentage."
english["Options.RepairHideInCombat"] = "Hide in combat"
english["Options.RepairHideInCombat.Desc"] =
    "Hide the repair reminder in combat. You cannot repair during a fight."
english["Options.Reagent.Note"] = "Warn below this many. 0 turns it off."
english["Options.Reagent.Off"] = "Off"
english["Options.Reagent.Reset"] = "Reset to Default"
english["Options.Reagent.RestedOnly"] = "Only in rested areas"
english["Options.Reagent.RestedOnly.Desc"] =
    "Warn only in inns and cities, where vendors sell reagents.\n\nIf |cffffcc00Hide while resting|r is on, the warning does not show in them."
english["Options.Reagent.DropWarning"] = "Show for %d seconds when a count drops"
english["Options.Reagent.DropWarning.Desc"] =
    "Outside inns and cities, the warning shows for %d seconds when a reagent drops below its count. In combat, it shows when combat ends."
english["DisabledReason.ReagentDropWarning"] = "Turn on Only in rested areas. Without it, the warning always shows."
english["Options.Camp.LightFire"] = "Remind to place a campfire"
english["Options.Camp.LightFire.Desc"] =
    "With no campfire near you, the reminder shows CAMP when you carry a Campfire Kit that you can use and at least one camp feature. Click to place the best kit, then click the ground."
english["Options.Ammo.Threshold"] = "Hunters (stacks)"
english["Options.Ammo.Threshold.Desc"] =
    "A hunter is warned below this many stacks (200 each) of equipped ammo."
english["Options.Ammo.Shots"] = "Others (shots)"
english["Options.Ammo.Shots.Desc"] = "Warriors and rogues pull with a bow or gun. They are warned below this many shots."

-- ============================================================================
-- OPTIONS: SOULSTONE
-- ============================================================================
english["Options.Soulstone.HideCooldown"] = "Hide when on cooldown (warlock)"
english["Options.Soulstone.HideCooldown.Desc"] =
    "When enabled, warlocks won't see the soulstone reminder while the spell is on cooldown. Only applies to warlocks."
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
english["Options.FreeConsumables"] = "Free Consumables"
english["Options.FreeConsumables.Note"] = "(healthstones, permanent augment runes)"
english["Options.FreeConsumables.Override"] = "Override content filters"
english["Options.FreeConsumables.Follows"] = "Follows the Show in filters above."
english["Options.FreeConsumables.Override.Desc"] =
    "When checked, free consumables use their own content type visibility settings below.\n\nWhen unchecked, they follow the same content filters as other consumables."

-- ============================================================================
-- OPTIONS: ICONS
-- ============================================================================
english["Options.Icons"] = "Icons"
english["Options.IconStyle"] = "Icon style"
english["Options.IconStyle.Desc"] =
    "Modern: a flat square border. The other option: the game's rounded action-button frame. Not used on externals or consumable item buttons."
english["Options.IconStyle.Modern"] = "Modern"
english["Options.IconStyle.Blizzard"] = "Blizzard"
english["Options.IconStyle.Forever"] = "Forever"
english["DisabledReason.IconStyleFrame"] = 'This icon style has its own frame. For a border, set Icon style to "%s" (Defaults page).'
english["DisabledReason.IconStyleMasque"] = "Masque styles the icons. Disable the BuffReminders group in Masque to use this."
english["DisabledReason.IconStyleNoArt"] = "This game client lacks the button art. Icons stay Modern."
english["Options.ShowTextToggle"] = "Show"
english["Options.MainText.Desc"] =
    "Show the main text on the icons: a count like 17/20, or a label like NO PET. The Defaults page sets its position. The expiring countdown always stays visible."
english["Options.ShowMissingCountOnly"] = "Show missing count only"
english["Options.ShowMissingCountOnly.Desc"] =
    'Show only the number of missing buffs (e.g., "1") instead of the full count (e.g., "19/20")'

-- ============================================================================
-- OPTIONS: TEXT POSITIONS
-- ============================================================================
english["Options.TextPositions.Offset"] = "Offset"
english["Options.TextPositions.OffsetX.Short"] = "X"
english["Options.TextPositions.OffsetY.Short"] = "Y"
english["Options.TextPositions.Size"] = "Size"
english["Options.TextPositions.MainText"] = "Main text"
english["Options.TextPositions.MainText.Note"] =
    "Position of the big text: counts, countdowns and labels."
english["Options.TextPositions.StackCount"] = "Stack count"
english["Options.TextPositions.StatLabel"] = "Stat label"
english["Options.TextPositions.Badge"] = "Badge (H / F / C)"
english["Options.TextSizes.Note"] =
    "Auto keeps the text at the base size. Set a value to size that text on its own, as a percentage of the icon."
english["Options.TextPositions.Vertical.Above"] = "Above"
english["Options.TextPositions.Vertical.InsideTop"] = "Top"
english["Options.TextPositions.Vertical.InsideMiddle"] = "Center"
english["Options.TextPositions.Vertical.InsideBottom"] = "Bottom"
english["Options.TextPositions.Vertical.Below"] = "Below"
english["Options.TextPositions.Align.Left"] = "Left"
english["Options.TextPositions.Align.Center"] = "Center"
english["Options.TextPositions.Align.Right"] = "Right"

-- ============================================================================
-- OPTIONS: CLICK TO CAST
-- ============================================================================
english["Options.Interaction"] = "Interaction"
english["Options.TextOverlays"] = "Text & overlays"
english["Options.BuffReminderText"] = '"BUFF!" text'
english["Options.ItemFilters"] = "Items"
english["Options.Direction.Default"] = "Default"
english["Options.Direction.Desc"] =
    "The direction in which the icons of this frame grow. Default follows the direction on the Defaults page."
english["Options.IconsPerRow"] = "Icons per row"
english["Options.IconsPerRow.Desc"] =
    "Maximum icons per row (or column when growing vertically) before wrapping to a new line. Set to Off for a single line."
english["Options.IconsPerRow.SplitDesc"] =
    "Maximum icons per row (or column when growing vertically) before wrapping. Default follows the Defaults page; Off keeps a single line."
english["Options.WrapDirection"] = "Wrap direction"
english["Options.WrapDirection.Desc"] = "The direction in which wrapped rows or columns stack."
english["Options.WrapDirection.SplitDesc"] =
    "The direction in which wrapped rows or columns stack. Default follows the Defaults page."
english["Options.ClickToCast"] = "Click to cast"
english["Options.ClickToCast.DescFull"] =
    "Make buff icons clickable to cast the corresponding spell (out of combat only). Only works for spells your character can cast."
english["Options.HoverHighlight"] = "Hover highlight"
english["Options.ClickToCast.Custom.Desc"] =
    "Make the icons of this category clickable for the right-click menu and the hover highlight. A custom buff with its own click action stays clickable while this is off."
english["Options.HoverHighlight.Desc"] = "Show a subtle highlight when hovering over clickable buff icons."
english["Options.RightClickMenu"] = "Right-click: snooze and settings menu"
english["Options.RightClickMenu.Desc"] =
    "Right-click a reminder icon that takes clicks to open a menu. The menu snoozes the reminder, its category, or all reminders, ends all snoozes, and opens the settings of the reminder. The menu works out of combat only. If this option is off, right-click does the same as left-click."
english["Options.SubIconReveal"] = "Show alternatives"
english["Options.SubIconReveal.Desc"] =
    "Some reminders show small icons for the alternatives. Examples: the other consumables in your bags, other blessings, other tracking, camp features, and the group or single version of a raid buff. With \"On hover\", the icons show while the cursor is on the reminder icon. Click an icon to use that alternative. A click needs \"Click to cast\" on in the category of the reminder (Categories tab). If \"Click to cast\" is off, the consumable icons show your items but do not take clicks, and the other alternatives do not show."
english["Options.SubIconReveal.Hover"] = "On hover"
english["Options.SubIconReveal.Always"] = "Always"
english["Options.Snooze.Note"] =
    "A snooze lasts until the next loading screen, or until you leave the city or inn where it started. Type |cFFFFD100/br snooze|r to snooze all reminders, and again to show them."
english["Options.RequestBuffInChat"] = "Request missing buffs in chat"
english["Options.RequestBuffInChat.Tooltip"] = "Click a missing buff your class can't cast to ask your group for it."
english["ChatRequests.PageNote"] = "Click a missing buff your class can't cast to ask for it in chat."
english["Options.ChatRequest.Wait"] = "Wait 5 s between requests"
english["Options.ChatRequest.Wait.Desc"] = "Stops double clicks from spamming chat."
english["Options.ChatRequest.Cooldown.Hint"] = "Requests not showing in chat? Turn this off."
english["Options.ChatRequest.ResetAll"] = "Reset all"
english["ChatRequests.Messages"] = "Messages"
english["ChatRequests.Restore"] = "Restore: %s"
english["DisabledReason.ChatRequestsOff"] = "Off while requests are off."
english["DisabledReason.NoCustomMessages"] = "No custom messages."
-- Chat request messages
-- EU/US translators: leave untranslated so chat messages stay in English.
-- Asian translators: translate these so chat messages match your locale.
english["ChatRequest.intellect"] = "Arcane Intellect buff pls"
english["ChatRequest.attackPower"] = "Battle Shout buff pls"
english["ChatRequest.bronze"] = "Blessing of the Bronze buff pls"
english["ChatRequest.versatility"] = "Mark of the Wild buff pls"
english["ChatRequest.stamina"] = "Power Word: Fortitude buff pls"
english["ChatRequest.shadowProtection"] = "Shadow Protection buff pls"
english["ChatRequest.skyfury"] = "Skyfury buff pls"
english["ChatRequest.atrophicNumbingPoison"] = "Atrophic/Numbing Poison pls"
english["ChatRequest.devotionAura"] = "Devotion Aura pls"
english["ChatRequest.soulstone"] = "Soulstone pls"
english["ChatRequest.healthstone"] = "Healthstones pls"
english["ChatRequest.mageFood"] = "Mage food pls"
english["ChatRequest.thorns"] = "Thorns pls"
english["ChatRequest.paladinBlessing"] = "%s pls"

-- ============================================================================
-- OPTIONS: PET
-- ============================================================================
english["Options.PetSpecIcon"] = "Show hunter pet spec icon on hover"
english["Options.PetSpecIcon.Title"] = "Pet spec icon on hover"
english["Options.PetSpecIcon.Desc"] =
    "Swap the pet icon to its specialization ability (Cunning, Ferocity, Tenacity) when hovering."
english["Options.ShowDescriptionTooltips"] = "Show tooltips"
english["Options.ShowDescriptionTooltips.Desc"] =
    "When the mouse is on a reminder icon, show the tooltip of the spell or item that a click uses. If the click asks the group for a buff, the tooltip shows the buff and which class provides it. There are no tooltips in combat."
english["Options.TooltipModifier"] = "Tooltip key"
english["Options.TooltipModifier.Desc"] =
    "If you select a key, buff and item tooltips show only while you hold that key. You can point at an icon first and push the key after. Turn on the tooltips in the Interaction section of the Defaults page."
english["Options.TooltipModifier.None"] = "None"
english["Options.TooltipModifier.Shift"] = "Shift"
english["Options.TooltipModifier.Ctrl"] = "Ctrl"
english["Options.TooltipModifier.Alt"] = "Alt"
english["Menu.Snooze"] = "Snooze %s"
english["Menu.SnoozeAll"] = "Snooze all reminders"
english["Menu.UnsnoozeAll"] = "Unsnooze all reminders"
english["Menu.AllReminders"] = "All reminders"
english["Menu.Settings"] = "Settings..."
english["Options.PetPassiveCombat"] = "Pet passive only in combat"
english["Options.PetPassiveCombat.Desc"] =
    "Only show the passive pet reminder while in combat. When disabled, the reminder is always shown."
english["Options.FelDomination"] = "Use Fel Domination before summoning"
english["Options.FelDomination.Title"] = "Fel Domination"
english["Options.FelDomination.Desc"] =
    "Automatically cast Fel Domination before summoning a demon via click-to-cast. If Fel Domination is on cooldown, the summon proceeds normally. Requires the Fel Domination talent."

-- ============================================================================
-- OPTIONS: PET DISPLAY
-- ============================================================================
english["Options.PetDisplay"] = "Pet display"
english["Options.PetDisplay.IconOnlyDesc"] = "Shows the pet to summon"
english["Options.PetDisplay.SubIconsDesc"] =
    "The other pets show as small icons next to the main icon. \"Show alternatives\" on the Defaults page sets when they show."
english["Options.PetDisplay.ExpandedDesc"] = "Each pet summon spell as its own icon"
english["Options.PetDisplay.Mode.Desc"] = "How missing pet reminders are displayed."
english["Options.PetLabels"] = "Pet labels"
english["Options.PetLabels.Classes"] = "Labels for"
english["Options.PetLabels.Classes.Desc"] = "Pet labels show only on the pets of the ticked classes."

-- ============================================================================
-- OPTIONS: CONSUMABLE DISPLAY
-- ============================================================================
english["Options.ItemTextSize"] = "Item text size"
english["Options.ItemTextSize.Title"] = "Item text size"
english["Options.ItemTextSize.Desc"] =
    "Font size for stack counts, stat labels and badges. Each of the three can override it below."
english["Options.ConsumableBadgeOnSubIcons"] = "Show quality badge on alternatives"
english["Options.ConsumableBadgeOnSubIcons.Title"] = "Quality badge on alternatives"
english["Options.ConsumableBadgeOnSubIcons.Desc"] =
    'Show the food quality letter (e.g. "H" for Hearty, "F" for Fleeting) on each alternative icon, not only on the main icon.'
english["Options.ItemDisplay"] = "Item display"
english["Options.DisplayMode.IconOnly"] = "Icon only"
english["Options.ItemDisplay.IconOnlyDesc"] = "Shows the item with the highest count"
english["Options.DisplayMode.SubIcons"] = "Alternative icons"
english["Options.ItemDisplay.SubIconsDesc"] =
    "The other items show as small icons next to the main icon. \"Show alternatives\" on the Defaults page sets when they show."
english["Options.DisplayMode.Expanded"] = "Expanded"
english["Options.ItemDisplay.ExpandedDesc"] = "Each item variant as a full-sized icon"
english["Options.ItemDisplay.Mode.Desc"] =
    "How consumable items with multiple variants (e.g. different flask types) are displayed."
english["Options.SubIconSide"] = "Alternatives side"
english["Options.SubIconSide.Desc"] = "Select the side of the reminder icon where the alternative icons show."
english["Options.SubIconSide.Bottom"] = "Bottom"
english["Options.SubIconSide.Top"] = "Top"
english["Options.SubIconSide.Left"] = "Left"
english["Options.SubIconSide.Right"] = "Right"
english["Options.ShowWithoutItems"] = "Show when not in bags"
english["Options.ShowWithoutItems.Title"] = "Show consumables without items"
english["Options.ShowWithoutItems.Desc"] =
    "Show consumable reminders for items you do not carry."
english["Options.ShowWithoutItemsReadyCheckOnly"] = "Only on ready check"
english["Options.ShowWithoutItemsReadyCheckOnly.Title"] = "Show missing items only on ready check"
english["Options.ShowWithoutItemsReadyCheckOnly.Desc"] =
    "Show consumables you do not carry only during a ready check."
english["Options.DelveFoodOnly"] = "Only delve food in delves"
english["Options.DelveFoodOnly.Desc"] = "When inside a delve, hide all consumable reminders except delve food."
english["Options.HideLegacyConsumables"] = "Hide legacy consumables"
english["Options.HideLegacyConsumables.Title"] = "Hide legacy consumables"
english["Options.HideLegacyConsumables.Desc"] =
    "Hide food, flasks and runes from past expansions. Keep them for Timewalking or old raids."
english["Options.PreferReusableRunes"] = "Prefer reusable augment runes"
english["Options.PreferReusableRunes.Title"] = "Prefer reusable augment runes"
english["Options.PreferReusableRunes.Desc"] =
    "If you have a reusable augment rune, show only that one. If you have none, show the other runes."
english["Options.PlaceAtPlayer"] = "Drop feasts and cauldrons at your feet"
english["Options.PlaceAtPlayer.Desc"] =
    "Click a feast or cauldron icon to place it at your position. If this is off, you must select a point on the ground."

-- ============================================================================
-- OPTIONS: DK RUNEFORGE PREFERENCES
-- ============================================================================
english["Options.RuneMainHand"] = "Main Hand"
english["Options.RuneOffHand"] = "Off Hand"
english["Options.RuneTwoHanded"] = "Two-Handed"
english["Options.RuneDualWield"] = "Dual Wield"

-- ============================================================================
-- OPTIONS: ROGUE POISON PREFERENCES
-- ============================================================================
english["Options.RoguePoisonNote"] =
    "Choose which poisons to apply and their priority order (top = highest). Disabled poisons are never cast and do not trigger reminders."
english["Options.PoisonLethal"] = "Lethal"
english["Options.PoisonNonLethal"] = "Non-Lethal"
english["Options.PoisonMainHand"] = "Main Hand"
english["Options.PoisonOffHand"] = "Off Hand"
english["Options.PoisonMoveUp"] = "Move up in priority"
english["Options.PoisonMoveDown"] = "Move down in priority"
english["Options.PoisonReset"] = "Reset to Default"

-- ============================================================================
-- OPTIONS: BUFF SETTINGS GEAR ICONS
-- ============================================================================
english["Options.BronzeHideInCombat"] = "Hide in combat"
english["Options.BronzeHideInCombat.Desc"] =
    "Hide the Blessing of the Bronze reminder in combat."
english["Options.DruidIgnoreTravelForm"] = "Ignore while traveling"
english["Options.DruidIgnoreTravelForm.Desc"] =
    "Hide the wrong-form reminder in Travel Form, Mount Form or while mounted."
english["Options.DelveFoodTimer"] = "Auto-hide after 30 seconds"
english["Options.DelveFoodTimer.Desc"] =
    "The delve food reminder hides 30 seconds after you enter a delve."

-- ============================================================================
-- OPTIONS: WHAT'S NEW
-- ============================================================================
english["WhatsNew.Tag"] = "NEW"

-- ============================================================================
-- OPTIONS: LAYOUT
-- ============================================================================
english["Options.Layout"] = "Layout"
english["Options.SplitFrame"] = "Split into separate frame"
english["Options.SplitFrame.Desc"] = "Display this category's buffs in a separate, independently movable frame"

english["Options.DisplayOrder"] = "Stacking Order"

-- Layout page
english["Layout.DetachedIcons"] = "Detached Icons"
english["Layout.NoDetached"] =
    'No detached icons. Detach a buff from its settings panel on the Reminders page ("Own frame").'
english["Layout.FrameNotFound"] =
    "This frame doesn't currently exist in-game.\nIt will appear in anchor dropdowns once its addon creates it."

-- Buff panel
english["BuffPanel.SettingsLink"] = "Settings"
english["BuffRow.SettingsLink.Tooltip"] = "Sound alert, show mode, and detach options for this buff."
english["BuffRow.Extras"] = "Extras"
english["BuffRow.Option.Poisons"] = "Poisons"
english["FoodMacro.Name"] = "Food Macro"
english["FoodMacro.Note"] = "A click on the food icon runs these lines around the food use."
english["FoodMacro.Before"] = "Before eating"
english["FoodMacro.After"] = "After eating"
english["FoodMacro.Preview"] = "Macro that a click runs"
english["FoodMacro.FoodLine"] = "/use <your food>"
english["BuffRow.Option.Runeforge"] = "Runeforge"
english["BuffRow.Option.Reagents"] = "Reagents"
-- Row state glyphs
english["BuffRow.Glyph.Sound"] = "Sound alert"
english["BuffRow.Glyph.Detached"] = "Detached icon"
english["BuffRow.Glyph.Detached.Desc"] =
    "This icon is placed freely on screen. Manage it in the buff's Settings or on the Layout page."
english["Options.SearchReminders"] = "Search reminders"
english["Options.SearchReminders.Desc"] = "Find a reminder by its name, a spell name, or a class name."
-- %d is the number of matching reminders
english["Options.SearchCount"] = "%d found"
english["Options.SearchEmpty"] = "No reminder matches this search."
-- %s is the option name
english["BuffPanel.EditOption"] = "Edit %s"
english["BuffPanel.TrackedItems"] = "Tracked items"
english["BuffPanel.TrackedItems.Ignored"] = "Tracked items (%d ignored)"
english["ConsumableItems.Search"] = "Search"
english["ConsumableItems.Note"] = "The addon never suggests, uses or counts an unchecked item."
english["ConsumableItems.NoMatch"] = "No item matches the search."
english["BuffPanel.Show"] = "Show"
english["BuffPanel.MageFoodContent"] = "Where"
english["BuffPanel.MageFoodContent.All"] = "All instances"
english["BuffPanel.MageFoodContent.Dungeon"] = "Dungeons only"
english["BuffPanel.MageFoodContent.Raid"] = "Raids only"
english["BuffPanel.ShamanImbue.Hint"] =
    "Select the imbue that a click casts in each talent group. In an empty row, a click casts the first known imbue."
english["BuffPanel.WarlockStone.Hint"] = "Select the stone of each talent group. In an empty row, either stone counts."
english["BuffPanel.TalentGroup.Primary"] = "Primary"
english["BuffPanel.TalentGroup.Secondary"] = "Secondary"
english["BuffPanel.DriveBy.AllowPvP"] = "Allow PvP-flagged targets"
english["BuffPanel.DriveBy.AllowPvP.Desc"] =
    "Buffing a PvP-flagged player flags you too. When off, flagged players are ignored unless you are flagged."
english["BuffPanel.DriveBy.Greeting"] = "Greeting"
english["BuffPanel.DriveBy.Greeting.Desc"] =
    "Whisper or emote at the player after your buff lands, once per player per session. Not in combat.\n\n{name} = player name, {spell} = buff."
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
english["BuffPanel.WarlockDemon.Warn.Desc"] = "Show a Wrong Demon reminder if the active demon is not one of the demons that you allow for this content."
english["BuffPanel.WarlockDemon.Hint"] = "Select the demons to allow in each content. An empty row allows all demons."
english["BuffPanel.SacrificeDemon.Hint"] =
    "Select the demon to sacrifice in each talent group. If another demon is out, the click summons it first. An empty row uses your preferred demon."
english["BuffPanel.WarlockDemon.World"] = "World"
english["BuffPanel.WarlockDemon.Dungeon"] = "Dungeon"
english["BuffPanel.WarlockDemon.Dungeon.Desc"] = "Also covers scenarios and Delves."
english["BuffPanel.WarlockDemon.Raid"] = "Raid"
english["BuffPanel.WarlockDemon.PvP"] = "PvP"
english["BuffPanel.WarlockDemon.Felguard"] = "Demonology always summons Felguard if talented."
english["BuffPanel.WarriorStance.Hint"] =
    "Select the stances to allow in each talent group. An empty row shows no reminder."
english["BuffPanel.DruidForm.Hint"] = "Select the forms to allow in each talent group. An empty row shows no reminder."
english["BuffPanel.DruidForm.Caster"] = "Caster (no form)"
english["BuffPanel.PaladinBlessing.Hint"] =
    "Main blessing per class. If another paladin gives it, you give the backup."
english["BuffPanel.Blessing.Give"] = "Give"
english["BuffPanel.Blessing.IfTaken"] = "If taken"
english["BuffPanel.Blessing.InGive"] = "in Give"
english["BuffPanel.Blessing.InBackup"] = "in If taken"
english["BuffPanel.Blessing.NotLearnedShort"] = "not learned"
english["BuffPanel.Blessing.Clear"] = "Clear"
english["BuffPanel.Blessing.MainTip"] = "You give this to each %s."
english["BuffPanel.Blessing.BackupTip"] = "Used if another paladin gives %s."
english["BuffPanel.Blessing.NotLearned"] = "Not learned. You give %s instead."
english["BuffPanel.Blessing.NotLearnedNone"] = "Not learned. Skipped."
english["BuffPanel.Blessing.None"] = "No blessing"
english["BuffPanel.Blessing.None.Desc"] = "This class gets no reminder."
english["BuffPanel.Blessing.AddBackup"] = "Add a backup"
english["BuffPanel.Blessing.ClickToChange"] = "Click to change."
english["BuffPanel.Blessing.ResetRow"] = "Reset to default"
english["BuffPanel.Blessing.SelfOnlyNote"] = "Only the Paladin row applies."
english["DisabledReason.BlessSelfOnly"] = 'Off while "Only bless myself" is on.'
english["DisabledReason.BlessingDefaults"] = "All classes use their defaults."
english["BuffPanel.BlessSelfOnly"] = "Only bless myself"
english["BuffPanel.BlessSelfOnly.Desc"] =
    "Check and bless only yourself."
english["BuffPanel.Tracking.Hint"] =
    "Select the tracking that the reminder can offer. It offers the last one you cast. Only one tracking can be active, and any active tracking hides the reminder."
english["BuffPanel.Tracking.Profession"] = "Profession"
english["BuffPanel.Tracking.Racial"] = "Racial"
english["BuffPanel.Tracking.Class"] = "Class"
english["BuffPanel.GroupCast"] = "Auto group version (uses a reagent)"
english["BuffPanel.GroupCast.Desc"] =
    "If enough members in range lack the buff or need a renewal, and you have the reagent, a left click casts the group version. In a raid, it goes to the group with the most of these members. Otherwise it casts the single-target version. Hover the icon to pick the other version for one cast."
english["BuffPanel.GroupCast.Blessing.Desc"] =
    "If enough members of one class lack the same blessing, a click casts the Greater version (needs Symbol of Kings). Only when you give that blessing to the whole class."
english["BuffPanel.GroupCastMin"] = "Group version at"
english["BuffPanel.GroupCastMin.Suffix"] = " members"
english["BuffPanel.GroupCastMin.Desc"] =
    "How many members of one group must lack the buff or need a renewal before a click casts the group version. For a Greater Blessing, how many members of one class must lack it. One value for all buffs."
english["DisabledReason.GroupCast"] = 'Turn on "Auto group version" first.'
english["BuffPanel.PaladinAura.Hint"] =
    "Main aura per content. If another paladin gives it, you run the backup. An empty row accepts any aura. A resistance aura always counts while it runs."
english["BuffPanel.PaladinAura.Run"] = "Run"
english["BuffPanel.PaladinAura.InRun"] = "in Run"
english["BuffPanel.PaladinAura.MainTip"] = "You run this aura in %s content."
english["BuffPanel.PaladinAura.NotLearned"] = "Not learned. You run %s instead."
english["BuffPanel.PaladinAura.None"] = "No aura"
english["BuffPanel.PaladinAura.None.Desc"] = "Any aura counts."
english["DisabledReason.AuraDefaults"] = "All content rows use their defaults."
english["BuffPanel.ThornsRequest"] = "Tanks can ask for Thorns"
english["BuffPanel.ThornsRequest.Desc"] =
    "If you tank and a druid (level 6+) is in your group, shows when you lack Thorns. A click asks for it in chat. Needs \"Request missing buffs in chat\" on (Chat Requests page)."
english["BuffPanel.BattleShoutWithoutRage"] = "Without rage"
english["BuffPanel.BattleShoutWithoutRage.Hide"] = "Hide"
english["BuffPanel.BattleShoutWithoutRage.Combat"] = "Show in combat"
english["BuffPanel.BattleShoutWithoutRage.Show"] = "Show"
english["BuffPanel.BattleShoutWithoutRage.Desc"] =
    "What the reminder does while you lack the rage to cast Battle Shout. In combat, a missing shout is worth the warning, and the icon does not flash as your rage changes."
english["BuffPanel.BattleShoutSeconds"] = "Warn at seconds left"
english["BuffPanel.BattleShoutSeconds.Desc"] =
    "The reminder shows when your Battle Shout has this many seconds left. It also shows in combat, even with \"Hide expiring buffs in combat\" on."
english["BuffPanel.SleepingBagMinutes"] = "Warn at minutes left"
english["BuffPanel.SleepingBagMinutes.Inherited"] = "Inherited"
english["BuffPanel.SleepingBagMinutes.Desc"] =
    "The reminder shows when your Well-Rested has this many minutes left. At Inherited, the expiration warning of the category applies."
english["BuffPanel.RighteousFuryShow"] = "Show"
english["BuffPanel.RighteousFuryShow.Tank"] = "When tanking"
english["BuffPanel.RighteousFuryShow.Always"] = "Always"
english["BuffPanel.RighteousFuryShow.Desc"] =
    "When tanking: only with the Tank role or a Main Tank mark. Always: solo and in any group."
english["BuffPanel.MageArmor.Mage"] = "Mage Armor"
english["BuffPanel.MageArmor.Ice"] = "Frost/Ice Armor"
english["BuffPanel.MageArmor.Hint"] =
    "Select the armor to cast in each content. Any armor satisfies the reminder."
english["BuffPanel.Sound"] = "Sound"
english["BuffPanel.Sound.None"] = "None"
english["BuffPanel.Detached"] = "Own frame (detached)"
english["BuffPanel.Detached.Desc"] =
    "Pull this buff out of its category into its own independently positioned frame.\nPosition it from the Layout page or by unlocking frames."
english["BuffPanel.ShowSharedWithHealthstone"] = "Healthstones use this setting too."
english["BuffPanel.Show.ReadyCheck"] = "Only at ready checks"
english["BuffPanel.Show.ReadyCheck.Desc"] = "everyone sees it only during a ready check."
english["BuffPanel.Show.ReadyCheckSolo"] = "Ready checks, and when solo"
english["BuffPanel.Show.ReadyCheckSolo.Desc"] = "everyone sees it during a ready check, and a warlock also sees it while solo."
english["BuffPanel.Show.Caster"] = "Always for warlocks"
english["BuffPanel.Show.Caster.Desc"] = "warlocks see it everywhere, others during a ready check."
english["BuffPanel.Show.Always"] = "Always, for everyone"
english["BuffPanel.Show.Always.Desc"] = "everyone sees it everywhere."
english["DisabledReason.NotDetached"] = "This buff isn't detached - it sits inside its category frame."
english["Options.DisplayOrder.Note"] =
    "Order inside the combined frame, top to bottom. Split categories are not listed."

-- Detached Icons
english["DetachedIcons.Reattach"] = "Return to category"
english["DetachedIcons.ResetPos"] = "Reset position"

-- ============================================================================
-- OPTIONS: APPEARANCE
-- ============================================================================
english["Options.Appearance"] = "Appearance"
english["Options.Override"] = "Override"
english["Options.Override.Inherited"] = "Inherited from Defaults"
english["Options.Override.Overriding"] = "Overriding defaults"
english["Options.Override.Appearance.Desc"] =
    "Override the global appearance defaults for this category.\nWhile off, the controls below show the inherited values from the Defaults page."
english["Options.Override.Interaction.Desc"] =
    "Override the global interaction settings for this category.\nWhile off, the controls below show the inherited values from the Defaults page."
english["Options.Override.Glow.Desc"] =
    "Override the global glow settings for this category.\nWhile off, the controls below show the inherited values from the Defaults page."
english["Options.Override.Tracker.Desc"] =
    "Override the global appearance defaults for these icons.\nWhile off, the icon controls below show the inherited values from the Defaults page. Direction, text and tooltips are always separate."
english["Options.Override.OpenDefaults"] = "Open"
english["Options.Customize"] = "Customize"
english["Options.ResetPosition"] = "Reset Position"
english["Options.MasqueNote"] = "Zoom and Border settings are managed by Masque"

-- ============================================================================
-- OPTIONS: SETTINGS TAB
-- ============================================================================
english["Options.ShowLoginMessages"] = "Show login messages"
english["Options.ShowMinimapButton"] = "Show minimap button"
english["Options.Language"] = "Language"
english["Options.Language.Auto"] = "Auto (game client)"
english["Options.Language.Desc"] = "The language of the addon text. Auto uses the language of the game client. "
    .. "Untranslated text shows in English."
-- Each language names itself, so a reader finds their own language in any locale.
-- Do not translate this.
english["Language.enUS"] = "English"

-- Hide when section
english["Options.HideWhen"] = "Hide when"
english["Options.HideWhen.Alone"] = "Alone"
english["Options.HideWhen.Alone.Title"] = "Hide while alone"
english["Options.HideWhen.Alone.Desc"] = "Hide all buff reminders while not in a party or raid group"
english["Options.HideWhen.Resting"] = "Resting"
english["Options.HideWhen.Resting.Title"] = "Hide while resting"
english["Options.HideWhen.Resting.Desc"] = "Hide buff reminders while in inns or capital cities"
english["Options.HideWhen.Combat"] = "In combat"
english["Options.HideWhen.Expiring"] = "Expiring in combat"
english["Options.HideWhen.Expiring.Title"] = "Hide expiring buffs in combat"
english["Options.HideWhen.Expiring.Desc"] =
    "During combat, hide buffs that are expiring soon and only show completely missing ones"
english["Options.HideWhen.Expiring.Desc.Forever"] =
    "During combat, hide buffs that are expiring soon and only show completely missing ones.\n\nBattle Shout still warns before it ends, timed from your own cast."
english["Options.HideWhen.Vehicle"] = "In vehicle"
english["Options.HideWhen.Vehicle.Title"] = "Hide in vehicle"
english["Options.HideWhen.Vehicle.Desc"] =
    "Hide all buff reminders while in a quest vehicle. When disabled, raid and presence buffs still show"
english["Options.HideWhen.Mounted"] = "Mounted"
english["Options.HideWhen.Mounted.Title"] = "Hide while mounted"
english["Options.HideWhen.Mounted.Desc"] =
    "Hide all buff reminders while mounted. Overrides the per-category pet mount hiding setting"
english["Options.HideWhen.Taxi"] = "On flight path"
english["Options.HideWhen.Taxi.Title"] = "Hide on flight path"
english["Options.HideWhen.Taxi.Desc"] = "Hide all buff reminders while flying on a flight path"
english["Options.HideWhen.Legacy"] = "In legacy instances"
english["Options.HideWhen.Legacy.Title"] = "Hide in legacy instances"
english["Options.HideWhen.Legacy.Desc"] =
    "Hide all buff reminders in trivially old instances (where legacy loot is enabled)"
english["Options.HideWhen.Leveling"] = "Leveling"
english["Options.HideWhen.Leveling.Title"] = "Hide while leveling"
english["Options.HideWhen.Leveling.Desc"] = "Hide all buff reminders when below max level"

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
english["Options.BuffTracking.Mode"] = "Buff tracking mode"
english["Options.BuffTracking.Mode.Desc"] =
    "Controls which raid and presence buffs are shown, and whether they track the full group or only you."
english["Options.BuffTracking.Override.Default"] = "Default (use mode above)"
english["Options.BuffTracking.Override.OutsideInstances"] = "Outside dungeons & raids"
english["Options.BuffTracking.Override.OutsideInstances.Desc"] =
    "Tracking mode to use in the open world. The mode selected above is still used inside dungeons, raids, scenarios, and PvP."
english["Options.BuffTracking.Override.Combat"] = "In combat"
english["Options.BuffTracking.Override.Combat.Desc"] =
    "Tracking mode for combat. Default keeps the mode above.\n\nIn combat, the addon can only track buffs that the game does not hide from addons."
english["Options.BuffTracking.Override.Leveling"] = "While leveling"
english["Options.BuffTracking.Override.Leveling.Desc"] =
    "Tracking mode to use below max level. Once you reach max level, the mode selected above is used."

-- ============================================================================
-- OPTIONS: PROFILES TAB
-- ============================================================================
english["Options.ActiveProfile"] = "Active Profile"
english["Options.ActiveProfile.Desc"] =
    "Switch between saved configurations. Each character can use a different profile."
english["Options.SelectProfile"] = "Select a profile"
english["Options.Profile"] = "Profile"
english["Options.CopyFrom"] = "Copy From"
english["Options.Delete"] = "Delete"
english["Options.PerSpecProfiles"] = "Per-Specialization Profiles"
english["Options.PerSpecProfiles.Desc"] = "Automatically switch profiles when you change specialization."
english["Options.PerSpecProfiles.Enable"] = "Enable per-specialization profiles"

-- ============================================================================
-- OPTIONS: IMPORT/EXPORT
-- ============================================================================
english["Options.ExportSettings"] = "Export Settings"
english["Options.ExportSettings.Desc"] = "Copy the string below to share your settings with others."
english["Options.ImportSettings"] = "Import Settings"
english["Options.ImportSettings.DescPlain"] = "Paste a settings string below."
english["Options.ImportSettings.Overwrite"] = "This will overwrite the active profile."
english["Options.Export"] = "Export"
english["Options.Import"] = "Import"
english["Options.ImportSuccess"] = "Settings imported successfully!"
english["Options.FailedExport"] = "Failed to export"
english["Options.UnknownError"] = "Unknown error"

-- ============================================================================
-- OPTIONS: DIALOGS
-- ============================================================================
english["Dialog.Cancel"] = "Cancel"
english["Dialog.DeleteCustomBuff"] = 'Delete custom buff "%s"?'
english["Dialog.DeleteProfile"] = 'Delete profile "%s"? You cannot undo this.'
english["Dialog.DeleteLoadout"] = 'Delete loadout reminder "%s"?'
english["Dialog.ResetProfile"] =
    "Reset the active profile to defaults?\n\nThis will erase all customizations\nin the current profile and reload the UI."
english["Dialog.Reset"] = "Reset"
english["Dialog.ReloadPrompt"] = "Settings imported successfully!\nReload UI to apply changes?"
english["Dialog.Reload"] = "Reload"
english["Dialog.ReloadLanguage"] = "The new language applies after a UI reload.\nReload now?"
english["Dialog.NewProfilePrompt"] = "Enter a name for the new profile:"
english["Dialog.Create"] = "Create"
english["Dialog.DiscordPrompt"] = "Join the BuffReminders Discord!\nCopy the URL below (Ctrl+C):"
english["Dialog.KofiPrompt"] = "Thank you for supporting BuffReminders!\nCopy the URL below (Ctrl+C):"
english["Dialog.Close"] = "Close"

-- ============================================================================
-- OPTIONS: TEST / LOCK
-- ============================================================================
english["Options.LockUnlock"] = "Lock / Unlock"
english["Options.LockUnlock.Desc"] = "Unlock to show anchor handles for repositioning buff frames."
english["Options.TestAppearance"] = "Test icon's appearance"
english["Options.TestAppearance.Desc"] =
    "Shows your selected buffs with fake values so you can preview their appearance."
english["Options.Test"] = "Test"
english["Options.StopTest"] = "Stop Test"
english["Options.AnchorHint"] = "Click an anchor to update its anchor point or coordinates"
english["Options.Lock"] = "Lock"
english["Options.Unlock"] = "Unlock"

-- ============================================================================
-- OPTIONS: CUSTOM BUFF DIALOG
-- ============================================================================
english["CustomBuff.Edit"] = "Edit Custom Buff"
english["CustomBuff.EditShort"] = "Edit"
english["CustomBuff.Add"] = "Add Custom Buff"
english["CustomBuff.AddButton"] = "+ Add Custom Buff"
english["CustomBuff.Empty"] = "No custom buffs yet. Add one below."
english["CustomBuff.RestrictedNote"] =
    "WoW blocks aura reads in combat, boss fights and Mythic+. Glow tracking still works."
english["CustomBuff.SpellIDs"] = "Spell IDs"
english["CustomBuff.AddSpellID"] = "+ Add Spell ID"
english["CustomBuff.AddItemID"] = "+ Add Item ID"
english["CustomBuff.PickFromAuras"] = "Pick from my buffs"

english["AuraPicker.Title"] = "Auras and Spell IDs"
english["AuraPicker.PickTitle"] = "Pick a Buff"
english["AuraPicker.Buffs"] = "Buffs"
english["AuraPicker.Debuffs"] = "Debuffs"
english["AuraPicker.SpellID"] = "Spell ID"
english["AuraPicker.Name"] = "Name"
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
english["AuraPicker.SelectedHint"] = "Press Ctrl+C. Click the row again or press Esc to deselect."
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
english["CustomBuff.NoSpellYet"] = "No spell yet - add an ID below"

-- Custom buff mode toggles
english["CustomBuff.WhenActive"] = "When active"
english["CustomBuff.WhenMissing"] = "When missing"
english["CustomBuff.OnlyIfSpellKnown"] = "Only if spell known"
english["CustomBuff.ShowWhen"] = "Show"
english["CustomBuff.Expiration.Disabled"] = "The expiration warning applies only to a buff you show when missing."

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
english["CustomBuff.Class"] = "Class"
english["CustomBuff.ItemCooldown"] = "Cooldown"
english["CustomBuff.ItemCooldown.Any"] = "Any"
english["CustomBuff.ItemCooldown.OffCooldown"] = "Off cooldown"
english["CustomBuff.ItemCooldown.OnCooldown"] = "On cooldown"
english["CustomBuff.ItemGate"] = "Needs item"
english["CustomBuff.ItemGate.Owned"] = "In bags or equipped"
english["CustomBuff.ItemGate.Equipped"] = "Equipped"
english["CustomBuff.ItemGate.Bags"] = "In bags"
english["CustomBuff.ItemGate.Always"] = "Not needed"
english["CustomBuff.ItemGate.Title"] = "Item check"
english["CustomBuff.ItemGate.Desc"] =
    "The icon shows only if you have at least one item from the list in this place. A click on Item uses that item."
english["CustomBuff.ItemGate.Disabled"] = "Add an item ID first."

-- Bar glow options
english["CustomBuff.BarGlow.WhenGlowing"] = "Detect when glowing"
english["CustomBuff.BarGlow.WhenNotGlowing"] = "Detect when not glowing"
english["CustomBuff.BarGlow.Disabled"] = "Disabled"
english["CustomBuff.BarGlow"] = "Bar glow"
english["CustomBuff.BarGlow.Title"] = "Action bar glow fallback"
english["CustomBuff.BarGlow.Desc"] =
    "Fallback detection using action bar spell glows during M+/PvP/combat when buff API is restricted. Disable if you only want buff presence tracking."

-- Ready check / level
english["CustomBuff.ReadyCheckOnly"] = "Only on ready check"
english["CustomBuff.Level"] = "Level"
english["CustomBuff.Level.Any"] = "Any level"
english["CustomBuff.Level.Max"] = "Max level only"
english["CustomBuff.Level.BelowMax"] = "Below max level"
english["CustomBuff.Content"] = "Content"

-- Click action
english["CustomBuff.Action.None"] = "None"
english["CustomBuff.Action.Spell"] = "Spell"
english["CustomBuff.Action.Item"] = "Item"
english["CustomBuff.Action.Macro"] = "Macro"
english["CustomBuff.Action.OnClick"] = "Runs"
english["CustomBuff.Action.Title"] = "Click action"
english["CustomBuff.Action.Desc"] =
    "What happens when you click this buff icon. Spell casts a spell, Item uses an item, Macro runs a macro command."
english["CustomBuff.Action.MacroHint"] = "e.g. /use item:12345\n/use 13"
english["CustomBuff.Action.SpellID"] = "Spell ID"
english["CustomBuff.ItemIDs"] = "Item IDs"
english["CustomBuff.Action.MacroText"] = "Macro"
english["CustomBuff.Action.SpellHint"] = "This can differ from the tracked spell. Track the buff, cast the ability."
english["CustomBuff.Action.ItemHint"] = "A click uses the first item from the Items list that you have."
english["CustomBuff.Action.NoneHint"] = "A click casts the tracked spell if you know it and click-to-cast is on."

-- Save/Cancel/Delete
english["CustomBuff.Save"] = "Save"
english["CustomBuff.ValidateError"] = "Add one valid spell ID to save."

-- Share one custom buff
english["CustomBuff.Share.Export"] = "Export"
english["CustomBuff.Share.ExportTitle"] = "Export Custom Buff"
english["CustomBuff.Share.ExportDesc"] = "Copy the string below and give it to another player."
english["CustomBuff.Share.Import"] = "Import"
english["CustomBuff.Share.ImportTitle"] = "Import Custom Buff"
english["CustomBuff.Share.ImportDesc"] = "Paste a custom buff string below. The import adds a new entry."
english["CustomBuff.Share.Invalid"] = "This is not a custom buff string."
english["CustomBuff.Share.ImportDisabled"] = "Paste a custom buff string first."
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
english["Options.JoinDiscord.Title"] = "Click for invite link"
english["Options.JoinDiscord.Desc"] = "Got feedback, feature requests, or bug reports?\nJoin the Discord!"

-- ============================================================================
-- OPTIONS: KO-FI
-- ============================================================================
english["Options.SupportKofi"] = "Support on Ko-fi"
english["Options.SupportKofi.Title"] = "Click for the link"
english["Options.SupportKofi.Desc"] = "Enjoying BuffReminders?\nConsider supporting development on Ko-fi!"

-- ============================================================================
-- OPTIONS: CUSTOM ANCHOR FRAMES
-- ============================================================================
english["Options.CustomAnchorFrames.Desc"] =
    "Add a global frame name (e.g. MyAddon_PlayerFrame) to the anchor dropdown. Missing frames are skipped."
english["Options.CustomAnchorFrames.PickNote"] =
    "The Pick button adds frames to this list."
english["Options.Add"] = "Add"
english["Options.New"] = "New"
english["Options.ResetToDefaults"] = "Reset to Defaults"

-- ============================================================================
-- OPTIONS: MISC
-- ============================================================================
english["Options.Off"] = "Off"
english["Options.Auto"] = "Auto"
english["Options.Min"] = "min"

-- ============================================================================
-- COMPONENTS (UI/Components.lua)
-- ============================================================================
-- Content filter tooltip
english["Content.ClickToFilter"] = "Click to filter by %s difficulty"
english["Content.ClickToToggleVisibility"] = "Click to toggle visibility in %s"

-- Width and height link
english["DimensionLink.Link"] = "Link width and height"
english["DimensionLink.Unlink"] = "Unlink width and height"
english["DimensionLink.Desc"] = "When linked, changing one updates both."

-- Mover labels
english["Mover.AnchorGrowth"] = "Anchor · Growth %s"
english["Mover.AnchorGrowthFrame"] = "Anchor · Growth %s · > %s"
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
english["Pet.SpiritBeast"] = "Spirit Beast"

-- Appearance grid labels
english["Appearance.Width"] = "Width"
english["Appearance.Height"] = "Height"
english["Appearance.Zoom"] = "Zoom"
english["Appearance.Border"] = "Border"
english["Appearance.Spacing"] = "Spacing"
english["Appearance.Alpha"] = "Alpha"
english["Appearance.CountSize"] = "Count size"
english["Appearance.MissingSize"] = "Missing label size"
english["Appearance.CaptionSize"] = "Caption size"
english["Appearance.CaptionSize.Desc"] = "Font size of the BUFF! text and the loadout names."

-- Slider tooltip
english["Component.AdjustValue"] = "Adjust value"
english["Component.AdjustValue.Desc"] = "Click to type or use mouse wheel"
english["Component.AdjustValue.ClickHint"] = "Click the number to input a specific value"

-- Disabled-control explanations
english["Component.DisabledReason.Title"] = "Why is this disabled?"
english["DisabledReason.OverrideSection"] = 'Turn on "Override" at the top of this section first.'
english["DisabledReason.CombatOverride"] =
    '"In combat" hiding is enabled above, so nothing shows in combat and this override would have no effect.\nUncheck it to use a combat tracking override.'
english["DisabledReason.LevelingOverride"] =
    '"Leveling" is checked under Hide when above, so nothing shows while leveling. Uncheck it to use this.'
english["DisabledReason.ExpiringInCombat"] =
    '"In combat" hiding is enabled, so everything is already hidden during combat.'
english["DisabledReason.HealthstoneThreshold"] = 'Enable "Warn when low" first.'
english["DisabledReason.ClickToCast"] = 'Turn on "Click to cast" first.'
english["DisabledReason.ShowWithoutItems"] = 'Turn on "Show when not in bags" first.'
english["DisabledReason.PetLabelsOff"] = 'Pick a position for "Pet labels" first.'
english["DisabledReason.OverrideRow"] = 'Tick "Override" on this row first.'
english["DisabledReason.RaidClickToCast"] =
    'Needs "Click to cast" on for raid buffs (Defaults page, or the Interaction override of the Raid tab).'

-- Direction labels
english["Direction.Left"] = "Left"
english["Direction.Center"] = "Center"
english["Direction.Right"] = "Right"
english["Direction.Up"] = "Up"
english["Direction.Down"] = "Down"
english["Direction.Label"] = "Direction"

-- Content visibility
english["Content.ShowIn"] = "Show in:"

-- Content toggle definitions
english["Content.OpenWorld"] = "Open World"
english["Content.Housing"] = "Housing"
english["Content.Scenarios"] = "Scenarios (Delves, Torghast, etc.)"
english["Content.Dungeons"] = "Dungeons (including M+)"
english["Content.AnyDungeon"] = "Dungeons"
english["Content.Raids"] = "Raids"
english["Content.PvP"] = "PvP (Arena & Battlegrounds)"

-- Scenario difficulty
english["Content.Delves"] = "Delves"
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
english["Content.Raids40"] = "40-Player Raids"
english["Content.Raids20"] = "20-Player Raids"

-- PvP types
english["Content.Arena"] = "Arena"
english["Content.Battlegrounds"] = "Battlegrounds"
