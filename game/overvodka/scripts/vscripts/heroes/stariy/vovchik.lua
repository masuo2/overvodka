vovchik = class({})

function vovchik:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/stariy_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_bane.vsndevts", context)
	PrecacheResource("particle", "particles/units/heroes/hero_bane/bane_sap.vpcf", context)
	PrecacheResource("particle", "particles/econ/items/wraith_king/wraith_king_arcana/wk_arc_reincarn_bone_explosion_style2.vpcf", context)
end

function vovchik:CastFilterResultTarget( hTarget )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not hTarget or hTarget:IsNull() then
		return UF_FAIL_CUSTOM
	end
	local immune = 0

	local nResult = UnitFilter(
		hTarget,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		immune,
		caster:GetTeamNumber()
	)
	if nResult ~= UF_SUCCESS then
		return nResult
	end

	return UF_SUCCESS
end

function vovchik:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not caster or caster:IsNull() or not target or target:IsNull() or not target:IsAlive() then return end
	if target:TriggerSpellAbsorb( self ) then
		return
	end
	local pct = self:GetSpecialValueFor("dmg") * 0.01
	local damage = target:GetHealth() * pct
	local heal = damage
	caster:HealWithParams( heal, self, false, false, caster, false )
	local damageTable = {
		victim = target,
		attacker = caster,
		damage = damage,
		damage_type = DAMAGE_TYPE_PURE,
		ability = self,
	}
	self:PlayEffects( target )
	ApplyDamage( damageTable )
end

function vovchik:PlayEffects( target )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_bane/bane_sap.vpcf"
	local particle_cast_new = "particles/econ/items/wraith_king/wraith_king_arcana/wk_arc_reincarn_bone_explosion_style2.vpcf"
	local sound_cast = "vovchik"
	local sound_target = "Hero_Bane.BrainSap.Target"
	local effect_cast_new = ParticleManager:CreateParticle( particle_cast_new, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:ReleaseParticleIndex( effect_cast_new )
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		caster:GetOrigin(),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		target,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		target:GetOrigin(),
		true
	)
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, caster )
	EmitSoundOn( sound_target, target )
end