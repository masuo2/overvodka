LinkLuaModifier("modifier_stint_innate", "heroes/stint/stint_innate.lua", LUA_MODIFIER_MOTION_NONE)

stint_innate = class({})



function stint_innate:GetIntrinsicModifierName()
    return "modifier_stint_innate"
end

modifier_stint_innate = class({})

function modifier_stint_innate:IsHidden()
    return true
end

function modifier_stint_innate:IsPurgable()
    return false
end

function modifier_stint_innate:RemoveOnDeath()
    return false
end

function modifier_stint_innate:DeclareFunctions()
    local funcs = {
        MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE,
    }
    return funcs
end

function modifier_stint_innate:GetModifierPercentageCooldown()
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then return 0 end
    if parent:PassivesDisabled() or not parent.GetStrength then return 0 end
    local str_pct = ab:GetSpecialValueFor("str_pct")
    local strength = parent:GetStrength()
    return str_pct * strength
end
