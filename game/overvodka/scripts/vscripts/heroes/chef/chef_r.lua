chef_r = class({})
LinkLuaModifier( "modifier_chef_r", "heroes/chef/chef_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_chef_r_slow", "heroes/chef/chef_r", LUA_MODIFIER_MOTION_NONE )

local CHEF_R_PROJECTILES = {
    "particles/heroes/chef/chef_r_projectile_1.vpcf",
    "particles/heroes/chef/chef_r_projectile_2.vpcf",
    "particles/heroes/chef/chef_r_projectile_3.vpcf",
    "particles/heroes/chef/chef_r_projectile_4.vpcf"
}

function chef_r:Precache(context)
    PrecacheResource( "soundfile", "soundevents/heroes/chef_sounds.vsndevts", context )
    PrecacheResource( "particle", "particles/heroes/chef/chef_r_projectile_1.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/chef/chef_r_projectile_2.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/chef/chef_r_projectile_3.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/chef/chef_r_projectile_4.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/chef/chef_r_buff.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/chef/chef_r_impact.vpcf", context )
end

function chef_r:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        EmitSoundOn( "chef_r_start", caster )
    end
    return true
end

function chef_r:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        StopSoundOn( "chef_r_start", caster )
    end
end

function chef_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    if not global_sounds_muted then
        EmitSoundOn( "chef_r", caster )
    end
    caster:AddNewModifier( caster, self, "modifier_chef_r", { duration = self:GetSpecialValueFor( "duration" ) } )
end

function chef_r:OnProjectileHitHandle(target, location, projectileHandle)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local impact_point = location
    if not impact_point and target and not target:IsNull() then
        impact_point = target:GetAbsOrigin()
    end
    if not impact_point then return end
    local damage = self:GetSpecialValueFor("damage")
    local disarm_duration = self:GetSpecialValueFor("disarm_duration")
    local slow_duration = self:GetSpecialValueFor("slow_duration")
    local aoe_radius = self:GetSpecialValueFor("aoe_radius")
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        impact_point,
        nil,
        aoe_radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    local effect_cast = ParticleManager:CreateParticle("particles/heroes/chef/chef_r_impact.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(effect_cast, 0, impact_point)
    ParticleManager:ReleaseParticleIndex(effect_cast)
    EmitSoundOnLocationWithCaster(impact_point, "chef_r_hit_" .. RandomInt(1, 2), caster)
    local disarm_kv = {duration = disarm_duration}
    local slow_kv = {duration = slow_duration}
    local damage_table = {
        attacker = caster,
        damage = damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self,
    }
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            enemy:AddNewModifier(caster, self, "modifier_generic_disarmed_lua", disarm_kv)
            enemy:AddNewModifier(caster, self, "modifier_chef_r_slow", slow_kv)
            damage_table.victim = enemy
            ApplyDamage(damage_table)
        end
    end
end

modifier_chef_r = class({})

function modifier_chef_r:IsPurgable() return false end

function modifier_chef_r:OnCreated(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.move_speed = ability:GetSpecialValueFor("move_speed")
    end
    self.move_speed = self.move_speed or 0
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    self.radius   = ability:GetSpecialValueFor("radius")
    self.interval = ability:GetSpecialValueFor("interval")
    if self.interval <= 0 then self.interval = 0.5 end
    local effect_cast = ParticleManager:CreateParticle( "particles/heroes/chef/chef_r_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		parent,
		PATTACH_POINT_FOLLOW,
		"attach_attack1",
		parent:GetOrigin(),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		parent,
		PATTACH_POINT_FOLLOW,
		"attach_attack2",
		parent:GetOrigin(),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		2,
		parent,
		PATTACH_CENTER_FOLLOW,
		"attach_hitloc",
		parent:GetOrigin(),
		true
	)
    self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)
    self:StartIntervalThink(self.interval)
    self:OnIntervalThink()
end

function modifier_chef_r:OnRefresh(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.move_speed = ability:GetSpecialValueFor("move_speed")
        if IsServer() then
            self.radius   = ability:GetSpecialValueFor("radius")
            self.interval = ability:GetSpecialValueFor("interval")
        end
    end
end

function modifier_chef_r:OnDestroy()
    if not IsServer() then return end
end

function modifier_chef_r:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetParent()
    if not caster or caster:IsNull() or not caster:IsAlive() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    local radius = ability:GetSpecialValueFor("radius")
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetOrigin(),
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
        FIND_CLOSEST,
        false
    )
    if #enemies == 0 then return end
    local max_enemies = ability:GetSpecialValueFor("max_enemies")
    local fired = 0
    for _, enemy in ipairs(enemies) do
        if fired >= max_enemies then break end
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            local proj_info = {
                Target               = enemy,
                Source               = caster,
                Ability              = ability,
                EffectName           = CHEF_R_PROJECTILES[RandomInt(1, #CHEF_R_PROJECTILES)],
                iMoveSpeed           = 1000,
                bDodgeable           = true,
                bProvidesVision      = true,
                iVisionRadius        = 200,
                iVisionTeamNumber    = caster:GetTeamNumber(),
            }
            ProjectileManager:CreateTrackingProjectile(proj_info)
            EmitSoundOn( "chef_r_throw", caster )
            fired = fired + 1
        end
    end
end

function modifier_chef_r:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_MODEL_SCALE,
    }
end

function modifier_chef_r:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("move_speed")
    end
    return self.move_speed or 0
end

function modifier_chef_r:GetModifierModelScale()
    return 25
end

modifier_chef_r_slow = class({})

function modifier_chef_r_slow:IsPurgable() return true end
function modifier_chef_r_slow:IsDebuff() return true end

function modifier_chef_r_slow:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow = ability:GetSpecialValueFor("slow")
    end
    self.slow = self.slow or 0
end

function modifier_chef_r_slow:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow = ability:GetSpecialValueFor("slow")
    end
end

function modifier_chef_r_slow:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_chef_r_slow:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("slow")
    end
    return self.slow or 0
end