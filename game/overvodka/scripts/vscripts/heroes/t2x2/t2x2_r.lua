LinkLuaModifier("modifier_t2x2_r_buff", "heroes/t2x2/t2x2_r", LUA_MODIFIER_MOTION_NONE)

t2x2_r = class({})

function t2x2_r:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/t2x2_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/t2x2/t2x2_r_precast.vpcf", context)
    PrecacheResource("model", "models/items/lycan/ultimate/thegreatcalamityti4/thegreatcalamityti4.vmdl", context)
end

function t2x2_r:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return false end
    if self.particle then
        ParticleManager:DestroyParticle( self.particle, true )
        ParticleManager:ReleaseParticleIndex( self.particle )
        self.particle = nil
    end
    self.particle = ParticleManager:CreateParticle( "particles/heroes/t2x2/t2x2_r_precast.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )
    ParticleManager:SetParticleControl( self.particle, 0, caster:GetAbsOrigin() )
    ParticleManager:SetParticleControl( self.particle, 3, caster:GetAbsOrigin() )
    EmitSoundOn("t2x2_r_cast", caster)
    return true
end

function t2x2_r:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    if self.particle then
        ParticleManager:DestroyParticle( self.particle, true )
        ParticleManager:ReleaseParticleIndex( self.particle )
        self.particle = nil
    end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        StopSoundOn("t2x2_r_cast", caster)
    end
end

function t2x2_r:OnSpellStart()
    if not IsServer() then return end
    if self.particle then
        ParticleManager:DestroyParticle( self.particle, false )
        ParticleManager:ReleaseParticleIndex( self.particle )
        self.particle = nil
    end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    caster:AddNewModifier(caster, self, "modifier_t2x2_r_buff", { duration = self:GetSpecialValueFor("duration") })
    EmitSoundOn("t2x2_r_"..RandomInt(1,2), caster)
end


modifier_t2x2_r_buff = class({})

function modifier_t2x2_r_buff:IsHidden() return false end
function modifier_t2x2_r_buff:IsPurgable() return false end

function modifier_t2x2_r_buff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.crit_chance = ability:GetSpecialValueFor("crit_chance")
        self.crit_damage = ability:GetSpecialValueFor("crit_damage")
        self.speed = ability:GetSpecialValueFor("speed")
        self.bonus_hp = ability:GetSpecialValueFor("bonus_hp")
    else
        self.crit_chance = self.crit_chance or 0
        self.crit_damage = self.crit_damage or 0
        self.speed = self.speed or 0
        self.bonus_hp = self.bonus_hp or 0
    end
end

function modifier_t2x2_r_buff:OnRefresh()
    self:OnCreated()
end

function modifier_t2x2_r_buff:OnDestroy()
    if not IsServer() then return end
end

function modifier_t2x2_r_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_HEALTH_BONUS,
        MODIFIER_PROPERTY_MODEL_CHANGE,
        MODIFIER_PROPERTY_MODEL_SCALE,
    }
end

function modifier_t2x2_r_buff:GetModifierPreAttack_CriticalStrike()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local ability = self:GetAbility()
    local crit_chance = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("crit_chance") or (self.crit_chance or 0)
    local crit_damage = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("crit_damage") or (self.crit_damage or 0)
    if crit_chance > 0 and RollPseudoRandomPercentage(crit_chance, DOTA_PSEUDO_RANDOM_WOLF_CRIT, parent) then
        return crit_damage
    end
end

function modifier_t2x2_r_buff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("speed")
    end
    return self.speed or 0
end

function modifier_t2x2_r_buff:GetModifierHealthBonus()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("bonus_hp")
    end
    return self.bonus_hp or 0
end

function modifier_t2x2_r_buff:GetModifierModelChange()
    return "models/items/lycan/ultimate/thegreatcalamityti4/thegreatcalamityti4.vmdl"
end

function modifier_t2x2_r_buff:GetModifierModelScale()
    return -20
end