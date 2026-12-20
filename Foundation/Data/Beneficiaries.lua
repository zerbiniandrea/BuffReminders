local _, ns = ...
---@class BR
local BR = ns

local Spec = BR.Spec

-- Classes that benefit from each buff, for a unit with no known spec. A buff with no
-- entry benefits every class.
---@type BuffBeneficiaries
BR.BuffBeneficiaries = {
    intellect = {
        MAGE = true,
        WARLOCK = true,
        PRIEST = true,
        DRUID = true,
        SHAMAN = true,
        MONK = true,
        EVOKER = true,
        PALADIN = true,
    },
    attackPower = {
        WARRIOR = true,
        ROGUE = true,
        HUNTER = true,
        DEATHKNIGHT = true,
        PALADIN = true,
        MONK = true,
        DRUID = true,
        DEMONHUNTER = true,
        SHAMAN = true,
    },
}

-- Hunters use mana on WoW Forever. Spirit helps the same mana users.
BR.BuffBeneficiaries.intellect.HUNTER = BR.ByClient({ retail = BR.NONE, forever = true })
BR.BuffBeneficiaries.spirit = BR.ByClient({ retail = BR.NONE, forever = BR.BuffBeneficiaries.intellect })

-- Specs that benefit from each buff. For a unit with a known spec, this table overrides
-- BuffBeneficiaries. A buff with no entry benefits every spec.
BR.SpecBeneficiaries = {
    intellect = {
        [Spec.MageArcane] = true,
        [Spec.MageFire] = true,
        [Spec.MageFrost] = true,
        [Spec.PriestDiscipline] = true,
        [Spec.PriestHoly] = true,
        [Spec.PriestShadow] = true,
        [Spec.WarlockAffliction] = true,
        [Spec.WarlockDemonology] = true,
        [Spec.WarlockDestruction] = true,
        [Spec.DruidBalance] = true,
        [Spec.DruidRestoration] = true,
        [Spec.ShamanElemental] = true,
        [Spec.ShamanRestoration] = true,
        [Spec.MonkMistweaver] = true,
        [Spec.PaladinHoly] = true,
        [Spec.EvokerDevastation] = true,
        [Spec.EvokerPreservation] = true,
        [Spec.EvokerAugmentation] = true,
        [Spec.DemonHunterDevourer] = true,
    },
    attackPower = {
        [Spec.WarriorArms] = true,
        [Spec.WarriorFury] = true,
        [Spec.WarriorProtection] = true,
        [Spec.RogueAssassination] = true,
        [Spec.RogueOutlaw] = true,
        [Spec.RogueSubtlety] = true,
        [Spec.HunterBeastMastery] = true,
        [Spec.HunterMarksmanship] = true,
        [Spec.HunterSurvival] = true,
        [Spec.DeathKnightBlood] = true,
        [Spec.DeathKnightFrost] = true,
        [Spec.DeathKnightUnholy] = true,
        [Spec.DemonHunterHavoc] = true,
        [Spec.DemonHunterVengeance] = true,
        [Spec.DruidFeral] = true,
        [Spec.DruidGuardian] = true,
        [Spec.ShamanEnhancement] = true,
        [Spec.MonkBrewmaster] = true,
        [Spec.MonkWindwalker] = true,
        [Spec.PaladinProtection] = true,
        [Spec.PaladinRetribution] = true,
    },
}

---@param key string Key in BuffBeneficiaries
---@param class string
---@return boolean
function BR.ClassBenefits(key, class)
    local classes = BR.BuffBeneficiaries[key]
    return not classes or classes[class] == true
end
