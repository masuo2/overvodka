LinkLuaModifier("modifier_chef_d_debuff", "heroes/chef/chef_d", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_chef_d_buff", "heroes/chef/chef_d", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_chef_d_buff_facet", "heroes/chef/chef_d", LUA_MODIFIER_MOTION_NONE)

chef_d = class({})

function chef_d:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/chef_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/chef/chef_d_projectile.vpcf", context)
    PrecacheResource("particle", "particles/heroes/chef/chef_d_impact.vpcf", context)
    PrecacheResource("particle", "particles/items3_fx/fish_bones_active.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/bristleback/ti7_head_nasal_goo/bristleback_ti7_crimson_nasal_goo_debuff.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_omniknight/omniknight_heavenly_grace_buff.vpcf", context)
end

function chef_d:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function chef_d:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
    local attach_idx = caster:ScriptLookupAttachment("attach_attack2")
    local attack_position = (attach_idx and attach_idx > 0)
        and caster:GetAttachmentOrigin(attach_idx)
        or (caster:GetAbsOrigin() + Vector(0, 0, 80))
    local projectile_speed = self:GetSpecialValueFor( "projectile_speed" )
    if projectile_speed <= 0 then projectile_speed = 1000 end
    local direction = point - attack_position
    direction.z = 0
    local distance = direction:Length2D()
    if distance < 1 then
        direction = caster:GetForwardVector()
        direction.z = 0
        if direction:Length2D() < 0.001 then
            direction = Vector(1, 0, 0)
        else
            direction = direction:Normalized()
        end
        distance = 1
        point = attack_position + direction
    else
        direction = direction:Normalized()
    end

    EmitSoundOn("chef_d", caster)

    local flamebreak_particle = ParticleManager:CreateParticle("particles/heroes/chef/chef_d_projectile.vpcf", PATTACH_WORLDORIGIN, caster)
	ParticleManager:SetParticleControl(flamebreak_particle, 0, attack_position)
	ParticleManager:SetParticleControl(flamebreak_particle, 1, Vector(projectile_speed, projectile_speed, projectile_speed))
	ParticleManager:SetParticleControl(flamebreak_particle, 5, point)

    self._proj_particles = self._proj_particles or {}
    self._proj_particles[flamebreak_particle] = true
    local active_particles = self._proj_particles
    Timers:CreateTimer(distance / projectile_speed + 2.0, function()
        if active_particles[flamebreak_particle] then
            active_particles[flamebreak_particle] = nil
            ParticleManager:DestroyParticle(flamebreak_particle, true)
            ParticleManager:ReleaseParticleIndex(flamebreak_particle)
        end
    end)

    local info =
    {
		Source = caster,
		Ability = self,
		vSpawnOrigin = attack_position,
	    bDeleteOnHit = true,
	    iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_NONE,
	    iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,
	    iUnitTargetType = DOTA_UNIT_TARGET_HERO,
	    EffectName = "",
	    fDistance = distance,
	    fStartRadius = 0,
	    fEndRadius = 0,
		vVelocity = direction * projectile_speed,
		bHasFrontalCone = false,
		bReplaceExisting = false,
		fExpireTime = GameRules:GetGameTime() + 10.0,
        ExtraData = 
        {
            particle_fx = flamebreak_particle,
        }
	}
	ProjectileManager:CreateLinearProjectile(info)
end

function chef_d:OnProjectileHit_ExtraData(htarget, vLocation, extra_data)
    if not IsServer() then return end
    if extra_data and extra_data.particle_fx then
        if self._proj_particles then
            self._proj_particles[extra_data.particle_fx] = nil
        end
        ParticleManager:DestroyParticle(extra_data.particle_fx, true)
        ParticleManager:ReleaseParticleIndex(extra_data.particle_fx)
    end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not vLocation then return end
    local duration = self:GetSpecialValueFor("duration")
    local damage = self:GetSpecialValueFor("damage")
    local heal = self:GetSpecialValueFor("heal")
    local radius = self:GetSpecialValueFor("radius")
    vLocation = GetGroundPosition(vLocation, nil)
    local caster_team = caster:GetTeamNumber()
    local burn_duration = self:GetSpecialValueFor("burn_dur")
    EmitSoundOnLocationWithCaster(vLocation, "chef_d_hit", caster)
    local explosion_fx = ParticleManager:CreateParticle("particles/heroes/chef/chef_d_impact.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(explosion_fx, 0, vLocation)
    ParticleManager:SetParticleControl(explosion_fx, 1, Vector(radius, 0, 1))
    ParticleManager:ReleaseParticleIndex(explosion_fx)

    local allies = FindUnitsInRadius(caster_team, vLocation, nil, radius, DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)
    for _, ally in pairs(allies) do
        if ally and not ally:IsNull() and ally:IsAlive() then
            ally:HealWithParams(heal, self, false, true, caster, false)
            ally:AddNewModifier(caster, self, "modifier_chef_d_buff", {duration = duration})
            if burn_duration > 0 then
                ally:AddNewModifier(caster, self, "modifier_chef_d_buff_facet", {duration = burn_duration})
            end
            SendOverheadEventMessage(nil, OVERHEAD_ALERT_HEAL, ally, heal, caster:GetPlayerOwner())
            local particle = ParticleManager:CreateParticle("particles/items3_fx/fish_bones_active.vpcf", PATTACH_ABSORIGIN_FOLLOW, ally)
            ParticleManager:ReleaseParticleIndex(particle)
        end
    end
    if caster:HasShard() then
        local enemies = FindUnitsInRadius(caster_team, vLocation, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)
        local damage_table = {
            attacker = caster,
            damage = damage,
            damage_type = DAMAGE_TYPE_MAGICAL,
            ability = self,
            damage_flags = DOTA_DAMAGE_FLAG_NONE
        }
        for _, enemy in pairs(enemies) do
            if enemy and not enemy:IsNull() and enemy:IsAlive() then
                damage_table.victim = enemy
                ApplyDamage(damage_table)
                if enemy and not enemy:IsNull() and enemy:IsAlive() and duration > 0 then
                    enemy:AddNewModifier(caster, self, "modifier_chef_d_debuff", {duration = duration})
                end
            end
        end
    end
end

modifier_chef_d_debuff = class({})

function modifier_chef_d_debuff:IsDebuff() return true end
function modifier_chef_d_debuff:IsPurgable() return true end

function modifier_chef_d_debuff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow_as = ability:GetSpecialValueFor("slow_as")
    end
    self.slow_as = self.slow_as or 0
    if not IsServer() then return end
    self.stack_timers = {}
    self:_AddStack()
end

function modifier_chef_d_debuff:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow_as = ability:GetSpecialValueFor("slow_as")
    end
    if not IsServer() then return end
    self:_AddStack()
end

function modifier_chef_d_debuff:_AddStack()
    self:IncrementStackCount()
    self.stack_timers = self.stack_timers or {}
    local timer_id
    timer_id = Timers:CreateTimer(self:GetDuration(), function()
        if self and not self:IsNull() then
            if self.stack_timers and timer_id then
                self.stack_timers[timer_id] = nil
            end
            if self:GetStackCount() > 0 then
                self:DecrementStackCount()
            end
        end
    end)
    if timer_id then
        self.stack_timers[timer_id] = true
    end
end

function modifier_chef_d_debuff:OnDestroy()
    if not IsServer() then return end
    if self.stack_timers then
        for timer_id in pairs(self.stack_timers) do
            Timers:RemoveTimer(timer_id)
        end
        self.stack_timers = nil
    end
end

function modifier_chef_d_debuff:DeclareFunctions()
    return
    {
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT
    }
end

function modifier_chef_d_debuff:GetModifierAttackSpeedBonus_Constant()
    return (self.slow_as or 0) * self:GetStackCount()
end

function modifier_chef_d_debuff:GetEffectName()
    return "particles/econ/items/bristleback/ti7_head_nasal_goo/bristleback_ti7_crimson_nasal_goo_debuff.vpcf"
end

function modifier_chef_d_debuff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_chef_d_buff = class({})

function modifier_chef_d_buff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bonus_as = ability:GetSpecialValueFor("bonus_as")
    end
    self.bonus_as = self.bonus_as or 0
    if not IsServer() then return end
    self.stack_timers = {}
    self:_AddStack()
end

function modifier_chef_d_buff:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bonus_as = ability:GetSpecialValueFor("bonus_as")
    end
    if not IsServer() then return end
    self:_AddStack()
end

function modifier_chef_d_buff:_AddStack()
    self:IncrementStackCount()
    self.stack_timers = self.stack_timers or {}
    local timer_id
    timer_id = Timers:CreateTimer(self:GetDuration(), function()
        if self and not self:IsNull() then
            if self.stack_timers and timer_id then
                self.stack_timers[timer_id] = nil
            end
            if self:GetStackCount() > 0 then
                self:DecrementStackCount()
            end
        end
    end)
    if timer_id then
        self.stack_timers[timer_id] = true
    end
end

function modifier_chef_d_buff:OnDestroy()
    if not IsServer() then return end
    if self.stack_timers then
        for timer_id in pairs(self.stack_timers) do
            Timers:RemoveTimer(timer_id)
        end
        self.stack_timers = nil
    end
end

function modifier_chef_d_buff:DeclareFunctions()
    return
    {
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT
    }
end

function modifier_chef_d_buff:GetModifierAttackSpeedBonus_Constant()
    return (self.bonus_as or 0) * self:GetStackCount()
end

function modifier_chef_d_buff:GetEffectName()
    return "particles/units/heroes/hero_omniknight/omniknight_heavenly_grace_buff.vpcf"
end

function modifier_chef_d_buff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_chef_d_buff_facet = class({})
function modifier_chef_d_buff_facet:IsHidden() return true end
function modifier_chef_d_buff_facet:IsPurgable() return true end
function modifier_chef_d_buff_facet:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    self.heal_burn = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("heal_burn") or 0
    if self.heal_burn <= 0 then
        self:Destroy()
        return
    end
    self:StartIntervalThink(1)
end

function modifier_chef_d_buff_facet:OnRefresh()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.heal_burn = ability:GetSpecialValueFor("heal_burn")
    end
end

function modifier_chef_d_buff_facet:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local caster = self:GetCaster()
    if caster and caster:IsNull() then caster = nil end
    local ability = self:GetAbility()
    if ability and ability:IsNull() then ability = nil end
    local heal_burn = self.heal_burn or 0
    if heal_burn <= 0 then return end
    parent:HealWithParams(heal_burn, ability, false, true, caster, false)
    SendOverheadEventMessage(nil, OVERHEAD_ALERT_HEAL, parent, heal_burn, caster and caster:GetPlayerOwner() or nil)
end

require("util/ability_charge_upgrades").Register(chef_d)
