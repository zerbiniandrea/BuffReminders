local _, BR = ... -- luacheck: ignore 211
BR.translatedLocales.frFR = "Français"
if BR.locale ~= "frFR" then
    return
end

local L = BR.L -- luacheck: ignore 211

-- Missing entries fall back to English automatically.
-- ChatRequest.* stay in English on purpose (see docs/Localization.md).

-- ============================================================================
-- CATEGORY LABELS
-- ============================================================================
L["Category.Raid"] = "Raid"
L["Category.Presence"] = "Présence"
L["Category.Targeted"] = "Ciblé"
L["Category.Self"] = "Personnel"
L["Category.Pet"] = "Familier"
L["Category.Consumable"] = "Consommable"
L["Category.Utility"] = "Utilitaire"
L["Category.Custom"] = "Perso"
L["Category.Loadout"] = "Configuration"

-- Long form (used in Options section headers)
L["Category.RaidBuffs"] = "Buffs de raid"
L["Category.TargetedBuffs"] = "Buffs ciblés"
L["Category.Consumables"] = "Consommables"
L["Category.UtilityReminders"] = "Rappels utilitaires"
L["Category.PresenceBuffs"] = "Buffs de présence"
L["Category.SelfBuffs"] = "Buffs personnels"
L["Category.PetReminders"] = "Rappels de familier"
L["Category.CustomBuffs"] = "Buffs personnalisés"
L["Category.LoadoutReminders"] = "Rappels de configuration"

-- Category notes
L["Category.RaidNote"] = "(pour tout le groupe)"
L["Category.TargetedNote"] = "(buffs sur quelqu'un d'autre)"
L["Category.ConsumableNote"] = "(flacons, nourriture, runes, huiles)"
L["Category.UtilityNote"] = "(corvées et rappels hors buffs)"
L["Category.PresenceNote"] = "(au moins 1 personne en a besoin)"
L["Category.SelfNote"] = "(buffs uniquement sur vous)"
L["Category.PetNote"] = "(rappels d'invocation de familier)"
L["Category.CustomNote"] = "(suivre n'importe quel buff/surbrillance par ID de sort)"
L["Category.LoadoutNote"] = "(me prévenir quand mon équipement ou mes talents ne correspondent pas au contenu)"
L["Category.LoadoutTLXNote"] =
    "Talent Loadout Ex détecté - ses configurations apparaissent dans le sélecteur de configuration de talents."

-- Loadout reminders
L["Loadout.Add"] = "Ajouter un rappel de configuration"
L["Loadout.Edit"] = "Modifier le rappel de configuration"
L["Loadout.AddButton"] = "+ Ajouter un rappel de configuration"
L["Loadout.Empty"] = "Aucun rappel de configuration. Ajoutez-en un ci-dessous."
L["Loadout.Name"] = "Nom"
L["Loadout.Expect"] = "ATTENDU"
L["Loadout.Applies"] = "S'APPLIQUE À"
L["Loadout.Content"] = "Contenu"
L["Loadout.Requirement"] = "Exiger"
L["Loadout.EquipmentSet"] = "Ensemble d'équipement"
L["Loadout.TalentSpell"] = "ID de sort du talent"
L["Loadout.NoSets"] =
    "Aucun ensemble d'équipement trouvé. Créez-en d'abord un depuis la fiche du personnage (gestionnaire d'équipement)."
L["Loadout.NoSetSelected"] = "Sélectionnez d'abord un ensemble d'équipement."
L["Loadout.NoLoadouts"] = "Aucune configuration de talents enregistrée pour cette spécialisation."
L["Loadout.NoLoadoutSelected"] = "Sélectionnez d'abord une configuration de talents."
L["Loadout.TLXTag"] = "|cff9d9d9d(Loadout Ex)|r"
L["Loadout.InvalidSpell"] = "Cet ID de sort n'existe pas. Utilisez l'ID de sort d'un talent."
L["Loadout.CombatBlocked"] = "Impossible de changer d'équipement ou de talents en combat."
L["Loadout.EquipFailed"] =
    "Impossible d'équiper l'ensemble. Vérifiez que vous avez sur vous chaque objet de l'ensemble."
L["Loadout.OpenTalentsFailed"] =
    "Impossible d'ouvrir la fenêtre des talents. Ouvrez-la à la main pour corriger le rappel."
L["Loadout.Instances"] = "%d instances"
L["Loadout.LimitRaids"] = "Seulement certains raids"
L["Loadout.LimitDungeons"] = "Seulement certains donjons"
L["Loadout.Scope.OpenWorld"] = "Monde extérieur"
L["Loadout.Scope.Raid"] = "Raid"
L["Loadout.Scope.Dungeon"] = "Donjon"
L["Loadout.Scope.Delve"] = "Gouffre"
L["Loadout.Scope.Arena"] = "Arène"
L["Loadout.Scope.Battleground"] = "Champ de bataille"
-- Binding label: spec + class. French puts the class first: "Guerrier Protection".
L["Loadout.SpecClass"] = "%2$s %1$s"
L["Loadout.Require.Gear"] = "Ensemble d'équipement"
L["Loadout.Require.Talent"] = "Talent"
L["Loadout.Require.TalentOption"] = "Talent ou sort connu"
L["Loadout.Require.Loadout"] = "Configuration de talents"
-- On-icon "what's wrong" tags (newline wraps them to two lines on the icon)
L["Loadout.Tag.Gear"] = "MAUV.\nÉQUIP."
L["Loadout.Tag.Talent"] = "TALENT\nMANQ."
L["Loadout.Tag.Loadout"] = "MAUV.\nBUILD"

-- ============================================================================
-- BUFF OVERLAY TEXT
-- ============================================================================
-- These must be kept very short (2-4 chars per line) to fit on small icons.
L["Overlay.NoDrPoison"] = "SANS\nPOIS.\nDR"
L["Overlay.NoAura"] = "SANS\nAURA"
L["Overlay.Duplicate"] = "DOUBLE"
L["Overlay.NoStone"] = "SANS\nPIERRE"
L["Overlay.NoGem"] = "SANS\nGEMME"
L["Overlay.NoSoulstone"] = "SANS\nPA"
L["Overlay.NoSoulstoneInBags"] = "PAS DE\nPA EN SAC"
L["Overlay.UseScroll"] = "UTIL.\nPARCH."
L["Overlay.NoFaith"] = "SANS\nFOI"
L["Overlay.NoLight"] = "SANS\nLUMIÈRE"
L["Overlay.NoES"] = "SANS\nBT"
L["Overlay.NoSource"] = "SANS\nSOURCE"
L["Overlay.NoScales"] = "SANS\nÉCAIL."
L["Overlay.NoLink"] = "SANS\nLIEN"
L["Overlay.NoWeyrnstone"] = "SANS\nWEYRN"
L["Overlay.NoTimeless"] = "SANS\nINTEMP."
L["Overlay.NoAttune"] = "SANS\nHARMO."
L["Overlay.NoFamiliar"] = "SANS\nFAMIL."
L["Overlay.DropWell"] = "POSER\nPUITS"
L["Overlay.DropTable"] = "POSER\nTABLE"
L["Overlay.Repair"] = "RÉPAR.\nÉQUIP."
L["Overlay.RepairLabel"] = "RÉPAR."
L["Overlay.Reagents"] = "COMPO.\nBAS"
L["Overlay.ReagentLabel"] = "COMPO."
L["Overlay.Ammo"] = "MUNIT.\nBAS"
L["Overlay.AmmoLabel"] = "MUNIT."
L["Overlay.EquipAmmo"] = "ÉQUIP.\nMUNIT."
L["Overlay.DriveBy"] = "BUFF\nCIBLE"
L["Overlay.NoTracking"] = "SANS\nPIST."
L["Overlay.SleepingBag"] = "SAC DE\nCOUCH."
L["Overlay.CampSit"] = "ASSIS"
L["Overlay.CampKit"] = "CAMP"
L["Overlay.NoGrim"] = "SANS\nGRIM."
L["Overlay.NoSacrifice"] = "SANS\nSACR."
L["Overlay.BurningRush"] = "RUÉE"
L["Overlay.NoRite"] = "SANS\nRITE"
L["Overlay.ApplyPoison"] = "POSER\nPOISON"
L["Overlay.NoForm"] = "SANS\nFORME"
L["Overlay.NoEL"] = "SANS\nVT"
L["Overlay.NoFT"] = "SANS\nLF"
L["Overlay.NoTG"] = "SANS\nTG"
L["Overlay.NoWF"] = "SANS\nFV"
L["Overlay.NoSelfES"] = "SANS\nBT PERSO"
L["Overlay.NoShield"] = "SANS\nBOUCL."
L["Overlay.NoImbue"] = "SANS\nIMPRÉG."
L["Overlay.FindLeyline"] = "TROUV.\nLIGNE"
L["Overlay.NoPet"] = "SANS\nFAMIL."
L["Overlay.PassivePet"] = "FAMIL.\nPASSIF"
L["Overlay.WrongPet"] = "MAUV.\nFAMIL."
L["Overlay.FeedPet"] = "NOURR.\nFAMIL."
L["Overlay.WrongStance"] = "MAUV.\nPOST."
L["Overlay.WrongForm"] = "MAUV.\nFORME"
L["Overlay.WrongAura"] = "MAUV.\nAURA"
L["Overlay.NoAspect"] = "SANS\nASPECT"
L["Overlay.NoArmor"] = "SANS\nARMURE"
L["Overlay.NoRighteousFury"] = "SANS\nFUREUR"
L["Overlay.NoInnerFire"] = "SANS\nFEU\nINT."
L["Overlay.NoThorns"] = "SANS\nÉPINES"
L["Overlay.NoOath"] = "SANS\nSERM."
L["Overlay.NoFearWard"] = "SANS\nGARD.\nPEUR"
L["Overlay.NoRune"] = "SANS\nRUNE"
L["Overlay.DKWrongRune"] = "MAUV.\nRUNE"
L["Overlay.DKWrongRuneOH"] = "MAUV.\nRUNE\nMG"
L["Overlay.NoFlask"] = "SANS\nFLACON"
L["Overlay.NoFood"] = "SANS\nNOURR."
L["Overlay.NoMageFood"] = "NOURR.\nMAGE"
L["Overlay.NoWeaponBuff"] = "SANS\nBUFF\nARME"
L["Overlay.Buff"] = "BUFF !"
L["Overlay.MinutesFormat"] = "%dm"
L["Overlay.LessThanOneMinute"] = "<1m"
L["Overlay.SecondsFormat"] = "%ds"

-- ============================================================================
-- CONSUMABLE STAT LABELS (icon overlays, keep very short)
-- ============================================================================
L["Label.Crit"] = "Crit"
L["Label.Haste"] = "Hâte"
L["Label.Versatility"] = "Poly"
L["Label.Mastery"] = "Maît"
L["Label.Stamina"] = "End"
L["Label.Healing"] = "Soin"
L["Label.Random"] = "Aléa"
L["Label.Speed"] = "Vit"
L["Label.PvP"] = "JcJ"
L["Label.Feast"] = "Festin"
L["Label.HasteShort"] = "H"
L["Label.VersatilityShort"] = "P"
L["Label.MasteryShort"] = "M"
L["Label.CritVers"] = "Crit/P"
L["Label.MasteryCrit"] = "M/Crit"
L["Label.MasteryVers"] = "M/P"
L["Label.MasteryHaste"] = "M/H"
L["Label.HasteCrit"] = "H/Crit"
L["Label.HasteVers"] = "H/P"
L["Label.StaminaStr"] = "End/For"
L["Label.StaminaAgi"] = "End/Agi"
L["Label.StaminaInt"] = "End/Int"
L["Label.HighPrimary"] = "Pri +"
L["Label.HighSecondary"] = "Sec +"
L["Label.MidPrimary"] = "Pri ="
L["Label.LowPrimary"] = "Pri -"
L["Label.LowSecondary"] = "Sec -"
L["Label.RevivePet"] = "Ressusciter le familier"
L["Label.Felguard"] = "Gangregarde"
L["Label.Imp"] = "Diablotin"
L["Label.Voidwalker"] = "Marcheur du Vide"
L["Label.Felhunter"] = "Chasseur corrompu"
L["Label.Sayaad"] = "Sayaad"
L["Label.Succubus"] = "Succube"
L["Label.Ghoul"] = "Goule"
L["Label.WaterElemental"] = "Élémentaire d'eau"
-- Badge.* stay H / F / C (Hearty / Fleeting / Cauldron): French initials would clash.

-- ============================================================================
-- BUFF NAMES
-- ============================================================================
-- Raid
L["Buff.ArcaneIntellect"] = "Intelligence des Arcanes"
L["Buff.BattleShout"] = "Cri de guerre"
L["Buff.BlessingOfTheBronze"] = "Bénédiction du bronze"
L["Buff.MarkOfTheWild"] = "Marque du fauve"
L["Buff.PowerWordFortitude"] = "Mot de pouvoir : Robustesse"
L["Buff.Skyfury"] = "Furie-du-ciel"
L["Buff.DivineSpirit"] = "Esprit divin"
L["Buff.ShadowProtection"] = "Protection contre l'Ombre"
-- Presence
L["Buff.AtrophicNumbingPoison"] = "Poison atrophique/engourdissant"
L["Buff.DevotionAura"] = "Aura de dévotion"
L["Buff.Soulstone"] = "Pierre d'âme"
-- Targeted
L["Buff.BeaconOfFaith"] = "Guide de foi"
L["Buff.BeaconOfLight"] = "Guide de lumière"
L["Buff.BlisteringScales"] = "Écailles torrides"
L["Buff.EarthShield"] = "Bouclier de terre"
L["Buff.SourceOfMagic"] = "Source de magie"
L["Buff.SymbioticRelationship"] = "Relation symbiotique"
L["Buff.Timelessness"] = "Intemporalité"
L["Buff.Weyrnstone"] = "Pierre de weyrn"
-- Self
L["Buff.ArcaneFamiliar"] = "Familier arcanique"
L["Buff.Attunement"] = "Harmonisation"
L["Buff.CreateSoulwell"] = "Créer un puits des âmes"
L["Buff.RefreshmentTable"] = "Table de rafraîchissements"
L["Buff.RepairGear"] = "Réparer l'équipement"
L["Buff.LowReagents"] = "Composants bas"
L["Buff.LowAmmo"] = "Munitions basses"
L["Buff.DriveByBuffs"] = "Buffs au passage"
L["Buff.Tracking"] = "Pistage"
L["Buff.SleepingBag"] = "Sac de couchage douillet"
L["Buff.Camp"] = "Bonus de campement"
L["Buff.DruidForm"] = "Forme de druide"
L["Buff.DemonicSacrificeSoulLink"] = "Sacrifice démoniaque et Lien spirituel"
L["Buff.WarlockStone"] = "Pierre de sort / Pierre de feu"
L["Buff.Spellstone"] = "Pierre de sort"
L["Buff.Firestone"] = "Pierre de feu"
L["Buff.GrimoireOfSacrifice"] = "Grimoire de sacrifice"
L["Buff.BurningRush"] = "Ruée ardente"
L["Buff.RiteOfAdjuration"] = "Rite d'adjuration"
L["Buff.RiteOfSanctification"] = "Rite de sanctification"
L["Buff.RoguePoisons"] = "Poisons de voleur"
L["Buff.RuneforgeMH"] = "Forge runique (main droite)"
L["Buff.RuneforgeOH"] = "Forge runique (main gauche)"
L["Buff.Shadowform"] = "Forme d'Ombre"
L["Buff.EarthlivingWeapon"] = "Arme de viveterre"
L["Buff.FlametongueWeapon"] = "Arme Langue de feu"
L["Buff.TidecallersGuard"] = "Garde de mande-flots"
L["Buff.WindfuryWeapon"] = "Arme Furie-des-vents"
L["Buff.RockbiterWeapon"] = "Arme Croque-roc"
L["Buff.FrostbrandWeapon"] = "Arme de givre"
L["Buff.EarthShieldSelf"] = "Bouclier de terre (sur soi)"
L["Buff.WaterLightningShield"] = "Bouclier d'eau/de foudre"
L["Buff.ShieldNoTalent"] = "Bouclier (sans talent)"
-- Pet
L["Buff.PetPassive"] = "Familier passif"
L["Buff.HunterPet"] = "Familier de chasseur"
L["Buff.PetHappiness"] = "Humeur du familier"
L["Buff.UnholyGhoul"] = "Goule impie"
L["Buff.WarlockDemon"] = "Démon de démoniste"
L["Buff.WaterElemental"] = "Élémentaire d'eau"
L["Buff.WrongDemon"] = "Mauvais démon"
L["Buff.WarriorStance"] = "Posture de guerrier"
L["Buff.PaladinAura"] = "Aura de paladin"
L["Buff.PaladinBlessing"] = "Bénédiction de paladin"
L["Buff.HunterAspect"] = "Aspect de chasseur"
L["Buff.TrueshotAura"] = "Aura de précision"
L["Buff.MageArmor"] = "Armure de givre/de glace/du mage"
L["Buff.RighteousFury"] = "Fureur vertueuse"
L["Buff.InnerFire"] = "Feu intérieur"
L["Buff.LightningShield"] = "Bouclier de foudre"
L["Buff.ShamanImbue"] = "Imprégnation de chaman"
L["Buff.SkyborneAttunement"] = "Harmonisé / Chargé (Skyborne)"
L["Buff.WarlockArmor"] = "Peau de démon/Armure démoniaque"
L["Buff.Thorns"] = "Épines"
L["Buff.OathOfLight"] = "Serment de lumière"
L["Buff.FearWard"] = "Gardien de peur"
-- Consumable
L["Buff.AugmentRune"] = "Rune d'augmentation"
L["Buff.Flask"] = "Flacon"
L["Buff.DelveFood"] = "Nourriture de gouffre"
L["Buff.Food"] = "Nourriture"
L["Buff.MageFood"] = "Nourriture de mage"
L["Buff.Healthstone"] = "Pierre de soins"
L["Buff.ManaGem"] = "Gemme de mana"
L["Buff.SoulstoneItem"] = "Pierre d'âme (dans les sacs)"
L["Buff.Scroll"] = "Parchemins"
L["Buff.Weapon"] = "Arme"
L["Buff.WeaponOH"] = "Arme (MG)"

-- ============================================================================
-- BUFF GROUP DISPLAY NAMES
-- ============================================================================
L["Group.Beacons"] = "Guides"
L["Group.DKRunes"] = "Forges runiques"
L["Group.ShamanImbues"] = "Imprégnations de chaman"
L["Group.PaladinRites"] = "Rites de paladin"
L["Group.Pets"] = "Familiers"
L["Group.ShamanShields"] = "Boucliers de chaman"
L["Group.Flask"] = "Flacon"
L["Group.Food"] = "Nourriture"
L["Group.DelveFood"] = "Nourriture de gouffre"
L["Group.Healthstone"] = "Pierre de soins"
L["Group.AugmentRune"] = "Rune d'augmentation"
L["Group.WeaponBuff"] = "Buff d'arme"

-- ============================================================================
-- BUFF INFO TOOLTIPS
-- ============================================================================
L["Tooltip.MayShowExtraIcon"] = "Peut afficher une icône en plus"
L["Tooltip.MayShowExtraIcon.Desc"] =
    "Tant que vous ne l'avez pas lancé, vous pouvez voir ce rappel et celui de Bouclier d'eau/de foudre. Je ne peux pas savoir si vous voulez Bouclier de terre sur vous, ou Bouclier de terre sur un allié + Bouclier d'eau/de foudre sur vous."
L["Tooltip.PaladinDuplicate"] = "Contrôle des doublons"
L["Tooltip.PaladinAuraDuplicate.Desc"] =
    "Avertit quand un autre paladin vous donne déjà le même type d'aura. Si la ligne de contenu a une aura de secours, le rappel demande celle-ci."
L["Tooltip.DriveBy.Desc"] =
    "Hors combat, s'affiche quand votre cible est un joueur amical hors de votre groupe à qui il manque un de vos buffs. Cliquez pour lui lancer le meilleur rang."
L["Tooltip.SleepingBag.Desc"] =
    "S'affiche seulement sous le niveau maximum. Masqué en combat, dans les villes et dans les auberges. Avertit avant la fin de Bien reposé. Pendant que vous vous reposez dans le sac, l'icône décompte jusqu'au prochain cumul de Bien reposé. À 3 cumuls, elle décompte jusqu'au prochain rafraîchissement."
L["Tooltip.Scroll.Desc"] =
    "S'affiche quand vos sacs contiennent un parchemin que votre classe utilise et qu'il vous manque son buff. Un buff de classe qui remplace le parchemin, comme Intelligence des Arcanes, le masque."
L["Tooltip.InstanceEntryReminder"] = "Rappel à l'entrée d'instance"
L["Tooltip.InstanceEntryReminder.Desc"] =
    "S'affiche brièvement à l'entrée d'un donjon pour rappeler de poser un puits des âmes. Disparaît après le lancement ou après 30 secondes."
L["Tooltip.MageFood"] = "Soigneurs uniquement"
L["Tooltip.MageFood.Desc"] = "S'affiche seulement quand vous jouez un soigneur"
L["Tooltip.TankOnly"] = "Contrôle tank"
L["Tooltip.RighteousFuryTank.Desc"] =
    "S'affiche seulement quand vous tankez (rôle Tank ou Tank principal). Pour toujours l'afficher, réglez Afficher sur Toujours dans ses paramètres."
L["Tooltip.TankHint"] = "(tank)"
L["Tooltip.TankTarget"] = "Cible tank"
L["Tooltip.ThornsTank.Desc"] =
    "En groupe, vérifie vos tanks (rôle Tank ou Tank principal) et un clic leur lance Épines. Seul ou sans tank, il vérifie votre personnage."
L["Tooltip.DemonSetup"] = "Mise en place du démon"
L["Tooltip.DemonSetup.Desc"] =
    "Affiche l'étape suivante de la mise en place de votre démon. Avec Lien spirituel, liez votre démon. Avec Pacte démoniaque, sacrifiez un démon, invoquez-en un autre, puis liez-le."
L["BuffTooltip.ProvidedBy"] = "Fourni par %s"

-- ============================================================================
-- GLOW TYPE NAMES
-- ============================================================================
L["Glow.Pixel"] = "Pixel"
L["Glow.AutoCast"] = "Auto-lancement"
L["Glow.Border"] = "Bordure"
L["Glow.Proc"] = "Proc"

-- ============================================================================
-- CORE
-- ============================================================================
L["Core.Any"] = "Tous"

-- ============================================================================
-- PROFILES
-- ============================================================================
L["Profile.SwitchQueued"] = "Changement de profil en attente jusqu'à la fin du combat."
L["Profile.Switched"] = "Profil « %s » activé."

-- ============================================================================
-- MOVERS
-- ============================================================================
L["Mover.SetPosition"] = "Définir la position"
L["Mover.AnchorFrame"] = "Cadre d'ancrage"
L["Mover.AnchorPoint"] = "Point d'ancrage"
L["Mover.NoneScreenCenter"] = "Aucun (centre de l'écran)"
L["Mover.Apply"] = "Appliquer"
L["Mover.BuffAnchor"] = "Ancre des buffs"
L["Mover.DragTooltip"] = "Glisser pour déplacer\nCliquer pour ouvrir l'éditeur de coordonnées"
L["Mover.MainEmpty"] = "Principal (vide)"
L["Mover.MainAll"] = "Principal (tout)"
L["Mover.Detached"] = "Détaché"

-- ============================================================================
-- DISPLAY
-- ============================================================================
L["Display.FramesLocked"] = "Cadres verrouillés."
L["Display.FramesUnlocked"] = "Cadres déverrouillés."
L["Display.MinimapHidden"] = "Icône de la minicarte masquée."
L["Display.MinimapShown"] = "Icône de la minicarte affichée."
L["Display.Description"] = "Repérez les buffs manquants d'un coup d'œil."
L["Display.OpenOptions"] = "Ouvrir les options"
L["Display.SlashCommands"] =
    "Commandes : /br, /br lock, /br unlock, /br test, /br minimap, /br snooze, /br auras"
L["Display.MinimapLeftClick"] = "|cFFCFCFCFClic gauche|r : options"
L["Display.MinimapRightClick"] = "|cFFCFCFCFClic droit|r : mode test"
L["Display.SnoozeChat.Loading"] =
    "%s : en veille jusqu'au prochain écran de chargement. Tapez /br snooze pour réafficher tous les rappels."
L["Display.SnoozeChat.Rest"] =
    "%s : en veille jusqu'à ce que vous quittiez cette zone de repos. Tapez /br snooze pour réafficher tous les rappels."
L["Display.UnsnoozeChat"] = "Les rappels en veille sont de nouveau affichés."
L["Display.LoginFirstInstall"] =
    "Merci pour l'installation ! Tapez |cFFFFD100/br unlock|r pour déplacer l'affichage des buffs, ou utilisez le bouton en bas du panneau d'options |cFFFFD100/br|r."
L["Display.LoginSnooze"] =
    "Faites un clic droit sur une icône de rappel pour la mettre en veille ou ouvrir ses paramètres. Tapez |cFFFFD100/br snooze|r pour mettre tous les rappels en veille, ou pour mettre fin à toutes les veilles."
L["Display.LoginCasterName"] =
    "Les buffs externes peuvent maintenant afficher qui a lancé chaque buff. Activez-le dans |cFFFFD100/br|r > Catégories > Buffs externes."

-- ============================================================================
-- OPTIONS: NAVIGATION LABELS
-- ============================================================================
L["Tab.DisplayBehavior"] = "Affichage/Comportement"

-- Sidebar groups
L["Sidebar.AddonSettings"] = "Paramètres de l'addon"
L["Sidebar.Buffs"] = "Buffs"
L["Sidebar.Appearance"] = "Apparence"
L["Sidebar.Display"] = "Affichage"
L["Sidebar.Alerts"] = "Alertes"
-- Externals (present-based display)
L["Externals.Title"] = "Buffs externes"
L["Externals.NoneTracked"] = "Suivez d'abord au moins un buff sur la page Buffs > Buffs externes."
L["Externals.Sound"] = "Alerte sonore"
L["Externals.Sound.Tooltip"] =
    "Chaque buff suivi joue ce son quand il vous atteint. Choisissez Aucun pour le silence.|nPour donner à un buff son propre son, cliquez sur le lien en fin de ligne.|nUn changement pendant un combat de boss s'applique à la fin du combat."
L["Externals.Sound.Hint"] = "Chaque buff peut remplacer ce réglage depuis sa ligne."
L["Externals.Sound.Link"] = "Son"
L["Externals.Sound.Silent"] = "Muet"
L["Externals.Sound.Change"] = "Cliquez pour le changer."
L["Externals.Sound.Plays"] = "Le jeu joue %s quand ce buff vous atteint."
L["Externals.Sound.Silenced"] = "Ce buff ne joue aucun son."
L["Externals.Sound.SilentByDefault"] =
    "Ce buff arrive trop souvent pour le son commun. Remplacez le réglage pour lui en ajouter un."
L["Externals.Sound.NoAlert"] = "Aucune alerte sonore définie. Cliquez pour donner à ce buff son propre son."
L["Externals.Sound.Override.Desc"] =
    "Donne à ce buff son propre son. Tant que c'est désactivé, le buff joue l'alerte sonore de la page."
L["DisabledReason.SoundOverride"] = "Activez Remplacer pour choisir un son pour ce buff."
L["Externals.SelectAll"] = "Tous"
L["Externals.SelectAll.Tooltip"] = "Suivre tous les buffs de ce groupe."
L["Externals.SelectNone"] = "Aucun"
L["Externals.SelectNone.Tooltip"] = "Ne plus suivre aucun buff de ce groupe."
L["Externals.PersonalDefensives"] = "Défensifs sur vous"
L["Externals.GroupDefensives"] = "Défensifs de groupe"
L["Externals.MinorGroupDefensives"] = "Défensifs de groupe mineurs"
L["Externals.Boosts"] = "Dégâts et mana"
L["Externals.Movement"] = "Déplacement"
L["Externals.Aggro"] = "Transferts de menace"
L["Externals.Augmentation"] = "Augmentation"
L["Externals.Countdown"] = "Compte à rebours"
L["Externals.AppearanceNote"] =
    "Les changements faits en combat s'appliquent dès que vous en sortez. Déverrouillez les cadres pour déplacer la ligne."
L["Externals.ShowSwipe"] = "Afficher le balayage de durée"
L["Externals.ShowSwipe.Desc"] =
    "Dessine un balayage sombre sur l'icône. Le balayage découvre l'icône à mesure que le buff s'épuise."
L["Externals.ShowTooltips"] = "Afficher les infobulles"
L["Externals.ShowTooltips.Desc"] =
    "Affiche l'infobulle du buff du jeu quand la souris est sur une icône. Les icônes ne prennent jamais les clics, seulement le survol de la souris."
L["Externals.CasterName"] = "Nom du lanceur"
L["Externals.CasterName.Desc"] = "Affiche qui a lancé le buff à côté de l'icône, en couleur de classe."
L["Externals.Sound.Claimed"] = "%s joue déjà un son pour cet ID de sort."
-- Externals: the player's own entries
L["Externals.Custom"] = "Vos buffs"
L["Externals.Custom.SpellID"] = "ID de sort"
L["Externals.Custom.Name"] = "Nom"
L["Externals.Custom.Add"] = "Ajouter"
L["Externals.Custom.Edit"] = "Modifier"
L["Externals.Custom.Delete"] = "Supprimer ce buff"
L["Externals.Custom.Empty"] = "Aucun buff personnel pour l'instant."
L["Externals.Custom.SpellIDs"] = "ID de sorts"
L["Externals.Custom.RemoveID"] = "Retirer cet ID de sort"
L["Externals.Custom.Hint"] =
    "Utilisez l'ID de l'aura indiqué dans l'infobulle du buff, pas l'ID de la technique. Des virgules regroupent plusieurs ID en une seule icône."
L["Externals.Custom.Unknown"] = "ID inconnu %d"
L["Externals.Custom.AlreadyIn"] = "déjà dans %s"
L["Externals.Custom.RowTooltip"] = "ID de sorts : %s"
L["Externals.Custom.Grab"] = "mes buffs"
L["Externals.Custom.GrabTitle"] = "Buffs actuellement sur vous"
L["Externals.Custom.Grab.Tooltip"] =
    "Choisissez parmi les buffs actuellement sur vous qu'aucune entrée ne couvre. Celui que vous choisissez remplit le champ."
L["Externals.Custom.GrabEmpty"] =
    "Aucun nouveau buff sur vous. Le jeu masque vos buffs en combat, en combat de boss et en donjon à clé."
L["Externals.Custom.GrabMore"] = "et %d de plus"

-- Page titles
L["Page.General"] = "Général"
L["Page.Defaults"] = "Par défaut"
L["Page.Visibility"] = "Visibilité"
L["Page.ChatRequests"] = "Demandes en discussion"
L["Page.Layout"] = "Disposition"
L["Page.Categories"] = "Catégories"
L["Page.Profiles"] = "Profils"
L["Page.Reminders"] = "Rappels"
L["Page.CustomAnchors"] = "Ancres perso"

-- Per-category page section headers
L["Section.Tracking"] = "Suivi"
L["Section.TrackingOverrides"] = "Exceptions de suivi"
L["Section.TrackingOverrides.Desc"] =
    "Restreint le mode de suivi dans une situation. Par défaut garde le mode ci-dessus. Si deux s'appliquent, le plus strict l'emporte."
L["DisabledReason.PvPDisabled"] = "Cette catégorie est entièrement masquée en JcJ (voir la page Visibilité)."

-- ============================================================================
-- OPTIONS: SOUND ALERTS
-- ============================================================================
L["Options.Sound.Preview"] = "Aperçu"
L["Options.Preview"] = "Aperçu"

-- ============================================================================
-- OPTIONS: GLOBAL DEFAULTS
-- ============================================================================
L["Options.GlobalDefaults.Note"] =
    "(Toutes les catégories en héritent, sauf si une apparence personnalisée les remplace)"
L["Options.Default"] = "Par défaut"
L["Options.Text"] = "Texte"
L["Options.AppliesEverywhere"] = "S'applique à toutes les catégories. Une catégorie ne peut pas le remplacer."
L["Options.Font"] = "Police"
L["Options.TextOutline"] = "Contour"
L["Options.TextOutline.None"] = "Aucun"
L["Options.TextOutline.Outline"] = "Contour"
L["Options.TextOutline.Thick"] = "Contour épais"
L["Options.TextOutline.Monochrome"] = "Monochrome"
L["Options.TextOutline.OutlineMono"] = "Contour + monochrome"
L["Options.TextOutline.ThickMono"] = "Épais + monochrome"
L["Options.SlugOutline"] = "Contour lissé"
L["Options.SlugOutline.Desc"] =
    "Dessine le contour avec le moteur de texte Slug du client. Les bords sont plus lisses, mais le contour peut paraître un peu plus épais."
L["Options.SlugOutline.Disabled"] = "S'applique seulement aux styles « Contour » et « Contour épais »."

-- ============================================================================
-- OPTIONS: GLOW SETTINGS
-- ============================================================================
L["Options.GlowReminderIcons.Title"] = "Surbrillance des icônes de rappel"
L["Options.GlowReminderIcons.CpuWarning"] =
    "La surbrillance est animée à chaque image : elle consomme du CPU tant qu'une icône est affichée. Désactivée par défaut."
L["Options.GlowKind.Expiring"] = "Expire bientôt"
L["Options.GlowKind.Missing"] = "Manquant"
L["Options.ExpiringGlow"] = "Surbrillance d'expiration"
L["Options.ExpiringGlow.Desc"] = "Met en surbrillance les icônes dont le buff est encore actif mais expire bientôt."
L["Options.MissingGlow"] = "Surbrillance de manque"
L["Options.MissingGlow.Desc"] = "Met en surbrillance les icônes dont le buff est totalement absent."
L["Options.GlowSettings.Expiring"] = "Surbrillance - Expire bientôt"
L["Options.GlowSettings.Missing"] = "Surbrillance - Manquant"
L["Options.Glow.Enabled"] = "Activée"
L["Options.GlowMissingPets"] = "Surbrillance des familiers manquants"
L["Options.Expiration"] = "Expiration"
L["Options.Glow"] = "Surbrillance"
L["Options.UseCustomColor"] = "Couleur personnalisée"
L["Options.UseCustomColor.Desc"] =
    "Si activé, la surbrillance de proc est désaturée puis recolorée.\nElle paraît moins vive que la surbrillance de proc par défaut."
L["Options.ExpirationReminder"] = "Rappel d'expiration"
L["Options.ExpirationWarning"] = "Avertir sous"
L["Options.ExpirationWarning.Note"] =
    "Les buffs courts avertissent plus tôt, en proportion de leur durée. Survolez pour des exemples."
L["Options.ExpirationWarning.Desc"] =
    "Les buffs longs avertissent à ce temps. Les buffs courts avertissent à une part de leur durée (voir Avancé). Les buffs de 5 min ou moins s'affichent seulement quand ils manquent. Les buffs personnalisés gardent leur propre temps."
L["Options.ExpirationAdvanced"] = "Avancé"
L["Options.ExpirationShare"] = "Part de la durée"
L["Options.ExpirationShare.Note"] =
    "Avertit quand il reste environ %d%% du buff, mais jamais plus de %s avant sa fin."
L["Options.ExpirationShare.Example"] = "Buff de %s : %s."
L["Options.ExpirationShare.Formula"] =
    "Temps d'avertissement = min(%d%% x durée, %s), arrondi à la minute inférieure"
L["Options.ExpirationShare.Off"] = "Les avertissements d'expiration sont désactivés."
L["Options.ExpirationPreview.Header"] = "Temps d'avertissement selon la durée du buff :"
L["Options.ExpirationPreview.Line"] = "%s : %s"
L["Options.ExpirationPreview.OrMore"] = "%s ou plus"
L["Options.Override.Expiration.Desc"] =
    "Définit un temps d'avertissement pour cette catégorie. Tant que c'est désactivé, le temps de la page Par défaut s'applique."
L["Options.PreKeyThreshold"] = "Seuil avant la clé"
L["Options.PreKeyThreshold.Desc"] =
    "Utilise un seuil d'expiration plus long dans un donjon mythique (M0) avant l'insertion de la clé.\nAide à avoir des buffs frais avant de lancer la clé."

-- Glow params
L["Options.Glow.Type"] = "Type :"
L["Options.Glow.Size"] = "Taille :"
L["Options.Glow.Duration"] = "Durée"
L["Options.Glow.Frequency"] = "Fréquence"
L["Options.Glow.Length"] = "Longueur"
L["Options.Glow.Lines"] = "Lignes"
L["Options.Glow.Particles"] = "Particules"
L["Options.Glow.Scale"] = "Échelle"
L["Options.Glow.Speed"] = "Vitesse"
L["Options.Glow.StartAnimation"] = "Animation de départ"
L["Options.Glow.XOffset"] = "Décalage X"
L["Options.Glow.YOffset"] = "Décalage Y"

-- ============================================================================
-- OPTIONS: CONTENT VISIBILITY
-- ============================================================================
L["Options.HidePvPMatchStart"] = "Masquer au début du match JcJ"
L["Options.HidePvPMatchStart.Title"] = "Masquer au début du match JcJ"
L["Options.HidePvPMatchStart.Desc"] =
    "Masque cette catégorie dès qu'un match JcJ commence (après la phase de préparation)."
L["Options.ReadyCheckOnly"] = "Afficher seulement lors d'un appel"
L["Options.ReadyCheckOnly.Desc"] =
    "Affiche les buffs de cette catégorie seulement pendant 15 secondes après le début d'un appel"
L["Options.Visibility"] = "Visibilité"

-- ============================================================================
-- OPTIONS: HEALTHSTONE
-- ============================================================================
L["Options.Healthstone.LowStock"] = "Avertir quand il en reste peu"
L["Options.Healthstone.LowStock.Desc"] =
    "Affiche un avertissement léger quand votre pierre de soins a peu de charges. Une pierre de soins absente s'affiche toujours. Ce réglage ne change pas cela."
L["Options.Healthstone.Threshold"] = "Avertir à partir de"
L["Options.Healthstone.Threshold.Desc"] =
    "Affiche l'avertissement quand votre pierre de soins a ce nombre de charges ou moins.\n\n|cffffcc001 :|r avertir à la dernière charge.\n|cffffcc002 :|r avertir aux deux dernières charges."
L["Options.Repair.Threshold"] = "Avertir sous"
L["Options.Repair.Threshold.Desc"] =
    "Affiche le rappel de réparation quand la durabilité d'un objet équipé passe sous ce pourcentage."
L["Options.RepairHideInCombat"] = "Masquer en combat"
L["Options.RepairHideInCombat.Desc"] =
    "Masque le rappel de réparation en combat. Vous ne pouvez pas réparer pendant un combat."
L["Options.Reagent.Note"] = "Avertir sous cette quantité. 0 désactive."
L["Options.Reagent.Off"] = "Désactivé"
L["Options.Reagent.Reset"] = "Valeur par défaut"
L["Options.Reagent.RestedOnly"] = "Seulement en zone de repos"
L["Options.Reagent.RestedOnly.Desc"] =
    "Avertit seulement dans les auberges et les villes, où les marchands vendent des composants.\n\nSi |cffffcc00Masquer au repos|r est activé, l'avertissement n'y apparaît pas."
L["Options.Reagent.DropWarning"] = "Afficher %d secondes quand une quantité baisse"
L["Options.Reagent.DropWarning.Desc"] =
    "Hors auberges et villes, l'avertissement s'affiche %d secondes quand un composant passe sous sa quantité. En combat, il s'affiche à la fin du combat."
L["DisabledReason.ReagentDropWarning"] =
    "Activez Seulement en zone de repos. Sans cela, l'avertissement s'affiche toujours."
L["Options.Camp.LightFire"] = "Rappeler de poser un feu de camp"
L["Options.Camp.LightFire.Desc"] =
    "Sans feu de camp près de vous, le rappel affiche CAMP quand vous portez un kit de feu de camp utilisable et au moins un élément de camp. Cliquez pour poser le meilleur kit, puis cliquez au sol."
L["Options.Ammo.Threshold"] = "Chasseurs (piles)"
L["Options.Ammo.Threshold.Desc"] =
    "Un chasseur est averti sous ce nombre de piles (200 chacune) de munitions équipées."
L["Options.Ammo.Shots"] = "Autres (tirs)"
L["Options.Ammo.Shots.Desc"] =
    "Les guerriers et les voleurs tirent avec un arc ou une arme à feu. Ils sont avertis sous ce nombre de tirs."

-- ============================================================================
-- OPTIONS: SOULSTONE
-- ============================================================================
L["Options.Soulstone.HideCooldown"] = "Masquer pendant le temps de recharge (démoniste)"
L["Options.Soulstone.HideCooldown.Desc"] =
    "Si activé, les démonistes ne voient pas le rappel de pierre d'âme pendant le temps de recharge du sort. Concerne seulement les démonistes."
L["Options.Soulstone.PinnedTarget"] = "Toujours lancer sur"
L["Tooltip.PinNotInGroup"] = "(pas dans le groupe)"
L["Tooltip.NoneInRange"] = "personne à portée"
L["Tooltip.Subgroup"] = "G%d"
L["Tooltip.TargetLine"] = "Lancé sur : %s"
L["Tooltip.Next"] = "Suivant :"
L["Tooltip.ChoiceSpell"] = "· %s"
L["Tooltip.ReagentCounts"] = "Composants :"

-- ============================================================================
-- OPTIONS: FREE CONSUMABLES
-- ============================================================================
L["Options.FreeConsumables"] = "Consommables gratuits"
L["Options.FreeConsumables.Note"] = "(pierres de soins, runes d'augmentation permanentes)"
L["Options.FreeConsumables.Override"] = "Remplacer les filtres de contenu"
L["Options.FreeConsumables.Follows"] = "Suit les filtres Afficher dans ci-dessus."
L["Options.FreeConsumables.Override.Desc"] =
    "Si coché, les consommables gratuits utilisent leurs propres réglages de visibilité par type de contenu ci-dessous.\n\nSi décoché, ils suivent les mêmes filtres de contenu que les autres consommables."

-- ============================================================================
-- OPTIONS: ICONS
-- ============================================================================
L["Options.Icons"] = "Icônes"
L["Options.IconStyle"] = "Style d'icône"
L["Options.IconStyle.Desc"] =
    "Moderne : une bordure carrée plate. L'autre option : le cadre arrondi des boutons d'action du jeu. Non utilisé sur les buffs externes ni sur les boutons d'objets consommables."
L["Options.IconStyle.Modern"] = "Moderne"
L["Options.IconStyle.Blizzard"] = "Blizzard"
L["Options.IconStyle.Forever"] = "Forever"
L["DisabledReason.IconStyleFrame"] =
    "Ce style d'icône a son propre cadre. Pour une bordure, réglez Style d'icône sur « %s » (page Par défaut)."
L["DisabledReason.IconStyleMasque"] =
    "Masque gère le style des icônes. Désactivez le groupe BuffReminders dans Masque pour utiliser ceci."
L["DisabledReason.IconStyleNoArt"] =
    "Ce client de jeu n'a pas les graphismes de bouton. Les icônes restent en Moderne."
L["Options.ShowTextToggle"] = "Afficher"
L["Options.MainText.Desc"] =
    "Affiche le texte principal sur les icônes : un compte comme 17/20, ou un libellé comme SANS FAMIL. La page Par défaut règle sa position. Le compte à rebours d'expiration reste toujours visible."
L["Options.ShowMissingCountOnly"] = "Afficher seulement le nombre manquant"
L["Options.ShowMissingCountOnly.Desc"] =
    "Affiche seulement le nombre de buffs manquants (ex. « 1 ») au lieu du compte complet (ex. « 19/20 »)"

-- ============================================================================
-- OPTIONS: TEXT POSITIONS
-- ============================================================================
L["Options.TextPositions.Offset"] = "Décalage"
L["Options.TextPositions.OffsetX.Short"] = "X"
L["Options.TextPositions.OffsetY.Short"] = "Y"
L["Options.TextPositions.Size"] = "Taille"
L["Options.TextPositions.MainText"] = "Texte principal"
L["Options.TextPositions.MainText.Note"] = "Position du grand texte : comptes, comptes à rebours et libellés."
L["Options.TextPositions.StackCount"] = "Nombre de cumuls"
L["Options.TextPositions.StatLabel"] = "Libellé de caractéristique"
L["Options.TextPositions.Badge"] = "Badge (H / F / C)"
L["Options.TextSizes.Note"] =
    "Auto garde le texte à la taille de base. Saisissez une valeur pour dimensionner ce texte séparément, en pourcentage de l'icône."
L["Options.TextPositions.Vertical.Above"] = "Au-dessus"
L["Options.TextPositions.Vertical.InsideTop"] = "Haut"
L["Options.TextPositions.Vertical.InsideMiddle"] = "Centre"
L["Options.TextPositions.Vertical.InsideBottom"] = "Bas"
L["Options.TextPositions.Vertical.Below"] = "En dessous"
L["Options.TextPositions.Align.Left"] = "Gauche"
L["Options.TextPositions.Align.Center"] = "Centre"
L["Options.TextPositions.Align.Right"] = "Droite"

-- ============================================================================
-- OPTIONS: CLICK TO CAST
-- ============================================================================
L["Options.Interaction"] = "Interaction"
L["Options.TextOverlays"] = "Texte et superpositions"
L["Options.BuffReminderText"] = "Texte « BUFF ! »"
L["Options.ItemFilters"] = "Objets"
L["Options.Direction.Default"] = "Par défaut"
L["Options.Direction.Desc"] =
    "Direction dans laquelle les icônes de ce cadre s'ajoutent. Par défaut suit la direction de la page Par défaut."
L["Options.ClickToCast"] = "Clic pour lancer"
L["Options.ClickToCast.DescFull"] =
    "Rend les icônes de buff cliquables pour lancer le sort correspondant (hors combat uniquement). Fonctionne seulement pour les sorts que votre personnage peut lancer."
L["Options.HoverHighlight"] = "Surlignage au survol"
L["Options.ClickToCast.Custom.Desc"] =
    "Rend les icônes de cette catégorie cliquables pour le menu du clic droit et le surlignage au survol. Un buff personnalisé avec sa propre action de clic reste cliquable même si ceci est désactivé."
L["Options.HoverHighlight.Desc"] = "Affiche un léger surlignage au survol des icônes de buff cliquables."
L["Options.RightClickMenu"] = "Clic droit : menu de mise en veille et de paramètres"
L["Options.RightClickMenu.Desc"] =
    "Faites un clic droit sur une icône de rappel cliquable pour ouvrir un menu. Le menu met en veille le rappel, sa catégorie ou tous les rappels, met fin à toutes les veilles et ouvre les paramètres du rappel. Le menu fonctionne seulement hors combat. Si cette option est désactivée, le clic droit fait la même chose que le clic gauche."
L["Options.SubIconReveal"] = "Afficher les alternatives"
L["Options.SubIconReveal.Desc"] =
    "Certains rappels affichent de petites icônes pour les alternatives. Exemples : les autres consommables de vos sacs, les autres bénédictions, les autres pistages, les éléments de camp, et la version de groupe ou individuelle d'un buff de raid. Avec « Au survol », les icônes s'affichent quand le curseur est sur l'icône de rappel. Cliquez sur une icône pour utiliser cette alternative. Un clic nécessite « Clic pour lancer » activé dans la catégorie du rappel (onglet Catégories). Si « Clic pour lancer » est désactivé, les icônes de consommables montrent vos objets mais ne prennent pas les clics, et les autres alternatives ne s'affichent pas."
L["Options.SubIconReveal.Hover"] = "Au survol"
L["Options.SubIconReveal.Always"] = "Toujours"
L["Options.Snooze.Note"] =
    "Une mise en veille dure jusqu'au prochain écran de chargement, ou jusqu'à ce que vous quittiez la ville ou l'auberge où elle a commencé. Tapez |cFFFFD100/br snooze|r pour mettre tous les rappels en veille, et de nouveau pour les réafficher."
L["Options.RequestBuffInChat"] = "Demander les buffs manquants dans la discussion"
L["Options.RequestBuffInChat.Tooltip"] =
    "Cliquez sur un buff manquant que votre classe ne peut pas lancer pour le demander à votre groupe."
L["ChatRequests.PageNote"] =
    "Cliquez sur un buff manquant que votre classe ne peut pas lancer pour le demander dans la discussion."
L["Options.ChatRequest.Wait"] = "Attendre 5 s entre les demandes"
L["Options.ChatRequest.Wait.Desc"] = "Empêche les doubles clics de spammer la discussion."
L["Options.ChatRequest.Cooldown.Hint"] = "Les demandes n'apparaissent pas dans la discussion ? Désactivez ceci."
L["Options.ChatRequest.ResetAll"] = "Tout réinitialiser"
L["ChatRequests.Messages"] = "Messages"
L["ChatRequests.Restore"] = "Restaurer : %s"
L["DisabledReason.ChatRequestsOff"] = "Désactivé tant que les demandes sont désactivées."
L["DisabledReason.NoCustomMessages"] = "Aucun message personnalisé."
-- ChatRequest.* stay in English: players on other realms read them.

-- ============================================================================
-- OPTIONS: PET
-- ============================================================================
L["Options.PetSpecIcon"] = "Afficher l'icône de spécialisation du familier au survol"
L["Options.PetSpecIcon.Title"] = "Icône de spécialisation au survol"
L["Options.PetSpecIcon.Desc"] =
    "Remplace l'icône du familier par sa technique de spécialisation (Ruse, Férocité, Ténacité) au survol."
L["Options.ShowDescriptionTooltips"] = "Afficher les infobulles"
L["Options.ShowDescriptionTooltips.Desc"] =
    "Quand la souris est sur une icône de rappel, affiche l'infobulle du sort ou de l'objet qu'un clic utilise. Si le clic demande un buff au groupe, l'infobulle montre le buff et la classe qui le fournit. Pas d'infobulles en combat."
L["Options.TooltipModifier"] = "Touche d'infobulle"
L["Options.TooltipModifier.Desc"] =
    "Si vous choisissez une touche, les infobulles de buffs et d'objets s'affichent seulement quand vous la maintenez. Vous pouvez d'abord pointer une icône puis appuyer sur la touche. Activez les infobulles dans la section Interaction de la page Par défaut."
L["Options.TooltipModifier.None"] = "Aucune"
L["Options.TooltipModifier.Shift"] = "Maj"
L["Options.TooltipModifier.Ctrl"] = "Ctrl"
L["Options.TooltipModifier.Alt"] = "Alt"
L["Menu.Snooze"] = "Mettre en veille : %s"
L["Menu.SnoozeAll"] = "Mettre tous les rappels en veille"
L["Menu.UnsnoozeAll"] = "Réactiver tous les rappels"
L["Menu.AllReminders"] = "Tous les rappels"
L["Menu.Settings"] = "Paramètres..."
L["Options.PetPassiveCombat"] = "Familier passif seulement en combat"
L["Options.PetPassiveCombat.Desc"] =
    "Affiche le rappel de familier passif seulement en combat. Si désactivé, le rappel est toujours affiché."
L["Options.FelDomination"] = "Utiliser Domination corrompue avant l'invocation"
L["Options.FelDomination.Title"] = "Domination corrompue"
L["Options.FelDomination.Desc"] =
    "Lance automatiquement Domination corrompue avant d'invoquer un démon par clic pour lancer. Si Domination corrompue est en recharge, l'invocation se fait normalement. Nécessite le talent Domination corrompue."

-- ============================================================================
-- OPTIONS: PET DISPLAY
-- ============================================================================
L["Options.PetDisplay"] = "Affichage des familiers"
L["Options.PetDisplay.Generic"] = "Icône générique"
L["Options.PetDisplay.GenericDesc"] = "Une seule icône générique « SANS FAMIL. »"
L["Options.PetDisplay.Summon"] = "Sorts d'invocation"
L["Options.PetDisplay.SummonDesc"] = "Chaque sort d'invocation de familier avec sa propre icône"
L["Options.PetDisplay.Mode"] = "Mode d'affichage des familiers"
L["Options.PetDisplay.Mode.Desc"] = "Façon d'afficher les rappels de familier manquant."
L["Options.PetLabels"] = "Libellés de familier"
L["Options.PetLabels.Classes"] = "Libellés pour"
L["Options.PetLabels.Classes.Desc"] = "Les libellés s'affichent seulement sur les familiers des classes cochées."

-- ============================================================================
-- OPTIONS: CONSUMABLE DISPLAY
-- ============================================================================
L["Options.ItemTextSize"] = "Taille du texte des objets"
L["Options.ItemTextSize.Title"] = "Taille du texte des objets"
L["Options.ItemTextSize.Desc"] =
    "Taille de police des nombres de cumuls, libellés de caractéristiques et badges. Chacun des trois peut la remplacer ci-dessous."
L["Options.ConsumableBadgeOnSubIcons"] = "Afficher le badge de qualité sur les alternatives"
L["Options.ConsumableBadgeOnSubIcons.Title"] = "Badge de qualité sur les alternatives"
L["Options.ConsumableBadgeOnSubIcons.Desc"] =
    "Affiche la lettre de qualité de la nourriture (ex. « H » pour copieuse, « F » pour éphémère) sur chaque icône d'alternative, pas seulement sur l'icône principale."
L["Options.ItemDisplay"] = "Affichage des objets"
L["Options.ItemDisplay.IconOnly"] = "Icône seule"
L["Options.ItemDisplay.IconOnlyDesc"] = "Affiche l'objet que vous avez en plus grand nombre"
L["Options.ItemDisplay.SubIcons"] = "Icônes d'alternatives"
L["Options.ItemDisplay.SubIconsDesc"] =
    "Les autres objets s'affichent en petites icônes à côté de l'icône principale. « Afficher les alternatives » sur la page Par défaut règle quand elles s'affichent."
L["Options.ItemDisplay.Expanded"] = "Étendu"
L["Options.ItemDisplay.ExpandedDesc"] = "Chaque variante d'objet en icône de taille normale"
L["Options.ItemDisplay.Mode"] = "Affichage des consommables"
L["Options.ItemDisplay.Mode.Desc"] =
    "Façon d'afficher les consommables à plusieurs variantes (ex. différents types de flacons)."
L["Options.SubIconSide"] = "Côté des alternatives"
L["Options.SubIconSide.Desc"] = "Choisit le côté de l'icône de rappel où s'affichent les icônes d'alternatives."
L["Options.SubIconSide.Bottom"] = "Bas"
L["Options.SubIconSide.Top"] = "Haut"
L["Options.SubIconSide.Left"] = "Gauche"
L["Options.SubIconSide.Right"] = "Droite"
L["Options.ShowWithoutItems"] = "Afficher même si absent des sacs"
L["Options.ShowWithoutItems.Title"] = "Afficher les consommables sans les objets"
L["Options.ShowWithoutItems.Desc"] = "Affiche les rappels de consommables pour les objets que vous ne portez pas."
L["Options.ShowWithoutItemsReadyCheckOnly"] = "Seulement lors d'un appel"
L["Options.ShowWithoutItemsReadyCheckOnly.Title"] = "Objets absents seulement lors d'un appel"
L["Options.ShowWithoutItemsReadyCheckOnly.Desc"] =
    "Affiche les consommables que vous ne portez pas seulement pendant un appel."
L["Options.DelveFoodOnly"] = "Seulement la nourriture de gouffre en gouffre"
L["Options.DelveFoodOnly.Desc"] =
    "Dans un gouffre, masque tous les rappels de consommables sauf la nourriture de gouffre."
L["Options.HideLegacyConsumables"] = "Masquer les anciens consommables"
L["Options.HideLegacyConsumables.Title"] = "Masquer les anciens consommables"
L["Options.HideLegacyConsumables.Desc"] =
    "Masque la nourriture, les flacons et les runes des extensions précédentes. Gardez-les pour les Marcheurs du temps ou les anciens raids."
L["Options.PreferReusableRunes"] = "Préférer les runes d'augmentation réutilisables"
L["Options.PreferReusableRunes.Title"] = "Préférer les runes d'augmentation réutilisables"
L["Options.PreferReusableRunes.Desc"] =
    "Si vous avez une rune d'augmentation réutilisable, affiche seulement celle-ci. Sinon, affiche les autres runes."
L["Options.PlaceAtPlayer"] = "Poser festins et chaudrons à vos pieds"
L["Options.PlaceAtPlayer.Desc"] =
    "Cliquez sur une icône de festin ou de chaudron pour le poser à votre position. Si désactivé, vous devez choisir un point au sol."

-- ============================================================================
-- OPTIONS: DK RUNEFORGE PREFERENCES
-- ============================================================================
L["Options.RuneMainHand"] = "Main droite"
L["Options.RuneOffHand"] = "Main gauche"
L["Options.RuneTwoHanded"] = "Deux mains"
L["Options.RuneDualWield"] = "Ambidextrie"

-- ============================================================================
-- OPTIONS: ROGUE POISON PREFERENCES
-- ============================================================================
L["Options.RoguePoisonNote"] =
    "Choisissez les poisons à appliquer et leur ordre de priorité (haut = la plus haute). Les poisons désactivés ne sont jamais lancés et ne déclenchent pas de rappel."
L["Options.PoisonLethal"] = "Mortel"
L["Options.PoisonNonLethal"] = "Non mortel"
L["Options.PoisonMainHand"] = "Main droite"
L["Options.PoisonOffHand"] = "Main gauche"
L["Options.PoisonMoveUp"] = "Monter en priorité"
L["Options.PoisonMoveDown"] = "Descendre en priorité"
L["Options.PoisonReset"] = "Valeurs par défaut"

-- ============================================================================
-- OPTIONS: BUFF SETTINGS GEAR ICONS
-- ============================================================================
L["Options.BronzeHideInCombat"] = "Masquer en combat"
L["Options.BronzeHideInCombat.Desc"] = "Masque le rappel de Bénédiction du bronze en combat."
L["Options.DruidIgnoreTravelForm"] = "Ignorer en déplacement"
L["Options.DruidIgnoreTravelForm.Desc"] =
    "Masque le rappel de mauvaise forme en forme de voyage, en forme de monture ou sur une monture."
L["Options.DelveFoodTimer"] = "Masquer après 30 secondes"
L["Options.DelveFoodTimer.Desc"] =
    "Le rappel de nourriture de gouffre disparaît 30 secondes après votre entrée dans un gouffre."

-- ============================================================================
-- OPTIONS: LAYOUT
-- ============================================================================
L["Options.Layout"] = "Disposition"
L["Options.SplitFrame"] = "Séparer dans un cadre à part"
L["Options.SplitFrame.Desc"] =
    "Affiche les buffs de cette catégorie dans un cadre séparé, déplaçable indépendamment"

L["Options.DisplayOrder"] = "Ordre d'empilement"

-- Layout page
L["Layout.DetachedIcons"] = "Icônes détachées"
L["Layout.NoDetached"] =
    "Aucune icône détachée. Détachez un buff depuis son panneau de paramètres sur la page Rappels (« Cadre propre »)."
L["Layout.FrameNotFound"] =
    "Ce cadre n'existe pas actuellement en jeu.\nIl apparaîtra dans les listes d'ancres dès que son addon le créera."

-- Buff panel
L["BuffPanel.SettingsLink"] = "Paramètres"
L["BuffRow.SettingsLink.Tooltip"] = "Alerte sonore, mode d'affichage et options de détachement de ce buff."
L["BuffRow.Extras"] = "Extras"
L["BuffRow.Option.Poisons"] = "Poisons"
L["BuffRow.Option.Runeforge"] = "Forge runique"
L["BuffRow.Option.Reagents"] = "Composants"
-- Row state glyphs
L["BuffRow.Glyph.Sound"] = "Alerte sonore"
L["BuffRow.Glyph.Detached"] = "Icône détachée"
L["BuffRow.Glyph.Detached.Desc"] =
    "Cette icône est placée librement à l'écran. Gérez-la dans les paramètres du buff ou sur la page Disposition."
L["BuffRow.Glyph.New"] = "Nouveau buff"
L["BuffRow.Glyph.New.Desc"] = "Ajouté dans la dernière mise à jour."
L["Options.SearchReminders"] = "Rechercher des rappels"
L["Options.SearchReminders.Desc"] = "Trouvez un rappel par son nom, un nom de sort ou un nom de classe."
-- %d is the number of matching reminders
L["Options.SearchCount"] = "%d trouvé(s)"
L["Options.SearchEmpty"] = "Aucun rappel ne correspond à cette recherche."
-- %s is the option name
L["BuffPanel.EditOption"] = "Modifier %s"
L["BuffPanel.Show"] = "Afficher"
L["BuffPanel.MageFoodContent"] = "Où"
L["BuffPanel.MageFoodContent.All"] = "Toutes les instances"
L["BuffPanel.MageFoodContent.Dungeon"] = "Donjons uniquement"
L["BuffPanel.MageFoodContent.Raid"] = "Raids uniquement"
L["BuffPanel.ShamanImbue.Hint"] =
    "Choisissez l'imprégnation qu'un clic lance dans chaque groupe de talents. Dans une ligne vide, un clic lance la première imprégnation connue."
L["BuffPanel.WarlockStone.Hint"] =
    "Choisissez la pierre de chaque groupe de talents. Dans une ligne vide, l'une ou l'autre pierre compte."
L["BuffPanel.TalentGroup.Primary"] = "Principal"
L["BuffPanel.TalentGroup.Secondary"] = "Secondaire"
L["BuffPanel.DriveBy.AllowPvP"] = "Autoriser les cibles JcJ"
L["BuffPanel.DriveBy.AllowPvP.Desc"] =
    "Buffer un joueur marqué JcJ vous marque aussi. Si désactivé, les joueurs marqués sont ignorés, sauf si vous êtes marqué."
L["BuffPanel.DriveBy.Greeting"] = "Salutation"
L["BuffPanel.DriveBy.Greeting.Desc"] =
    "Chuchote ou fait une émote au joueur après l'arrivée de votre buff, une fois par joueur et par session. Pas en combat.\n\n{name} = nom du joueur, {spell} = buff."
L["BuffPanel.DriveBy.Greeting.None"] = "Rien"
L["BuffPanel.DriveBy.Greeting.Whisper"] = "Chuchotement"
L["BuffPanel.DriveBy.Greeting.Emote"] = "Émote"
L["BuffPanel.DriveBy.Whisper"] = "Texte"
L["BuffPanel.DriveBy.Emote"] = "Émote"
L["BuffPanel.DriveBy.Emote.Wave"] = "Saluer de la main"
L["BuffPanel.DriveBy.Emote.Hello"] = "Bonjour"
L["BuffPanel.DriveBy.Emote.Bow"] = "S'incliner"
L["BuffPanel.DriveBy.Emote.Salute"] = "Salut militaire"
L["BuffPanel.DriveBy.Emote.Smile"] = "Sourire"
L["BuffPanel.DriveBy.Emote.Cheer"] = "Acclamer"
L["BuffPanel.DriveBy.Emote.Custom"] = "Émote personnalisée..."
L["DriveBy.WhisperDefault"] = "Je t'ai donné {spell}, amuse-toi bien !"
L["DriveBy.EmoteDefault"] = "donne {spell} à {name}. Amuse-toi bien !"
L["BuffPanel.WarlockDemon.Warn"] = "Avertir quand un autre démon est invoqué"
L["BuffPanel.WarlockDemon.Warn.Desc"] =
    "Affiche un rappel Mauvais démon si le démon actif n'est pas l'un des démons autorisés pour ce contenu."
L["BuffPanel.WarlockDemon.Hint"] =
    "Choisissez les démons autorisés dans chaque contenu. Une ligne vide autorise tous les démons."
L["BuffPanel.SacrificeDemon.Hint"] =
    "Choisissez le démon à sacrifier dans chaque groupe de talents. Si un autre démon est invoqué, le clic invoque d'abord celui-ci. Une ligne vide utilise votre démon préféré."
L["BuffPanel.WarlockDemon.World"] = "Monde"
L["BuffPanel.WarlockDemon.Dungeon"] = "Donjon"
L["BuffPanel.WarlockDemon.Dungeon.Desc"] = "Couvre aussi les scénarios et les gouffres."
L["BuffPanel.WarlockDemon.Raid"] = "Raid"
L["BuffPanel.WarlockDemon.PvP"] = "JcJ"
L["BuffPanel.WarlockDemon.Felguard"] = "Démonologie invoque toujours le gangregarde si le talent est pris."
L["BuffPanel.WarriorStance.Hint"] =
    "Choisissez les postures autorisées dans chaque groupe de talents. Une ligne vide n'affiche aucun rappel."
L["BuffPanel.DruidForm.Hint"] =
    "Choisissez les formes autorisées dans chaque groupe de talents. Une ligne vide n'affiche aucun rappel."
L["BuffPanel.DruidForm.Caster"] = "Lanceur de sorts (sans forme)"
L["BuffPanel.PaladinBlessing.Hint"] =
    "Bénédiction principale par classe. Si un autre paladin la donne, vous donnez celle de secours."
L["BuffPanel.Blessing.Give"] = "Donner"
L["BuffPanel.Blessing.IfTaken"] = "Si déjà prise"
L["BuffPanel.Blessing.InGive"] = "dans Donner"
L["BuffPanel.Blessing.InBackup"] = "dans Si déjà prise"
L["BuffPanel.Blessing.NotLearnedShort"] = "non apprise"
L["BuffPanel.Blessing.Clear"] = "Effacer"
L["BuffPanel.Blessing.MainTip"] = "Vous donnez ceci à chaque %s."
L["BuffPanel.Blessing.BackupTip"] = "Utilisée si un autre paladin donne %s."
L["BuffPanel.Blessing.NotLearned"] = "Non apprise. Vous donnez %s à la place."
L["BuffPanel.Blessing.NotLearnedNone"] = "Non apprise. Ignorée."
L["BuffPanel.Blessing.None"] = "Aucune bénédiction"
L["BuffPanel.Blessing.None.Desc"] = "Cette classe n'a aucun rappel."
L["BuffPanel.Blessing.AddBackup"] = "Ajouter un secours"
L["BuffPanel.Blessing.ClickToChange"] = "Cliquez pour changer."
L["BuffPanel.Blessing.ResetRow"] = "Valeurs par défaut"
L["BuffPanel.Blessing.SelfOnlyNote"] = "Seule la ligne Paladin s'applique."
L["DisabledReason.BlessSelfOnly"] = "Désactivé tant que « Me bénir seulement moi-même » est activé."
L["DisabledReason.BlessingDefaults"] = "Toutes les classes utilisent leurs valeurs par défaut."
L["BuffPanel.BlessSelfOnly"] = "Me bénir seulement moi-même"
L["BuffPanel.BlessSelfOnly.Desc"] = "Vérifie et bénit seulement vous-même."
L["BuffPanel.Tracking.Hint"] =
    "Choisissez les pistages que le rappel peut proposer. Il propose le dernier que vous avez lancé. Un seul pistage peut être actif, et tout pistage actif masque le rappel."
L["BuffPanel.Tracking.Profession"] = "Métier"
L["BuffPanel.Tracking.Racial"] = "Racial"
L["BuffPanel.Tracking.Class"] = "Classe"
L["BuffPanel.GroupCast"] = "Version de groupe auto (utilise un composant)"
L["BuffPanel.GroupCast.Desc"] =
    "Si assez de membres à portée n'ont pas le buff ou doivent le renouveler, et que vous avez le composant, un clic gauche lance la version de groupe. En raid, elle va au groupe qui a le plus de ces membres. Sinon, la version mono-cible est lancée. Survolez l'icône pour choisir l'autre version le temps d'un lancement."
L["BuffPanel.GroupCast.Blessing.Desc"] =
    "Si assez de membres d'une classe n'ont pas la même bénédiction, un clic lance la version supérieure (nécessite un Symbole des rois). Seulement quand vous donnez cette bénédiction à toute la classe."
L["BuffPanel.GroupCastMin"] = "Version de groupe à partir de"
L["BuffPanel.GroupCastMin.Suffix"] = " membres"
L["BuffPanel.GroupCastMin.Desc"] =
    "Nombre de membres d'un groupe qui doivent manquer le buff ou le renouveler avant qu'un clic lance la version de groupe. Pour une bénédiction supérieure, nombre de membres d'une classe qui doivent la manquer. Une seule valeur pour tous les buffs."
L["DisabledReason.GroupCast"] = "Activez d'abord « Version de groupe auto »."
L["BuffPanel.PaladinAura.Hint"] =
    "Aura principale par contenu. Si un autre paladin la donne, vous activez celle de secours. Une ligne vide accepte n'importe quelle aura. Une aura de résistance compte toujours tant qu'elle est active."
L["BuffPanel.PaladinAura.Run"] = "Activer"
L["BuffPanel.PaladinAura.InRun"] = "dans Activer"
L["BuffPanel.PaladinAura.MainTip"] = "Vous activez cette aura en contenu %s."
L["BuffPanel.PaladinAura.NotLearned"] = "Non apprise. Vous activez %s à la place."
L["BuffPanel.PaladinAura.None"] = "Aucune aura"
L["BuffPanel.PaladinAura.None.Desc"] = "N'importe quelle aura compte."
L["DisabledReason.AuraDefaults"] = "Toutes les lignes de contenu utilisent leurs valeurs par défaut."
L["BuffPanel.ThornsRequest"] = "Les tanks peuvent demander Épines"
L["BuffPanel.ThornsRequest.Desc"] =
    "Si vous tankez et qu'un druide (niveau 6+) est dans votre groupe, s'affiche quand vous n'avez pas Épines. Un clic le demande dans la discussion. Nécessite « Demander les buffs manquants dans la discussion » (page Demandes en discussion)."
L["BuffPanel.BattleShoutWithoutRage"] = "Afficher même sans rage"
L["BuffPanel.BattleShoutWithoutRage.Desc"] =
    "Si désactivé, le rappel s'affiche seulement quand vous avez assez de rage pour lancer Cri de guerre."
L["BuffPanel.RighteousFuryShow"] = "Afficher"
L["BuffPanel.RighteousFuryShow.Tank"] = "Quand vous tankez"
L["BuffPanel.RighteousFuryShow.Always"] = "Toujours"
L["BuffPanel.RighteousFuryShow.Desc"] =
    "Quand vous tankez : seulement avec le rôle Tank ou une marque de Tank principal. Toujours : seul et dans tout groupe."
L["BuffPanel.MageArmor.Mage"] = "Armure du mage"
L["BuffPanel.MageArmor.Ice"] = "Armure de givre/de glace"
L["BuffPanel.MageArmor.Hint"] =
    "Choisissez l'armure à lancer dans chaque contenu. N'importe quelle armure satisfait le rappel."
L["BuffPanel.Sound"] = "Son"
L["BuffPanel.Sound.None"] = "Aucun"
L["BuffPanel.Detached"] = "Cadre propre (détaché)"
L["BuffPanel.Detached.Desc"] =
    "Sort ce buff de sa catégorie dans son propre cadre, positionné indépendamment.\nPlacez-le depuis la page Disposition ou en déverrouillant les cadres."
L["BuffPanel.ShowSharedWithHealthstone"] = "Les pierres de soins utilisent aussi ce réglage."
L["BuffPanel.Show.ReadyCheck"] = "Seulement lors des appels"
L["BuffPanel.Show.ReadyCheck.Desc"] = "tout le monde le voit seulement pendant un appel."
L["BuffPanel.Show.ReadyCheckSolo"] = "Lors des appels, et en solo"
L["BuffPanel.Show.ReadyCheckSolo.Desc"] =
    "tout le monde le voit pendant un appel, et un démoniste le voit aussi en solo."
L["BuffPanel.Show.Caster"] = "Toujours pour les démonistes"
L["BuffPanel.Show.Caster.Desc"] = "les démonistes le voient partout, les autres pendant un appel."
L["BuffPanel.Show.Always"] = "Toujours, pour tout le monde"
L["BuffPanel.Show.Always.Desc"] = "tout le monde le voit partout."
L["DisabledReason.NotDetached"] = "Ce buff n'est pas détaché - il reste dans le cadre de sa catégorie."
L["Options.DisplayOrder.Note"] =
    "Ordre dans le cadre combiné, de haut en bas. Les catégories séparées ne sont pas listées."

-- Detached Icons
L["DetachedIcons.Reattach"] = "Remettre dans la catégorie"
L["DetachedIcons.ResetPos"] = "Réinitialiser la position"

-- ============================================================================
-- OPTIONS: APPEARANCE
-- ============================================================================
L["Options.Appearance"] = "Apparence"
L["Options.Override"] = "Remplacer"
L["Options.Override.Inherited"] = "Hérité de Par défaut"
L["Options.Override.Overriding"] = "Remplace les valeurs par défaut"
L["Options.Override.Appearance.Desc"] =
    "Remplace l'apparence globale par défaut pour cette catégorie.\nTant que c'est désactivé, les contrôles ci-dessous montrent les valeurs héritées de la page Par défaut."
L["Options.Override.Interaction.Desc"] =
    "Remplace les réglages d'interaction globaux pour cette catégorie.\nTant que c'est désactivé, les contrôles ci-dessous montrent les valeurs héritées de la page Par défaut."
L["Options.Override.Glow.Desc"] =
    "Remplace les réglages de surbrillance globaux pour cette catégorie.\nTant que c'est désactivé, les contrôles ci-dessous montrent les valeurs héritées de la page Par défaut."
L["Options.Override.Externals.Desc"] =
    "Remplace l'apparence globale par défaut pour ces icônes.\nTant que c'est désactivé, les contrôles d'icône ci-dessous montrent les valeurs héritées de la page Par défaut. La direction, le texte et les infobulles restent toujours séparés."
L["Options.Override.OpenDefaults"] = "Ouvrir"
L["Options.Customize"] = "Personnaliser"
L["Options.ResetPosition"] = "Réinitialiser la position"
L["Options.MasqueNote"] = "Le zoom et la bordure sont gérés par Masque"

-- ============================================================================
-- OPTIONS: SETTINGS TAB
-- ============================================================================
L["Options.ShowLoginMessages"] = "Afficher les messages de connexion"
L["Options.ShowMinimapButton"] = "Afficher le bouton de la minicarte"
L["Options.Language"] = "Langue"
L["Options.Language.Auto"] = "Auto (client du jeu)"
L["Options.Language.Desc"] = "La langue des textes de l'addon. Auto utilise la langue du client du jeu. "
    .. "Les textes non traduits s'affichent en anglais."

-- Hide when section
L["Options.HideWhen"] = "Masquer quand"
L["Options.HideWhen.Alone"] = "Seul"
L["Options.HideWhen.Alone.Title"] = "Masquer en solo"
L["Options.HideWhen.Alone.Desc"] = "Masque tous les rappels de buffs hors d'un groupe ou d'un raid"
L["Options.HideWhen.Resting"] = "Au repos"
L["Options.HideWhen.Resting.Title"] = "Masquer au repos"
L["Options.HideWhen.Resting.Desc"] = "Masque les rappels de buffs dans les auberges et les capitales"
L["Options.HideWhen.Combat"] = "En combat"
L["Options.HideWhen.Expiring"] = "Expiration en combat"
L["Options.HideWhen.Expiring.Title"] = "Masquer les buffs qui expirent en combat"
L["Options.HideWhen.Expiring.Desc"] =
    "En combat, masque les buffs qui expirent bientôt et affiche seulement ceux qui manquent totalement"
L["Options.HideWhen.Vehicle"] = "En véhicule"
L["Options.HideWhen.Vehicle.Title"] = "Masquer en véhicule"
L["Options.HideWhen.Vehicle.Desc"] =
    "Masque tous les rappels de buffs dans un véhicule de quête. Si désactivé, les buffs de raid et de présence restent affichés"
L["Options.HideWhen.Mounted"] = "Sur une monture"
L["Options.HideWhen.Mounted.Title"] = "Masquer sur une monture"
L["Options.HideWhen.Mounted.Desc"] =
    "Masque tous les rappels de buffs sur une monture. Remplace le réglage de masquage des familiers sur monture de chaque catégorie"
L["Options.HideWhen.Legacy"] = "En instance ancienne"
L["Options.HideWhen.Legacy.Title"] = "Masquer dans les anciennes instances"
L["Options.HideWhen.Legacy.Desc"] =
    "Masque tous les rappels de buffs dans les instances trop anciennes (où le butin hérité est activé)"
L["Options.HideWhen.Leveling"] = "En montée de niveau"
L["Options.HideWhen.Leveling.Title"] = "Masquer en montée de niveau"
L["Options.HideWhen.Leveling.Desc"] = "Masque tous les rappels de buffs sous le niveau maximum"

-- ============================================================================
-- OPTIONS: BUFF TRACKING MODE
-- ============================================================================
L["Options.BuffTracking"] = "Suivi des buffs"
L["Options.BuffTracking.All"] = "Tous les buffs, tous les joueurs"
L["Options.BuffTracking.All.Desc"] =
    "Affiche tous les buffs de raid et de présence de chaque classe, en suivant la couverture de tout le groupe."
L["Options.BuffTracking.MyBuffs"] = "Mes buffs, tous les joueurs"
L["Options.BuffTracking.MyBuffs.Desc"] =
    "Affiche seulement les buffs que votre classe peut fournir. Suit toujours la couverture de tout le groupe."
L["Options.BuffTracking.OnlyMine"] = "Tous les buffs, sur moi seulement"
L["Options.BuffTracking.OnlyMine.Desc"] =
    "Affiche tous les types de buffs, mais vérifie seulement si vous les avez. Pas de comptage du groupe. Les buffs que vous lancez sur d'autres, comme Guide de lumière, restent affichés."
L["Options.BuffTracking.SelfOnly"] = "Mes buffs, sur moi seulement"
L["Options.BuffTracking.SelfOnly.Desc"] =
    "Affiche seulement les buffs que votre classe peut fournir, et vérifie seulement si vous les avez. Pas de comptage du groupe, pas de buffs lancés sur d'autres."
L["Options.BuffTracking.Smart"] = "Intelligent"
L["Options.BuffTracking.Smart.Desc"] =
    "Les buffs que votre classe fournit suivent la couverture de tout le groupe. Les buffs des autres classes ne vérifient que vous."
L["Options.BuffTracking.Mode"] = "Mode de suivi des buffs"
L["Options.BuffTracking.Mode.Desc"] =
    "Contrôle quels buffs de raid et de présence sont affichés, et s'ils suivent tout le groupe ou seulement vous."
L["Options.BuffTracking.Override.Default"] = "Par défaut (mode ci-dessus)"
L["Options.BuffTracking.Override.OutsideInstances"] = "Hors donjons et raids"
L["Options.BuffTracking.Override.OutsideInstances.Desc"] =
    "Mode de suivi dans le monde extérieur. Le mode choisi ci-dessus reste utilisé dans les donjons, raids, scénarios et en JcJ."
L["Options.BuffTracking.Override.Combat"] = "En combat"
L["Options.BuffTracking.Override.Combat.Desc"] = "Mode de suivi en combat. Par défaut garde le mode ci-dessus."
L["Options.BuffTracking.Override.Leveling"] = "En montée de niveau"
L["Options.BuffTracking.Override.Leveling.Desc"] =
    "Mode de suivi sous le niveau maximum. Une fois le niveau maximum atteint, le mode choisi ci-dessus est utilisé."

-- ============================================================================
-- OPTIONS: PROFILES TAB
-- ============================================================================
L["Options.ActiveProfile"] = "Profil actif"
L["Options.ActiveProfile.Desc"] =
    "Passe d'une configuration enregistrée à l'autre. Chaque personnage peut utiliser un profil différent."
L["Options.SelectProfile"] = "Choisir un profil"
L["Options.Profile"] = "Profil"
L["Options.CopyFrom"] = "Copier depuis"
L["Options.Delete"] = "Supprimer"
L["Options.PerSpecProfiles"] = "Profils par spécialisation"
L["Options.PerSpecProfiles.Desc"] = "Change automatiquement de profil quand vous changez de spécialisation."
L["Options.PerSpecProfiles.Enable"] = "Activer les profils par spécialisation"

-- ============================================================================
-- OPTIONS: IMPORT/EXPORT
-- ============================================================================
L["Options.ExportSettings"] = "Exporter les paramètres"
L["Options.ExportSettings.Desc"] = "Copiez la chaîne ci-dessous pour partager vos paramètres."
L["Options.ImportSettings"] = "Importer des paramètres"
L["Options.ImportSettings.DescPlain"] = "Collez une chaîne de paramètres ci-dessous."
L["Options.ImportSettings.Overwrite"] = "Ceci écrasera le profil actif."
L["Options.Export"] = "Exporter"
L["Options.Import"] = "Importer"
L["Options.ImportSuccess"] = "Paramètres importés avec succès !"
L["Options.FailedExport"] = "Échec de l'exportation"
L["Options.UnknownError"] = "Erreur inconnue"

-- ============================================================================
-- OPTIONS: DIALOGS
-- ============================================================================
L["Dialog.Cancel"] = "Annuler"
L["Dialog.DeleteCustomBuff"] = "Supprimer le buff personnalisé « %s » ?"
L["Dialog.DeleteProfile"] = "Supprimer le profil « %s » ? Cette action est irréversible."
L["Dialog.DeleteLoadout"] = "Supprimer le rappel de configuration « %s » ?"
L["Dialog.ResetProfile"] =
    "Réinitialiser le profil actif ?\n\nCela effacera toutes les personnalisations\ndu profil actuel et rechargera l'interface."
L["Dialog.Reset"] = "Réinitialiser"
L["Dialog.ReloadPrompt"] = "Paramètres importés avec succès !\nRecharger l'interface pour appliquer ?"
L["Dialog.Reload"] = "Recharger"
L["Dialog.ReloadLanguage"] =
    "La nouvelle langue s'applique après un rechargement de l'interface.\nRecharger maintenant ?"
L["Dialog.NewProfilePrompt"] = "Saisissez un nom pour le nouveau profil :"
L["Dialog.Create"] = "Créer"
L["Dialog.DiscordPrompt"] = "Rejoignez le Discord de BuffReminders !\nCopiez l'URL ci-dessous (Ctrl+C) :"
L["Dialog.KofiPrompt"] = "Merci de soutenir BuffReminders !\nCopiez l'URL ci-dessous (Ctrl+C) :"
L["Dialog.Close"] = "Fermer"

-- ============================================================================
-- OPTIONS: TEST / LOCK
-- ============================================================================
L["Options.LockUnlock"] = "Verrouiller / Déverrouiller"
L["Options.LockUnlock.Desc"] = "Déverrouillez pour afficher les poignées d'ancrage et déplacer les cadres de buffs."
L["Options.TestAppearance"] = "Tester l'apparence des icônes"
L["Options.TestAppearance.Desc"] =
    "Affiche les buffs choisis avec de fausses valeurs pour prévisualiser leur apparence."
L["Options.Test"] = "Test"
L["Options.StopTest"] = "Arrêter le test"
L["Options.AnchorHint"] = "Cliquez sur une ancre pour modifier son point d'ancrage ou ses coordonnées"
L["Options.Lock"] = "Verrouiller"
L["Options.Unlock"] = "Déverrouiller"

-- ============================================================================
-- OPTIONS: CUSTOM BUFF DIALOG
-- ============================================================================
L["CustomBuff.Edit"] = "Modifier le buff personnalisé"
L["CustomBuff.EditShort"] = "Modifier"
L["CustomBuff.Add"] = "Ajouter un buff personnalisé"
L["CustomBuff.AddButton"] = "+ Ajouter un buff personnalisé"
L["CustomBuff.Empty"] = "Aucun buff personnalisé. Ajoutez-en un ci-dessous."
L["CustomBuff.RestrictedNote"] =
    "WoW bloque la lecture des auras en combat, en combat de boss et en Mythique+. Le suivi par surbrillance fonctionne toujours."
L["CustomBuff.SpellIDs"] = "ID de sorts"
L["CustomBuff.AddSpellID"] = "+ Ajouter un ID de sort"
L["CustomBuff.AddItemID"] = "+ Ajouter un ID d'objet"
L["CustomBuff.PickFromAuras"] = "Choisir parmi mes buffs"

L["AuraPicker.Title"] = "Auras et ID de sorts"
L["AuraPicker.PickTitle"] = "Choisir un buff"
L["AuraPicker.Buffs"] = "Buffs"
L["AuraPicker.Debuffs"] = "Débuffs"
L["AuraPicker.SpellID"] = "ID de sort"
L["AuraPicker.Name"] = "Nom"
L["AuraPicker.Refresh"] = "Actualiser"
L["AuraPicker.CopyHint"] = "Cliquez sur une ligne ou une icône de copie, puis appuyez sur Ctrl+C."
L["AuraPicker.Stacks"] = "Cumuls"
L["AuraPicker.Source"] = "Source"
L["AuraPicker.Time"] = "Temps"
L["AuraPicker.CopyRow"] = "Copier la ligne"
L["AuraPicker.CopyField"] = "Copier"
L["AuraPicker.CopyAll"] = "Tout copier"
L["AuraPicker.ShowList"] = "Retour à la liste"
L["AuraPicker.CopyAllHint"] = "Appuyez sur Ctrl+C, puis Échap pour revenir."
L["AuraPicker.SelectedHint"] =
    "Appuyez sur Ctrl+C. Cliquez de nouveau sur la ligne ou appuyez sur Échap pour désélectionner."
L["AuraPicker.Copied"] = "Copié."
L["AuraPicker.PickHint"] = "Cliquez sur un buff pour ajouter son ID de sort."
L["AuraPicker.Restricted"] =
    "WoW masque les données d'aura en combat, en combat de boss, en Mythique+ et en JcJ. Rouvrez cette liste en dehors de ces situations."
L["AuraPicker.NoUnit"] =
    "Cette unité n'existe pas. Utilisation : /br auras [unité], par exemple /br auras target."
L["CustomBuff.Text"] = "Texte superposé"
L["CustomBuff.LineBreakHint"] = "Tapez \\n pour un retour à la ligne."

-- Custom buff dialog tabs
L["CustomBuff.Tab.Buff"] = "Buff"
L["CustomBuff.Tab.Use"] = "Utilisation"
L["CustomBuff.Tab.When"] = "Quand"

-- Custom buff dialog section headers
L["CustomBuff.Section.Track"] = "Sorts"
L["CustomBuff.Section.ShowIcon"] = "Affichage"
L["CustomBuff.Section.Who"] = "Personnage"
L["CustomBuff.Section.Items"] = "Objets"
L["CustomBuff.Section.Where"] = "Où l'afficher"
L["CustomBuff.Section.OnClick"] = "Action au clic"

-- Custom buff dialog header
L["CustomBuff.NamePlaceholder"] = "Nommez ce rappel"
L["CustomBuff.NoSpellYet"] = "Aucun sort - ajoutez un ID ci-dessous"

-- Custom buff mode toggles
L["CustomBuff.WhenActive"] = "Quand actif"
L["CustomBuff.WhenMissing"] = "Quand manquant"
L["CustomBuff.OnlyIfSpellKnown"] = "Seulement si le sort est connu"
L["CustomBuff.ShowWhen"] = "Afficher"
L["CustomBuff.Expiration.Disabled"] =
    "L'avertissement d'expiration s'applique seulement à un buff affiché quand il manque."

-- Custom buff class dropdown
L["Class.Any"] = "Toutes"
L["Class.DeathKnight"] = "Chevalier de la mort"
L["Class.DemonHunter"] = "Chasseur de démons"
L["Class.Druid"] = "Druide"
L["Class.Evoker"] = "Évocateur"
L["Class.Hunter"] = "Chasseur"
L["Class.Mage"] = "Mage"
L["Class.Monk"] = "Moine"
L["Class.Paladin"] = "Paladin"
L["Class.Priest"] = "Prêtre"
L["Class.Rogue"] = "Voleur"
L["Class.Shaman"] = "Chaman"
L["Class.Warlock"] = "Démoniste"
L["Class.Warrior"] = "Guerrier"

-- Custom buff fields
L["CustomBuff.Spec"] = "Spécialisation"
L["CustomBuff.Class"] = "Classe"
L["CustomBuff.ItemCooldown"] = "Temps de recharge"
L["CustomBuff.ItemCooldown.Any"] = "Indifférent"
L["CustomBuff.ItemCooldown.OffCooldown"] = "Disponible"
L["CustomBuff.ItemCooldown.OnCooldown"] = "En recharge"
L["CustomBuff.ItemGate"] = "Objet requis"
L["CustomBuff.ItemGate.Owned"] = "Dans les sacs ou équipé"
L["CustomBuff.ItemGate.Equipped"] = "Équipé"
L["CustomBuff.ItemGate.Bags"] = "Dans les sacs"
L["CustomBuff.ItemGate.Always"] = "Non requis"
L["CustomBuff.ItemGate.Title"] = "Contrôle d'objet"
L["CustomBuff.ItemGate.Desc"] =
    "L'icône s'affiche seulement si vous avez au moins un objet de la liste à cet endroit. Un clic sur Objet utilise cet objet."
L["CustomBuff.ItemGate.Disabled"] = "Ajoutez d'abord un ID d'objet."

-- Bar glow options
L["CustomBuff.BarGlow.WhenGlowing"] = "Détecter quand en surbrillance"
L["CustomBuff.BarGlow.WhenNotGlowing"] = "Détecter quand pas en surbrillance"
L["CustomBuff.BarGlow.Disabled"] = "Désactivé"
L["CustomBuff.BarGlow"] = "Surbrillance de barre"
L["CustomBuff.BarGlow.Title"] = "Repli sur la surbrillance de la barre d'action"
L["CustomBuff.BarGlow.Desc"] =
    "Détection de repli par la surbrillance des sorts de la barre d'action en M+/JcJ/combat, quand l'API des buffs est restreinte. Désactivez si vous voulez seulement suivre la présence du buff."

-- Ready check / level
L["CustomBuff.ReadyCheckOnly"] = "Seulement lors d'un appel"
L["CustomBuff.Level"] = "Niveau"
L["CustomBuff.Level.Any"] = "Tout niveau"
L["CustomBuff.Level.Max"] = "Niveau maximum seulement"
L["CustomBuff.Level.BelowMax"] = "Sous le niveau maximum"
L["CustomBuff.Content"] = "Contenu"

-- Click action
L["CustomBuff.Action.None"] = "Aucune"
L["CustomBuff.Action.Spell"] = "Sort"
L["CustomBuff.Action.Item"] = "Objet"
L["CustomBuff.Action.Macro"] = "Macro"
L["CustomBuff.Action.OnClick"] = "Exécute"
L["CustomBuff.Action.Title"] = "Action au clic"
L["CustomBuff.Action.Desc"] =
    "Ce qui se passe quand vous cliquez sur cette icône de buff. Sort lance un sort, Objet utilise un objet, Macro exécute une commande de macro."
L["CustomBuff.Action.MacroHint"] = "ex. /use item:12345\\n/use 13"
L["CustomBuff.Action.SpellID"] = "ID de sort"
L["CustomBuff.ItemIDs"] = "ID d'objets"
L["CustomBuff.Action.MacroText"] = "Macro"
L["CustomBuff.Action.SpellHint"] =
    "Peut différer du sort suivi. Suivez le buff, lancez la technique."
L["CustomBuff.Action.ItemHint"] = "Un clic utilise le premier objet de la liste Objets que vous avez."
L["CustomBuff.Action.NoneHint"] =
    "Un clic lance le sort suivi si vous le connaissez et que Clic pour lancer est activé."

-- Save/Cancel/Delete
L["CustomBuff.Save"] = "Enregistrer"
L["CustomBuff.ValidateError"] = "Ajoutez un ID de sort valide pour enregistrer."

-- Share one custom buff
L["CustomBuff.Share.Export"] = "Exporter"
L["CustomBuff.Share.ExportTitle"] = "Exporter le buff personnalisé"
L["CustomBuff.Share.ExportDesc"] = "Copiez la chaîne ci-dessous et donnez-la à un autre joueur."
L["CustomBuff.Share.Import"] = "Importer"
L["CustomBuff.Share.ImportTitle"] = "Importer un buff personnalisé"
L["CustomBuff.Share.ImportDesc"] =
    "Collez une chaîne de buff personnalisé ci-dessous. L'importation ajoute une nouvelle entrée."
L["CustomBuff.Share.Invalid"] = "Ce n'est pas une chaîne de buff personnalisé."
L["CustomBuff.Share.ImportDisabled"] = "Collez d'abord une chaîne de buff personnalisé."
L["CustomBuff.Share.MacroWarning"] =
    "Un clic sur ce buff exécute la macro ci-dessus. Importez-le seulement depuis une source de confiance."
L["CustomBuff.Share.Spells"] = "Sorts :"
L["CustomBuff.Share.Runs"] = "Le clic exécute :"
L["CustomBuff.Share.Items"] = "Objets :"

-- Custom buff status
L["CustomBuff.NotFound"] = "Introuvable"
L["CustomBuff.NotFoundRetry"] = "Introuvable (réessayez)"
L["CustomBuff.Error"] = "Erreur :"

-- ============================================================================
-- OPTIONS: DISCORD
-- ============================================================================
L["Options.JoinDiscord"] = "Rejoindre le Discord"
L["Options.JoinDiscord.Title"] = "Cliquez pour le lien d'invitation"
L["Options.JoinDiscord.Desc"] = "Des retours, des idées ou des bugs à signaler ?\nRejoignez le Discord !"

-- ============================================================================
-- OPTIONS: KO-FI
-- ============================================================================
L["Options.SupportKofi"] = "Soutenir sur Ko-fi"
L["Options.SupportKofi.Title"] = "Cliquez pour le lien"
L["Options.SupportKofi.Desc"] = "BuffReminders vous plaît ?\nPensez à soutenir son développement sur Ko-fi !"

-- ============================================================================
-- OPTIONS: CUSTOM ANCHOR FRAMES
-- ============================================================================
L["Options.CustomAnchorFrames.Desc"] =
    "Ajoute un nom de cadre global (ex. MyAddon_PlayerFrame) à la liste des ancres. Les cadres absents sont ignorés."
L["Options.CustomAnchorFrames.PickNote"] = "Le bouton Choisir ajoute des cadres à cette liste."
L["Options.Add"] = "Ajouter"
L["Options.New"] = "Nouveau"
L["Options.ResetToDefaults"] = "Valeurs par défaut"

-- ============================================================================
-- OPTIONS: MISC
-- ============================================================================
L["Options.Off"] = "Désactivé"
L["Options.Auto"] = "Auto"
L["Options.Min"] = "min"

-- ============================================================================
-- COMPONENTS (UI/Components.lua)
-- ============================================================================
-- Content filter tooltip
L["Content.ClickToFilter"] = "Cliquez pour filtrer par difficulté %s"
L["Content.ClickToToggleVisibility"] = "Cliquez pour afficher ou masquer dans : %s"

-- Width and height link
L["DimensionLink.Link"] = "Lier largeur et hauteur"
L["DimensionLink.Unlink"] = "Délier largeur et hauteur"
L["DimensionLink.Desc"] = "Une fois liées, modifier l'une met à jour les deux."

-- Mover labels
L["Mover.AnchorGrowth"] = "Ancre · Croissance %s"
L["Mover.AnchorGrowthFrame"] = "Ancre · Croissance %s · > %s"
-- Anchor dropdown: owner (Blizzard, Cell, ...) and role. French puts the role first.
L["Mover.AnchorFrameEntry"] = "%2$s (%1$s)"
L["Mover.UnitFrameEntry"] = "%s (%s)"
L["Mover.Role.Player"] = "Cadre du joueur"
L["Mover.Role.Target"] = "Cadre de la cible"
L["Mover.Role.Focus"] = "Cadre de la focalisation"
L["Mover.Role.Pet"] = "Cadre du familier"
L["Mover.Role.Party"] = "Cadres du groupe"
L["Mover.Role.Raid"] = "Cadres de raid"
L["Mover.Role.Boss"] = "Cadre du boss"
L["Mover.Frame.Minimap"] = "Minicarte"
L["Mover.Frame.ObjectiveTracker"] = "Suivi des objectifs"
L["Mover.PickFrame"] = "Choisir"
L["Mover.PickHint"] = "Pointez un cadre et cliquez dessus. Clic droit ou Échap pour annuler."
L["Mover.PickNone"] = "Aucun cadre sous le curseur"
L["Mover.Frame.EssentialCooldowns"] = "Temps de recharge essentiels"
L["Mover.Frame.UtilityCooldowns"] = "Temps de recharge utilitaires"
L["Mover.Frame.TrackedBuffIcons"] = "Icônes des buffs suivis"
L["Mover.Frame.TrackedBuffBars"] = "Barres des buffs suivis"
L["Mover.AnchorHidden"] = "(masqué)"
L["Mover.AnchorNotFound"] = "(introuvable)"

-- Pet labels
L["Pet.SpiritBeast"] = "Bête spirituelle"

-- Appearance grid labels
L["Appearance.Width"] = "Largeur"
L["Appearance.Height"] = "Hauteur"
L["Appearance.Zoom"] = "Zoom"
L["Appearance.Border"] = "Bordure"
L["Appearance.Spacing"] = "Espacement"
L["Appearance.Alpha"] = "Opacité"
L["Appearance.CountSize"] = "Taille du compte"
L["Appearance.MissingSize"] = "Taille du libellé manquant"
L["Appearance.CaptionSize"] = "Taille de la légende"
L["Appearance.CaptionSize.Desc"] = "Taille de police du texte BUFF ! et des noms de configuration."

-- Slider tooltip
L["Component.AdjustValue"] = "Ajuster la valeur"
L["Component.AdjustValue.Desc"] = "Cliquez pour saisir ou utilisez la molette"
L["Component.AdjustValue.ClickHint"] = "Cliquez sur le nombre pour saisir une valeur précise"

-- Disabled-control explanations
L["Component.DisabledReason.Title"] = "Pourquoi est-ce désactivé ?"
L["DisabledReason.OverrideSection"] = "Activez d'abord « Remplacer » en haut de cette section."
L["DisabledReason.CombatOverride"] =
    "Le masquage « En combat » est activé plus haut : rien ne s'affiche en combat et cette exception n'aurait aucun effet.\nDécochez-le pour utiliser une exception de suivi en combat."
L["DisabledReason.LevelingOverride"] =
    "« En montée de niveau » est coché dans Masquer quand ci-dessus : rien ne s'affiche en montée de niveau. Décochez-le pour utiliser ceci."
L["DisabledReason.ExpiringInCombat"] =
    "Le masquage « En combat » est activé : tout est déjà masqué en combat."
L["DisabledReason.HealthstoneThreshold"] = "Activez d'abord « Avertir quand il en reste peu »."
L["DisabledReason.ClickToCast"] = "Activez d'abord « Clic pour lancer »."
L["DisabledReason.ShowWithoutItems"] = "Activez d'abord « Afficher même si absent des sacs »."
L["DisabledReason.PetLabelsOff"] = "Choisissez d'abord une position pour « Libellés de familier »."
L["DisabledReason.OverrideRow"] = "Cochez d'abord « Remplacer » sur cette ligne."
L["DisabledReason.RaidClickToCast"] =
    "Nécessite « Clic pour lancer » activé pour les buffs de raid (page Par défaut, ou l'exception Interaction de l'onglet Raid)."

-- Direction labels
L["Direction.Left"] = "Gauche"
L["Direction.Center"] = "Centre"
L["Direction.Right"] = "Droite"
L["Direction.Up"] = "Haut"
L["Direction.Down"] = "Bas"
L["Direction.Label"] = "Direction"

-- Content visibility
L["Content.ShowIn"] = "Afficher dans :"

-- Content toggle definitions
L["Content.OpenWorld"] = "Monde extérieur"
L["Content.Housing"] = "Logis"
L["Content.Scenarios"] = "Scénarios (gouffres, Tourment, etc.)"
L["Content.Dungeons"] = "Donjons (M+ compris)"
L["Content.AnyDungeon"] = "Donjons"
L["Content.Raids"] = "Raids"
L["Content.PvP"] = "JcJ (arène et champs de bataille)"

-- Scenario difficulty
L["Content.Delves"] = "Gouffres"
L["Content.OtherScenarios"] = "Autres scénarios (Tourment, etc.)"

-- Dungeon difficulty
L["Content.NormalDungeons"] = "Donjons normaux"
L["Content.HeroicDungeons"] = "Donjons héroïques"
L["Content.MythicDungeons"] = "Donjons mythiques"
L["Content.MythicPlus"] = "Clés mythiques+"
L["Content.TimewalkingDungeons"] = "Donjons des Marcheurs du temps"
L["Content.FollowerDungeons"] = "Donjons avec sujets"

-- Raid difficulty
L["Content.LFR"] = "Recherche de raid"
L["Content.NormalRaids"] = "Raids normaux"
L["Content.HeroicRaids"] = "Raids héroïques"
L["Content.MythicRaids"] = "Raids mythiques"
L["Content.Raids40"] = "Raids à 40 joueurs"
L["Content.Raids20"] = "Raids à 20 joueurs"

-- PvP types
L["Content.Arena"] = "Arène"
L["Content.Battlegrounds"] = "Champs de bataille"
