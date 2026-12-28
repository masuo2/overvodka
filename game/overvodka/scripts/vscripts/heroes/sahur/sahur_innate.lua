LinkLuaModifier("modifier_sahur_innate", "heroes/sahur/sahur_innate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sahur_innate_checker", "heroes/sahur/sahur_innate", LUA_MODIFIER_MOTION_NONE)
sahur_innate = class({})



function sahur_innate:GetIntrinsicModifierName()
    return "modifier_sahur_innate_checker"
end

modifier_sahur_innate_checker = class({})

function modifier_sahur_innate_checker:IsHidden() return true end
function modifier_sahur_innate_checker:IsPurgable() return false end
function modifier_sahur_innate_checker:RemoveOnDeath() return false end

function modifier_sahur_innate_checker:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then return end
    self:StartIntervalThink(0.2)
end

function modifier_sahur_innate_checker:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() or not parent:IsAlive() or parent:PassivesDisabled() then
        if parent:HasModifier("modifier_sahur_innate") then
            parent:RemoveModifierByName("modifier_sahur_innate")
        end
        return
    end
    if parent:HasModifier("modifier_get_xp") then
        if not parent:HasModifier("modifier_sahur_innate") then
            parent:AddNewModifier(parent, ability, "modifier_sahur_innate", {})
        end
    else
        if parent:HasModifier("modifier_sahur_innate") then
            parent:RemoveModifierByName("modifier_sahur_innate")
        end
    end
end

function modifier_sahur_innate_checker:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if parent and not parent:IsNull() and parent:HasModifier("modifier_sahur_innate") then
        parent:RemoveModifierByName("modifier_sahur_innate")
    end
end

modifier_sahur_innate = class({})

function modifier_sahur_innate:IsHidden() return false end
function modifier_sahur_innate:IsPurgable() return false end

function modifier_sahur_innate:OnCreated()
end

function modifier_sahur_innate:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_sahur_innate:GetModifierConstantHealthRegen()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("regen")
end

function modifier_sahur_innate:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("armor")
end

function modifier_sahur_innate:GetModifierPreAttack_BonusDamage()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("damage")
end

function modifier_sahur_innate:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("movespeed")
end