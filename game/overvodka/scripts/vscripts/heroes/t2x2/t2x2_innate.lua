LinkLuaModifier("modifier_t2x2_innate", "heroes/t2x2/t2x2_innate", LUA_MODIFIER_MOTION_NONE)

t2x2_innate = class({})



function t2x2_innate:GetIntrinsicModifierName()
    return "modifier_t2x2_innate"
end

modifier_t2x2_innate = class({})

function modifier_t2x2_innate:IsHidden() return true  end
function modifier_t2x2_innate:IsPurgable() return false end
function modifier_t2x2_innate:RemoveOnDeath() return false end

function modifier_t2x2_innate:OnCreated()
    if not IsServer() then return end
end

function modifier_t2x2_innate:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
        MODIFIER_PROPERTY_STATUS_RESISTANCE,
        MODIFIER_PROPERTY_MODEL_SCALE,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_t2x2_innate:GetModifierPreAttack_BonusDamage()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then return 0 end
    return parent:GetLevel() * ability:GetSpecialValueFor("lvl_damage")
end

function modifier_t2x2_innate:GetModifierStatusResistance()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then return 0 end
    return parent:GetLevel() * ability:GetSpecialValueFor("lvl_status_resistance")
end

function modifier_t2x2_innate:GetModifierModelScale()
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return 0 end
    return parent:GetLevel() * 2
end

function modifier_t2x2_innate:GetModifierMoveSpeedBonus_Percentage()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then return 0 end
    return parent:GetLevel() * ability:GetSpecialValueFor("lvl_slow")
end
