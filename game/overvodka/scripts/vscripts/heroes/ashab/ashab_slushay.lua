ashab_slushay = class({})

function ashab_slushay:Precache(context)
	PrecacheResource("particle", "particles/heroes/ashab/ashab_slushay_cast.vpcf", context)
	PrecacheResource("soundfile", "soundevents/heroes/ashab_sounds.vsndevts", context)
end


LinkLuaModifier( "modifier_ashab_slushay_buff", "heroes/ashab/ashab_slushay", LUA_MODIFIER_MOTION_NONE )

function ashab_slushay:OnAbilityUpgrade( hAbility )
	if not IsServer() then return end
	if self.BaseClass and self.BaseClass.OnAbilityUpgrade then
		self.BaseClass.OnAbilityUpgrade( self, hAbility )
	end
	self:EnableAbilityChargesOnTalentUpgrade( hAbility, "special_bonus_unique_ashab_7" )
end

function ashab_slushay:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local reduction_radius = self:GetSpecialValueFor("radius")
	local reduction_duration = self:GetSpecialValueFor("reduction_duration")
	local bonus_damage = self:GetSpecialValueFor("attack_damage")
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetAbsOrigin(),
		nil,
		reduction_radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		0,
		false
	)
	local mod = caster:AddNewModifier(
		caster,
		self,
		"modifier_ashab_slushay_buff",
		{
			bonus = bonus_damage,
		}
	)
	for _,enemy in pairs(enemies) do
		if caster:IsNull() or not caster:IsAlive() then
			break
		end
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			enemy:AddNewModifier(
				caster,
				self,
				"modifier_generic_disarmed_lua",
				{ duration = reduction_duration }
			)
			if not enemy:IsNull() and enemy:IsAlive() and not caster:IsNull() and caster:IsAlive() then
				caster:PerformAttack( enemy, true, true, true, true, false, false, true )
			end
		end
	end
	if mod and not mod:IsNull() then
		mod:Destroy()
	end

	self:PlayEffects()
end

function ashab_slushay:PlayEffects()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/ashab/ashab_slushay_cast.vpcf"
	local sound_cast = "slushay"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, caster:GetAbsOrigin() )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, caster )
end

modifier_ashab_slushay_buff = class({})

function modifier_ashab_slushay_buff:IsHidden()
	return true
end

function modifier_ashab_slushay_buff:IsDebuff()
	return false
end

function modifier_ashab_slushay_buff:IsPurgable()
	return false
end

function modifier_ashab_slushay_buff:OnCreated( kv )
	if not IsServer() then return end
	self.bonus = (kv and kv.bonus) or 0
end

function modifier_ashab_slushay_buff:OnRefresh( kv )
	if not IsServer() then return end
	self.bonus = (kv and kv.bonus) or self.bonus or 0
end

function modifier_ashab_slushay_buff:OnRemoved()
end

function modifier_ashab_slushay_buff:OnDestroy()
end

function modifier_ashab_slushay_buff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_PROPERTY_SUPPRESS_CLEAVE,
	}

	return funcs
end

function modifier_ashab_slushay_buff:GetModifierPreAttack_BonusDamage()
	return self.bonus or 0
end

function modifier_ashab_slushay_buff:GetSuppressCleave()
	return 1
end