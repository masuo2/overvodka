LinkLuaModifier("modifier_speed_innate", "heroes/speed/speed_innate", LUA_MODIFIER_MOTION_NONE)

speed_innate = class({})



function speed_innate:GetAbilityTextureName()
    local caster = self:GetCaster()
    if IsValid(caster) and caster:HasModifier("modifier_overvodka_store_skin_5") then
        return "speed_innate_skin"
    end
    return "speed_innate"
end

function speed_innate:GetIntrinsicModifierName()
    return "modifier_speed_innate"
end

modifier_speed_innate = class({})

function modifier_speed_innate:IsHidden() return false end
function modifier_speed_innate:IsPurgable() return false end

function modifier_speed_innate:OnCreated()
    if not IsServer() then return end
end

function modifier_speed_innate:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE
    }
end

function modifier_speed_innate:GetModifierMoveSpeedBonus_Percentage()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(parent, ability) or parent:PassivesDisabled() then return 0 end
    return ability:GetSpecialValueFor("ms_pct") * parent:GetLevel()
end