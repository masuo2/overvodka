modifier_kachok_trenbolone = class({})

function modifier_kachok_trenbolone:IsHidden()
	return false
end

function modifier_kachok_trenbolone:IsBuff()
    return true
end

function modifier_kachok_trenbolone:IsPurgable()
	return false
end

function modifier_kachok_trenbolone:OnCreated( kv )
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bat = ability:GetSpecialValueFor("base_attack_time")
        self.attack_speed = ability:GetSpecialValueFor("bonus_as")
        self.range = ability:GetSpecialValueFor("bonus_range")
    else
        self.bat = self.bat or 1.4
        self.attack_speed = self.attack_speed or 0
        self.range = self.range or 0
    end

    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end

    local transformParticle = ParticleManager:CreateParticle("particles/units/heroes/hero_terrorblade/terrorblade_metamorphosis_transform.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(transformParticle, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(transformParticle)

    if not self.buff_particle then
        local p = ParticleManager:CreateParticle("particles/heroes/kachok/kachok_trenbolone_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
        self:AddParticle(p, false, false, -1, false, false)
        self.buff_particle = p
    end
end

function modifier_kachok_trenbolone:OnRefresh( kv )
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bat = ability:GetSpecialValueFor("base_attack_time")
        self.attack_speed = ability:GetSpecialValueFor("bonus_as")
        self.range = ability:GetSpecialValueFor("bonus_range")
    end

    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end

    local transformParticle = ParticleManager:CreateParticle("particles/units/heroes/hero_terrorblade/terrorblade_metamorphosis_transform.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(transformParticle, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(transformParticle)
end

function modifier_kachok_trenbolone:OnDestroy()
    if not IsServer() then return end
end

function modifier_kachok_trenbolone:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_BASE_ATTACK_TIME_CONSTANT,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_MODEL_CHANGE
    }
end

function modifier_kachok_trenbolone:GetModifierBaseAttackTimeConstant()
    return self.bat
end

function modifier_kachok_trenbolone:GetModifierAttackSpeedBonus_Constant()
    return self.attack_speed
end

function modifier_kachok_trenbolone:GetModifierAttackRangeBonus()
    return self.range
end

function modifier_kachok_trenbolone:GetModifierModelChange()
    return "models/items/warlock/golem/hellsworn_golem/hellsworn_golem.vmdl"
end