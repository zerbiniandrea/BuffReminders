local _, BR = ... -- luacheck: ignore 211
BR.translatedLocales.zhTW = "繁體中文"
if BR.locale ~= "zhTW" then
    return
end

local L = BR.L -- luacheck: ignore 211
-- Credit by BlueNightSky

-- ============================================================================
-- CATEGORY LABELS
-- ============================================================================
L["Category.Raid"] = "團隊增益"
L["Category.Presence"] = "職業增益"
L["Category.Targeted"] = "指向性增益"
L["Category.Self"] = "自身增益"
L["Category.Pet"] = "寵物"
L["Category.Consumable"] = "消耗品"
L["Category.Utility"] = "功能"
L["Category.Custom"] = "自訂"
L["Category.Loadout"] = "天賦構建"

-- Long form (used in Options section headers)
L["Category.RaidBuffs"] = "團隊增益"
L["Category.TargetedBuffs"] = "指向性增益"
L["Category.Consumables"] = "消耗品"
L["Category.UtilityReminders"] = "功能提醒"
L["Category.PresenceBuffs"] = "職業增益"
L["Category.SelfBuffs"] = "自身增益"
L["Category.PetReminders"] = "寵物提示"
L["Category.CustomBuffs"] = "自訂增益"
L["Category.LoadoutReminders"] = "天賦構建提醒"

-- Category notes
L["Category.RaidNote"] = "（全小隊或團隊生效）"
L["Category.TargetedNote"] = "（施放於其他目標的增益）"
L["Category.ConsumableNote"] = "（藥水、食物、符文、刀油）"
L["Category.UtilityNote"] = "(雜務以及非增益的提醒)"
L["Category.PresenceNote"] = "（至少需要一人）"
L["Category.SelfNote"] = "（僅對自己施放的增益）"
L["Category.CustomNote"] = "（按法術ID追蹤增益或高亮）"
L["Category.LoadoutNote"] = "(當我的裝備或天賦與內容不符時提醒我)"
L["Category.LoadoutTLXNote"] = "已偵測到天賦構建範例 - 它的構建出現在天賦構建選擇器中。"

-- Loadout reminders
L["Loadout.Add"] = "新增天賦構建提醒"
L["Loadout.Edit"] = "編輯天賦構建提醒"
L["Loadout.AddButton"] = "+ 添加天賦構建提醒"
L["Loadout.Empty"] = "尚未有天賦構建提醒。下面新增一個。"
L["Loadout.Expect"] = "預計"
L["Loadout.Applies"] = "套用至"
L["Loadout.Content"] = "內容"
L["Loadout.Requirement"] = "需求"
L["Loadout.EquipmentSet"] = "裝備套裝"
L["Loadout.TalentSpell"] = "天賦法術ID"
L["Loadout.NoSets"] = "未找到裝備套裝。在此角色視窗先建立一個 (裝備管理)。"
L["Loadout.NoSetSelected"] = "先選擇一個裝備套裝。"
L["Loadout.NoLoadouts"] = "此專精沒有儲存的天賦構建。"
L["Loadout.NoLoadoutSelected"] = "先選擇一個天賦構建。"
L["Loadout.TLXTag"] = "|cff9d9d9d(構建範例)|r"
L["Loadout.InvalidSpell"] = "法術ID不存在。請使用天賦的法術ID。"
L["Loadout.CombatBlocked"] = "無法在戰鬥中更換裝備或天賦。"
L["Loadout.EquipFailed"] = "無法穿上裝備套裝，請確認套裝中的每件裝備都在背包裡。"
L["Loadout.OpenTalentsFailed"] = "無法開啟天賦視窗，請手動開啟以修正提醒。"
L["Loadout.Instances"] = "%d 副本"
L["Loadout.LimitRaids"] = "只有指定的團隊副本"
L["Loadout.LimitDungeons"] = "只有指定的地下城"
-- Binding label: spec + class, e.g. "Protection Warrior" (reorder for your locale).
L["Loadout.SpecClass"] = "%s %s"
L["Loadout.Require.Gear"] = "裝備套裝"
L["Loadout.Require.Talent"] = "天賦"
L["Loadout.Require.TalentOption"] = "天賦或已知法術"
L["Loadout.Require.Loadout"] = "天賦構建"
-- On-icon "what's wrong" tags (newline wraps them to two lines on the icon)
L["Loadout.Tag.Gear"] = "錯誤\n裝備"
L["Loadout.Tag.Talent"] = "缺少\n天賦"
L["Loadout.Tag.Loadout"] = "錯誤\n構建"

-- ============================================================================
-- BUFF OVERLAY TEXT
-- ============================================================================
-- These must be kept very short (2-4 chars per line) to fit on small icons.
L["Overlay.NoDrPoison"] = "沒有\n毒藥"
L["Overlay.NoAura"] = "沒有\n光環"
L["Overlay.Duplicate"] = "重複"
L["Overlay.NoStone"] = "沒有\n糖"
L["Overlay.NoGem"] = "沒有\n寶石"
L["Overlay.NoWater"] = "沒有\n水"
L["Overlay.NoSoulstone"] = "沒有\n靈魂石"
L["Overlay.NoSoulstoneInBags"] = "背包中\n無靈魂石"
L["Overlay.UseScroll"] = "使用\n卷軸"
L["Overlay.UseStaff"] = "使用\n法杖"
L["Overlay.NoFaith"] = "沒有\n信標"
L["Overlay.NoLight"] = "沒有\n信標"
L["Overlay.NoES"] = "沒有\n大地盾"
L["Overlay.NoSource"] = "沒有\n魔源"
L["Overlay.NoScales"] = "沒有\n鱗片"
L["Overlay.NoLink"] = "沒有\n共生"
L["Overlay.NoWeyrnstone"] = "沒有\n龍隊石"
L["Overlay.NoTimeless"] = "沒有\n永恆"
L["Overlay.NoAttune"] = "沒有\n同調"
L["Overlay.NoFamiliar"] = "沒有\n魔寵"
L["Overlay.DropWell"] = "置放\n靈魂井"
L["Overlay.DropTable"] = "置放\n餐桌"
L["Overlay.Repair"] = "修理\n裝備"
L["Overlay.RepairLabel"] = "修理"
L["Overlay.Reagents"] = "材料\n不足"
L["Overlay.ReagentLabel"] = "材料"
L["Overlay.Ammo"] = "彈藥\n不足"
L["Overlay.AmmoLabel"] = "彈藥"
L["Overlay.EquipAmmo"] = "裝備\n彈藥"
L["Overlay.DriveBy"] = "增益\n目標"
L["Overlay.NoTracking"] = "沒有\n跟蹤"
L["Overlay.SleepingBag"] = "睡\n袋"
L["Overlay.CampSit"] = "坐下"
L["Overlay.CampUpgrade"] = "坐下？"
L["Overlay.CampKit"] = "營地"
L["Overlay.NoGrim"] = "沒有\n魔典"
L["Overlay.NoSacrifice"] = "沒有\n犧牲"
L["Overlay.BurningRush"] = "燃燒狂奔"
L["Overlay.NoRite"] = "沒有\n儀式"
L["Overlay.ApplyPoison"] = "上毒藥"
L["Overlay.NoForm"] = "沒有\n形態"
L["Overlay.NoEL"] = "沒有\n大地生命"
L["Overlay.NoFT"] = "沒有\n火舌"
L["Overlay.NoTG"] = "沒有\n喚潮者"
L["Overlay.NoWF"] = "沒有\n風怒"
L["Overlay.NoSelfES"] = "自身沒有\n大地盾"
L["Overlay.NoShield"] = "沒有\n護盾"
L["Overlay.NoImbue"] = "沒有\n灌注"
L["Overlay.FindLeyline"] = "尋找\n地脈"
L["Overlay.NoPet"] = "沒有\n寵物"
L["Overlay.PassivePet"] = "寵物\n被動"
L["Overlay.WrongPet"] = "寵物\n錯誤"
L["Overlay.FeedPet"] = "餵食\n寵物"
L["Overlay.WrongStance"] = "錯誤\n姿態"
L["Overlay.WrongForm"] = "錯誤\n形態"
L["Overlay.WrongAura"] = "錯誤\n光環"
L["Overlay.NoAspect"] = "沒有\n型態"
L["Overlay.NoArmor"] = "沒有\n護甲"
L["Overlay.NoRighteousFury"] = "沒有\n怒氣"
L["Overlay.NoInnerFire"] = "沒有\n心靈\n之火"
L["Overlay.NoShadowguard"] = "沒有\n暗影\n守衛"
L["Overlay.NoDetectInvisibility"] = "無\n偵測\n隱形"
L["Overlay.NoTouchOfWeakness"] = "沒有\n虛弱\n之觸"
L["Overlay.NoThorns"] = "沒有\n荊棘術"
L["Overlay.NoOath"] = "沒有\n誓言"
L["Overlay.NoFireShield"] = "沒有\n火焰\n之盾"
L["Overlay.NoFearWard"] = "沒有\n恐懼\n守衛"
L["Overlay.NoBuff"] = "沒有\n增益"
L["Overlay.NoRune"] = "沒有\n符文"
L["Overlay.DKWrongRune"] = "符文\n錯誤"
L["Overlay.DKWrongRuneOH"] = "副手\n符文\n錯誤"
L["Overlay.NoFlask"] = "沒有\n精鍊"
L["Overlay.NoElixir"] = "沒有\n藥劑"
L["Overlay.NoMiscConsumable"] = "沒有\n其他\n增益"
L["Overlay.NoFood"] = "沒有\n食物"
L["Overlay.NoMageFood"] = "法師\n餐點桌"
L["Overlay.NoWeaponBuff"] = "沒有\n武器增益"
L["Overlay.Buff"] = "補BUFF"
L["Overlay.MinutesFormat"] = "%d分"
L["Overlay.LessThanOneMinute"] = "<1分"
L["Overlay.SecondsFormat"] = "%d秒"

-- ============================================================================
-- CONSUMABLE STAT LABELS (icon overlays, keep very short)
-- ============================================================================
L["Label.Crit"] = "致命"
L["Label.Haste"] = "加速"
L["Label.Versatility"] = "臨機"
L["Label.Mastery"] = "精通"
L["Label.Stamina"] = "耐力"
L["Label.Healing"] = "治療"
L["Label.Random"] = "隨機"
L["Label.Speed"] = "速度"
L["Label.Feast"] = "大餐"
L["Label.HasteShort"] = "速"
L["Label.VersatilityShort"] = "臨"
L["Label.MasteryShort"] = "精"
L["Label.CritVers"] = "致/臨"
L["Label.MasteryCrit"] = "精/致"
L["Label.MasteryVers"] = "精/臨"
L["Label.MasteryHaste"] = "精/速"
L["Label.HasteCrit"] = "速/致"
L["Label.HasteVers"] = "速/臨"
L["Label.StaminaStr"] = "耐/力"
L["Label.StaminaAgi"] = "耐/敏"
L["Label.StaminaInt"] = "耐/智"
L["Label.HighPrimary"] = "高主屬"
L["Label.HighSecondary"] = "高次屬"
L["Label.MidPrimary"] = "中主屬"
L["Label.LowPrimary"] = "低主屬"
L["Label.LowSecondary"] = "低次屬"
L["Label.Agility"] = "敏"
L["Label.AgilityCrit"] = "敏/致"
L["Label.AgilityIntellect"] = "敏/智"
L["Label.Armor"] = "護甲"
L["Label.AttackPower"] = "攻強"
L["Label.Dodge"] = "閃避"
L["Label.Fire"] = "火焰"
L["Label.Fishing"] = "釣魚"
L["Label.Frost"] = "冰霜"
L["Label.Health"] = "HP"
L["Label.HealthArmor"] = "HP/護甲"
L["Label.HealthRegen"] = "Hp5"
L["Label.Herbalism"] = "草藥"
L["Label.Hit"] = "命中"
L["Label.Expertise"] = "經驗"
L["Label.Holy"] = "神聖"
L["Label.Intellect"] = "智"
L["Label.IntellectCrit"] = "智/致"
L["Label.IntellectSpirit"] = "智/精"
L["Label.Mana"] = "法力"
L["Label.ManaRegen"] = "Mp5"
L["Label.Nature"] = "自然"
L["Label.Regeneration"] = "恢復"
L["Label.Resistance"] = "抗性"
L["Label.Shadow"] = "暗影"
L["Label.SpellPower"] = "法強"
L["Label.Spirit"] = "精"
L["Label.SpiritCrit"] = "精/致"
L["Label.StaminaSpirit"] = "耐/精"
L["Label.Strength"] = "力"
L["Label.StrengthAgility"] = "力/敏"
L["Label.StrengthCrit"] = "力/致"
L["Label.WeaponDamage"] = "傷害"
L["Badge.Hearty"] = "澎"
L["Badge.Fleeting"] = "普"
L["Badge.Cauldron"] = "鍋"

-- ============================================================================
-- BUFF NAMES
-- ============================================================================
-- Raid
L["Buff.ArcaneIntellect"] = "祕法智力"
L["Buff.BattleShout"] = "戰鬥怒吼"
L["Buff.BlessingOfTheBronze"] = "青銅龍的祝福"
L["Buff.MarkOfTheWild"] = "野性印記"
L["Buff.PowerWordFortitude"] = "真言術：韌"
L["Buff.Skyfury"] = "天怒"
L["Buff.DivineSpirit"] = "神聖靈魂"
L["Buff.ShadowProtection"] = "暗影防護"
-- Presence
L["Buff.AtrophicNumbingPoison"] = "萎縮/麻痺毒藥"
L["Buff.DevotionAura"] = "虔誠光環"
L["Buff.Soulstone"] = "靈魂石"
-- Targeted
L["Buff.BeaconOfFaith"] = "虔信信標"
L["Buff.BeaconOfLight"] = "聖光信標"
L["Buff.BlisteringScales"] = "極熾鱗片"
L["Buff.EarthShield"] = "大地之盾"
L["Buff.SourceOfMagic"] = "魔力之源"
L["Buff.SymbioticRelationship"] = "共生關係"
L["Buff.Timelessness"] = "永恆不朽"
L["Buff.Weyrnstone"] = "龍隊石"
-- Self
L["Buff.ArcaneFamiliar"] = "秘法魔寵"
L["Buff.Attunement"] = "黑曜同調"
L["Buff.CreateSoulwell"] = "製造靈魂之井"
L["Buff.RefreshmentTable"] = "餐點桌"
L["Buff.RepairGear"] = "修理裝備"
L["Buff.LowReagents"] = "材料不足"
L["Buff.LowAmmo"] = "彈藥不足"
L["Buff.DriveByBuffs"] = "槍彈增益"
L["Buff.Tracking"] = "追蹤中"
L["Buff.SleepingBag"] = "舒適的睡袋"
L["Buff.Camp"] = "營地增益"
L["Buff.DruidForm"] = "德魯伊形態"
L["Buff.DemonicSacrificeSoulLink"] = "魔性犧牲 & 靈魂鏈結"
L["Buff.WarlockStone"] = "法術石 / 火焰石"
L["Buff.Spellstone"] = "法術石"
L["Buff.Firestone"] = "火焰石"
L["Buff.GrimoireOfSacrifice"] = "犧牲魔典"
L["Buff.BurningRush"] = "燃燒狂奔"
L["Buff.RiteOfAdjuration"] = "裁決儀式"
L["Buff.RiteOfSanctification"] = "聖化儀式"
L["Buff.RoguePoisons"] = "盜賊毒藥"
L["Buff.RuneforgeMH"] = "符文熔爐(主手)"
L["Buff.RuneforgeOH"] = "符文熔爐(副手)"
L["Buff.Shadowform"] = "暗影型態"
L["Buff.EarthlivingWeapon"] = "大地生命武器"
L["Buff.FlametongueWeapon"] = "火舌武器"
L["Buff.TidecallersGuard"] = "喚潮者之禦"
L["Buff.WindfuryWeapon"] = "風怒武器"
L["Buff.RockbiterWeapon"] = "石化武器"
L["Buff.FrostbrandWeapon"] = "冰封武器"
L["Buff.EarthShieldSelf"] = "自身大地之盾"
L["Buff.WaterLightningShield"] = "水/閃電之盾"
L["Buff.ShieldNoTalent"] = "盾(無天賦)"
-- Pet
L["Buff.PetPassive"] = "寵物被動"
L["Buff.HunterPet"] = "獵人寵物"
L["Buff.PetHappiness"] = "寵物快樂值"
L["Buff.UnholyGhoul"] = "穢邪食屍鬼"
L["Buff.WarlockDemon"] = "術士惡魔"
L["Buff.WrongDemon"] = "錯誤惡魔"
L["Buff.WarriorStance"] = "戰士姿態"
L["Buff.PaladinAura"] = "聖騎士光環"
L["Buff.PaladinBlessing"] = "聖騎士祝福"
L["Buff.HunterAspect"] = "獵人形態"
L["Buff.TrueshotAura"] = "強擊光環"
L["Buff.MageArmor"] = "霜/冰/魔甲術"
L["Buff.RighteousFury"] = "正義之怒"
L["Buff.InnerFire"] = "心靈之火"
L["Buff.Shadowguard"] = "暗影守衛"
L["Buff.TouchOfWeakness"] = "虛弱之觸"
L["Buff.ShamanImbue"] = "薩滿武器灌注"
L["Buff.MageImbueScroll"] = "法師灌注卷軸"
L["Buff.SkyborneAttunement"] = "同調 / 充能 (天裔)"
L["Buff.WarlockArmor"] = "惡魔皮膚/護甲"
L["Buff.DetectInvisibility"] = "偵測隱形"
L["Buff.Thorns"] = "荊棘術"
L["Buff.OathOfLight"] = "誓言之光"
L["Buff.FireShield"] = "火焰之盾"
L["Buff.FearWard"] = "恐懼守衛"
-- Consumable
L["Buff.AugmentRune"] = "增強符文"
L["Buff.Flask"] = "精鍊"
L["Buff.Elixir"] = "藥劑"
L["Buff.MiscConsumable"] = "其他消耗品"
L["Buff.DelveFood"] = "探究食物"
L["Buff.Food"] = "食物"
L["Buff.MageFood"] = "法師餐點"
L["Buff.Healthstone"] = "治療石"
L["Buff.ManaGem"] = "法力寶石"
L["Buff.ConjuredFood"] = "魔法食品"
L["Buff.ConjuredWater"] = "魔法水"
L["Buff.SoulstoneItem"] = "靈魂石 (背包中)"
L["Buff.Scroll"] = "卷軸"
L["Buff.HeadmastersCharge"] = "院長之杖"
L["Buff.Weapon"] = "武器"
L["Buff.WeaponOH"] = "武器(副手)"

-- ============================================================================
-- BUFF GROUP DISPLAY NAMES
-- ============================================================================
L["Group.Beacons"] = "聖光信標"
L["Group.DKRunes"] = "DK符文"
L["Group.ShamanImbues"] = "薩滿武器灌魔"
L["Group.PaladinRites"] = "聖騎士儀式"
L["Group.Pets"] = "寵物"
L["Group.ShamanShields"] = "薩滿護盾"
L["Group.WeaponBuff"] = "武器增益"

-- ============================================================================
-- BUFF INFO TOOLTIPS
-- ============================================================================
L["Tooltip.MayShowExtraIcon"] = "可能顯示額外圖示"
L["Tooltip.MayShowExtraIcon.Desc"] =
    "在施放此法術之前，該提示可能會與水之護盾/閃電之盾提示同時出現。因為系統無法確定你是想對自己施放大地之盾，還是想給隊友施放大地之盾的同時給自己施放水之護盾/閃電之盾。"
L["Tooltip.PaladinDuplicate"] = "重複檢查"
L["Tooltip.PaladinAuraDuplicate.Desc"] =
    "當其他聖騎士已經給你相同類型的光環時，會發出警告。如果該光環行有備用光環，則會提示你選擇備用光環。"
L["Tooltip.DriveBy.Desc"] =
    "在非戰鬥狀態下，當目標是隊伍外的友方玩家且缺少你提供的增益效果時，會顯示此資訊。點擊即可施放最適合的增益效果。"
L["Tooltip.SleepingBag.Desc"] = "僅在等級低於最高等級時顯示。在戰鬥中、城市和旅館中隱藏。會在「休息充足」效果結束前發出警告。在睡袋中休息時，圖示會倒數顯示下一層「休息充足」效果的持續時間。當「休息充足」效果達到3層時，會倒數計時顯示下次刷新時間。"
L["Tooltip.Scroll.Desc"] = "當你的背包裡有你職業使用的捲軸，但你沒有獲得該捲軸的增益效果時，就會顯示出來。如果某個職業增益效果（例如奧術智慧）會取代該捲軸，則會隱藏它。"
L["Tooltip.InstanceEntryReminder"] = "副本進本提示"
L["Tooltip.InstanceEntryReminder.Desc"] =
    "進入地下城時會短暫顯示放置靈魂井的提示。施放法術或30秒後將消失。"
L["Tooltip.MageFood"] = "僅限治療者"
L["Tooltip.MageFood.Desc"] = "只有當你玩治療時才顯示"
L["Tooltip.TankHint"] = "(坦克)"
L["Tooltip.TankTarget"] = "坦克目標"
L["Tooltip.ThornsTank.Desc"] =
    "檢查你的坦克；若沒有坦克，則檢查你本人。小鬼的「火焰之盾」也算在內。"
L["Tooltip.FireShieldTank.Desc"] =
    "當你的小鬼在場時會顯示。會偵測隊伍裡的坦克。若無坦克，則會偵測你自己。「荊棘術」也包含在內。"
L["Tooltip.DemonSetup"] = "惡魔配置"
L["Tooltip.DemonSetup.Desc"] =
    "展示惡魔配置的下一步。使用靈魂鏈接，將你的惡魔鏈接起來。使用惡魔契約，犧牲一個惡魔，召喚另一個惡魔，然後連結它。"
L["BuffTooltip.ProvidedBy"] = "由 %s 提供"

-- ============================================================================
-- GLOW TYPE NAMES
-- ============================================================================
L["Glow.Pixel"] = "像素"
L["Glow.AutoCast"] = "自動施放"
L["Glow.Border"] = "邊框"
L["Glow.Proc"] = "觸發"

-- ============================================================================
-- CORE
-- ============================================================================
L["Core.Any"] = "任意"
L["Core.TalentGroup.Primary"] = "主要"
L["Core.TalentGroup.Secondary"] = "次要"

-- ============================================================================
-- PROFILES
-- ============================================================================
L["Profile.SwitchQueued"] = "脫離戰鬥後將切換設定檔。"
L["Profile.Switched"] = "已切換至設定檔 '%s'。"

-- ============================================================================
-- MOVERS
-- ============================================================================
L["Mover.SetPosition"] = "設定位置"
L["Groups.Main"] = "主要"
L["Mover.AnchorFrame"] = "定位點框架"
L["Mover.AnchorPoint"] = "定位點位置"
L["Mover.Screen"] = "螢幕"
L["Mover.Apply"] = "套用"
L["Mover.GroupEmpty"] = "%s (空)"
L["Mover.DragTooltip"] = "拖動以調整位置"
L["Mover.DragHint"] = "拖曳方框以移動其中的提醒。"

-- ============================================================================
-- GROUPS PAGE
-- ============================================================================
L["Groups.Note"] =
    "「群組」是一組圖示，在螢幕上有其專屬的位置與版面配置。若想在其他地方顯示特定提醒，請將它們移至新的群組。"
L["Groups.New"] = "新群組"
L["Groups.DefaultName"] = "群組 %d"
L["Groups.Rename"] = "重命名"
L["Groups.Manage"] = "管理"
L["Groups.RenameEntry"] = "重命名..."
L["Groups.DuplicateLayout"] = "包含此佈局的新群組"
L["Groups.DeleteEntry"] = "刪除群組..."
L["Groups.CopyName"] = "%s 複製"
L["Groups.Show"] = "顯示"
L["Groups.Show.Desc"] = "「關閉」會隱藏框架及其中的所有成員。這些成員仍會保留在此群組內。"
L["Groups.Hidden"] = "隱藏"
L["Groups.HiddenSummary"] = "隱藏：%s"
L["Groups.Sort"] = "順序"
L["Groups.Sort.Fixed"] = "如所列"
L["Groups.Sort.Missing"] = "缺少優先"
L["Groups.Sort.Expiring"] = "到期優先"
L["Groups.Sort.Ties"] = "若出現並列情形，則維持下方列表的順序。"
L["Groups.Empty"] = "目前尚無提醒。在另一個群組的列上使用「移至」。"
L["Groups.MoveUp"] = "上移"
L["Groups.MoveDown"] = "下移"
L["Groups.MoveTo"] = "移至"
L["Groups.MoveTo.Desc"] =
    "將 %s 中未歸入任何群組的增益進行移動。若要移動某個增益效果，請在「提醒」頁面的設定中，為其指定「群組」。"
L["Groups.MoveTo.UserDesc"] = "移動 %s 的所有提醒。"
L["Groups.BuffOf"] = "%s 增益"
L["Groups.BuffOfOff"] = "%s 增益，關閉"
L["Groups.CategoryShowsIn"] = "其類別顯示於 %s。"
L["Groups.BuffElsewhere"] = "%s 中的1個增益"
L["Groups.BuffsElsewhere"] = "%s 中的%d個增益"
L["Groups.BuffsElsewhereMany"] = "其他隊伍中的%d個增益"
L["Groups.BuffInGroup"] = "%s：%s"
L["Groups.WithCategory"] = "包含其類別 (%s)"
L["Groups.Here"] = "%s (這裡)"
L["Groups.Off"] = "%s (關閉)"
L["Groups.NewGroupEntry"] = "新群組..."
L["Groups.PerRow"] = "每列%d個"
L["Groups.OneRow"] = "一列"
L["Groups.SummaryPart"] = "%s：%s"
L["Groups.CustomAnchors"] = "自訂定位"
L["Groups.NoAnchorFrame"] = "先選一個定位框架。"
L["Groups.Group"] = "群組"
L["Groups.Group.BuffDesc"] = "選擇一個群組，以便將此增益效果顯示在所屬類別之外。"
L["Groups.EditLink"] = "編輯群組"
-- %s is the group name
L["BuffRow.Glyph.Group"] = "群組：%s"
-- %s is the group name
L["BuffRow.Glyph.GroupOff"] = "%s 為關閉，因此不會顯示此增益。"
L["Dialog.RenameGroup"] = '群組「%s」的新名稱：'
L["Dialog.DeleteGroup"] =
    '刪除群組「%s」嗎？其中的類別將移至「主要」，而增益效果則會歸回各自類別所屬的群組。'

-- ============================================================================
-- CAST KEY
-- ============================================================================
L["Binding.CastNext"] = "施放缺失的增益"
L["Binding.CastNext.Desc"] =
    "僅限非戰鬥狀態下使用。輕按按鍵不會在聊天頻道中請求增益；若要提出請求，請按住按鍵並選擇圖示。\n\n遊戲會儲存此鍵，因此所有設定檔皆共用此鍵。"
L["Binding.CastNext.Desc.Gamepad"] =
    "無論是在戰鬥中、選單內，還是當所有增益皆齊全時，控制手把按鍵均維持其原本的功能。"
L["Binding.SecondKey"] =
    "你可以在遊戲的按鍵設定中綁定更多按鍵。這些按鍵確實有效，但你只能在該處進行變更。"
L["Binding.TakenFrom"] = "取自：%s"
L["Binding.Refused"] = "遊戲不允許使用此按鍵。"
L["KeyDevice.Keyboard"] = "鍵盤"
L["KeyDevice.Controller"] = "控制手把"
L["KeyPrompt.Tap"] = "點擊"
L["KeyPrompt.Hold"] = "長按"
L["KeyPrompt.CastNext"] = "施放下個"
L["KeyPrompt.Choose"] = "選擇"
L["KeyPrompt.Move"] = "移動"
L["KeyPrompt.Arrows"] = "箭頭"
L["KeyPrompt.Cast"] = "施放"
L["KeyPrompt.Ask"] = "聊天中請求"
L["KeyPrompt.Select"] = "選擇"
L["ControllerMenu.NotSet"] = "沒有設定"
-- %s is the picture of a controller button
L["ControllerMenu.ChooseButton"] = "按下 %s 以選擇按鈕"
L["ControllerMenu.TapHold"] = "點擊：施放下一項。長按：選擇其中一項。"
L["ControllerMenu.Change"] = "變更或移除"
L["ControllerMenu.Listening"] = "按下控制手把按鈕"
-- %s is the picture of a controller button
L["ControllerMenu.PressAgain"] = "再次按下 %s 即可移除。"
-- %d is a number of seconds
L["ControllerMenu.CancelsIn"] = "將於 %d 後取消"
L["ControllerMenu.OpenAll"] = "開啟全部選項"
L["ControllerMenu.OpenAll.Note"] = "需要滑鼠"
L["ControllerMenu.Combat"] = "控制手把選單僅在非戰鬥狀態下開啟。"

-- ============================================================================
-- DISPLAY
-- ============================================================================
L["Display.BindController"] =
    "用控制手把玩？綁定一個按鈕：點擊它可以施放缺少的增益，按住它可以選擇一個。輸入 |cFFFFD100/br|r 選擇按鈕。"
L["Display.FramesLocked"] = "框架已鎖定。"
L["Display.FramesUnlocked"] = "框架已解鎖。"
L["Display.MinimapHidden"] = "小地圖圖示已隱藏。"
L["Display.MinimapShown"] = "小地圖圖示已顯示。"
L["Display.Description"] = "一目了然地查看所有缺失的增益。"
L["Display.OpenOptions"] = "打開選項"
L["Display.SlashCommands"] = "使用指令:  /br, /br lock, /br unlock, /br test, /br minimap, /br snooze, /br auras"
L["Display.MinimapLeftClick"] = "|cFFCFCFCF左鍵點擊|r: 選項"
L["Display.MinimapRightClick"] = "|cFFCFCFCF右鍵點擊|r: 測試模式"
L["Display.SnoozeChat.Loading"] = "%s: 已暫停提醒，直到下一個登入畫面。輸入 /br snooze 可再次顯示所有提醒。"
L["Display.SnoozeChat.Rest"] = "%s: 提醒已自動暫停，直到您離開此休息區域。輸入 /br snooze 可再次顯示所有提醒。"
L["Display.UnsnoozeChat"] = "暫停提醒再次顯示。"
L["Display.LoginFirstInstall"] =
    "感謝安裝！輸入 |cFFFFD100/br unlock|r 來移動增益顯示，或者使用 |cFFFFD100/br|r 選項面板底部的按鈕。"

-- ============================================================================
-- OPTIONS: NAVIGATION LABELS
-- ============================================================================
-- Sidebar groups
L["Sidebar.AddonSettings"] = "插件設定"
L["Sidebar.Buffs"] = "增益"
L["Sidebar.LookBehavior"] = "外觀與行為"
-- Externals (present-based display)
L["Externals.Title"] = "外來增益"
L["CombatBuffs.Title"] = "戰鬥增益"
L["CombatBuffs.Note"] = "這些增益效果僅在戰鬥中顯示。"
-- %s: the name of a saved sound that the game or another addon no longer has
L["Sound.NotAvailable"] = "%s (尚不可用)"
L["Externals.Sound"] = "聲音警報"
L["Externals.Sound.Tooltip"] =
    "當受追蹤的增益施加於您身上時觸發。若在首領戰期間發生變更，將於戰鬥結束後生效。"
L["Externals.Sound.Hint"] = "每個增益都可以從其所在行覆蓋此設定。"
L["Externals.Sound.Link"] = "聲音"
L["Externals.Sound.Silent"] = "靜音"
L["Externals.Sound.Plays"] = "當這個增益效果落在你身上時，遊戲播放%s。"
L["Externals.Sound.Silenced"] = "此增益效果不發出任何聲音。"
L["Externals.Sound.NotAvailable"] =
    "此增益沒有聲音，因為該音效無法使用。請啟用提供此效果的插件，或選擇其他音效。"
L["Externals.Sound.SilentByDefault"] = "對於共享聲音來說，這個增益效果太頻繁了。覆蓋它以添加一個。"
L["Externals.Sound.NoAlert"] = "未設定聲音警報。點選可賦予該增益其自己的聲音。"
L["Externals.Sound.Override.Desc"] =
    "為這個增益賦予自己的聲音。當此功能關閉時，增益會播放頁面的聲音警報。"
L["DisabledReason.SoundOverride"] = "開啟「覆蓋」來選擇該增益效果的聲音。"
L["Externals.SelectAll"] = "全部"
L["Externals.SelectAll.Tooltip"] = "追蹤該群組中的每個增益。"
L["Externals.SelectNone"] = "無"
L["Externals.SelectNone.Tooltip"] = "停止追蹤該群組中的每個增益。"
L["Externals.PersonalDefensives"] = "在你的防禦"
L["Externals.GroupDefensives"] = "群體防禦"
L["Externals.MinorGroupDefensives"] = "小群體防禦"
L["Externals.Boosts"] = "傷害 & 法力"
L["Externals.Movement"] = "移動"
L["Externals.Aggro"] = "威脅重定向"
L["Externals.Augmentation"] = "強化"
L["Tracker.Countdown"] = "倒數計時"
L["Tracker.ShowSwipe"] = "顯示持續時間轉圈"
L["Tracker.ShowTooltips.Desc"] = "圖示仍可點擊穿透。"
L["Tracker.CasterName"] = "施法者名字"
L["Tracker.CasterName.Desc"] = "是誰施放了增益，根據職業著色"
L["Externals.Sound.Claimed"] = "%s 已經為此法術ID播放一個聲音。"
-- Aura trackers: the player's own entries
L["Tracker.Custom"] = "你的增益"
L["Tracker.Custom.Delete"] = "刪除此增益"
L["Tracker.Custom.Empty"] = "你自己還沒有增益。"
L["Tracker.Custom.RemoveID"] = "移除此法術ID"
L["Tracker.Custom.Hint"] =
    "使用增益工具提示中的光環ID，而不是技能ID。逗號將多個ID組合到一個圖示中。"
L["Tracker.Custom.Unknown"] = "未知ID %d"
L["Tracker.Custom.AlreadyIn"] = "已存在於 %s"
L["Tracker.Custom.RowTooltip"] = "法術ID: %s"
L["Tracker.Custom.Grab"] = "我的增益"
L["Tracker.Custom.GrabTitle"] = "現在你身上有增益"
L["Tracker.Custom.Grab.Tooltip"] = "選擇一個目前作用於你身上的增益效果。"
L["Tracker.Custom.GrabEmpty"] =
    "你身上沒有新的增益。遊戲在戰鬥、首領戰和傳奇鑰石運行中隱藏了你的增益。"
L["Tracker.Custom.GrabMore"] = "還有 %d 個"
L["Tracker.Custom.MinStacks"] = "堆疊時顯示"
L["Tracker.Custom.MinStacks.Desc"] =
    "低於此數量時，圖示會變為不可見，但仍會佔據列中的位置。此時不會顯示提示文字。"
L["Tracker.Custom.MinStacks.Any"] = "任何"

-- Page titles
L["Page.General"] = "通用"
L["Page.Addon"] = "插件"
L["Page.Visibility"] = "可見性"
L["Page.Groups"] = "群組"
L["Page.Categories"] = "類別"
L["Band.Look"] = "外觀"
L["Band.Behavior"] = "行為"
L["Scope.AllCategories"] = "全部類別"
L["Scope.Status.All"] = "每個類別都遵循此數值"
L["Scope.Status.Follows"] = "遵循所有類別"
L["Scope.Status.Own"] = "%d 自有的數值"
L["Scope.Status.Own.One"] = "1 自有的數值"
L["Page.Profiles"] = "設定檔"
L["Page.Reminders"] = "提醒"

-- Per-category page section headers
L["Section.Tracking"] = "追蹤"
L["Section.TrackingOverrides"] = "追蹤覆寫"
L["Section.TrackingOverrides.Desc"] = "若兩者皆適用，則以最嚴格者為準。"

-- ============================================================================
-- OPTIONS: SOUND ALERTS
-- ============================================================================
L["Options.Sound.Preview"] = "預覽"
L["Options.Preview"] = "預覽"
L["Options.Preview.Sample"] = "%s：%s"
L["Options.Preview.SampleGiver"] = "%s：%s，%s"
L["Options.Preview.GivenByYou"] = "由您提供"
L["Options.Preview.GivenByOthers"] = "由其他人提供"
L["Options.Preview.Missing"] = "缺少"
L["Options.Preview.Expiring"] = "過期"
L["Options.Preview.Count"] = "計數"
L["Options.Preview.Scaled"] = "縮放至 %d%%"
L["Options.Preview.Scale.Desc"] = "圖示比預覽圖還大。"

-- ============================================================================
-- OPTIONS: GLOBAL DEFAULTS
-- ============================================================================
L["Options.Default"] = "預設"
L["Options.Font"] = "字體"
L["Options.TextOutline"] = "外框樣式"
L["Options.TextOutline.Outline"] = "外框"
L["Options.TextOutline.Thick"] = "粗外框"
L["Options.TextOutline.Monochrome"] = "單色"
L["Options.TextOutline.OutlineMono"] = "外框 + 單色"
L["Options.TextOutline.ThickMono"] = "粗外框 + 單色"
L["Options.SlugOutline"] = "平滑外框"
L["Options.SlugOutline.Desc"] = "邊緣更平滑，但輪廓看起來可能會稍微粗一點。"

-- ============================================================================
-- OPTIONS: GLOW SETTINGS
-- ============================================================================
L["Options.GlowReminderIcons.CpuWarning"] = "「發光」效果會為每一幀進行動畫處理，因此在顯示圖示時會消耗 CPU 資源。"
L["Options.ExpiringGlow"] = "到期發光"
L["Options.MissingGlow"] = "缺失發光"
L["Options.GlowMissingPets"] = "缺失寵物發光"
L["Options.ExpiringBounce"] = "到期彈跳"
L["Options.MissingBounce"] = "缺失彈跳"
L["Options.BounceMissingPets"] = "彈跳缺失寵物"
L["Options.Expiration"] = "到期"
L["Options.Glow"] = "發光"
L["Options.Bounce"] = "彈跳"
L["Options.Alerts"] = "警告"
L["Options.Alerts.WhenMissing"] = "當缺失時"
L["Options.Alerts.WhenExpiring"] = "當到期時"
L["Options.Alerts.WhenExpiringOrRunningLow"] = "當即將到期或快用完時"
L["Options.Alerts.LowStock.Desc"] = "此外，當消耗品（例如「治療石」）的可用次數即將耗盡時。"
L["Options.UseCustomColor"] = "使用自訂顏色"
L["Options.UseCustomColor.Desc"] =
    "啟用後會降低觸發發光的飽和度並更改顏色。\n可能看起來不如預設觸發發光清晰。"
L["Options.ExpirationReminder"] = "過期提示"
L["Options.ExpirationWarning"] = "低於多少時警告"
L["Options.ExpirationWarning.Desc"] =
    "持續時間較長的增益效果會在此階段發出警告。持續時間較短的增益效果會在其持續時間的一部分時間發出警告（請參閱「進階」部分）。持續時間為 5 分鐘或更短的增益效果僅在消失時顯示警告。自訂增益效果的持續時間由其自行決定。"
L["Options.ExpirationAdvanced"] = "進階"
L["Options.ExpirationShare"] = "共享持續時間"
L["Options.ExpirationShare.Note"] = "當增益效果剩餘約 %d%% 時發出警告，但結束以前絕不會超過 %s 秒。"
L["Options.ExpirationShare.Example"] = "%s 增益: %s."
L["Options.ExpirationShare.Off"] = "所有類別的過期警告皆已關閉。"
L["Options.ExpirationPreview.Header"] = "警告時間根據增益持續時間:"
L["Options.ExpirationPreview.Line"] = "%s：%s"
L["Options.ExpirationPreview.OrMore"] = "%s 或更多"
L["Options.CountdownStyle"] = "最後一刻"
L["Options.CountdownStyle.Desc"] = "增益效果在最後一分鐘時，計時器所顯示的內容。"
L["Options.CountdownStyle.Minutes"] = "顯示 <1m"
L["Options.CountdownStyle.Seconds"] = "數秒"
L["Options.RoundMinutesUp"] = "向上取整分鐘"
L["Options.RoundMinutesUp.Desc"] =
    "開啟：剩餘 4 分 30 秒顯示 5 分鐘，就像暴雪的增益效果畫面一樣。關閉：顯示 4 分鐘，即剩餘的完整分鐘數。"
L["Options.PreKeyThreshold"] = "鑰石前閾值"
L["Options.PreKeyThreshold.Desc"] =
    "當進入傳奇地下城(M0)於插入鑰石之前，使用較長的過期閾值。\n有助於確保在鑰石插入之前您的增益效果是新鮮的。"

-- Glow params
L["Options.Glow.Size"] = "大小:"
L["Options.GlowColor"] = "顏色"
L["Options.Glow.ResetTuning"] = "重設這些數值"
L["DisabledReason.GlowTuningFollows"] = "這些數值適用於所有類別。"
L["DisabledReason.GlowTuningDefaults"] = "這些數值採用其預設值。"
L["Options.Glow.Duration"] = "持續時間"
L["Options.Glow.Frequency"] = "頻率"
L["Options.Glow.Length"] = "長度"
L["Options.Glow.Lines"] = "線條"
L["Options.Glow.Particles"] = "粒子"
L["Options.Glow.Scale"] = "縮放比例"
L["Options.Glow.Speed"] = "速度"
L["Options.Glow.StartAnimation"] = "起始動畫"
L["Options.Glow.XOffset"] = "X軸偏移"
L["Options.Glow.YOffset"] = "Y軸偏移"

-- ============================================================================
-- OPTIONS: CONTENT VISIBILITY
-- ============================================================================
L["Options.ReadyCheckOnly"] = "僅在準備確認時顯示"
L["Options.ReadyCheckOnly.Desc"] = "僅在準備確認後的15秒內顯示此類別中的增益。"
L["Options.Visibility"] = "顯示條件"

-- ============================================================================
-- OPTIONS: HEALTHSTONE
-- ============================================================================
L["Options.Healthstone.LowStock"] = "當低於時警告"
L["Options.ConjuredWater.Threshold"] = "當低於時警告"
L["Options.Healthstone.LowStock.Desc"] = "始終會顯示缺失的治療石。"
L["Options.Healthstone.Threshold"] = "當有時警告"
L["Options.Healthstone.Threshold.Desc"] =
    "當治療石等於或低於此數量時顯示不足警告。"
L["Options.Repair.Threshold"] = "低於多少警告"
L["Options.Reagent.Note"] = "低於此值發出警告。"
L["Options.Reagent.RestedOnly"] = "只有在休息區域"
L["Options.Reagent.RestedOnly.Desc"] =
    "若在「隱藏條件」（可視性頁面）中勾選了「休息中」，則在休息區域內不會顯示該警告。"
L["Options.Reagent.DropWarning"] = "當計數下降時，顯示 %d 秒"
L["Options.Reagent.DropWarning.Desc"] =
    "在旅館和城鎮之外，若處於戰鬥中，則會等到戰鬥結束。"
L["DisabledReason.ReagentDropWarning"] = "僅在休息區啟用此功能。否則警告將始終顯示。"
L["Options.Camp.LightFire"] = "提醒放置營火"
L["Options.Camp.LightFire.Desc"] =
    "如果附近沒有營火，當你攜帶可用的營火工具包和至少一件營地設施時，提醒會顯示「營地」。點擊放置最合適的工具包，然後點擊地面。"
L["Options.Camp.OfferUpgrade"] = "也提醒在營火收益啟動時"
L["Options.Camp.OfferUpgrade.Desc"] =
    "顯示坐下？於營火處，因為在營地休息能獲得較佳的增益效果。一旦你在該處取得增益，此提示便會隱藏。"
L["Options.Ammo.Threshold"] = "獵人 (堆疊)"
L["Options.Ammo.Threshold.Desc"] =
    "警告獵人裝備的彈藥數量不得低於此數量（每組 200 發）。"
L["Options.Ammo.Shots"] = "其他 (射擊)"
L["Options.Ammo.Shots.Desc"] = "戰士和盜賊使用弓箭或槍械。以下警告指出他們只能射擊這麼多次。"

-- ============================================================================
-- OPTIONS: SOULSTONE
-- ============================================================================
L["Options.Soulstone.HideCooldown"] = "冷卻時隱藏（術士）"
L["Options.Soulstone.PinnedTarget"] = "始終施放"
L["Tooltip.PinNotInGroup"] = "(不在隊伍中)"
L["Tooltip.NoneInRange"] = "無人在範圍內"
L["Tooltip.Subgroup"] = "G%d"
L["Tooltip.TargetLine"] = "施放在: %s"
L["Tooltip.Next"] = "下一個:"
L["Tooltip.ChoiceSpell"] = "· %s"
L["Tooltip.ReagentCounts"] = "材料:"

-- ============================================================================
-- OPTIONS: FREE CONSUMABLES
-- ============================================================================
L["Options.FreeConsumables"] = "免費消耗品"
L["Options.FreeConsumables.Separate"] = "免費消耗品的獨立過濾"
L["Options.FreeConsumables.Separate.Desc"] =
    "關閉：它們遵循上方的顯示方式，且位於準備確認之外。\n開啟：這一列上的橫條取代了他們的顯示。"
L["Options.FreeConsumables.Items"] = "治療石與永久增強符文。"
L["Options.ConsumableWhere.Note"] = "在「提醒」頁面上，部分消耗品設有額外限制。%s"

-- ============================================================================
-- OPTIONS: ICONS
-- ============================================================================
L["Options.Icons"] = "圖示"
L["Options.IconStyle"] = "圖示樣式"
L["Options.IconStyle.Desc"] = "現代：帶有可調整邊框的扁平化圖示。\n暴雪：採用與您的行動按鈕相同的樣式。"
L["Options.IconStyle.Modern"] = "現代"
L["Options.IconStyle.Blizzard"] = "暴雪"
-- The name of a label, for example "Caption".
L["DisabledReason.TurnOnLabel"] = '請先開啟 "%s"。'
-- The name of a display mode option, the mode, then the name of the section that holds the option.
L["DisabledReason.DisplayMode"] = '請先在 %s 下將模式設為「%s」。'
-- A display mode option and its category, two times, then the mode.
L["DisabledReason.NoAlternatives"] =
    '目前沒有任何類別顯示替代選項。請先將「%s」(%s) 或「%s」(%s) 設定為「%s」。'
-- The name of the Use Custom Color option, then the name of the link that opens it.
L["DisabledReason.GlowProcArt"] = '觸發使用其自有色彩。請先在 %s 下啟用「%s」。'
L["DisabledReason.SquareIcon"] = "該圖示為正方形。若要設定寬度，請點擊「寬度」與「高度」之間的鏈接圖示。"
L["DisabledReason.IconStyleFrame"] = '此圖示樣式具備自有框架。若要設定邊框，請將「圖示樣式」設為「%s」（一般頁面）。'
L["DisabledReason.IconStyleMasque"] = "Masque負責圖示的樣式。若要使用此功能，請在 Masque 中停用 BuffReminders 群組。"
L["DisabledReason.IconStyleNoArt"] = "此遊戲客戶端缺少按鈕圖樣，圖示仍維持「現代」風格。"
L["Options.ShowMissingCountOnly"] = "僅顯示缺失數量"
L["Options.ShowMissingCountOnly.Desc"] = "顯示「1」以取代「19/20」。"

-- ============================================================================
-- OPTIONS: TEXT POSITIONS
-- ============================================================================
L["Options.TextPositions.Offset"] = "偏移"
L["Options.TextPositions.Size"] = "大小"
L["Options.TextPositions.OffsetX.Desc"] = "正向往右移動。"
L["Options.TextPositions.OffsetY.Desc"] = "正向往上移動。"
L["Options.Labels"] = "標籤"
-- The name of a label, then one of its settings, as the keep bar names them.
L["Options.Labels.Unit.Shown"] = "%s 顯示"
L["Options.Labels.Unit.Size"] = "%s 尺寸"
L["Options.Labels.Unit.Spot"] = "%s 位置"
L["Options.Labels.Unit.Offset"] = "%s 偏移"
-- A tooltip line of a label row, in the quotation marks of the language. %s is a value that the label shows.
L["Options.Labels.Sample"] = '範例："%s"'
-- The name of the dropdown that picks what the caption shows.
L["Options.Labels.Content"] = "內容"
L["Options.Labels.Alternatives"] = "替代方案"
L["Options.Labels.OnAlternatives"] = "%s 的替代方案"
L["Options.Labels.Alternatives.Desc"] = "在您其他物品的小圖示上，位於消耗品圖示的旁邊。"
-- A tooltip line in All categories. %s is the name of the one category whose icons lack the label.
L["Options.Labels.NotIn"] = "未繪製於 %s。"
L["Options.Labels.OneAtATime"] = "計數值、計時值與狀態字組不會同時顯示，因此可共用同一個位置。"
L["Options.Labels.ResetOffset"] = "重設偏移量"
-- A sample caption of a loadout reminder. It stands for the name of an equipment set.
L["Options.Preview.Sample.Loadout"] = "團隊裝備"
L["Options.Preview.Sample.Custom"] = "自訂增益"
L["Options.TextPositions.OffsetX"] = "X 偏移"
L["Options.TextPositions.OffsetY"] = "Y 偏移"
-- Two parts of a printed value, for example "12 px" and "Below".
L["Options.SummaryJoin"] = "%s，%s"
L["Options.TextPositions.Zone.AboveLeft"] = "上左"
L["Options.TextPositions.Zone.Above"] = "上"
L["Options.TextPositions.Zone.AboveRight"] = "上右"
L["Options.TextPositions.Zone.TopLeft"] = "左上"
L["Options.TextPositions.Zone.TopRight"] = "右上"
L["Options.TextPositions.Zone.BottomLeft"] = "左下"
L["Options.TextPositions.Zone.BottomRight"] = "右下"
L["Options.TextPositions.Zone.BelowLeft"] = "下左"
L["Options.TextPositions.Zone.Below"] = "下"
L["Options.TextPositions.Zone.BelowRight"] = "下右"
L["Options.TextPositions.Count"] = "計數"
L["Options.TextPositions.Timer"] = "計時"
L["Options.TextPositions.StatusWord"] = "狀態文字"
L["Options.TextPositions.StatusWord.Desc"] = "當增益缺失時，顯示在原本應為數值位置處的文字，例如：沒有食物。"
L["Options.TextPositions.Caption"] = "標題"
L["Options.TextPositions.Caption.Desc"] = "圖示上的簡短文字，例如增益效果或寵物的名稱。"
L["Options.CaptionContent.Name"] = "增益名稱"
L["Options.CaptionContent.OwnBuff"] = "補上增益！針對你施放的增益"
L["Options.CaptionContent.OwnBuff.Desc"] = "補上增益！僅在您身處隊伍中時顯示。"
L["Options.TextPositions.StackCount"] = "堆疊計數"
L["Options.TextPositions.StackCount.Desc"] = "背包內的物品數量，或是像 1/3 這樣的進度。"
L["Options.TextPositions.ItemDetails"] = "物品詳情"
L["Options.TextPositions.ItemDetails.Desc"] = "該物品的數值。"
L["Options.TextPositions.Badge"] = "品質徽章"
L["Options.TextPositions.Badge.Desc"] = '代表該品項特質的字母，例如以「H」代表澎湃。'

-- ============================================================================
-- OPTIONS: CLICK TO CAST
-- ============================================================================
L["Options.Interaction"] = "互動"
L["Options.Mouse"] = "滑鼠"
L["Options.KeyboardController"] = "鍵盤 & 控制手把"
L["Options.ShowCastKey"] = "顯示下一個圖示上的按鍵或按鈕"
L["Options.ShowCastKey.Desc"] =
    "關閉：圖示上沒有標記，但仍可透過「點擊並按住」來操作。選取圖示時，其按鈕會顯示出來。"
L["Options.PerCategory"] = "每個類別"
L["Options.PerCategory.Desc"] =
    "點擊施放；懸停時的醒目顯示與提示框，會針對各類別呈現相應數值。開啟所有類別。"
L["Options.TextOverlays"] = "文字 & 遮蓋層"
L["Options.ItemFilters"] = "物品"
L["Options.Direction.Desc"] = "設定主框架，以及各個本身未指定方向的框架。"
L["Options.IconsPerRow"] = "每列圖示數"
L["Options.IconsPerRow.Desc"] = "完整圖示列會另起一行；關閉則讓所有圖示維持在同一行。"
L["Options.WrapDirection"] = "換行方向"
L["Options.WrapDirection.Desc"] = "每一列新圖示放置的位置。"
L["Options.LineSpacing"] = "行距"
L["Options.LineSpacing.Desc"] = "圖示列與列之間有額外間距，這是在標籤所需空間之外的。"
L["DisabledReason.IconsPerRowOff"] = '請先將「每列圖示數」設定為一個數值。'
L["Options.ClickToCast"] = "點擊施法"
L["Options.ClickToCast.DescFull"] = "點擊即可施放法術或使用物品。僅限非戰鬥狀態下使用。"
L["Options.HoverHighlight"] = "懸停高亮顯示"
L["Options.ClickToCast.Custom.Desc"] =
    "使該類別圖示在右鍵選單和懸停高亮顯示時可點選。即使此功能關閉，具有自訂點擊操作的增益效果仍可點擊。"
L["Options.RightClickMenu"] = "右鍵點擊: 暫停和設定選單"
L["Options.RightClickMenu.Desc"] =
     "在非戰鬥狀態下，按右鍵會開啟選單，可選擇暫停或開啟設定。若關閉此功能，按右鍵的效果將與左鍵相同。\n\n當進入下一個讀取畫面，或是離開起始的城市或旅館時，暫停狀態便會結束。 |cFFFFD100/br snooze|r 暫停所有提醒，並再次顯示。"
L["Options.SubIconReveal"] = "顯示替代的"
L["Options.SubIconReveal.Desc"] =
    "某些提醒會顯示替代方案的小圖示。例如：背包中的其他消耗品、其他祝福、其他追蹤功能、營地功能，以及團隊或單人版本的團隊增益效果。或是另一種版本的團隊增益效果。若該類別已啟用「點擊施放」，點擊圖示即可使用。"
L["Options.RequestBuffInChat"] = "在聊天中請求缺失的增益"
L["Options.RequestBuffInChat.Tooltip"] =
    "針對您職業無法施放的增益效果。至於其他圖示，若該類別已啟用「點擊施放」功能，則左鍵點擊即可施放。"
L["Options.ChatRequest.ResetMessages"] = "重設訊息"
L["ChatRequests.Customize.Desc"] = "各項增益效果的訊息。"
L["ChatRequests.Messages.Custom"] = "自訂：%s"
L["ChatRequests.DialogTitle"] = "聊天請求"
L["ChatRequests.Restore"] = "恢復: %s"
L["DisabledReason.ChatRequestsOff"] = '請先開啟「在聊天中請求缺失的增益」（通用頁面）。'
L["DisabledReason.NoCustomMessages"] = "無自訂訊息。"
-- Chat request messages
-- Asian translators: translate these so chat messages match your locale.
L["ChatRequest.intellect"] = "請補上祕法智力增益"
L["ChatRequest.attackPower"] = "請補上戰鬥怒吼增益"
L["ChatRequest.bronze"] = "請補上青銅龍的祝福增益"
L["ChatRequest.versatility"] = "請補上野性印記增益"
L["ChatRequest.stamina"] = "請補上真言術：韌的增益"
L["ChatRequest.shadowProtection"] = "請補上暗影防護增益"
L["ChatRequest.skyfury"] = "請補上天怒增益"
L["ChatRequest.atrophicNumbingPoison"] = "請補上萎縮/麻痺毒藥"
L["ChatRequest.devotionAura"] = "請補上虔誠光環"
L["ChatRequest.soulstone"] = "請綁定靈魂石"
L["ChatRequest.healthstone"] = "請給我治療石"
L["ChatRequest.mageFood"] = "法師請放餐點桌"
L["ChatRequest.conjuredWater"] = "法師請給水"
L["ChatRequest.conjuredFood"] = "法師請給食物"
L["ChatRequest.thorns"] = "請給我荊棘術"
L["ChatRequest.paladinAura"] = "聖騎請補上光環"
L["ChatRequest.paladinBlessing"] = "請給我%s"

-- ============================================================================
-- OPTIONS: PET
-- ============================================================================
L["Options.PetSpecIcon"] = "懸停時顯示獵人寵物專精圖示"
L["Options.PetSpecIcon.Desc"] = "顯示狡猾、兇猛或堅韌來代替寵物圖示。"
L["Options.GroupCast"] = "群體版本"
L["Options.GroupCast.Desc"] =
    "當隊伍中有 2 名成員缺少增益效果（或即將需要該效果）時，點擊即可施放群體版本（例如「祕法光輝」）。若要施放「強效祝福」，則需有 2 名同職業的成員需要相同的祝福，且該職業中沒有其他成員需要不同的祝福。「施法材料節省」功能可免除施法材料的消耗。將滑鼠遊標懸停於圖示上，即可選擇施放另一個版本。"
L["Options.GroupCast.Free"] = "搭配材料節約功能"
L["Options.GroupCast.Always"] = "搭配材料節約或材料"
L["Options.ShowDescriptionTooltips.Desc"] =
    "顯示圖示的法術或物品，或哪個職業提供了缺少的增益。非戰鬥中。"
L["Options.TooltipModifier"] = "工具提示顯示"
L["Options.TooltipModifier.Desc"] = '針對標示有「%s」的每個類別。'
-- A list of category names.
L["Options.TooltipModifier.OffIn"] = "現已關閉：%s。"
-- The name of the tooltip option, then the scope that holds it.
L["DisabledReason.NoTooltips"] = '請先在 %s 中開啟「%s」。'
L["Options.TooltipModifier.Shift"] = "Shift + 長按"
L["Options.TooltipModifier.Ctrl"] = "Ctrl + 長按"
L["Options.TooltipModifier.Alt"] = "Alt + 長按"
L["Menu.Snooze"] = "暫停 %s"
L["Menu.SnoozeAll"] = "暫停所有提醒"
L["Menu.UnsnoozeAll"] = "取消暫停所有提醒"
L["Menu.AllReminders"] = "全部提醒"
L["Menu.Settings"] = "設定..."
L["Options.PetPassiveCombat"] = "僅在戰鬥中提示被動寵物"
L["Options.FelDomination"] = "召喚前使用惡魔支配"
L["Options.FelDomination.Desc"] =
    "通過點擊施法召喚惡魔前自動施放惡魔支配。如果惡魔支配在冷卻中，則正常召喚。需要點出惡魔支配天賦。"

-- ============================================================================
-- OPTIONS: PET DISPLAY
-- ============================================================================
L["Options.PetDisplay.Mode"] = "其他寵物"
L["Options.PetDisplay.IconOnlyDesc"] = "顯示要召喚的寵物"
L["Options.PetDisplay.SubIconsDesc"] =
    "其他寵物會以小圖示的形式顯示在主圖示旁邊。您可以在「一般」頁面透過「顯示替代選項」來設定它們何時顯示。"
L["Options.PetDisplay.ExpandedDesc"] = "每個寵物召喚法術都有各自的圖示"
L["Options.CaptionClasses"] = "標題在"

-- ============================================================================
-- OPTIONS: CONSUMABLE DISPLAY
-- ============================================================================
L["Options.ShowQualityIcon"] = "顯示品質圖示"
L["Options.ShowQualityIcon.Desc"] = "物品的製作品質階級，位於左下角。"
L["Options.DisplayMode.IconOnly"] = "隱藏"
L["Options.ItemDisplay.IconOnlyDesc"] = "顯示數量最多的物品"
L["Options.DisplayMode.SubIcons"] = "替代圖示"
L["Options.ItemDisplay.SubIconsDesc"] =
    "其他項目以小圖示的形式顯示在主圖示旁。\"顯示替代的\" 在「預設值」頁面上設定它們何時顯示。"
L["Options.DisplayMode.Expanded"] = "展開"
L["Options.ItemDisplay.ExpandedDesc"] = "將每個物品變體顯示為全尺寸圖示"
L["Options.ItemDisplay.Mode"] = "其他物品"
L["Options.ItemDisplay.Mode.Desc"] =
    "設置具有多個變體的消耗品物品（例如各種精鍊類型）的顯示方式。"
L["Options.SubIconSide"] = "替代方向"
L["Options.SubIconSide.Desc"] = "提醒圖示的方向，您其他選項的小圖示會在此展開。"
-- A list of category names.
L["Options.SubIconSide.UsedBy"] = "使用在：%s。"
-- A list of category names.
L["Options.SubIconSide.ClosedIn"] = "目前無替代選項：%s。"
L["Options.MissingItems"] = "不在背包內時顯示"
L["Options.MissingItems.Desc"] = "顯示您未持有的消耗品提醒，以灰色圖示呈現。"
L["Options.MissingItems.ReadyCheck"] = "在準備確認期間"
L["Options.DelveFoodOnly"] = "在探究中僅顯示探究食物"
L["Options.HideLegacyConsumables"] = "隱藏舊版消耗品"
L["Options.HideLegacyConsumables.Desc"] =
    "隱藏過去資料片中的食物、精鍊和符文。保留它們用於時光漫遊或舊團隊副本。"
L["Options.PreferReusableRunes"] = "偏好可重複使用的增強符文"
L["Options.PreferReusableRunes.Desc"] =
    "如果您有可重複使用的增強符文，僅顯示該符文。如果沒有，顯示其他符文。"
L["Options.PlaceAtPlayer"] = "放置盛宴和大鍋在腳下"
L["Options.PlaceAtPlayer.Desc"] =
    "如果此選項關閉，您必須選擇地面上的一個點。"
L["Options.PlacedItemOrder"] = "盛宴與大鍋"
L["Options.PlacedItemOrder.Desc"] = "無論是在你自己的食物與藥劑之前還是之後，點擊使用「盛宴」或「大鍋」。"
L["Options.PlacedItemOrder.First"] = "優先使用"
L["Options.PlacedItemOrder.Last"] = "最後使用"

-- ============================================================================
-- OPTIONS: DK RUNEFORGE PREFERENCES
-- ============================================================================
L["Options.RuneTwoHanded"] = "雙手"
L["Options.RuneDualWield"] = "雙持"

-- ============================================================================
-- OPTIONS: ROGUE POISON PREFERENCES
-- ============================================================================
L["Options.RoguePoisonNote"] =
    "選擇要應用的毒藥及其優先順序（頂部=最高）。停用的毒藥永遠不會被施放，也不會觸發提醒。"
L["Options.PoisonLethal"] = "致命"
L["Options.PoisonNonLethal"] = "非致命"
L["Options.PoisonMoveUp"] = "優先級上升"
L["Options.PoisonMoveDown"] = "優先級下降"
L["Options.PoisonChoiceRow"] = "將其他毒藥列為選項"
L["Options.PoisonChoiceRow.Desc"] =
    "提醒圖示會開啟一行，其中包含您背包中已勾選的其他毒藥。點擊其中一個即可將其應用於同一武器。"
L["DisabledReason.CategoryClickToCast"] = '請先在 %s 下開啟「點擊施放」。'

-- ============================================================================
-- OPTIONS: BUFF SETTINGS GEAR ICONS
-- ============================================================================
L["Options.DruidIgnoreTravelForm"] = "當旅行中忽略"
L["Options.DruidIgnoreTravelForm.Desc"] =
    "隱藏上坐騎時錯誤的旅行型態或坐騎型態的提醒。"
L["Options.DelveFoodTimer"] = "30秒後自動隱藏"
L["Options.DelveFoodTimer.Desc"] =
    "進入探究後30秒，探究食物的提醒將隱藏。"

-- ============================================================================
-- OPTIONS: WHAT'S NEW
-- ============================================================================
L["WhatsNew.Tag"] = "新"

-- ============================================================================
-- FIRST-USE HINTS
-- ============================================================================
L["Hint.Move"] = "拖曳此方框以放置您的提醒。"
L["Hint.Move.Later"] = "稍後：輸入 `/br unlock` 即可移動，輸入 `/br` 顯示選項。"
L["Hint.Unlock"] = "點擊此處以移動您的提醒。"
L["Hint.Scope"] = "選擇一個類別，即可查看其專屬外觀與選項。"

-- ============================================================================
-- OPTIONS: LAYOUT
-- ============================================================================
L["Options.Layout"] = "佈局"

-- Groups page
L["Layout.FrameNotFound"] = "目前找不到。一旦相關附加元件建立該項目，它就會出現在定位點選單中。"

-- Buff panel
L["BuffPanel.SettingsLink"] = "設定"
L["BuffRow.Extras"] = "額外功能"
-- The tooltip of the Extras link while it is orange.
L["BuffRow.Extras.Warn"] = "「額外功能」中未選取任何內容，因此無法顯示此提醒。"
L["BuffRow.Option.Poisons"] = "毒藥"
L["FoodMacro.Name"] = "食物巨集"
L["FoodMacro.Before"] = "食用前"
L["FoodMacro.After"] = "食用後"
L["FoodMacro.Preview"] = "點擊即可執行的巨集"
L["FoodMacro.FoodLine"] = "/使用 <你的食物>"
L["BuffRow.Option.Runeforge"] = "符文鎔鑄"
L["BuffRow.Option.Reagents"] = "材料"
-- Row state glyphs
L["BuffRow.Glyph.Sound"] = "聲音警報"
L["Options.SearchReminders"] = "搜尋提醒"
L["Options.SearchReminders.Desc"] = "按名稱、法術名稱或職業名稱尋找提醒。"
-- %d is the number of matching reminders
L["Options.SearchCount"] = "%d 找到"
L["Options.SearchEmpty"] = "沒有找到與此搜尋相符的提醒。"
L["Options.PanelZoom"] = "面板縮放"
L["Options.ZoomIn"] = "放大"
L["Options.ZoomOut"] = "縮小"
-- %d is the lowest zoom and %d the highest, in percent
L["Options.PanelZoom.AtLimit"] = "面板縮放範圍為 %d%% 至 %d%%。"
L["Options.PanelZoom.AtFit"] = "面板已經填滿了螢幕。"
-- %s is the option name
L["BuffPanel.EditOption"] = "編輯 %s"
L["BuffPanel.TrackedItems"] = "追蹤的物品"
L["BuffPanel.TrackedItems.Ignored"] = "追蹤的物品 (%d 忽略)"
L["ConsumableItems.Note"] = "此插件絕不會建議、使用或計算未勾選的物品。"
L["ConsumableItems.NoMatch"] = "沒有符合搜尋條件的物品。"
L["BuffPanel.Show"] = "顯示"
L["BuffPanel.Where"] = "何處"
L["BuffPanel.Where.Category"] = "與類別相同"
L["BuffPanel.Where.Dungeon"] = "僅限地下城"
L["BuffPanel.Where.Raid"] = "僅限團隊副本"
L["BuffPanel.Where.Desc"] = "此提醒僅限於您所選的內容。「消耗品」類別中的顯示設定（包含難度設定）依然適用，因此這項功能僅能進一步縮小範圍。"
L["BuffPanel.Where.Current"] = "目前顯示的消耗品：%s"
L["BuffPanel.Where.Empty"] = "永不顯示：「顯示消耗品」設定會隱藏此內容。"
L["BuffPanel.ManaGem.Mode"] = "何時"
L["BuffPanel.ManaGem.Mode.Any"] = "我沒有寶石"
L["BuffPanel.ManaGem.Mode.Each"] = "選取的寶石缺失"
-- The name of the mana gem dropdown, then the option to select.
L["DisabledReason.ManaGemMode"] = '請先將「%s」設為「%s」。'
L["DisabledReason.ManaGemLast"] = "至少一顆寶石保持選取狀態。首先選擇另一個寶石。"
L["BuffPanel.ShamanImbue.Hint"] =
    "點擊即可施放所選的附魔。點擊空白列則會施放第一個已知的附魔。"
L["BuffPanel.WarlockStone.Hint"] = "空列可放置任一種石頭。"
L["BuffPanel.DriveBy.Offers.Hint"] = "該圖示提供所選的增益；其他選項則顯示了另外的內容。"
L["BuffPanel.DriveBy.AllowPvP"] = "允許 PvP 標記的目標"
L["BuffPanel.DriveBy.AllowPvP.Desc"] =
    "給已開啟 PvP 模式的玩家加增益效果也會使你被標記為 PvP 玩家。關閉此功能後，除非你也被標記為 PvP 玩家，否則其他已標記的玩家將被忽略。"
L["BuffPanel.DriveBy.Greeting"] = "問候"
L["BuffPanel.DriveBy.Greeting.Desc"] =
    "每場遊戲中，每位玩家限用一次；需在增益效果生效後。戰鬥中不可使用。"
L["BuffPanel.DriveBy.Tokens"] = "{name} = 玩家名字，{spell} = 增益"
L["BuffPanel.DriveBy.Greeting.None"] = "沒什麼"
L["BuffPanel.DriveBy.Greeting.Whisper"] = "密語"
L["BuffPanel.DriveBy.Greeting.Emote"] = "表情"
L["BuffPanel.DriveBy.Whisper"] = "文字"
L["BuffPanel.DriveBy.Emote"] = "表情"
L["BuffPanel.DriveBy.Emote.Wave"] = "揮手"
L["BuffPanel.DriveBy.Emote.Hello"] = "問好"
L["BuffPanel.DriveBy.Emote.Bow"] = "鞠躬"
L["BuffPanel.DriveBy.Emote.Salute"] = "敬禮"
L["BuffPanel.DriveBy.Emote.Smile"] = "微笑"
L["BuffPanel.DriveBy.Emote.Cheer"] = "歡呼"
L["BuffPanel.DriveBy.Emote.Custom"] = "自訂表情..."
L["DriveBy.WhisperDefault"] = "使用{spell}強化你，祝你玩得開心！"
L["DriveBy.EmoteDefault"] = "使用{spell}強化{name}。祝你玩得開心！"
L["BuffPanel.WarlockDemon.Warn"] = "當不同的惡魔出現時發出警告"
L["BuffPanel.WarlockDemon.Hint"] = "空列允許任何惡魔。"
L["BuffPanel.SacrificeDemon.Hint"] =
    "在每個天賦組中選擇要獻祭的惡魔。如果已有其他惡魔可用，點擊會先召喚它。"
L["BuffPanel.SacrificeDemon.None"] = "沒有獻祭"
L["BuffPanel.WarlockDemon.World"] = "世界"
L["BuffPanel.WarlockDemon.Dungeon.Desc"] = "還涵蓋場景和探究。"
L["BuffPanel.WarlockDemon.Felguard"] = "如果有天賦的話，惡魔學識總是會召喚惡魔守衛。"
L["BuffPanel.WarriorStance.Hint"] = "點擊姿勢即可按內容啟用。未學習的姿勢不計入在內。空白行不顯示任何提示。"
L["BuffPanel.DruidForm.Hint"] = "點擊型態即可按內容啟用它們。未學習的型態不計​​入。空白行不顯示任何提醒。"
L["BuffPanel.DruidForm.Caster"] = "施放者 (無型態)"
L["BuffPanel.Blessing.Give"] = "給予"
L["BuffPanel.Blessing.IfTaken"] = "如果收到"
L["BuffPanel.Blessing.InGive"] = "在給予"
L["BuffPanel.Blessing.InBackup"] = "在如果收到"
L["BuffPanel.Blessing.NotLearnedShort"] = "尚未學會"
L["BuffPanel.Blessing.Clear"] = "清除"
L["BuffPanel.Blessing.NotLearned"] = "尚未學會。你給予 %s 替代。"
L["BuffPanel.Blessing.NotLearnedNone"] = "尚未學會。已略過。"
L["BuffPanel.Blessing.None"] = "無祝福"
L["BuffPanel.Blessing.None.Desc"] = "此職業沒有提醒。"
L["BuffPanel.Blessing.AddBackup"] = "新增備用"
L["DisabledReason.BlessSelfOnly"] = '當"只有祝福我自己"啟用時關閉。'
L["DisabledReason.BlessingDefaults"] = "所有職業都使用其預設值。"
L["BuffPanel.BlessSelfOnly"] = "只有祝福我自己"
L["BuffPanel.Tracking.PvP"] = "在PvP"
L["BuffPanel.Tracking.PvP.Class"] = "僅職業追蹤"
L["BuffPanel.Tracking.PvP.Desc"] =
    "戰場與競技場。職業追蹤僅計算「職業」列中所選的法術；「追蹤人型生物」優先。"
L["BuffPanel.Tracking.Profession"] = "專業"
L["BuffPanel.Tracking.Racial"] = "種族"
L["BuffPanel.PaladinAura.Hint"] = "抗性光環在生效期間始終有效。"
L["BuffPanel.PaladinAura.Run"] = "運行"
L["BuffPanel.PaladinAura.InRun"] = "在運行"
L["BuffPanel.PaladinAura.NotLearned"] = "尚未學會。你使用 %s 替代。"
L["BuffPanel.PaladinAura.None"] = "無光環"
L["BuffPanel.PaladinAura.None.Desc"] = "任何光環都算。"
L["DisabledReason.AuraDefaults"] = "所有內容行均使用其預設值。"
L["BuffPanel.ThornsRequest"] = "坦克可以請求荊棘"
L["BuffPanel.ThornsRequest.Desc"] =
    "如果你擔任坦克，且隊伍中有德魯伊，則會顯示你缺少荊棘術。點擊即可在聊天框中請求效果。"
L["BuffPanel.BattleShoutWithoutRage"] = "沒有怒氣"
L["BuffPanel.BattleShoutWithoutRage.Hide"] = "隱藏"
L["BuffPanel.BattleShoutWithoutRage.Combat"] = "戰鬥中顯示"
L["BuffPanel.BattleShoutWithoutRage.Show"] = "顯示"
L["BuffPanel.BattleShoutWithoutRage.Desc"] =
    "當你因怒氣不足而無法施放「戰鬥怒吼」時，該提醒會發揮作用。"
L["BuffPanel.BattleShoutSeconds"] = "警告剩餘秒數"
L["BuffPanel.BattleShoutSeconds.Desc"] =
    "此提醒會在你的戰鬥怒吼剩餘剩餘秒數時顯示。即使開啟了「戰鬥中隱藏即將過期的增益」選項，此提醒也會在戰鬥中顯示。"
L["BuffPanel.SleepingBagMinutes"] = "剩餘多少分鐘時發出提醒"
L["BuffPanel.SleepingBagMinutes.Inherited"] = "繼承"
L["BuffPanel.SleepingBagMinutes.Desc"] =
    "當「充分休息」狀態僅剩特定分鐘數時，系統會顯示此提醒。若處於「繼承」狀態，則適用該類別的到期警告。"
L["BuffPanel.RighteousFuryShow"] = "顯示"
L["BuffPanel.RighteousFuryShow.Tank"] = "擔任坦克時"
L["BuffPanel.RighteousFuryShow.Desc"] =
    "擔任坦克時：僅限坦克職業或主坦克標記。永遠：單人或組隊均可。"
L["BuffPanel.MageArmor.Mage"] = "魔甲術"
L["BuffPanel.MageArmor.Ice"] = "霜/冰甲術"
L["BuffPanel.MageArmor.Hint"] =
    "選擇每場戰鬥中要使用的護甲。任何護甲都符合要求。"
L["BuffPanel.Sound"] = "聲音"
L["BuffPanel.Show.ReadyCheck"] = "僅在準備確認時"
L["BuffPanel.Show.ReadyCheckSolo"] = "準備確認，以及當單獨時"
L["BuffPanel.Show.Caster"] = "術士總是可見"
L["BuffPanel.Show.Caster.Desc"] = "其他人則只在準備確認時看到它。"
L["BuffPanel.Show.Always"] = "永遠可見，所有人"
L["BuffPanel.Show.Others"] = "其他人"
L["BuffPanel.ConjuredWater.Others.Desc"] =
    "當隊伍中有法師時，其他法力使用者可透過點擊向法師索取水。"
L["BuffPanel.Show.Instance.Desc"] = "在準備確認期間也會顯示。"
L["BuffPanel.ConjuredWater.Hint"] = "法師在沒有水的時候，就會看到它。"
L["BuffPanel.ConjuredFood.Others.Desc"] =
    "當隊伍中有法師時，其他玩家可透過點擊向法師索取食物。"
L["BuffPanel.ConjuredFood.Hint"] = "法師在沒有食物的時候，就會看到它。"

-- ============================================================================
-- OPTIONS: APPEARANCE
-- ============================================================================
L["Options.Appearance"] = "外觀"
L["Options.Override"] = "覆蓋"
L["Options.Override.Inherited"] = "繼承自預設值"
L["Override.Mark"] = "自有數值"
-- The arguments are the scope that the click follows, then the value that it gives, as the control shows it.
L["Override.Mark.Follow"] = "點擊以追蹤 %s (%s)。"
-- The arguments are the scope that the click follows, then a list with one value per line.
L["Override.Mark.FollowList"] = "點擊以追蹤 %s：\n%s"
-- The values that a reset removes, in the words of the control.
L["Override.Mark.OwnValues"] = "自有數值：%s"
-- The section count on hover. The argument is the wider scope.
L["Override.Section.Follow"] = "追蹤 %s"
-- One own value in the tooltip of the section count: the name of the control, then its value.
L["Override.Section.Value"] = "%s：%s"
L["Keep.Message"] = "%s 在 %d 類別中現為 %s。"
L["Keep.Message.Trackers"] = "%s目前在 %d 類別與追蹤項目中屬於 %s。"
L["Keep.Message.One"] = "%s 在 %s 中現在是 %s。"
L["Keep.Button"] = "保留 %s 供："
-- For a setting whose value is too long for the keep bar.
L["Keep.Changed"] = "%s 在 %d 類別中有所變更。"
L["Keep.Changed.Trackers"] = "%s 在 %d 類別與追蹤器中有所變更。"
L["Keep.Changed.One"] = "%s 在 %s 中已變更。"
L["Keep.Button.Old"] = "保留舊值："
-- The scopes that keep their own value of a setting.
L["Keep.Own"] = "%s 保留其自有數值。"
L["Keep.Own.One"] = "%s 保留其自有數值。"
-- The name of the edited setting, then Keep.Own.
L["Keep.Own.Bar"] = "%s：%s"
-- These join the scope names of the list in Keep.Own.
L["Keep.Own.And"] = "%s 以及 %s"
L["Keep.Own.Separator"] = "，"
L["Keep.Follow"] = "讓他們跟隨"
L["Keep.Follow.One"] = "讓它跟隨"
L["Options.Override.Overriding"] = "覆蓋預設值"
L["Options.Customize"] = "自訂"
-- A line of a "Customize" tooltip: a changed setting and its value, for example "Lines: 12".
L["Options.TunedValue"] = "%s：%s"
L["Options.ResetPosition"] = "重置位置"
L["Options.MasqueNote"] = "Masque 負責圖示的樣式。若要更改，請在 Masque 中停用 BuffReminders 群組。"

-- ============================================================================
-- OPTIONS: SETTINGS TAB
-- ============================================================================
L["Options.ShowMinimapButton"] = "顯示小地圖按鈕"
L["Options.Language"] = "語言"
L["Options.Language.Auto"] = "自動 (遊戲客戶端)"
L["Options.Language.Desc"] = "未翻譯的文字以英文顯示。"
-- Each language names itself, so a reader finds their own language in any locale.
-- Do not translate this.
L["Language.enUS"] = "英文"

-- Hide when section
L["Options.HideWhen"] = "隱藏條件:"
L["Options.HideWhen.Alone"] = "單獨時"
L["Options.HideWhen.Resting"] = "休息時"
L["Options.HideWhen.Resting.Desc"] = "在旅店或主城時隱藏增益提示。"
L["Options.HideWhen.Combat"] = "戰鬥中"
L["Options.HideWhen.Expiring"] = "在戰鬥中過期"
L["Options.HideWhen.Expiring.Desc"] = "已失效的增益仍會顯示。"
L["Options.HideWhen.Expiring.Desc.Forever"] =
    "已失效的增益效果仍會顯示。「戰鬥怒吼」在結束前仍會發出提醒，計時依據為您施放該技能的時間點。"
L["Options.HideWhen.Vehicle"] = "載具中"
L["Options.HideWhen.Vehicle.Desc"] =
    "在載具之中其他類別總是隱藏。這也會隱藏團隊增益與現場增益。"
L["Options.HideWhen.Mounted"] = "坐騎上"
L["Options.HideWhen.Taxi"] = "在航線上"
L["Options.HideWhen.Legacy"] = "舊資料片副本"
L["Options.HideWhen.Legacy.Desc"] = "在啟用傳統戰利品模式的舊資料片副本中隱藏所有增益提示。"
L["Options.HideWhen.Leveling"] = "升級中"

-- ============================================================================
-- OPTIONS: BUFF TRACKING MODE
-- ============================================================================
L["Options.BuffTracking"] = "增益追蹤"
L["Options.BuffTracking.All"] = "所有增益，所有玩家"
L["Options.BuffTracking.All.Desc"] =
    "顯示所有職業的團隊和職業增益，並追蹤整個隊伍的套用情況。"
L["Options.BuffTracking.MyBuffs"] = "僅我的增益，所有玩家"
L["Options.BuffTracking.MyBuffs.Desc"] =
    "僅顯示你的職業能提供的增益，但會追蹤整個隊伍的套用情況。"
L["Options.BuffTracking.OnlyMine"] = "所有增益，僅我需要的"
L["Options.BuffTracking.OnlyMine.Desc"] =
    "顯示所有類型的增益，但僅檢查自身是否擁有。不顯示團體數量統計。"
L["Options.BuffTracking.SelfOnly"] = "只有我的增益，只在我身上"
L["Options.BuffTracking.SelfOnly.Desc"] =
    "只顯示你的職業可以提供的增益，並且僅檢查自身是否擁有。沒有團體數量統計，也沒有你對其他人施加的增益。"
L["Options.BuffTracking.Smart"] = "智能"
L["Options.BuffTracking.Smart.Desc"] =
    "對你的職業提供的增益追蹤整個隊伍，對其他職業的增益僅檢查自身。"
L["Options.BuffTracking.Smart.Desc.Forever"] =
    "你的職業提供的增益效果會追蹤範圍內的盟友。其他職業的增益效果只會偵測你自己。"
L["Options.BuffTracking.Mode.Desc"] =
    "設置要顯示的團隊和職業增益，以及是追蹤整個隊伍還是僅追蹤自身。"
L["Options.BuffTracking.Override.Default"] = "預設 (使用上方模式)"
L["Options.BuffTracking.Override.OutsideInstances"] = "地城與團隊副本外"
L["Options.BuffTracking.Override.OutsideInstances.Desc"] =
    "在開放世界中使用的追蹤模式。在地城、團隊副本、事件與 PvP 中仍會使用上方所選的模式。"
L["Options.BuffTracking.Override.Combat"] = "戰鬥中"
L["Options.BuffTracking.Override.Combat.Desc"] =
    "戰鬥時使用的追蹤模式。例如，縮小為「僅我的增益」可在戰鬥外保留其他職業增益的提醒以便喊話，進入戰鬥後則隱藏。"
L["Options.BuffTracking.Override.PvPMatch"] = "在PvP對戰中"
L["Options.BuffTracking.Override.PvPMatch.Desc"] =
    "在競技場或戰場中，準備階段結束後，玩家會分散開來；因此，大多數人將無法對你施放增益效果，也無法獲取你身上的增益效果。"
L["Options.BuffTracking.Override.Leveling"] = "升級過程中"

-- ============================================================================
-- OPTIONS: PROFILES TAB
-- ============================================================================
L["Options.ActiveProfile"] = "當前設定檔"
L["Options.ActiveProfile.Desc"] = "在已保存的設置之間切換。每個角色可以使用不同的設定檔。"
L["Options.SelectProfile"] = "選擇設定檔"
L["Options.Profile"] = "設定檔"
L["Options.CopyFrom"] = "複製自"
L["Options.Delete"] = "刪除"
L["Options.PerSpecProfiles"] = "個別專精設定檔"
L["Options.PerSpecProfiles.Enable"] = "啟用個別專精設定檔"

-- ============================================================================
-- OPTIONS: IMPORT/EXPORT
-- ============================================================================
L["Options.ExportSettings"] = "導出設定"
L["Options.ExportSettings.Desc"] = "複製下方字符串以分享你的設置。"
L["Options.ImportSettings"] = "導入設定"
L["Options.ProfileImport.Title"] = "導入設定檔"
L["Options.ProfileImport.Replace"] = "替代啟用的設定檔 (%s)"
L["Options.ProfileImport.New"] = "建立新設定檔"
L["Options.ProfileImport.NameDisabled"] = "請先選擇建立新設定檔。"
L["Options.ProfileImport.NameRequired"] = "輸入新設定檔的名稱。"
L["Options.ProfileImport.NameExists"] = "此名稱的設定檔已經存在。"
L["Options.ProfileImport.Commit"] = "導入與重載"
L["Options.FailedExport"] = "導出失敗"
L["Options.UnknownError"] = "未知錯誤"

-- ============================================================================
-- OPTIONS: DIALOGS
-- ============================================================================
L["Dialog.Cancel"] = "取消"
L["Dialog.DeleteCustomBuff"] = '是否刪除自訂增益 "%s"？'
L["Dialog.DeleteProfile"] = '是否刪除設定檔 "%s"？你將無法復原它。'
L["Dialog.DeleteLoadout"] = '是否刪除天賦構建提醒 "%s"？'
L["Dialog.ResetProfile"] = "將目前設定檔設為預設值？這會重新載入使用者介面。"
L["Dialog.Reset"] = "重置"
L["Dialog.Reload"] = "重載"
L["Dialog.ReloadLanguage"] = "新語言將在使用者介面重新載入後生效。\n現在重載嗎？"
L["Dialog.NewProfilePrompt"] = "請輸入新設定檔的名稱："
L["Dialog.Create"] = "創建"
L["Dialog.DiscordPrompt"] = "加入BuffReminders的Discord頻道！\n複製下方網址以加入："
L["Dialog.KofiPrompt"] = "感謝您對BuffReminders的支持！\n複製下方網址 (Ctrl+C):"
L["Dialog.Close"] = "關閉"

-- ============================================================================
-- OPTIONS: TEST / LOCK
-- ============================================================================
L["Options.LockUnlock"] = "鎖定 / 解鎖"
L["Options.LockUnlock.Desc"] = "解鎖後將顯示定位點手柄，以便調整增益框架的位置。"
L["Options.TestAppearance"] = "測試圖示外觀"
L["Options.TestAppearance.Desc"] = "使用模擬數據顯示選定的增益以預覽外觀。"
L["Options.Test"] = "測試"
L["Options.StopTest"] = "停止測試"
L["Options.Lock"] = "鎖定"
L["Options.Unlock"] = "解鎖來移動"

-- ============================================================================
-- OPTIONS: CUSTOM BUFF DIALOG
-- ============================================================================
L["CustomBuff.Edit"] = "編輯自訂增益"
L["CustomBuff.Add"] = "添加自訂增益"
L["CustomBuff.AddButton"] = "+ 添加自訂增益"
L["CustomBuff.Empty"] = "尚未有自訂增益。下面新增一個。"
L["CustomBuff.RestrictedNote"] =
    "當與首領以及傳奇+戰鬥時隱藏 - WoW阻止在那裡讀取光環。條形發光檢測在戰鬥中有效。"
L["CustomBuff.AddSpellID"] = "+ 添加法術ID"
L["CustomBuff.AddItemID"] = "+ 添加物品ID"
L["CustomBuff.PickFromAuras"] = "從我的增益中挑選"

L["AuraPicker.Title"] = "光環與法術ID"
L["AuraPicker.PickTitle"] = "挑選個增益"
L["AuraPicker.Buffs"] = "增益"
L["AuraPicker.Debuffs"] = "減益"
L["AuraPicker.Refresh"] = "刷新"
L["AuraPicker.CopyHint"] = "按一下行或複製圖示，然後按 Ctrl+C。"
L["AuraPicker.Stacks"] = "堆疊"
L["AuraPicker.Source"] = "來源"
L["AuraPicker.Time"] = "時間"
L["AuraPicker.CopyRow"] = "複製行"
L["AuraPicker.CopyField"] = "複製"
L["AuraPicker.CopyAll"] = "複製全部"
L["AuraPicker.ShowList"] = "回到清單"
L["AuraPicker.CopyAllHint"] = "按Ctrl+C，然後按Esc返回。"
L["AuraPicker.SelectedHint"] = "按 Ctrl+C。再次按一下該行或按 Esc 取消選擇。"
L["AuraPicker.Copied"] = "已複製。"
L["AuraPicker.PickHint"] = "點選增益即可新增其法術ID。"
L["AuraPicker.Restricted"] =
    "魔獸世界會在戰鬥、首領戰、傳奇+和PvP中隱藏光環資料。請在這些場景之外再次開啟此清單。"
L["AuraPicker.NoUnit"] = "該單位不存在。用法：/br auras [單位]，例如 /br auras target。"
L["CustomBuff.Text"] = "疊加文字"
L["CustomBuff.LineBreakHint"] = "（使用 \\n 換行）"

-- Custom buff dialog tabs
L["CustomBuff.Tab.Buff"] = "增益"
L["CustomBuff.Tab.Use"] = "使用"
L["CustomBuff.Tab.When"] = "何時"

-- Custom buff dialog section headers
L["CustomBuff.Section.Track"] = "法術"
L["CustomBuff.Section.ShowIcon"] = "顯示"
L["CustomBuff.Section.Who"] = "角色"
L["CustomBuff.Section.Item"] = "需要物品"
L["CustomBuff.Section.Where"] = "顯示的地方"
L["CustomBuff.Section.OnClick"] = "點擊動作"

-- Custom buff dialog header
L["CustomBuff.NamePlaceholder"] = "命名此提醒器"
L["CustomBuff.NoSpellYet"] = "尚未有法術 - 在下方新增一個ID"

-- Custom buff mode toggles
L["CustomBuff.WhenActive"] = "啟用時"
L["CustomBuff.WhenMissing"] = "缺失時"
L["CustomBuff.OnlyIfSpellKnown"] = "只限已知法術"
L["CustomBuff.ShowWhen"] = "顯示"
L["CustomBuff.Expiration.Disabled"] = "過期警告僅適用於您缺失時顯示的增益"

-- Custom buff class dropdown
L["Class.Any"] = "任意"
L["Class.DeathKnight"] = "死亡騎士"
L["Class.DemonHunter"] = "惡魔獵人"
L["Class.Druid"] = "德魯伊"
L["Class.Evoker"] = "喚能師"
L["Class.Hunter"] = "獵人"
L["Class.Mage"] = "法師"
L["Class.Monk"] = "武僧"
L["Class.Paladin"] = "聖騎士"
L["Class.Priest"] = "牧師"
L["Class.Rogue"] = "盜賊"
L["Class.Shaman"] = "薩滿"
L["Class.Warlock"] = "術士"
L["Class.Warrior"] = "戰士"

-- Custom buff fields
L["CustomBuff.Spec"] = "專精"
L["CustomBuff.ItemCooldown"] = "冷卻"
L["CustomBuff.ItemCooldown.Any"] = "任何"
L["CustomBuff.ItemCooldown.OffCooldown"] = "冷卻完畢"
L["CustomBuff.ItemCooldown.OnCooldown"] = "冷卻中"
L["CustomBuff.ItemGate"] = "需要物品"
L["CustomBuff.ItemGate.Owned"] = "在背包中或已裝備"
L["CustomBuff.ItemGate.Equipped"] = "已裝備"
L["CustomBuff.ItemGate.Bags"] = "背包中"
L["CustomBuff.ItemGate.Always"] = "不需要"
L["CustomBuff.ItemGate.Desc"] =
    "只有當清單中至少有一項物品在此時，該圖示才會顯示。點擊物品即可使用該物品。"
L["CustomBuff.ItemGate.Disabled"] = "請先新增物品ID。"

-- Bar glow options
L["CustomBuff.BarGlow.WhenGlowing"] = "發光時檢測"
L["CustomBuff.BarGlow.WhenNotGlowing"] = "不發光時檢測"
L["CustomBuff.BarGlow.Disabled"] = "禁用"
L["CustomBuff.BarGlow"] = "動作條發光:"
L["CustomBuff.BarGlow.Desc"] =
    "在傳奇鑰石/PvP/戰鬥中由於增益API受限，使用動作條法術發光作為替代檢測方法。若僅追蹤增益是否存在，請禁用此項。"

-- Ready check / level
L["CustomBuff.ReadyCheckOnly"] = "僅準備確認時"
L["CustomBuff.Level"] = "等級:"
L["CustomBuff.Level.Any"] = "任意等級"
L["CustomBuff.Level.Max"] = "僅滿級"
L["CustomBuff.Level.BelowMax"] = "未滿級"
L["CustomBuff.Content"] = "內容"

-- Click action
L["CustomBuff.Action.TrackedSpell"] = "追蹤的法術"
L["CustomBuff.Action.Spell"] = "法術"
L["CustomBuff.Action.Item"] = "物品"
L["CustomBuff.Action.Macro"] = "巨集"
L["CustomBuff.Action.OnClick"] = "運行"
L["CustomBuff.Action.MacroHint"] = "例：/use item:12345\n/use 13"
L["CustomBuff.ItemIDs"] = "物品ID"
L["CustomBuff.Action.MacroText"] = "巨集"
L["CustomBuff.Action.SpellHint"] = "這可能與被追蹤的法術不同。追蹤此增益並施放技能。"
L["CustomBuff.Action.ItemHint"] = "點選操作會使用「物品」清單中的第一個物品。"

-- Save/Cancel/Delete
L["CustomBuff.Save"] = "保存"
L["CustomBuff.ValidateError"] = "加入一個有效的法術ID進行儲存。"

-- Share one custom buff
L["CustomBuff.Share.ExportTitle"] = "導出自訂增益"
L["CustomBuff.Share.ExportDesc"] = "複製下面的字串並將其交給其他玩家。"
L["CustomBuff.Share.ImportTitle"] = "導入自訂增益"
L["CustomBuff.Share.ImportDesc"] = "在下面貼上自訂增益字串。導入會新增一個新條目。"
L["CustomBuff.Share.Invalid"] = "這不是自訂增益的字串。"
L["CustomBuff.Share.ImportDisabled"] = "請先貼上一個自訂增益字串。"
L["CustomBuff.Share.MacroWarning"] = "點擊此增益即可運行上面的巨集。僅從您信任的來源匯入它。"
L["CustomBuff.Share.Spells"] = "法術:"
L["CustomBuff.Share.Runs"] = "點擊運行:"
L["CustomBuff.Share.Items"] = "物品:"

-- Custom buff status
L["CustomBuff.NotFound"] = "未找到"
L["CustomBuff.NotFoundRetry"] = "未找到 (重試)"
L["CustomBuff.Error"] = "錯誤:"

-- ============================================================================
-- OPTIONS: DISCORD
-- ============================================================================
L["Options.JoinDiscord"] = "加入Discord"
L["Options.JoinDiscord.Desc"] = "有反饋、功能請求或發現BUG？\n歡迎加入我們的Discord！"

-- ============================================================================
-- OPTIONS: KO-FI
-- ============================================================================
L["Options.SupportKofi"] = "在Ko-fi支持"

-- ============================================================================
-- OPTIONS: CUSTOM ANCHOR FRAMES
-- ============================================================================
L["Options.CustomAnchorFrames.Desc"] =
    "在定位點下拉選單中添加全局框架名稱。（例：MyAddon_PlayerFrame）\n游戲中不存在的框架會自動跳過。"
L["Options.CustomAnchorFrames.Empty"] = "無框架添加。"
L["Options.New"] = "新建"
L["Options.ResetToDefaults"] = "重置為預設值"

-- ============================================================================
-- OPTIONS: MISC
-- ============================================================================
L["Options.Min"] = "分鐘"

-- ============================================================================
-- COMPONENTS
-- ============================================================================
-- Content filter tooltip
L["Content.ClickToFilter"] = "點擊以按 %s 難度過濾"
L["Content.ClickToToggleVisibility"] = "點擊切換 %s 的可視性"

-- Width and height link
L["DimensionLink.Link"] = "寬度和高度連動"
L["DimensionLink.Unlink"] = "取消寬度和高度的連動"
L["DimensionLink.Desc"] = "連動後，更改其中一個會同時更新兩個。"

-- Mover labels
-- Anchor dropdown: "%s %s" takes the owner (Blizzard, Cell, ...) and the role.
-- "%s (%s)" takes the role and the frame's own name, for a discovered unit frame.
L["Mover.AnchorFrameEntry"] = "%s %s"
L["Mover.UnitFrameEntry"] = "%s (%s)"
L["Mover.Role.Player"] = "玩家框架"
L["Mover.Role.Target"] = "目標框架"
L["Mover.Role.Focus"] = "焦點框架"
L["Mover.Role.Pet"] = "寵物框架"
L["Mover.Role.Party"] = "隊伍框架"
L["Mover.Role.Raid"] = "團隊框架"
L["Mover.Role.Boss"] = "首領框架"
L["Mover.Frame.Minimap"] = "小地圖"
L["Mover.Frame.ObjectiveTracker"] = "目標追蹤器"
L["Mover.PickFrame"] = "挑選"
L["Mover.PickHint"] = "指向一個框架並點擊它。右鍵或按Esc鍵取消。"
L["Mover.PickNone"] = "鼠標下沒有框架"
L["Mover.Frame.EssentialCooldowns"] = "基本冷卻時間"
L["Mover.Frame.UtilityCooldowns"] = "功能冷卻時間"
L["Mover.Frame.TrackedBuffIcons"] = "追蹤增益圖示"
L["Mover.Frame.TrackedBuffBars"] = "追蹤增益條"
L["Mover.AnchorHidden"] = "(隱藏)"
L["Mover.AnchorNotFound"] = "(未找到)"

-- Pet labels
L["Pet.Revive"] = "復活寵物"
L["Pet.Felguard"] = "惡魔守衛"
L["Pet.Imp"] = "小鬼"
L["Pet.Voidwalker"] = "虛無行者"
L["Pet.Felhunter"] = "惡魔獵犬"
L["Pet.Sayaad"] = "薩亞德"
L["Pet.Succubus"] = "魅魔"
L["Pet.Incubus"] = "夢魔"
L["Pet.Ghoul"] = "食屍鬼"
L["Pet.WaterElemental"] = "水元素"
L["Pet.SpiritBeast"] = "靈獸"

-- Appearance grid labels
L["Appearance.Width"] = "寬度"
L["Appearance.Height"] = "高度"
L["Appearance.Zoom"] = "縮放"
L["Appearance.Border"] = "邊框"
L["Appearance.Spacing"] = "間距"
L["Appearance.Alpha"] = "透明度"
L["Appearance.TextColor"] = "文字顏色"
L["Appearance.TextOpacity"] = "文字透明度"

-- Slider tooltip
L["Component.AdjustValue"] = "調整數值"
L["Component.AdjustValue.Desc"] = "點擊以輸入數值。使用 - 和 + 按鈕進行調整；按住 Shift 鍵可進行較大幅度的調整。"
L["Component.AdjustValue.ClickHint"] = "點擊數字即可輸入具體數值"

-- Dropdown menu search
L["Component.Dropdown.NoMatch"] = "無匹配的選項。"

-- Key field
L["Component.KeyField.Listening"] = "按下按鍵或按鈕（按 Esc 取消）"

-- Disabled-control explanations
-- The title of the disabled reason of a control with no name.
L["Component.DisabledReason.Title"] = "已停用"
L["DisabledReason.CombatOverride"] =
    '上面"戰鬥中"隱藏已啟用，因此戰鬥中不會顯示任何內容，且此覆蓋不會產生任何效果。\n取消勾選以使用戰鬥追踪覆蓋。'
L["DisabledReason.PerSpecProfiles"] = '請先開啟「啟用各專精設定檔」。'
L["DisabledReason.LevelingOverride"] =
    '上面"升級"隱藏已啟用，因此在升級時不會顯示任何內容，且此覆蓋不會產生任何效果。\nU取消勾選以使用升級追蹤覆蓋。'
L["DisabledReason.ExpiringInCombat"] = '"戰鬥中"隱藏已啟用，所以在戰鬥中一切都被隱藏了。'
L["DisabledReason.HealthstoneThreshold"] = '請先啟用"低時發出警告"。'
L["DisabledReason.KeybindingCombat"] = "戰鬥中無法更改按鍵設定。"
L["DisabledReason.ClickToCast"] = '請先啟用"點擊施法"。'

-- Common words
L["Common.Add"] = "添加"
L["Common.OnHover"] = "在懸停"
L["Common.Edit"] = "編輯"
L["Common.Export"] = "導出"
L["Common.Import"] = "導入"
L["Common.Search"] = "搜尋"
L["Common.Name"] = "名稱"
L["Common.SpellID"] = "法術ID"
L["Common.SpellIDs"] = "法術ID"
L["Common.Class"] = "職業"
L["Common.None"] = "無"
L["Common.On"] = "開啟"
L["Common.Off"] = "關閉"
L["Common.Always"] = "永遠"
L["Common.Never"] = "從不"
L["Common.ResetToDefault"] = "重置回預設"
L["Common.HideInCombat"] = "戰鬥中隱藏"
L["Common.ShowTooltips"] = "顯示工具提示"
L["Common.MainHand"] = "主手"
L["Common.OffHand"] = "副手"
L["Common.AlreadyFirst"] = "已經是最先了。"
L["Common.AlreadyLast"] = "已經是最後了"

-- Direction labels
L["Direction.Left"] = "左"
L["Direction.Center"] = "中"
L["Direction.Right"] = "右"
L["Direction.Up"] = "上"
L["Direction.Down"] = "下"
L["Direction.Top"] = "頂部"
L["Direction.Bottom"] = "底部"
L["Direction.Label"] = "方向"

-- Content visibility
L["Content.ShowIn"] = "顯示在："
-- A content type, then the difficulties that it shows in.
L["Content.WithDifficulties"] = "%s：%s"

-- Content toggle definitions
L["Content.OpenWorld"] = "野外"
L["Content.Housing"] = "房屋"
L["Content.Scenarios"] = "場景戰役(探究、挑戰等)"
L["Content.Dungeons"] = "地下城(包含M+)"
L["Content.AnyDungeon"] = "地下城"
L["Content.Dungeon"] = "地下城"
L["Content.Raids"] = "團隊副本"
L["Content.Raid"] = "團隊副本"
L["Content.DungeonsAndRaids"] = "地下城與團隊副本"
L["Content.PvP"] = "PvP"

-- Scenario difficulty
L["Content.Delves"] = "探究"
L["Content.Delve"] = "探究"
L["Content.OtherScenarios"] = "其他場景戰役"

-- Dungeon difficulty
L["Content.NormalDungeons"] = "普通地下城"
L["Content.HeroicDungeons"] = "英雄地下城"
L["Content.MythicDungeons"] = "傳奇地下城"
L["Content.MythicPlus"] = "傳奇+鑰石"
L["Content.TimewalkingDungeons"] = "時光漫游地下城"
L["Content.FollowerDungeons"] = "追隨者地下城"

-- Raid difficulty
L["Content.LFR"] = "隨機團隊"
L["Content.NormalRaids"] = "普通團隊副本"
L["Content.HeroicRaids"] = "英雄團隊副本"
L["Content.MythicRaids"] = "傳奇團隊副本"

-- PvP types
L["Content.Arena"] = "競技場"
L["Content.Battleground"] = "戰場"
L["Content.Battlegrounds"] = "戰場"
