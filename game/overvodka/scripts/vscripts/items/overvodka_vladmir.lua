local VladmirAura = require("items/vladmir_aura")

LinkLuaModifier("modifier_item_overvodka_vladmir", "items/overvodka_vladmir", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_overvodka_vladmir_aura", "items/overvodka_vladmir", LUA_MODIFIER_MOTION_NONE)

item_overvodka_vladmir = class({})

function item_overvodka_vladmir:GetIntrinsicModifierName()
    return "modifier_item_overvodka_vladmir"
end

modifier_item_overvodka_vladmir = class({})

function modifier_item_overvodka_vladmir:IsHidden() return true end
function modifier_item_overvodka_vladmir:IsPurgable() return false end
function modifier_item_overvodka_vladmir:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end
function modifier_item_overvodka_vladmir:IsAuraActiveOnDeath() return false end

function modifier_item_overvodka_vladmir:IsAura()
    if not IsServer() then return false end
    local modifiers = self:GetParent():FindAllModifiersByName("modifier_item_overvodka_vladmir")
    return modifiers[1] == self
end

function modifier_item_overvodka_vladmir:GetAuraRadius()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("aura_radius") or 0
end

function modifier_item_overvodka_vladmir:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_item_overvodka_vladmir:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_item_overvodka_vladmir:GetAuraSearchFlags()
    return DOTA_UNIT_TARGET_FLAG_INVULNERABLE
end

function modifier_item_overvodka_vladmir:GetModifierAura()
    return "modifier_item_overvodka_vladmir_aura"
end

function modifier_item_overvodka_vladmir:GetAuraDuration()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("aura_linger") or 0.5
end

function modifier_item_overvodka_vladmir:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
    }
end

function modifier_item_overvodka_vladmir:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_armor") or 0
end

function modifier_item_overvodka_vladmir:GetModifierConstantManaRegen()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_mana_regen") or 0
end

modifier_item_overvodka_vladmir_aura = class({})

function modifier_item_overvodka_vladmir_aura:IsHidden() return false end
function modifier_item_overvodka_vladmir_aura:IsPurgable() return false end

function modifier_item_overvodka_vladmir_aura:OnCreated()
    VladmirAura.ReadValues(self)
end

function modifier_item_overvodka_vladmir_aura:OnRefresh()
    VladmirAura.ReadValues(self)
end

function modifier_item_overvodka_vladmir_aura:DeclareFunctions()
    return VladmirAura.DeclareFunctions()
end

function modifier_item_overvodka_vladmir_aura:IsSuppressed()
    return self:GetParent():HasModifier("modifier_item_aura_boots_vladmir_aura")
end

function modifier_item_overvodka_vladmir_aura:GetModifierPhysicalArmorBonus()
    return VladmirAura.GetArmor(self, self:IsSuppressed())
end

function modifier_item_overvodka_vladmir_aura:GetModifierConstantManaRegen()
    return VladmirAura.GetManaRegen(self, self:IsSuppressed())
end

function modifier_item_overvodka_vladmir_aura:GetModifierBaseDamageOutgoing_Percentage()
    return VladmirAura.GetDamage(self, self:IsSuppressed())
end

function modifier_item_overvodka_vladmir_aura:OnTakeDamage(params)
    VladmirAura.OnTakeDamage(self, params, self:IsSuppressed())
end
