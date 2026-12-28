arsen_konchai = class({})

function arsen_konchai:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/arsen_sounds.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_bristleback.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/arsen/arsen_konchai_projectile.vpcf", context)
    PrecacheResource("particle", "particles/heroes/arsen/arsen_konchai_debuff.vpcf", context)
end
LinkLuaModifier( "modifier_arsen_konchai", "heroes/arsen/modifier_arsen_konchai", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_konchai_buff", "heroes/arsen/modifier_arsen_konchai_buff", LUA_MODIFIER_MOTION_NONE )

function arsen_konchai:GetBehavior()
	local behavior = DOTA_ABILITY_BEHAVIOR_NO_TARGET + DOTA_ABILITY_BEHAVIOR_IGNORE_BACKSWING
	return behavior
end


function arsen_konchai:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local projectile_name = "particles/heroes/arsen/arsen_konchai_projectile.vpcf"
	local projectile_speed = self:GetSpecialValueFor("goo_speed")

	local info = {
		Target = nil,
		Source = caster,
		Ability = self,
		EffectName = projectile_name,
		iMoveSpeed = projectile_speed,
	}
	local radius = self:GetSpecialValueFor("radius_scepter")
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetOrigin(),
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NO_INVIS + DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
		0,
		false
	)

	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			info.Target = enemy
			ProjectileManager:CreateTrackingProjectile(info)
		end
	end

	self:PlayEffects1()
end

function arsen_konchai:OnProjectileHit( hTarget, vLocation )
	if not IsServer() then return end
	if not hTarget or hTarget:IsNull() or not hTarget:IsAlive() or hTarget:IsInvulnerable() or hTarget:IsOutOfGame() then
		return
	end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local stack_duration = self:GetSpecialValueFor("goo_duration")
	local debuff_duration = stack_duration * math.max(0, 1 - hTarget:GetStatusResistance())
	if debuff_duration > 0 then
		hTarget:AddNewModifier(
			caster,
			self,
			"modifier_arsen_konchai",
			{ duration = debuff_duration }
		)
	end
	if caster:HasScepter() and not hTarget:IsNull() and hTarget:IsAlive() then
		caster:PerformAttack(hTarget, true, true, true, true, true, false, true)
	end
	if not hTarget:IsNull() then
		self:PlayEffects2( hTarget )
	end
end

function arsen_konchai:PlayEffects1()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local sound_cast = "konchai"

	EmitSoundOn( sound_cast, caster )
end

function arsen_konchai:PlayEffects2( target )
	if not target or target:IsNull() then return end
	local sound_cast = "Hero_Bristleback.ViscousGoo.Target"

	EmitSoundOn( sound_cast, target )
end
