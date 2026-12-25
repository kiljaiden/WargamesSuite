WGSMedios.Chunk("BiS", function(...)
-- Iconos de clase y de especialización (claves en inglés, como en Data/Fuente_*.lua)
PathwatchArsenal_spec_icons = {
    ["Death knight"] = {
        ["classIcon"] = "Interface\\Icons\\Spell_deathknight_classicon",
        ["Blood tank"] = "Interface\\Icons\\Spell_Deathknight_BloodPresence",
        ["Frost"] = "Interface\\Icons\\Spell_Deathknight_FrostPresence",
        ["Unholy"] = "Interface\\Icons\\Spell_Deathknight_UnholyPresence"
    },
    ["Druid"] = {
        ["classIcon"] = "Interface\\Icons\\ability_druid_maul",
        ["Balance"] = "Interface\\Icons\\Spell_Nature_StarFall",
        ["Feral tank"] = "Interface\\Icons\\Ability_Racial_BearForm",
        ["Feral dps"] = "Interface\\Icons\\Ability_Druid_CatForm",
        ["Restoration"] = "Interface\\Icons\\Spell_Nature_HealingTouch"
    },
    ["Hunter"] = {
        ["classIcon"] = "Interface\\Icons\\inv_weapon_bow_07",
        ["Beast mastery"] = "Interface\\Icons\\Ability_Hunter_BeastTaming",
        ["Marksmanship"] = "Interface\\Icons\\Ability_Marksmanship",
        ["Survival"] = "Interface\\Icons\\Ability_Hunter_SurvivalInstincts"
    },
    ["Mage"] = {
        ["classIcon"] = "Interface\\Icons\\inv_staff_13",
        ["Arcane"] = "Interface\\Icons\\Spell_Holy_MagicalSentry",
        ["Fire"] = "Interface\\Icons\\Spell_Fire_FireBolt02",
        ["Fire FFB"] = "Interface\\Icons\\Spell_Fire_FlameBolt",
        ["Frost"] = "Interface\\Icons\\Spell_Frost_FrostBolt02"
    },
    ["Paladin"] = {
        ["classIcon"] = "Interface\\Icons\\ability_thunderbolt",
        ["Holy"] = "Interface\\Icons\\Spell_Holy_HolyBolt",
        ["Protection"] = "Interface\\Icons\\Ability_Paladin_ShieldoftheTemplar",
        ["Retribution"] = "Interface\\Icons\\Spell_Holy_AuraOfLight"
    },
    ["Priest"] = {
        ["classIcon"] = "Interface\\Icons\\inv_staff_30",
        ["Discipline"] = "Interface\\Icons\\Spell_Holy_PowerWordShield",
        ["Holy"] = "Interface\\Icons\\Spell_Holy_GuardianSpirit",
        ["Shadow"] = "Interface\\Icons\\Spell_Shadow_ShadowWordPain"
    },
    ["Rogue"] = {
        ["classIcon"] = "Interface\\Icons\\inv_throwingknife_04",
        ["Assassination"] = "Interface\\Icons\\Ability_Rogue_Eviscerate",
        ["Combat"] = "Interface\\Icons\\Ability_BackStab"
    },
    ["Shaman"] = {
        ["classIcon"] = "Interface\\Icons\\spell_nature_bloodlust",
        ["Elemental"] = "Interface\\Icons\\Spell_Nature_Lightning",
        ["Enhancement"] = "Interface\\Icons\\Spell_Nature_LightningShield",
        ["Restoration"] = "Interface\\Icons\\Spell_Nature_MagicImmunity"
    },
    ["Warlock"] = {
        ["classIcon"] = "Interface\\Icons\\spell_nature_drowsy",
        ["Affliction"] = "Interface\\Icons\\Spell_Shadow_DeathCoil",
        ["Demonology"] = "Interface\\Icons\\Spell_Shadow_Metamorphosis",
        ["Destruction"] = "Interface\\Icons\\Spell_Shadow_RainOfFire",
        ["Destruction fire"] = "Interface\\Icons\\Spell_Shadow_RainOfFire"
    },
    ["Warrior"] = {
        ["classIcon"] = "Interface\\Icons\\inv_sword_27",
        ["Fury"] = "Interface\\Icons\\Ability_Warrior_InnerRage",
        ["Protection"] = "Interface\\Icons\\Ability_Warrior_DefensiveStance"
    }
}

-- Especializaciones que solo existen en las fuentes WoWTBC / Wowhead
PathwatchArsenal_spec_icons["Death knight"]["Blood dps"] = "Interface\\Icons\\Spell_Deathknight_BloodPresence"
PathwatchArsenal_spec_icons["Rogue"]["Subtlety"] = "Interface\\Icons\\Ability_Ambush"
PathwatchArsenal_spec_icons["Warrior"]["Arms"] = "Interface\\Icons\\Ability_Warrior_SavageBlow"
end)
