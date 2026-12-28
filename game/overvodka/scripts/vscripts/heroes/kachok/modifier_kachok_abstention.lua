modifier_kachok_abstention = class({})

function modifier_kachok_abstention:IsPurgable()
	return false
end

function modifier_kachok_abstention:IsHidden()
	return false
end

function modifier_kachok_abstention:GetAttributes()
    return MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_kachok_abstention:OnCreated( kv )
    if not IsServer() then return end
    self.ability = self:GetAbility()
    self.caster = self:GetCaster()
    if not self.ability or self.ability:IsNull() or not self.caster or self.caster:IsNull() then return end
    self.scale = self.caster:GetModelScale()
    self.stack_count = 0
    self:SetStackCount(self.stack_count)
    if self.caster:IsIllusion() then return end
    self:StartIntervalThink(0.1)
    self:OnIntervalThink()
end

function modifier_kachok_abstention:OnRefresh( kv )
    if not IsServer() then return end
    self.ability = self:GetAbility()
    self.caster = self:GetCaster()
end

function modifier_kachok_abstention:OnIntervalThink()
    if not IsServer() then return end
    if not self.ability or self.ability:IsNull() or not self.caster or self.caster:IsNull() then
        self:StartIntervalThink(-1)
        return
    end
    if self.ability:GetLevel() < 1 then return end

    if self.caster:IsIllusion() or not self.ability:IsCooldownReady() or self.caster:PassivesDisabled() or not self.caster:IsAlive() then return end

    self:AddAttributes()
    self.ability:UseResources( false, false, false, true )
end

function modifier_kachok_abstention:AddAttributes()
    if not IsServer() then return end
    local caster = self.caster
    local ability = self.ability
    if not caster or caster:IsNull() or not ability or ability:IsNull() then return end
    if not caster.ModifyStrength then return end

    local attribute_gain = ability.GetAttributeGain and ability:GetAttributeGain() or ability:GetSpecialValueFor("bonus_attribute")
    self.scale = (self.scale or caster:GetModelScale()) + 0.01
    if not caster:HasModifier("modifier_kachok_trenbolone") then
        caster:SetModelScale(self.scale)
    end
    if caster:HasScepter() then
        caster:ModifyAgility(attribute_gain)
        caster:ModifyIntellect(attribute_gain)
    end
    caster:ModifyStrength(attribute_gain)
    self.stack_count = (self.stack_count or 0) + 1
    self:SetStackCount(self.stack_count)
end