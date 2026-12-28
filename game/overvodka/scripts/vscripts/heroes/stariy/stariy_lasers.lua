stariy_lasers = class({})

LinkLuaModifier( "modifier_stariy_lasers_thinker", "heroes/stariy/modifier_stariy_lasers_thinker", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stariy_lasers_linger_thinker", "heroes/stariy/modifier_stariy_lasers_linger_thinker", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stariy_lasers_debuff", "heroes/stariy/modifier_stariy_lasers_debuff", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stariy_fly", "heroes/stariy/modifier_stariy_fly", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stariy_lasers_pull_thinker", "heroes/stariy/stariy_lasers", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stariy_lasers_pull", "heroes/stariy/stariy_lasers", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stariy_lasers_pull_cooldown", "heroes/stariy/stariy_lasers", LUA_MODIFIER_MOTION_NONE )

function stariy_lasers:Precache( context )
	PrecacheResource( "particle", "particles/creatures/aghanim/staff_beam.vpcf", context )
	PrecacheResource( "particle", "particles/creatures/aghanim/aghanim_beam_channel.vpcf", context )
	PrecacheResource( "particle", "particles/creatures/aghanim/aghanim_beam_burn.vpcf", context )
	PrecacheResource( "particle", "particles/creatures/aghanim/staff_beam_linger.vpcf", context )
	PrecacheResource( "particle", "particles/creatures/aghanim/staff_beam_tgt_ring.vpcf", context )
	PrecacheResource( "particle", "particles/creatures/aghanim/aghanim_debug_ring.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/stariy/stariy_lasers_pull_zone.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/stariy/stariy_lasers_wings.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/heroes/stariy_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_creeps.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_phoenix.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_huskar.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_jakiro.vsndevts", context )
end

function stariy_lasers:GetCastAnimation()
	return ACT_DOTA_CAST_ABILITY_2
end

function stariy_lasers:GetChannelAnimation()
	return ACT_DOTA_CAST_ABILITY_6
end

function stariy_lasers:CleanupPullThinker()
	if self.thinker then
		local thinker = self.thinker
		self.thinker = nil
		if not thinker:IsNull() then
			if thinker:HasModifier( "modifier_stariy_lasers_pull_thinker" ) then
				thinker:RemoveModifierByName( "modifier_stariy_lasers_pull_thinker" )
			else
				thinker:AddNoDraw()
				Timers:CreateTimer( FrameTime(), function()
					if thinker and not thinker:IsNull() then
						UTIL_Remove( thinker )
					end
				end )
			end
		end
	end
end

function stariy_lasers:CleanupPhaseTimer()
	if self.phaseUpdateTimer then
		Timers:RemoveTimer( self.phaseUpdateTimer )
		self.phaseUpdateTimer = nil
	end
end

function stariy_lasers:CleanupWarningFX()
	if self.warningTargets then
		for _, entry in pairs( self.warningTargets ) do
			if entry.fx then
				ParticleManager:DestroyParticle( entry.fx, false )
				ParticleManager:ReleaseParticleIndex( entry.fx )
				entry.fx = nil
			end
		end
	end
	self.warningTargets = {}
end

function stariy_lasers:CleanupChannelFX()
	if self.nChannelFX then
		ParticleManager:DestroyParticle( self.nChannelFX, false )
		ParticleManager:ReleaseParticleIndex( self.nChannelFX )
		self.nChannelFX = nil
	end
end

function stariy_lasers:CleanupChannelProjectiles()
	if self.Projectiles then
		for _, v in pairs( self.Projectiles ) do
			if v.nFXIndex then
				ParticleManager:DestroyParticle( v.nFXIndex, false )
				ParticleManager:ReleaseParticleIndex( v.nFXIndex )
				v.nFXIndex = nil
			end
			if v.nProjectileHandle then
				ProjectileManager:DestroyTrackingProjectile( v.nProjectileHandle )
				v.nProjectileHandle = nil
			end
			if v.hThinker and not v.hThinker:IsNull() then
				if v.hThinker:HasModifier( "modifier_stariy_lasers_thinker" ) then
					v.hThinker:RemoveModifierByName( "modifier_stariy_lasers_thinker" )
				else
					local thinker = v.hThinker
					thinker:AddNoDraw()
					Timers:CreateTimer( FrameTime(), function()
						if thinker and not thinker:IsNull() then
							UTIL_Remove( thinker )
						end
					end )
				end
			end
		end
	end
	self.Projectiles = {}
	self.ProjectilesByHandle = {}
	self.targetedSet = {}
end

function stariy_lasers:SpawnBeamForTarget( caster, enemy, vSourceLoc, flDuration )
	if not caster or caster:IsNull() or not enemy or enemy:IsNull() or not enemy:IsAlive() then return end
	local entIndex = enemy:entindex()
	if self.targetedSet[entIndex] then return end
	self.targetedSet[entIndex] = true

	local spawnPos = vSourceLoc or enemy:GetAbsOrigin()
	local hBeamThinker = CreateModifierThinker( caster, self, "modifier_stariy_lasers_thinker", { duration = flDuration }, spawnPos, caster:GetTeamNumber(), false )
	if not hBeamThinker or hBeamThinker:IsNull() then return end

	local projectile =
	{
		Target = enemy,
		Source = hBeamThinker,
		Ability = self,
		EffectName = "",
		iMoveSpeed = self:GetSpecialValueFor( "beam_speed" ),
		vSourceLoc = spawnPos,
		bDodgeable = false,
		bProvidesVision = false,
		flExpireTime = GameRules:GetGameTime() + flDuration,
		bIgnoreObstructions = true,
		bSuppressTargetCheck = true,
	}

	projectile.hThinker = hBeamThinker

	local nProjectileHandle = ProjectileManager:CreateTrackingProjectile( projectile )
	projectile.nProjectileHandle = nProjectileHandle

	local nBeamFXIndex = ParticleManager:CreateParticle( "particles/creatures/aghanim/staff_beam.vpcf", PATTACH_CUSTOMORIGIN, caster )
	ParticleManager:SetParticleControlEnt( nBeamFXIndex, 0, caster, PATTACH_POINT_FOLLOW, "attach_eyes", caster:GetAbsOrigin(), true )
	ParticleManager:SetParticleControlEnt( nBeamFXIndex, 1, hBeamThinker, PATTACH_ABSORIGIN_FOLLOW, nil, hBeamThinker:GetAbsOrigin(), true )
	ParticleManager:SetParticleControlEnt( nBeamFXIndex, 2, caster, PATTACH_ABSORIGIN_FOLLOW, nil, hBeamThinker:GetAbsOrigin(), true )
	ParticleManager:SetParticleControlEnt( nBeamFXIndex, 9, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", caster:GetAbsOrigin(), true )
	projectile.nFXIndex = nBeamFXIndex

	table.insert( self.Projectiles, projectile )
	self.ProjectilesByHandle[nProjectileHandle] = projectile
end

function stariy_lasers:OnAbilityPhaseStart()
	if not IsServer() then return true end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return false end

	self:CleanupPhaseTimer()
	self:CleanupWarningFX()
	self:CleanupChannelFX()
	self:CleanupPullThinker()
	self:StopEffects1( false )

	EmitSoundOn( "stariy_ult_start", caster )
	self.radius = self:GetSpecialValueFor( "radius" )
	self.warningTargets = {}
	self.Projectiles = self.Projectiles or {}
	self.ProjectilesByHandle = self.ProjectilesByHandle or {}
	self.targetedSet = {}

	local castPoint = math.max( self:GetCastPoint(), 0.5 )
	caster:AddNewModifier( caster, self, "modifier_stariy_fly", { duration = castPoint + 0.5 } )

	self:PlayEffects1()
	if not caster:HasModifier( "modifier_stariy_lasers_pull_cooldown" ) then
		caster:AddNewModifier( caster, self, "modifier_stariy_lasers_pull_cooldown", { duration = self:GetSpecialValueFor( "cooldown_pull" ) } )
		self.thinker = CreateModifierThinker(
			caster,
			self,
			"modifier_stariy_lasers_pull_thinker",
			{ duration = castPoint + 0.5 },
			caster:GetOrigin(),
			caster:GetTeamNumber(),
			false
		)
		local pull_radius = self:GetSpecialValueFor( "pull_radius" )

		self.effect_radius = ParticleManager:CreateParticle( "particles/heroes/stariy/stariy_lasers_pull_zone.vpcf", PATTACH_ABSORIGIN, caster )
		ParticleManager:SetParticleControl( self.effect_radius, 0, caster:GetOrigin() )
		ParticleManager:SetParticleControl( self.effect_radius, 1, Vector( pull_radius, pull_radius, 0 ) )
	end

	EmitSoundOn( "Aghanim.StaffBeams.WindUp", caster )
	self.nChannelFX = ParticleManager:CreateParticle( "particles/creatures/aghanim/aghanim_beam_channel.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )

	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetAbsOrigin(),
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_INVULNERABLE + DOTA_UNIT_TARGET_FLAG_NOT_ILLUSIONS,
		FIND_CLOSEST,
		false
	)
	for _, enemy in pairs( enemies ) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			local pos = enemy:GetAbsOrigin()
			local fx = ParticleManager:CreateParticle( "particles/creatures/aghanim/aghanim_debug_ring.vpcf", PATTACH_CUSTOMORIGIN, caster )
			ParticleManager:SetParticleControl( fx, 0, pos )
			self.warningTargets[enemy:entindex()] = {
				unit = enemy,
				fx = fx,
				loc = pos,
			}
		end
	end

	local phaseEndTime = GameRules:GetGameTime() + castPoint + 0.5
	self.phaseUpdateTimer = Timers:CreateTimer( 0.05, function()
		if not self or self:IsNull() then
			return nil
		end
		if not caster or caster:IsNull() or not caster:IsAlive() or GameRules:GetGameTime() > phaseEndTime then
			self.phaseUpdateTimer = nil
			return nil
		end
		if self.warningTargets then
			for _, entry in pairs( self.warningTargets ) do
				if entry.unit and not entry.unit:IsNull() then
					entry.loc = entry.unit:GetAbsOrigin()
					if entry.fx then
						ParticleManager:SetParticleControl( entry.fx, 0, entry.loc )
					end
				end
			end
		end
		return 0.05
	end )

	return true
end

function stariy_lasers:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		StopSoundOn( "stariy_ult_start", caster )
		caster:RemoveModifierByName( "modifier_stariy_fly" )
	end
	self:CleanupPhaseTimer()
	self:CleanupChannelFX()
	self:CleanupPullThinker()
	self:StopEffects1( false )
	self:CleanupWarningFX()
end

function stariy_lasers:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	self:CleanupPhaseTimer()
	self:CleanupPullThinker()
	self:CleanupChannelProjectiles()

	EmitSoundOn( "Hero_Phoenix.SunRay.Cast", caster )
	if not global_sounds_muted then
		EmitSoundOn( "stariy_ult", caster )
	end
	EmitSoundOn( "Hero_Phoenix.SunRay.Loop", caster )

	local channelTime = self:GetChannelTime()
	self.channelEndTime = GameRules:GetGameTime() + channelTime
	self.channelScanAccum = 0.15
	self.radius = self:GetSpecialValueFor( "radius" )
	self.Projectiles = {}
	self.ProjectilesByHandle = {}
	self.targetedSet = {}

	if self.warningTargets then
		for _, entry in pairs( self.warningTargets ) do
			if entry.fx then
				ParticleManager:DestroyParticle( entry.fx, false )
				ParticleManager:ReleaseParticleIndex( entry.fx )
				entry.fx = nil
			end
			if entry.unit and not entry.unit:IsNull() and entry.unit:IsAlive() then
				self:SpawnBeamForTarget( caster, entry.unit, entry.loc, channelTime )
			end
		end
		self.warningTargets = {}
	end

	caster:AddNewModifier( caster, self, "modifier_stariy_fly", { duration = channelTime + 1.0 } )
	self:StopEffects1( true )
end

function stariy_lasers:PlayEffects1()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if self.effect_precast then
		ParticleManager:DestroyParticle( self.effect_precast, true )
		ParticleManager:ReleaseParticleIndex( self.effect_precast )
		self.effect_precast = nil
	end
	local particle_precast = "particles/heroes/stariy/stariy_lasers_wings.vpcf"
	self.effect_precast = ParticleManager:CreateParticle( particle_precast, PATTACH_ABSORIGIN_FOLLOW, caster )
end

function stariy_lasers:StopEffects1( success )
	if self.effect_radius then
		ParticleManager:DestroyParticle( self.effect_radius, false )
		ParticleManager:ReleaseParticleIndex( self.effect_radius )
		self.effect_radius = nil
	end
	if self.effect_precast and not success then
		ParticleManager:DestroyParticle( self.effect_precast, true )
	end
	if self.effect_precast then
		ParticleManager:ReleaseParticleIndex( self.effect_precast )
		self.effect_precast = nil
	end
end

function stariy_lasers:OnProjectileThinkHandle( nProjectileHandle )
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not self.ProjectilesByHandle then return end

	local Projectile = self.ProjectilesByHandle[nProjectileHandle]
	if Projectile == nil then return end

	local vLocation = ProjectileManager:GetTrackingProjectileLocation( nProjectileHandle )
	if Projectile.hThinker and not Projectile.hThinker:IsNull() then
		vLocation = GetGroundPosition( vLocation, Projectile.hThinker )
		Projectile.hThinker:SetOrigin( vLocation )

		if Projectile.nFXIndex then
			local casterPos = caster:GetAbsOrigin()
			ParticleManager:SetParticleControlFallback( Projectile.nFXIndex, 0, casterPos )
			ParticleManager:SetParticleControlFallback( Projectile.nFXIndex, 1, vLocation )
			ParticleManager:SetParticleControlFallback( Projectile.nFXIndex, 9, casterPos )
		end
	end
end

function stariy_lasers:OnChannelThink( flInterval )
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not caster:IsAlive() then return end

	self.channelScanAccum = (self.channelScanAccum or 0) + flInterval
	if self.channelScanAccum < 0.15 then return end
	self.channelScanAccum = 0

	self.Projectiles = self.Projectiles or {}
	self.ProjectilesByHandle = self.ProjectilesByHandle or {}
	self.targetedSet = self.targetedSet or {}

	local radius = self.radius or self:GetSpecialValueFor( "radius" )
	local remaining = math.max( 0.1, (self.channelEndTime or (GameRules:GetGameTime() + self:GetChannelTime())) - GameRules:GetGameTime() )
	local newTargets = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetAbsOrigin(),
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_INVULNERABLE + DOTA_UNIT_TARGET_FLAG_NOT_ILLUSIONS,
		FIND_CLOSEST,
		false
	)
	for _, enemy in pairs( newTargets ) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() and not self.targetedSet[enemy:entindex()] then
			self:SpawnBeamForTarget( caster, enemy, enemy:GetAbsOrigin(), remaining )
		end
	end
end

function stariy_lasers:OnChannelFinish( bInterrupted )
	if not IsServer() then return end
	local caster = self:GetCaster()
	self:CleanupPhaseTimer()
	self:CleanupChannelFX()
	self:CleanupWarningFX()
	self:CleanupPullThinker()
	self:StopEffects1( false )

	if caster and not caster:IsNull() then
		StopSoundOn( "Hero_Phoenix.SunRay.Cast", caster )
		StopSoundOn( "Hero_Phoenix.SunRay.Loop", caster )
		StopSoundOn( "stariy_ult", caster )
		EmitSoundOn( "Hero_Phoenix.SunRay.Stop", caster )
		caster:RemoveModifierByName( "modifier_stariy_fly" )
	end

	self:CleanupChannelProjectiles()
end

modifier_stariy_lasers_pull_thinker = class({
	IsHidden 				= function(self) return true end,
	IsPurgable 				= function(self) return false end,
})


function modifier_stariy_lasers_pull_thinker:OnCreated( kv )
	local ability = self:GetAbility()
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "pull_radius" ) or 0
end

function modifier_stariy_lasers_pull_thinker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:AddNoDraw()
		Timers:CreateTimer( FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end )
	end
end

function modifier_stariy_lasers_pull_thinker:IsAura()
	return true
end

function modifier_stariy_lasers_pull_thinker:GetModifierAura()
	return "modifier_stariy_lasers_pull"
end

function modifier_stariy_lasers_pull_thinker:GetAuraRadius()
	return self.radius or 0
end

function modifier_stariy_lasers_pull_thinker:GetAuraDuration()
	return 0.1
end

function modifier_stariy_lasers_pull_thinker:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_stariy_lasers_pull_thinker:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_stariy_lasers_pull_thinker:GetAuraSearchFlags()
	return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_INVULNERABLE + DOTA_UNIT_TARGET_FLAG_OUT_OF_WORLD
end

modifier_stariy_lasers_pull = class({})

function modifier_stariy_lasers_pull:IsHidden()
	return false
end

function modifier_stariy_lasers_pull:IsDebuff()
	return true
end

function modifier_stariy_lasers_pull:IsStunDebuff()
	return true
end

function modifier_stariy_lasers_pull:IsPurgable()
	return true
end

function modifier_stariy_lasers_pull:OnCreated( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	if not ability or ability:IsNull() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end
	self.pull_speed = ability:GetSpecialValueFor( "pull_drag_speed" )
	self.center = caster:GetAbsOrigin()
	self.tick_interval = 0.03
	self:StartIntervalThink( self.tick_interval )
end

function modifier_stariy_lasers_pull:OnRefresh( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	if ability and not ability:IsNull() then
		self.pull_speed = ability:GetSpecialValueFor( "pull_drag_speed" )
	end
	if caster and not caster:IsNull() then
		self.center = caster:GetAbsOrigin()
	end
end

function modifier_stariy_lasers_pull:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not self.center or not self.pull_speed then return end

	local origin = parent:GetOrigin()
	local direction = self.center - origin
	direction.z = 0
	local dist = direction:Length2D()
	if dist <= 16 then return end

	local step = math.min( dist, self.pull_speed * (self.tick_interval or 0.03) )
	local point = origin + (direction / dist) * step
	point = GetGroundPosition( point, parent )
	parent:SetOrigin( point )
end

function modifier_stariy_lasers_pull:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() and parent:IsAlive() then
		if not parent:IsOutOfGame() and not parent:IsInvulnerable() then
			FindClearSpaceForUnit( parent, parent:GetAbsOrigin(), true )
		end
	end
end

modifier_stariy_lasers_pull_cooldown = class({
	IsHidden 				= function(self) return false end,
	IsPurgable 				= function(self) return false end,
	IsDebuff 				= function(self) return false end,
	IsBuff                  = function(self) return true end,
	RemoveOnDeath 			= function(self) return false end,
})