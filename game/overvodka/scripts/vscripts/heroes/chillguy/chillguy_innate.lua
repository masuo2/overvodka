LinkLuaModifier( "modifier_chillguy_innate", "heroes/chillguy/chillguy_innate", LUA_MODIFIER_MOTION_NONE )

chillguy_innate = class({})



function chillguy_innate:GetIntrinsicModifierName()
    return "modifier_chillguy_innate"
end


modifier_chillguy_innate = class({})

function modifier_chillguy_innate:IsHidden() return true end
function modifier_chillguy_innate:IsPurgable() return false end
function modifier_chillguy_innate:RemoveOnDeath() return false end

function modifier_chillguy_innate:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE,
        MODIFIER_PROPERTY_MANA_REGEN_TOTAL_PERCENTAGE,
    }
end

function modifier_chillguy_innate:OnCreated()
    if not IsServer() then return end
    self:StartIntervalThink(0.1)
end

function modifier_chillguy_innate:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    if not parent or parent:IsNull() then
        self:StartIntervalThink(-1)
        return
    end
    if not parent:IsAlive() or parent:PassivesDisabled() then
        if self:GetStackCount() ~= 0 then
            self:SetStackCount(0)
        end
        return
    end
    local isMoving = parent:IsMoving()
    local desired = (not isMoving or (parent:HasScepter() and parent:HasModifier("modifier_chillguy_r"))) and 1 or 0
    if self:GetStackCount() ~= desired then
        self:SetStackCount(desired)
    end
end

function modifier_chillguy_innate:GetModifierPhysicalArmorBonus()
    if self:GetStackCount() > 0 then
        local ability = self:GetAbility()
        local parent = self:GetParent()
        if not ability or ability:IsNull() or not parent or parent:IsNull() then return 0 end
        return ability:GetSpecialValueFor("armor") * parent:GetLevel()
    end
    return 0
end

function modifier_chillguy_innate:GetModifierHealthRegenPercentage()
    if self:GetStackCount() > 0 then
        local ability = self:GetAbility()
        if not ability or ability:IsNull() then return 0 end
        return ability:GetSpecialValueFor("hp")
    end
    return 0
end

function modifier_chillguy_innate:GetModifierTotalPercentageManaRegen()
    if self:GetStackCount() > 0 then
        local ability = self:GetAbility()
        if not ability or ability:IsNull() then return 0 end
        return ability:GetSpecialValueFor("hp")
    end
    return 0
end