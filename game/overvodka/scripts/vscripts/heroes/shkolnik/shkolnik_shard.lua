shkolnik_shard = class({})

LinkLuaModifier("modifier_shkolnik_shard_buff", "heroes/shkolnik/shkolnik_shard", LUA_MODIFIER_MOTION_NONE)

function shkolnik_shard:Precache(context)
    PrecacheResource("particle", "particles/econ/events/ti9/ti9_drums_musicnotes.vpcf", context)
    PrecacheResource("particle", "particles/heroes/shkolnik/shkolnik_shard_cast.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/shkolnik_sounds.vsndevts", context)
end

function shkolnik_shard:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    EmitSoundOn("shkola", caster)
    local particle_cast = "particles/heroes/shkolnik/shkolnik_shard_cast.vpcf"
    local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
    ParticleManager:ReleaseParticleIndex( effect_cast )
    local duration = self:GetSpecialValueFor("duration")
    for i = 0, caster:GetAbilityCount() - 1 do
        local ability = caster:GetAbilityByIndex(i)
        if ability and not ability:IsNull() and ability ~= self and Cooldowns and Cooldowns.ReduceRemaining then
            Cooldowns:ReduceRemaining(ability, duration)
        end
    end

    local allies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetAbsOrigin(),
        nil,
        12000,
        DOTA_UNIT_TARGET_TEAM_FRIENDLY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )

    for _, ally in ipairs(allies) do
        if ally and not ally:IsNull() and ally:IsAlive() and (ally == caster or (not ally:IsHero() and ally:GetTeam() == caster:GetTeam())) then
            ally:AddNewModifier(caster, self, "modifier_shkolnik_shard_buff", {duration = duration})
        end
    end
end

modifier_shkolnik_shard_buff = class({})

function modifier_shkolnik_shard_buff:IsPurgable()
    return false
end

function modifier_shkolnik_shard_buff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.damage_reduction = ability:GetSpecialValueFor("damage_reduction")
    else
        self.damage_reduction = 0
    end
end

function modifier_shkolnik_shard_buff:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.damage_reduction = ability:GetSpecialValueFor("damage_reduction")
    end
end

function modifier_shkolnik_shard_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE
    }
end

function modifier_shkolnik_shard_buff:GetModifierIncomingDamage_Percentage()
    return -(self.damage_reduction or 0)
end

function modifier_shkolnik_shard_buff:GetEffectName()
    return "particles/econ/events/ti9/ti9_drums_musicnotes.vpcf"
end

function modifier_shkolnik_shard_buff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end