zolo_zver = class({})
LinkLuaModifier( "modifier_zolo_zver", "heroes/zolo/zolo_zver", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_zolo_disarm", "heroes/zolo/zolo_zver", LUA_MODIFIER_MOTION_NONE )

function zolo_zver:Precache(context)
	PrecacheResource("particle", "particles/heroes/zolo/zolo_zver_cast.vpcf", context)
	PrecacheResource("particle", "particles/heroes/zolo/zolo_zver_impact.vpcf", context)
	PrecacheResource("particle", "particles/heroes/zolo/zolo_zver_precast.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_invoker/invoker_deafening_blast_disarm_debuff.vpcf", context)
	PrecacheResource("soundfile", "soundevents/heroes/zolo_sounds.vsndevts", context)
end

function zolo_zver:OnAbilityPhaseStart()
	if not IsServer() then return true end
	self:PlayEffects3()
	return true
end

function zolo_zver:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	self:StopEffects3()
end

function zolo_zver:OnSpellStart()
	if not IsServer() then return end
	if self.effect_cast then
		ParticleManager:DestroyParticle(self.effect_cast, false)
		ParticleManager:ReleaseParticleIndex(self.effect_cast)
		self.effect_cast = nil
	end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = caster:GetOrigin()
	local radius = self:GetSpecialValueFor("radius")
	local disarm_duration = self:GetSpecialValueFor( "disarm_duration" )
	local angle = self:GetSpecialValueFor("angle")/2
	local duration = self:GetSpecialValueFor("knockback_duration")
	local distance = self:GetSpecialValueFor("knockback_distance")
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		point,
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		0,
		false
	)
	local buff = caster:AddNewModifier(caster, self, "modifier_zolo_zver", {})
	local origin = caster:GetOrigin()
	local cast_direction = (point-origin+Vector(50,50,0)):Normalized()
	local cast_angle = VectorToAngles( cast_direction ).y
	for _,enemy in pairs(enemies) do
		if caster:IsNull() or not caster:IsAlive() then
			break
		end
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			if disarm_duration > 0 then
				enemy:AddNewModifier(
					caster,
					self,
					"modifier_zolo_disarm",
					{duration = disarm_duration}
				)
			end
			local delta = enemy:GetOrigin() - origin
			local angle_diff = 0
			if delta:Length2D() > 0.01 then
				local enemy_angle = VectorToAngles( delta:Normalized() ).y
				angle_diff = math.abs( AngleDiff( cast_angle, enemy_angle ) )
			end
			if angle_diff<=angle then
				self:PlayEffects2( enemy, origin, cast_direction )
				caster:PerformAttack(
					enemy,
					true,
					true,
					true,
					true,
					true,
					false,
					true
				)
				if enemy and not enemy:IsNull() and enemy:IsAlive() and not caster:IsNull() then
					local caster_pos = caster:GetAbsOrigin()
					enemy:AddNewModifier(
						caster,
						self,
						"modifier_knockback",
						{
							center_x = caster_pos.x,
							center_y = caster_pos.y,
							center_z = caster_pos.z,
							duration = duration,
							knockback_duration = duration,
							knockback_distance = distance,
							knockback_height = 30
						}
					)
				end
			end
		end
	end

	if buff and not buff:IsNull() then
		buff:Destroy()
	end

	if not caster:IsNull() then
		local forward = caster:GetForwardVector()
		if forward:Length2D() < 0.001 then
			forward = Vector(1, 0, 0)
		else
			forward = forward:Normalized()
		end
		self:PlayEffects1( forward )
	end
end

function zolo_zver:PlayEffects1( direction )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/zolo/zolo_zver_cast.vpcf"
	local sound_cast = "zolo_zver"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast, 0, caster:GetOrigin() )
	ParticleManager:SetParticleControlForward( effect_cast, 0, direction )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOnLocationWithCaster( caster:GetOrigin(), sound_cast, caster )
end

function zolo_zver:PlayEffects2( target, origin, direction )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/heroes/zolo/zolo_zver_impact.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, target )
	ParticleManager:SetParticleControl( effect_cast, 0, target:GetOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 1, target:GetOrigin() )
	ParticleManager:SetParticleControlForward( effect_cast, 1, direction )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function zolo_zver:PlayEffects3()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if self.effect_cast then
		ParticleManager:DestroyParticle(self.effect_cast, false)
		ParticleManager:ReleaseParticleIndex(self.effect_cast)
		self.effect_cast = nil
	end
	self.effect_cast = ParticleManager:CreateParticle( "particles/heroes/zolo/zolo_zver_precast.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )
	EmitSoundOn( "zolo_zver_start", caster )
end

function zolo_zver:StopEffects3()
	if not IsServer() then return end
	if self.effect_cast then
		ParticleManager:DestroyParticle(self.effect_cast, false)
		ParticleManager:ReleaseParticleIndex(self.effect_cast)
		self.effect_cast = nil
	end
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		StopSoundOn( "zolo_zver_start", caster )
	end
end


modifier_zolo_zver = class({})

function modifier_zolo_zver:IsHidden() return true end
function modifier_zolo_zver:IsDebuff() return false end
function modifier_zolo_zver:IsPurgable() return false end

function modifier_zolo_zver:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_damage = ability:GetSpecialValueFor( "bonus_damage_vs_heroes" )
		self.bonus_crit = ability:GetSpecialValueFor( "crit_mult" )
	else
		self.bonus_damage = 0
		self.bonus_crit = 0
	end
end

function modifier_zolo_zver:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_damage = ability:GetSpecialValueFor( "bonus_damage_vs_heroes" )
		self.bonus_crit = ability:GetSpecialValueFor( "crit_mult" )
	end
end

function modifier_zolo_zver:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE_POST_CRIT,
		MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
	}
end

function modifier_zolo_zver:GetModifierPreAttack_BonusDamagePostCrit( params )
	if not IsServer() then return end
	return self.bonus_damage or 0
end

function modifier_zolo_zver:GetModifierPreAttack_CriticalStrike( params )
	return self.bonus_crit or 0
end


modifier_zolo_disarm = class({})

function modifier_zolo_disarm:IsHidden() return false end
function modifier_zolo_disarm:IsDebuff() return true end
function modifier_zolo_disarm:IsPurgable() return true end

function modifier_zolo_disarm:OnCreated( kv )
	local ability = self:GetAbility()
	self.slow = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "slow" ) or 0
end

function modifier_zolo_disarm:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "slow" )
	end
end

function modifier_zolo_disarm:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
	}
end

function modifier_zolo_disarm:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_zolo_disarm:GetModifierMoveSpeedBonus_Percentage()
	return self.slow or 0
end

function modifier_zolo_disarm:GetEffectName()
	return "particles/units/heroes/hero_invoker/invoker_deafening_blast_disarm_debuff.vpcf"
end

function modifier_zolo_disarm:GetEffectAttachType()
	return PATTACH_OVERHEAD_FOLLOW
end
