ebanko_shard = class({})

function ebanko_shard:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/ebanko_sounds.vsndevts", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_tusk/tusk_walruspunch_tgt.vpcf", context )
	PrecacheResource( "particle", "particles/ui_mouseactions/range_finder_cone.vpcf", context )
end

function ebanko_shard:Spawn()
	if not IsServer() then
		if CustomIndicator and CustomIndicator.RegisterAbility then
			CustomIndicator:RegisterAbility( self, function()
				if self.indicator then
					ParticleManager:DestroyParticle(self.indicator, true)
					ParticleManager:ReleaseParticleIndex(self.indicator)
					self.indicator = nil
				end
				self.is_primary_unit = nil
				self.client_vector_target = nil
			end )
		end
		return
	end
end

function ebanko_shard:GetIntrinsicModifierName()
	return "modifier_generic_vector_target"
end

function ebanko_shard:CreateCustomIndicator( position, unit, behavior )
	if behavior~=DOTA_CLICK_BEHAVIOR_VECTOR_CAST then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if self.indicator then
		ParticleManager:DestroyParticle(self.indicator, true)
		ParticleManager:ReleaseParticleIndex(self.indicator)
		self.indicator = nil
	end
	local cone_radius = 125
	if unit and not unit:IsNull() then
		self.is_primary_unit = true
		self.client_vector_target = unit
	else
		self.is_primary_unit = false
		self.client_vector_target = position or caster:GetAbsOrigin()
	end
	local particle_cast = "particles/ui_mouseactions/range_finder_cone.vpcf"
	self.indicator = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( self.indicator, 3, Vector( cone_radius, cone_radius, 0 ) )
	ParticleManager:SetParticleControl( self.indicator, 4, Vector( 0, 255, 0 ) )
	ParticleManager:SetParticleControl( self.indicator, 6, Vector( 1, 0, 0 ) )
	self:UpdateCustomIndicator( position, unit, behavior )
end

function ebanko_shard:UpdateCustomIndicator( position, unit, behavior )
	if behavior~=DOTA_CLICK_BEHAVIOR_VECTOR_CAST then return end
	if not self.indicator or not position then return end
	local ricochet_range = self:GetSpecialValueFor( "knockback_distance" )
	local origin_pos = self.client_vector_target
	if self.is_primary_unit then
		if not self.client_vector_target or self.client_vector_target:IsNull() then
			return
		end
		origin_pos = self.client_vector_target:GetAbsOrigin()
	end
	if not origin_pos then return end

	local direction = position - origin_pos
	direction.z = 0
	if direction:Length2D() <= 0.001 then
		local caster = self:GetCaster()
		if caster and not caster:IsNull() then
			direction = caster:GetForwardVector()
			direction.z = 0
		end
	end
	if direction:Length2D() <= 0.001 then
		direction = Vector( 1, 0, 0 )
	else
		direction = direction:Normalized()
	end

	local end_pos = origin_pos + direction * ricochet_range

	ParticleManager:SetParticleControl( self.indicator, 1, origin_pos )
	ParticleManager:SetParticleControl( self.indicator, 2, end_pos )
end

function ebanko_shard:DestroyCustomIndicator( position, unit, behavior )
	self.is_primary_unit = nil
	self.client_vector_target = nil
	if self.indicator then
		ParticleManager:DestroyParticle(self.indicator, false)
		ParticleManager:ReleaseParticleIndex(self.indicator)
		self.indicator = nil
	end
end

function ebanko_shard:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not caster or caster:IsNull() or not target or target:IsNull() or not target:IsAlive() then return end
	local vector_point = self.vector_position or self.vectorTargetPosition2 or caster:GetAbsOrigin()
	self.vector_position = nil
	local direction = vector_point - target:GetOrigin()
	direction.z = 0
	if direction:Length2D() <= 0.001 then
		direction = target:GetOrigin() - caster:GetOrigin()
		direction.z = 0
	end
	if direction:Length2D() <= 0.001 then
		direction = caster:GetForwardVector()
		direction.z = 0
	end
	if direction:Length2D() <= 0.001 then
		direction = Vector( 1, 0, 0 )
	else
		direction = direction:Normalized()
	end
	if target:TriggerSpellAbsorb( self ) then
		return
	end
	local duration = self:GetSpecialValueFor( "stun_duration" )
	local flight_dur = duration - 1.0
	local damage = self:GetSpecialValueFor( "damage" )
	local damageTable = {
		victim = target,
		attacker = caster,
		damage = damage,
		damage_type = self:GetAbilityDamageType(),
		ability = self, 
	}
	if not target:IsDebuffImmune() and not target:IsMagicImmune() then
		target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", { duration = duration })
		if flight_dur > 0 then
			target:AddNewModifier( caster, self, "modifier_generic_knockback_lua", { duration = flight_dur, distance = 1600, height = 150, direction_x = direction.x, direction_y = direction.y, isStun = true })
		end
	end
	ApplyDamage( damageTable )
	if target and not target:IsNull() then
		self:PlayEffects1( target )
	end
end

--------------------------------------------------------------------------------

function ebanko_shard:PlayEffects1( target )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_tusk/tusk_walruspunch_tgt.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( "fof", target )
	EmitSoundOn( "ya_tebya", target )
end