macan_q = class({})
LinkLuaModifier( "modifier_wisp_ambient", "heroes/macan/macan_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_macan_q", "heroes/macan/macan_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_macan_q_attack", "heroes/macan/macan_q", LUA_MODIFIER_MOTION_NONE )

local function RemoveWispSafe( wisp )
	if not wisp or wisp:IsNull() then return end
	wisp:RemoveModifierByName( "modifier_macan_q_attack" )
	wisp:RemoveModifierByName( "modifier_wisp_ambient" )
	wisp:AddNoDraw()
	Timers:CreateTimer( FrameTime(), function()
		if wisp and not wisp:IsNull() then
			UTIL_Remove( wisp )
		end
	end )
end

function macan_q:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/macan_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_dark_willow.vsndevts", context )
	PrecacheResource( "model", "models/heroes/dark_willow/dark_willow_wisp.vmdl", context )
	PrecacheResource( "particle", "particles/heroes/macan/macan_q_wisp_ambient.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/macan/macan_q_cast.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/macan/macan_q_attack_aura.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/macan/macan_q_projectile.vpcf", context )
end

function macan_q:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local duration = self:GetSpecialValueFor( "roaming_duration" )
	if duration <= 0 then return end

	caster:AddNewModifier(
		caster,
		self,
		"modifier_macan_q",
		{ duration = duration }
	)
end

function macan_q:OnProjectileHit_ExtraData( target, location, ExtraData )
	if ExtraData and ExtraData.effect then
		ParticleManager:DestroyParticle( ExtraData.effect, false )
		ParticleManager:ReleaseParticleIndex( ExtraData.effect )
	end
	if not target or target:IsNull() or not target:IsAlive() then return end
	if target:IsInvulnerable() or target:IsOutOfGame() then return end

	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if not ExtraData or not ExtraData.damage then return end

	local damageTable = {
		victim = target,
		attacker = caster,
		damage = ExtraData.damage,
		damage_type = self:GetAbilityDamageType(),
		ability = self,
	}
	ApplyDamage( damageTable )
end


modifier_macan_q = class({})

function modifier_macan_q:IsHidden() return false end
function modifier_macan_q:IsDebuff() return false end
function modifier_macan_q:IsPurgable() return false end

function modifier_macan_q:HasDrivingModifier()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return false end
	return caster:HasModifier( "modifier_macan_r" ) or caster:HasModifier( "modifier_macan_r_charge" )
end

function modifier_macan_q:DestroySecondaryWisp()
	if self.wisp_new and not self.wisp_new:IsNull() then
		RemoveWispSafe( self.wisp_new )
	end
	self.wisp_new = nil
	self.wisp_new_ambient = nil
	self.position_new = nil
	self.facing_new = nil
end

function modifier_macan_q:SpawnPrimaryWisp( duration )
	if not self.parent or self.parent:IsNull() then return end
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not ability or ability:IsNull() then return end

	local wisp = CreateUnitByName(
		"npc_dota_dark_willow_creature",
		self.position,
		true,
		self.parent,
		self.parent:GetOwner(),
		self.parent:GetTeamNumber()
	)
	if not wisp or wisp:IsNull() then return end

	wisp:SetForwardVector( self.facing )
	self.wisp = wisp
	self.wisp_ambient = wisp:AddNewModifier(
		caster,
		ability,
		"modifier_wisp_ambient",
		{}
	)
	wisp:AddNewModifier(
		caster,
		ability,
		"modifier_macan_q_attack",
		{ duration = duration }
	)
end

function modifier_macan_q:EnsureSecondaryWisp()
	if self.wisp_new and not self.wisp_new:IsNull() then
		return
	end
	if not self.parent or self.parent:IsNull() then return end
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not ability or ability:IsNull() then return end

	local remaining = self:GetRemainingTime()
	if remaining <= 0 then return end

	self.base_facing_new = Vector( 0, 1, 0 )
	self.rotate_radius_new = self.rotate_radius
	self.relative_pos_new = Vector( self.rotate_radius_new, 0, 100 )
	local origin = self.parent:GetOrigin()
	local rotation = self.rotation or 0
	self.position_new = RotatePosition( origin, QAngle( 0, -rotation, 0 ), origin + self.relative_pos_new )
	self.facing_new = RotatePosition( self.zero, QAngle( 0, -rotation, 0 ), self.base_facing_new )

	local wisp_new = CreateUnitByName(
		"npc_dota_dark_willow_creature",
		self.position_new,
		true,
		self.parent,
		self.parent:GetOwner(),
		self.parent:GetTeamNumber()
	)
	if not wisp_new or wisp_new:IsNull() then return end

	wisp_new:SetForwardVector( self.facing_new )
	self.wisp_new = wisp_new
	self.wisp_new_ambient = wisp_new:AddNewModifier(
		caster,
		ability,
		"modifier_wisp_ambient",
		{}
	)
	wisp_new:AddNewModifier(
		caster,
		ability,
		"modifier_macan_q_attack",
		{ duration = remaining }
	)
end

function modifier_macan_q:OnCreated( kv )
	self.parent = self:GetParent()
	self.zero = Vector( 0, 0, 0 )
	local ability = self:GetAbility()
	self.revolution = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "roaming_seconds_per_rotation" ) or 2.4
	if not self.revolution or self.revolution <= 0 then
		self.revolution = 2.4
	end
	self.rotate_radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "roaming_radius" ) or 350
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	self.interval = 0.03
	self.base_facing = Vector( 0, 1, 0 )
	self.relative_pos = Vector( -self.rotate_radius, 0, 100 )
	self.rotate_delta = 360 / self.revolution * self.interval
	self.position = self.parent:GetOrigin() + self.relative_pos
	self.rotation = 0
	self.facing = self.base_facing

	local duration = (kv and kv.duration) or self:GetRemainingTime()
	self:SpawnPrimaryWisp( duration )
	if not self.wisp or self.wisp:IsNull() then
		self:Destroy()
		return
	end

	if self:HasDrivingModifier() then
		self:EnsureSecondaryWisp()
	end
	self:StartIntervalThink( self.interval )
	self:PlayEffects()
end

function modifier_macan_q:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		local revolution = ability:GetSpecialValueFor( "roaming_seconds_per_rotation" )
		if revolution and revolution > 0 then
			self.revolution = revolution
		end
		self.rotate_radius = ability:GetSpecialValueFor( "roaming_radius" )
	end
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() then
		self:Destroy()
		return
	end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not ability or ability:IsNull() then return end

	self.relative_pos = Vector( -self.rotate_radius, 0, 100 )
	self.rotate_delta = 360 / self.revolution * self.interval
	local duration = (kv and kv.duration) or self:GetRemainingTime()

	if not self.wisp or self.wisp:IsNull() then
		self:SpawnPrimaryWisp( duration )
	else
		self.wisp:AddNewModifier(
			caster,
			ability,
			"modifier_macan_q_attack",
			{ duration = duration }
		)
	end

	if self:HasDrivingModifier() then
		self:EnsureSecondaryWisp()
		self.rotate_radius_new = self.rotate_radius
		self.relative_pos_new = Vector( self.rotate_radius_new, 0, 100 )
		if self.wisp_new and not self.wisp_new:IsNull() then
			self.wisp_new:AddNewModifier(
				caster,
				ability,
				"modifier_macan_q_attack",
				{ duration = duration }
			)
		end
	else
		self:DestroySecondaryWisp()
	end
end

function modifier_macan_q:OnDestroy()
	if not IsServer() then return end
	RemoveWispSafe( self.wisp )
	self.wisp = nil
	self.wisp_ambient = nil
	self:DestroySecondaryWisp()
end

function modifier_macan_q:OnIntervalThink()
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not self.wisp or self.wisp:IsNull() then
		self:Destroy()
		return
	end

	self.rotation = self.rotation + self.rotate_delta
	local origin = self.parent:GetOrigin()
	self.position = RotatePosition( origin, QAngle( 0, -self.rotation, 0 ), origin + self.relative_pos )
	self.facing = RotatePosition( self.zero, QAngle( 0, -self.rotation, 0 ), self.base_facing )
	self.wisp:SetOrigin( self.position )
	self.wisp:SetForwardVector( self.facing )
	if self.wisp_ambient and not self.wisp_ambient:IsNull() then
		self.wisp_ambient:UpdateFacingParticle()
	end

	if self:HasDrivingModifier() then
		self:EnsureSecondaryWisp()
		if self.wisp_new and not self.wisp_new:IsNull() then
			self.position_new = RotatePosition( origin, QAngle( 0, -self.rotation, 0 ), origin + self.relative_pos_new )
			self.facing_new = RotatePosition( self.zero, QAngle( 0, -self.rotation, 0 ), self.base_facing_new )
			self.wisp_new:SetOrigin( self.position_new )
			self.wisp_new:SetForwardVector( self.facing_new )
			if self.wisp_new_ambient and not self.wisp_new_ambient:IsNull() then
				self.wisp_new_ambient:UpdateFacingParticle()
			end
		end
	else
		self:DestroySecondaryWisp()
	end
end

function modifier_macan_q:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local particle_cast = "particles/heroes/macan/macan_q_cast.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		parent,
		PATTACH_ABSORIGIN_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		2,
		parent,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	local radius = self.rotate_radius
	if self:HasDrivingModifier() and self.rotate_radius_new then
		radius = self.rotate_radius_new
	end
	ParticleManager:SetParticleControl( effect_cast, 3, Vector( radius, radius, radius ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end


modifier_macan_q_attack = class({})

function modifier_macan_q_attack:IsHidden() return false end
function modifier_macan_q_attack:IsDebuff() return false end
function modifier_macan_q_attack:IsStunDebuff() return false end
function modifier_macan_q_attack:IsPurgable() return false end

function modifier_macan_q_attack:OnCreated( kv )
	local ability = self:GetAbility()
	local damage = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "attack_damage" ) or 0
	self.interval = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "attack_interval" ) or 0.3
	if self.interval <= 0 then
		self.interval = 0.3
	end
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "attack_radius" ) or 450
	if not IsServer() then return end

	local parent = self:GetParent()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	local projectile_name = ""
	local projectile_speed = 1400

	self.info = {
		Source = parent,
		Ability = ability,
		EffectName = projectile_name,
		iMoveSpeed = projectile_speed,
		bDodgeable = true,
		ExtraData = {
			damage = damage,
		}
	}
	self:StartIntervalThink( self.interval )
	self:PlayEffects()
end

function modifier_macan_q_attack:OnRefresh( kv )
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end

	local damage = ability:GetSpecialValueFor( "attack_damage" )
	local new_interval = ability:GetSpecialValueFor( "attack_interval" )
	if new_interval <= 0 then
		new_interval = 0.3
	end
	self.radius = ability:GetSpecialValueFor( "attack_radius" )
	if not IsServer() then return end

	if self.info then
		self.info.Ability = ability
		self.info.ExtraData.damage = damage
	end
	if new_interval ~= self.interval then
		self.interval = new_interval
		self:StartIntervalThink( self.interval )
	end
	if self.aura_effect then
		ParticleManager:SetParticleControl( self.aura_effect, 1, Vector( self.radius, self.radius, self.radius ) )
	end
end

function modifier_macan_q_attack:OnRemoved()
	if not IsServer() then return end
	if self.music then
		local parent = self:GetParent()
		if parent and not parent:IsNull() then
			StopSoundOn( self.music, parent )
		end
		self.music = nil
	end
end

function modifier_macan_q_attack:OnIntervalThink()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not parent or parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	if not caster:IsAlive() then return end

	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		parent:GetOrigin(),
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NO_INVIS + DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
		0,
		false
	)

	for _, enemy in pairs( enemies ) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			local effect = self:PlayEffects1( enemy, self.info.iMoveSpeed )
			self.info.Ability = ability
			self.info.Target = enemy
			self.info.ExtraData.effect = effect
			ProjectileManager:CreateTrackingProjectile( self.info )
			EmitSoundOn( "Hero_DarkWillow.WillOWisp.Damage", parent )
			break
		end
	end
end

function modifier_macan_q_attack:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local particle_cast = "particles/heroes/macan/macan_q_attack_aura.vpcf"
	local tracks = { "privik", "zanovo", "brat" }
	self.music = tracks[RandomInt( 1, #tracks )]

	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( self.radius, self.radius, self.radius ) )
	self.aura_effect = effect_cast

	self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)

	local caster = self:GetCaster()
	if caster and not caster:IsNull() and not caster:HasModifier( "modifier_macan_r" ) and not caster:HasModifier( "modifier_macan_r_charge" ) then
		if not global_sounds_muted then
			EmitSoundOn( self.music, parent )
		end
	end
end

function modifier_macan_q_attack:PlayEffects1( target, speed )
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not target or target:IsNull() then return nil end

	local particle_cast = "particles/heroes/macan/macan_q_projectile.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )

	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		parent,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		target,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( speed, 0, 0 ) )

	return effect_cast
end


modifier_wisp_ambient = class({})

function modifier_wisp_ambient:IsHidden() return false end
function modifier_wisp_ambient:IsPurgable() return false end

function modifier_wisp_ambient:OnCreated( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	parent:SetModel( "models/heroes/dark_willow/dark_willow_wisp.vmdl" )
	self:PlayEffects()
end

function modifier_wisp_ambient:UpdateFacingParticle()
	if not IsServer() or not self.effect_cast then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local target = parent:GetOrigin() + parent:GetForwardVector()
	ParticleManager:SetParticleControl( self.effect_cast, 2, target )
end

function modifier_wisp_ambient:CheckState()
	return {
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_UNSELECTABLE] = true,
		[MODIFIER_STATE_UNTARGETABLE] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
	}
end

function modifier_wisp_ambient:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local particle_cast = "particles/heroes/macan/macan_q_wisp_ambient.vpcf"
	self.effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt(
		self.effect_cast,
		0,
		parent,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:SetParticleControlEnt(
		self.effect_cast,
		1,
		parent,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	self:UpdateFacingParticle()
	self:AddParticle(
		self.effect_cast,
		false,
		false,
		-1,
		false,
		false
	)
end
