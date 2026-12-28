cheater_granades = class({})

function cheater_granades:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/cheater_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_viper.vsndevts", context)
	PrecacheResource("particle", "particles/heroes/cheater/cheater_granades_molotov_zone.vpcf", context)
	PrecacheResource("particle", "particles/heroes/cheater/cheater_granades_frag_projectile.vpcf", context)
	PrecacheResource("particle", "particles/heroes/cheater/cheater_granades_molotov_projectile.vpcf", context)
	PrecacheResource("particle", "particles/heroes/cheater/cheater_granades_smoke_projectile.vpcf", context)
	PrecacheResource("particle", "particles/heroes/cheater/cheater_granades_burn_debuff.vpcf", context)
	PrecacheResource("particle", "particles/heroes/cheater/cheater_granades_frag_impact.vpcf", context)
	PrecacheResource("particle", "particles/heroes/cheater/cheater_granades_smoke_zone.vpcf", context)
end


LinkLuaModifier( "modifier_cheater_granades", "heroes/cheater/modifier_cheater_granades", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_cheater_slow", "heroes/cheater/modifier_cheater_slow", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_cheater_smoke", "heroes/cheater/modifier_cheater_smoke", LUA_MODIFIER_MOTION_NONE )

function cheater_granades:OnAbilityUpgrade( hAbility )
	if not IsServer() then return end
	self.BaseClass.OnAbilityUpgrade( self, hAbility )
	self:EnableAbilityChargesOnTalentUpgrade( hAbility, "special_bonus_unique_cheater_8" )
end

function cheater_granades:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function cheater_granades:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local point = self:GetCursorPosition()
	local origin = caster:GetAbsOrigin()
	local vector = point - origin
	local projectile_name = ""
	local projectile_speed = self:GetSpecialValueFor( "projectile_speed" )
	if not projectile_speed or projectile_speed <= 0 then
		projectile_speed = 800
	end
	local projectile_distance = vector:Length2D()
	local projectile_direction = Vector(vector.x, vector.y, 0)
	if projectile_distance < 1 or projectile_direction:Length2D() < 0.001 then
		local forward = caster:GetForwardVector()
		projectile_direction = Vector(forward.x, forward.y, 0)
		if projectile_direction:Length2D() > 0.001 then
			projectile_direction = projectile_direction:Normalized()
		else
			projectile_direction = Vector(1, 0, 0)
		end
		projectile_distance = 1
	else
		projectile_direction = projectile_direction:Normalized()
	end

	local granade_type = self.granade_index or 0
	self.granade_index = (granade_type + 1) % 3

	local info = {
		Source = caster,
		Ability = self,
		vSpawnOrigin = origin,

	    iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_NONE,
	    iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,
	    iUnitTargetType = DOTA_UNIT_TARGET_NONE,

	    EffectName = projectile_name,
	    fDistance = projectile_distance,
	    fStartRadius = 0,
	    fEndRadius = 0,
		vVelocity = projectile_direction * projectile_speed,
		ExtraData = {
			granade_type = granade_type,
		},
	}
	ProjectileManager:CreateLinearProjectile(info)
	if granade_type == 0 then
		self:PlayEffects( point )
	elseif granade_type == 1 then
		self:PlayEffects2( point )
	elseif granade_type == 2 then
		self:PlayEffects4( point )
	end
end

function cheater_granades:OnProjectileHit_ExtraData( target, location, extraData )
	if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local caster_team = caster:GetTeamNumber()
    local granade_type = (extraData and extraData.granade_type) or 0

	if granade_type == 0 then
		local duration = self:GetSpecialValueFor( "duration" )
		CreateModifierThinker(
			caster,
			self,
			"modifier_cheater_granades",
			{ duration = duration },
			location,
			caster_team,
			false
		)
	elseif granade_type == 1 then
		local slow_duration = self:GetSpecialValueFor( "slow_dur" )
		local damage = self:GetSpecialValueFor( "damage_exp" )
        local radius = self:GetSpecialValueFor( "radius" )
        local far_damage_pct = self:GetSpecialValueFor( "damage_exp_percent_far" ) * 0.01
        local mid_damage_pct = self:GetSpecialValueFor( "damage_exp_percent_mid" ) * 0.01
        local close_damage_pct = self:GetSpecialValueFor( "damage_exp_percent_close" ) * 0.01
        local damage_table = {
            attacker = caster,
            damage_type = DAMAGE_TYPE_MAGICAL,
            ability = self,
        }
		local targets = FindUnitsInRadius(caster_team,
			location,
			nil,
			radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_NONE,
			FIND_ANY_ORDER,
			false)
		for _,unit in pairs(targets) do
			if unit and not unit:IsNull() and unit:IsAlive() then
	            damage_table.victim = unit
	            damage_table.damage = damage + far_damage_pct * unit:GetHealth()
				ApplyDamage(damage_table)
				if unit and not unit:IsNull() and unit:IsAlive() then
					unit:AddNewModifier(
						caster,
						self,
						"modifier_cheater_slow",
						{ duration = slow_duration }
					)
				end
			end
		end
		if mid_damage_pct > 0 then
			local targets1 = FindUnitsInRadius(caster_team,
				location,
				nil,
				250,
				DOTA_UNIT_TARGET_TEAM_ENEMY,
				DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
				DOTA_UNIT_TARGET_FLAG_NONE,
				FIND_ANY_ORDER,
				false)
			for _,unit in pairs(targets1) do
				if unit and not unit:IsNull() and unit:IsAlive() then
		            damage_table.victim = unit
		            damage_table.damage = mid_damage_pct * unit:GetHealth()
					ApplyDamage(damage_table)
				end
			end
		end
		if close_damage_pct > 0 then
			local targets2 = FindUnitsInRadius(caster_team,
				location,
				nil,
				100,
				DOTA_UNIT_TARGET_TEAM_ENEMY,
				DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
				DOTA_UNIT_TARGET_FLAG_NONE,
				FIND_ANY_ORDER,
				false)
			for _,unit in pairs(targets2) do
				if unit and not unit:IsNull() and unit:IsAlive() then
		            damage_table.victim = unit
		            damage_table.damage = close_damage_pct * unit:GetHealth()
					ApplyDamage(damage_table)
				end
			end
		end
		EmitSoundOnLocationWithCaster(location, "grenade_explosion", caster)
		self:PlayEffects3( location )
	elseif granade_type == 2 then
		local duration = self:GetSpecialValueFor( "duration" )
		CreateModifierThinker(
			caster,
			self,
			"modifier_cheater_smoke",
			{ duration = duration },
			location,
			caster_team,
			false
		)
	end

end

function cheater_granades:PlayEffects( point )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/cheater/cheater_granades_molotov_projectile.vpcf"
	local sound_cast = "molotov_throw"
	local projectile_speed = self:GetSpecialValueFor( "projectile_speed" )
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_attack1",
		Vector(0,0,0),
		true
	)
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( projectile_speed, 0, 0 ) )
	ParticleManager:SetParticleControl( effect_cast, 5, point )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, caster )
end

function cheater_granades:PlayEffects2( point )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/cheater/cheater_granades_frag_projectile.vpcf"
	local sound_cast = "grenade_throw"
	local projectile_speed = self:GetSpecialValueFor( "projectile_speed" )
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_attack1",
		Vector(0,0,0),
		true
	)
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( projectile_speed, 0, 0 ) )
	ParticleManager:SetParticleControl( effect_cast, 5, point )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, caster )
end
function cheater_granades:PlayEffects3( point )
    local particle_cast = "particles/heroes/cheater/cheater_granades_frag_impact.vpcf"
    local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, point )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function cheater_granades:PlayEffects4( point )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/cheater/cheater_granades_smoke_projectile.vpcf"
	local sound_cast = "smoke_throw"
	local projectile_speed = self:GetSpecialValueFor( "projectile_speed" )
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_attack1",
		Vector(0,0,0),
		true
	)
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( projectile_speed, 0, 0 ) )
	ParticleManager:SetParticleControl( effect_cast, 5, point )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, caster )
end