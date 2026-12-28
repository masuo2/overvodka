LinkLuaModifier("modifier_zolo_home", "heroes/zolo/zolo_home", LUA_MODIFIER_MOTION_NONE)

zolo_home = class({})

function zolo_home:Precache(context)
	PrecacheResource("particle", "particles/econ/events/spring_2021/blink_dagger_spring_2021_start_lvl2.vpcf", context)
	PrecacheResource("particle", "particles/econ/events/spring_2021/blink_dagger_spring_2021_end_lvl2.vpcf", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_queenofpain.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/heroes/zolo_sounds.vsndevts", context)
end

function zolo_home:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	ProjectileManager:ProjectileDodge(caster)
	local target_point = nil
	local duration = self:GetSpecialValueFor( "illusion_duration" )
	local outgoing = self:GetSpecialValueFor( "illusion_outgoing_damage" )
	local incoming = self:GetSpecialValueFor( "illusion_incoming_damage" )
	local ms_duration = self:GetSpecialValueFor( "ms_duration" )
	local distance = 0
	local num = self:GetSpecialValueFor( "illusion_num" )
	if num > 0 then
		OvervodkaCreateIllusions(
			caster,
			caster,
			{
				outgoing_damage = outgoing,
				incoming_damage = incoming,
				duration = duration,
			},
			num,
			distance,
			false,
			true
		)
	end
	local invis_duration = self:GetSpecialValueFor("invis_duration")
	local max_range = self:GetSpecialValueFor("blink_range")
	local fountainEntities = Entities:FindAllByClassname( "ent_dota_fountain")
	for _,fountainEnt in pairs( fountainEntities ) do
		if fountainEnt and not fountainEnt:IsNull() and fountainEnt:GetTeamNumber() == caster:GetTeamNumber() then
			target_point = fountainEnt:GetAbsOrigin()
			break
		end
	end
	local origin_point = caster:GetAbsOrigin()
	local direction = nil
	if target_point then
		direction = target_point - origin_point
		direction.z = 0
	end
	if not direction or direction:Length2D() < 1 then
		direction = caster:GetForwardVector()
		direction.z = 0
	end
	if direction:Length2D() < 0.001 then
		direction = Vector(1, 0, 0)
	else
		direction = direction:Normalized()
	end
	local difference_vector = direction * max_range
	local destination = origin_point + difference_vector
	caster:SetAbsOrigin(destination)
	FindClearSpaceForUnit(caster, destination, false)
	if invis_duration > 0 then
		caster:AddNewModifier(
			caster,
			self,
			"modifier_invisible",
			{duration = invis_duration}
		)
	end
	if ms_duration > 0 then
		caster:AddNewModifier(
			caster,
			self,
			"modifier_zolo_home",
			{duration = ms_duration}
		)
	end
	self:PlayEffects( origin_point, difference_vector )
end

function zolo_home:PlayEffects( origin, direction )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast_a = "particles/econ/events/spring_2021/blink_dagger_spring_2021_start_lvl2.vpcf"
	local sound_cast_a = "Hero_QueenOfPain.Blink_out"

	local particle_cast_b = "particles/econ/events/spring_2021/blink_dagger_spring_2021_end_lvl2.vpcf"
	local sound_cast_b = "Hero_QueenOfPain.Blink_in"

	local forward = direction:Length2D() > 0.001 and direction:Normalized() or Vector(1, 0, 0)

	local effect_cast_a = ParticleManager:CreateParticle( particle_cast_a, PATTACH_ABSORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast_a, 0, origin )
	ParticleManager:SetParticleControlForward( effect_cast_a, 0, forward )
	ParticleManager:SetParticleControl( effect_cast_a, 1, origin + direction )
	ParticleManager:ReleaseParticleIndex( effect_cast_a )
	EmitSoundOnLocationWithCaster( origin, sound_cast_a, caster )
	EmitSoundOnLocationWithCaster( origin, "zolo_home", caster )

	local effect_cast_b = ParticleManager:CreateParticle( particle_cast_b, PATTACH_ABSORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast_b, 0, caster:GetOrigin() )
	ParticleManager:SetParticleControlForward( effect_cast_b, 0, forward )
	ParticleManager:ReleaseParticleIndex( effect_cast_b )
	EmitSoundOnLocationWithCaster( caster:GetOrigin(), sound_cast_b, caster )
end

modifier_zolo_home = class({})

function modifier_zolo_home:IsHidden() return false end
function modifier_zolo_home:IsPurgable() return true end

function modifier_zolo_home:OnCreated()
	local ability = self:GetAbility()
	self.bonus_ms = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("bonus_ms") or 0
end

function modifier_zolo_home:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_ms = ability:GetSpecialValueFor("bonus_ms")
	end
end

function modifier_zolo_home:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_zolo_home:GetModifierMoveSpeedBonus_Percentage()
	return self.bonus_ms or 0
end
