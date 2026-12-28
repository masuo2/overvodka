litvin_zhishi_dota = class({})
LinkLuaModifier( "modifier_dark_seer_vacuum_lit", "heroes/litvin/modifier_dark_seer_vacuum_lit", LUA_MODIFIER_MOTION_HORIZONTAL )
LinkLuaModifier( "modifier_litvin_enrage", "heroes/litvin/modifier_litvin_enrage", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_litvin_litenergy", "heroes/litvin/modifier_litvin_litenergy", LUA_MODIFIER_MOTION_NONE )

function litvin_zhishi_dota:Precache( context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_dark_seer.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/heroes/litvin_sounds.vsndevts", context )
	PrecacheResource( "particle", "particles/heroes/litvin/shared/litvin_zhishi_vacuum.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_queenofpain.vsndevts", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_queenofpain/queen_blink_start.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_queenofpain/queen_blink_end.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_phoenix/phoenix_supernova_reborn.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_ursa/ursa_enrage_buff.vpcf", context )
end

function litvin_zhishi_dota:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function litvin_zhishi_dota:OnAbilityPhaseStart()
	if not IsServer() then return true end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return false end
	local point = self:GetCursorPosition()
	EmitSoundOnLocationWithCaster( point, "zhishi_start", caster )

	return true
end

function litvin_zhishi_dota:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	local origin = caster:GetOrigin()
	local radius = self:GetSpecialValueFor( "radius" )
	local tree = self:GetSpecialValueFor( "radius_tree" )
	local duration = self:GetSpecialValueFor( "duration" )
	local buff_dur = self:GetSpecialValueFor( "buff_dur" )
	local direction = (point - origin)
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		point,
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE,
		0,
		false
	)
	for _,enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			enemy:AddNewModifier(
				caster,
				self,
				"modifier_dark_seer_vacuum_lit",
				{
					duration = duration,
					x = point.x,
					y = point.y,
				}
			)
		end
	end
	GridNav:DestroyTreesAroundPoint( point, tree, false )
	FindClearSpaceForUnit( caster, point, true )
	if caster:IsNull() then return end
	caster:AddNewModifier(
		caster,
		self,
		"modifier_litvin_enrage",
		{ duration = buff_dur }
	)
	if caster:HasShard() then
		caster:AddNewModifier( caster, self, "modifier_litvin_litenergy", { duration = buff_dur } )
	end
	self:PlayEffects( origin, direction, point, radius )
end

function litvin_zhishi_dota:PlayEffects( origin, direction, point, radius )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local forward = Vector( direction.x, direction.y, 0 )
	if forward:Length2D() < 0.01 then
		forward = caster:GetForwardVector()
	else
		forward = forward:Normalized()
	end
	local particle_cast_a = "particles/units/heroes/hero_queenofpain/queen_blink_start.vpcf"
	local particle_cast_b = "particles/units/heroes/hero_phoenix/phoenix_supernova_reborn.vpcf"
	local effect_cast_a = ParticleManager:CreateParticle( particle_cast_a, PATTACH_ABSORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast_a, 0, origin )
	ParticleManager:SetParticleControlForward( effect_cast_a, 0, forward )
	ParticleManager:SetParticleControl( effect_cast_a, 1, point )
	ParticleManager:ReleaseParticleIndex( effect_cast_a )
	local effect_cast_b = ParticleManager:CreateParticle( particle_cast_b, PATTACH_ABSORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast_b, 0, caster:GetOrigin() )
	ParticleManager:SetParticleControlForward( effect_cast_b, 0, forward )
	ParticleManager:ReleaseParticleIndex( effect_cast_b )
	local particle_cast = "particles/heroes/litvin/shared/litvin_zhishi_vacuum.vpcf"
	local sound_cast = "zhishi"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, point )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( radius, radius, radius ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	if not global_sounds_muted then
		EmitSoundOnLocationWithCaster( point, sound_cast, caster )
	end
end
