modifier_kachok_big_tasty_buff = class({})

function modifier_kachok_big_tasty_buff:GetAttributes()
    return MODIFIER_ATTRIBUTE_NONE
end

function modifier_kachok_big_tasty_buff:IsPurgable()
    return true
end

function modifier_kachok_big_tasty_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
        MODIFIER_PROPERTY_BONUS_NIGHT_VISION,
        MODIFIER_PROPERTY_MOVESPEED_LIMIT,
        MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE,
        MODIFIER_PROPERTY_MOVESPEED_BASE_OVERRIDE,
    }
end

function modifier_kachok_big_tasty_buff:OnCreated( kv )
    self.parent = self:GetParent()
    self.ability = self:GetAbility()

    if self.ability and not self.ability:IsNull() then
        self.crit_chance = self.ability:GetSpecialValueFor("crit_chance")
        self.crit_damage = self.ability:GetSpecialValueFor("crit_damage")
        self.bonus_night_vision = self.ability:GetSpecialValueFor("bonus_night_vision")
        self.speed = self.ability:GetSpecialValueFor("speed")
    else
        self.crit_chance = self.crit_chance or 0
        self.crit_damage = self.crit_damage or 0
        self.bonus_night_vision = self.bonus_night_vision or 0
        self.speed = self.speed or 0
    end

    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end

    if not self.particle then
        self.particle = ParticleManager:CreateParticle("particles/units/heroes/hero_lycan/lycan_shapeshift_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent)
        ParticleManager:SetParticleControlEnt(self.particle, 0, self.parent, PATTACH_POINT_FOLLOW, "attach_head", self.parent:GetAbsOrigin(), true)
        ParticleManager:SetParticleControlEnt(self.particle, 1, self.parent, PATTACH_POINT_FOLLOW, "attach_head", self.parent:GetAbsOrigin(), true)
        ParticleManager:SetParticleControlEnt(self.particle, 3, self.parent, PATTACH_POINT_FOLLOW, "attach_head", self.parent:GetAbsOrigin(), true)
    end
end

function modifier_kachok_big_tasty_buff:OnRefresh( kv )
    self:OnCreated( kv )
end

function modifier_kachok_big_tasty_buff:OnDestroy()
    if not IsServer() then return end
    if self.particle then
        ParticleManager:DestroyParticle(self.particle, false)
        ParticleManager:ReleaseParticleIndex(self.particle)
        self.particle = nil
    end
    if self.parent and not self.parent:IsNull() then
        local revert_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_lycan/lycan_shapeshift_revert.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent)
        ParticleManager:SetParticleControlEnt(revert_particle, 0, self.parent, PATTACH_POINT_FOLLOW, "attach_head", self.parent:GetAbsOrigin(), true)
        ParticleManager:SetParticleControlEnt(revert_particle, 3, self.parent, PATTACH_POINT_FOLLOW, "attach_head", self.parent:GetAbsOrigin(), true)
        ParticleManager:ReleaseParticleIndex(revert_particle)
    end
end


function modifier_kachok_big_tasty_buff:GetModifierPreAttack_CriticalStrike()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end
    if (self.crit_chance or 0) > 0 and RollPseudoRandomPercentage(self.crit_chance, DOTA_PSEUDO_RANDOM_WOLF_CRIT, self.parent) then
        return self.crit_damage
    end
end

function modifier_kachok_big_tasty_buff:GetBonusNightVision()
    return self.bonus_night_vision or 0
end

function modifier_kachok_big_tasty_buff:GetModifierMoveSpeed_Limit()
    return self.speed or 0
end

function modifier_kachok_big_tasty_buff:GetModifierMoveSpeed_Absolute()
    return self.speed or 0
end

function modifier_kachok_big_tasty_buff:GetModifierMoveSpeedOverride()
    return self.speed or 0
end