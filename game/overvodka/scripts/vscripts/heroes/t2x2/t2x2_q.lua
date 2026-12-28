t2x2_q = class({})
LinkLuaModifier("modifier_t2x2_q_shard", "heroes/t2x2/t2x2_q", LUA_MODIFIER_MOTION_NONE)
function t2x2_q:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function t2x2_q:Precache(context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_centaur.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/heroes/t2x2_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/t2x2/t2x2_q_impact.vpcf", context)
end

function t2x2_q:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local target_point = self:GetCursorPosition()
    local radius = self:GetSpecialValueFor("radius")
    GridNav:DestroyTreesAroundPoint( target_point, radius, false )
    FindClearSpaceForUnit(caster, target_point, true)
    local damage = self:GetSpecialValueFor("stomp_damage") + self:GetSpecialValueFor("health_damage") * caster:GetMaxHealth() * 0.01
    local stun_duration = self:GetSpecialValueFor("stun_duration")
    local heroes = 0
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        target_point,
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    local damageTable = {
        attacker = caster,
        damage = damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self,
    }
    local has_shard = caster:HasShard()
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            if has_shard and enemy:IsRealHero() and not enemy:IsIllusion() then
                heroes = heroes + 1
            end
            damageTable.victim = enemy
            enemy:AddNewModifier(caster, self, "modifier_generic_stunned_lua", { duration = stun_duration })
            ApplyDamage(damageTable)
        end
    end
    if has_shard and heroes > 0 and caster and not caster:IsNull() and caster:IsAlive() then
        local mod = caster:AddNewModifier(caster, self, "modifier_t2x2_q_shard", { duration = self:GetSpecialValueFor("shard_duration") })
        if mod and not mod:IsNull() then
            mod:SetStackCount(heroes)
            caster:CalculateStatBonus(true)
        end
    end
    self:PlayEffects(target_point, radius)
end

function t2x2_q:PlayEffects(location, radius)
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    EmitSoundOn("t2x2_q_"..RandomInt(1,4), caster)
    local particle_cast = "particles/heroes/t2x2/t2x2_q_impact.vpcf"
    local sound_cast = "Hero_Centaur.HoofStomp"
    local effect_cast = ParticleManager:CreateParticle(particle_cast, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(effect_cast, 0, location)
    ParticleManager:ReleaseParticleIndex(effect_cast)
    EmitSoundOnLocationWithCaster(location, sound_cast, caster)
end

modifier_t2x2_q_shard = class({})
function modifier_t2x2_q_shard:IsHidden() return false end
function modifier_t2x2_q_shard:IsPurgable() return false end

function modifier_t2x2_q_shard:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.strength_per_hero = ability:GetSpecialValueFor("strength_per_hero")
    else
        self.strength_per_hero = self.strength_per_hero or 0
    end
end

function modifier_t2x2_q_shard:OnRefresh()
    self:OnCreated()
end

function modifier_t2x2_q_shard:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_STATS_STRENGTH_BONUS
    }
end

function modifier_t2x2_q_shard:GetModifierBonusStats_Strength()
    local ability = self:GetAbility()
    local str = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("strength_per_hero") or (self.strength_per_hero or 0)
    return self:GetStackCount() * str
end