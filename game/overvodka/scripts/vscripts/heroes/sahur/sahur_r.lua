sahur_ultimate = class({})

function sahur_ultimate:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/sahur_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_disruptor.vsndevts", context)
	PrecacheResource("particle", "particles/heroes/sahur/sahur_ultimate_zone.vpcf", context)
	PrecacheResource("particle", "particles/heroes/sahur/sahur_ultimate_blackout.vpcf", context)
end


LinkLuaModifier( "modifier_sahur_r", "heroes/sahur/sahur_r", LUA_MODIFIER_MOTION_NONE )

function sahur_ultimate:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function sahur_ultimate:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	local duration = self:GetSpecialValueFor( "duration" )
	CreateModifierThinker(
		caster,
		self,
		"modifier_sahur_r",
		{ duration = (duration and duration > 0) and (duration + 0.5) or 10 },
		point,
		caster:GetTeamNumber(),
		false
	)
	EmitSoundOn( "komp", caster )
	if not global_sounds_muted then
		EmitSoundOnLocationWithCaster(point, "sahur_r", caster)
	end
end

modifier_sahur_r = class({})

function modifier_sahur_r:IsHidden() return false end
function modifier_sahur_r:IsDebuff() return true end
function modifier_sahur_r:IsStunDebuff() return false end
function modifier_sahur_r:IsPurgable() return not self.owner end

function modifier_sahur_r:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.move_speed = ability:GetSpecialValueFor("move_speed_tooltip")
	else
		self.move_speed = 0
	end
	if not IsServer() then return end
	self.owner = kv and kv.isProvidedByAura ~= 1
	if not self.owner then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not ability or ability:IsNull() or not parent or parent:IsNull() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end
	self.radius = ability:GetSpecialValueFor( "radius" )
	self.pulses = ability:GetSpecialValueFor( "pulses" )
	local duration = ability:GetSpecialValueFor( "duration" )
	local damage = ability:GetSpecialValueFor( "damage_max" )
	if not self.pulses or self.pulses <= 0 or not duration or duration <= 0 then
		self:Destroy()
		return
	end
	local interval = duration / self.pulses
	local max_tick_damage = damage * interval
	self.tick_damage = max_tick_damage / self.pulses
	self.pulse = 0
	self.team = caster:GetTeamNumber()
	self.damageTable = {
		attacker = caster,
		damage_type = ability:GetAbilityDamageType(),
		ability = ability,
	}
	self:StartIntervalThink( interval )
	self:PlayEffects1( duration )
end

function modifier_sahur_r:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.move_speed = ability:GetSpecialValueFor("move_speed_tooltip")
	end
end

function modifier_sahur_r:OnDestroy()
	if not IsServer() then return end
	if self.owner then
		local parent = self:GetParent()
		if parent and not parent:IsNull() then
			parent:AddNoDraw()
			Timers:CreateTimer(FrameTime(), function()
				if parent and not parent:IsNull() then
					UTIL_Remove( parent )
				end
			end)
		end
	end
end

function modifier_sahur_r:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_BONUS_DAY_VISION,
		MODIFIER_PROPERTY_BONUS_NIGHT_VISION,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_sahur_r:GetModifierMoveSpeedBonus_Percentage()
	return self.move_speed or 0
end

function modifier_sahur_r:GetBonusDayVision()
	return -2000
end

function modifier_sahur_r:GetBonusNightVision()
	return -1000
end

function modifier_sahur_r:CheckState()
	return {
		[MODIFIER_STATE_NOT_ON_MINIMAP] = true,
	}
end

function modifier_sahur_r:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then
		self:Destroy()
		return
	end
	self.pulse = self.pulse + 1
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	local team = (caster and not caster:IsNull()) and caster:GetTeamNumber() or self.team
	local enemies = FindUnitsInRadius(
		team,
		parent:GetOrigin(),
		nil,
		self.radius or 0,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0,
		0,
		false
	)
	local has_caster = caster ~= nil and not caster:IsNull()
	if has_caster then
		self.damageTable.attacker = caster
		self.damageTable.ability = (ability and not ability:IsNull()) and ability or nil
		self.damageTable.damage = self.tick_damage * self.pulse
	end

	for _,enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			if has_caster then
				self.damageTable.victim = enemy
				ApplyDamage( self.damageTable )
			end
			if enemy and not enemy:IsNull() and enemy:IsAlive() then
				if enemy:IsRealHero() and not enemy:IsDebuffImmune() then
					self:PlayEffects2(enemy)
				end
			end
		end
	end
	if self.pulse >= self.pulses then
		self:Destroy()
	end
end

function modifier_sahur_r:IsAura()
	return self.owner == true
end

function modifier_sahur_r:GetModifierAura()
	return "modifier_sahur_r"
end

function modifier_sahur_r:GetAuraRadius()
	return self.radius or 0
end

function modifier_sahur_r:GetAuraDuration()
	return 0.3
end

function modifier_sahur_r:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_sahur_r:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_sahur_r:PlayEffects1( duration )
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local particle_cast = "particles/heroes/sahur/sahur_ultimate_zone.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, parent )
	ParticleManager:SetParticleControl( effect_cast, 0, parent:GetOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( self.radius, self.radius, self.radius ) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( duration, 0, 0 ) )
	self:AddParticle( effect_cast, false, false, -1, false, false )
end

function modifier_sahur_r:PlayEffects2( target )
	if not target or target:IsNull() then return end
	local player = target:GetPlayerOwner()
	if not player or player:IsNull() then return end
	local particle_cast = "particles/heroes/sahur/sahur_ultimate_blackout.vpcf"
	local effect_cast = ParticleManager:CreateParticleForPlayer(particle_cast, PATTACH_ABSORIGIN_FOLLOW, target, player)
	ParticleManager:ReleaseParticleIndex( effect_cast )
end