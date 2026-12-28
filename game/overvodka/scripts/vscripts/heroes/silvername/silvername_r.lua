silvername_r = class({})


LinkLuaModifier( "modifier_silvername_r_thinker", "heroes/silvername/silvername_r", LUA_MODIFIER_MOTION_NONE )

function silvername_r:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function silvername_r:OnAbilityPhaseStart()
	if not IsServer() then return true end
	local point = self:GetCursorPosition()
	self:PlayEffects( point )
	return true
end

function silvername_r:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	self:StopEffects()
end

function silvername_r:OnSpellStart()
	if not IsServer() then return end
	self:StopEffects()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	CreateModifierThinker(
		caster,
		self,
		"modifier_silvername_r_thinker",
		{},
		point,
		caster:GetTeamNumber(),
		false
	)
end

function silvername_r:PlayEffects( point )
	self:StopEffects()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/underlord_firestorm_pre_new.vpcf"
	local sound_cast = "silvername_r_start"
	self.effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, caster )
	ParticleManager:SetParticleControl( self.effect_cast, 0, point )
	ParticleManager:SetParticleControl( self.effect_cast, 1, Vector( 2, 2, 2 ) )
	EmitSoundOnLocationWithCaster( point, sound_cast, caster )
end

function silvername_r:StopEffects()
	if self.effect_cast then
		ParticleManager:DestroyParticle( self.effect_cast, true )
		ParticleManager:ReleaseParticleIndex( self.effect_cast )
		self.effect_cast = nil
	end
end

modifier_silvername_r_thinker = class({})

function modifier_silvername_r_thinker:IsHidden()
	return true
end
function modifier_silvername_r_thinker:IsPurgable()
	return false
end

function modifier_silvername_r_thinker:OnCreated( kv )
	self.caster = self:GetCaster()
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	if not self.ability or self.ability:IsNull() then
		if IsServer() then self:Destroy() end
		return
	end
	local damage = self.ability:GetSpecialValueFor( "wave_damage" )
	local delay = math.max( self.ability:GetSpecialValueFor( "first_wave_delay" ) or 0, FrameTime() )
	self.radius = self.ability:GetSpecialValueFor( "radius" )
	self.count = self.ability:GetSpecialValueFor( "wave_count" )
	self.interval = math.max( self.ability:GetSpecialValueFor( "wave_interval" ) or 0.5, 0.05 )
	self.stun_duration = self.ability:GetSpecialValueFor( "stun_duration" )
	if not IsServer() then return end
	self.wave = 0
	self.damageTable = {
		attacker = self.caster,
		damage = damage,
		damage_type = self.ability:GetAbilityDamageType(),
		ability = self.ability,
	}
	EmitSoundOn( "silvername_r", self.parent )
	self:StartIntervalThink( delay )
end

function modifier_silvername_r_thinker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		StopSoundOn( "silvername_r", parent )
		Timers:CreateTimer( FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end )
	end
end

function modifier_silvername_r_thinker:OnIntervalThink()
	if not IsServer() then return end
	if not IsValid(self.parent, self.caster) or not self.ability or self.ability:IsNull() then
		self:Destroy()
		return
	end
	if not self.delayed then
		self.delayed = true
		self:StartIntervalThink( self.interval )
		self:OnIntervalThink()
		return
	end
	local enemies = FindUnitsInRadius(
		self.caster:GetTeamNumber(),
		self.parent:GetAbsOrigin(),
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0,
		0,
		false
	)
	local creep_fx = 0
	for _,enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:IsInvulnerable() then
			self.damageTable.victim = enemy
			enemy:AddNewModifier(
				self.caster,
				self.ability,
				"modifier_generic_stunned_lua", 
				{duration = self.stun_duration}
			)
			if enemy:IsHero() or creep_fx < 5 then
				if not enemy:IsHero() then creep_fx = creep_fx + 1 end
				local particle = ParticleManager:CreateParticle("particles/econ/items/gyrocopter/gyro_ti10_immortal_missile/gyro_ti10_immortal_crimson_missile_explosion.vpcf", PATTACH_ABSORIGIN_FOLLOW, enemy)
				ParticleManager:ReleaseParticleIndex( particle )
			end
			ApplyDamage( self.damageTable )
		end
	end
	self:PlayEffects()
	self.wave = self.wave + 1
	if self.wave>=self.count then
		self:Destroy()
	end
end

function modifier_silvername_r_thinker:PlayEffects()
	if not self.parent or self.parent:IsNull() then return end
	local particle_cast = "particles/abyssal_underlord_firestorm_wave_new.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, self.parent:GetAbsOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 4, Vector( self.radius, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end