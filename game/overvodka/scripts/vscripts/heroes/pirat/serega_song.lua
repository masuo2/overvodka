serega_song = class({})

function serega_song:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/pirat_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_siren.vsndevts", context)
	PrecacheResource("particle", "particles/status_fx/status_effect_siren_song.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_siren/naga_siren_siren_song_cast.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_siren/naga_siren_song_aura.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_siren/naga_siren_song_debuff.vpcf", context)
end


LinkLuaModifier( "modifier_serega_song", "heroes/pirat/serega_song", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_serega_song_debuff", "heroes/pirat/serega_song", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_serega_song_scepter", "heroes/pirat/serega_song", LUA_MODIFIER_MOTION_NONE )

function serega_song:OnSpellStart()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local duration = self:GetSpecialValueFor( "duration" )
	local modifier = caster:AddNewModifier(
		caster,
		self,
		"modifier_serega_song",
		{ duration = duration }
	)
	local ability = caster:FindAbilityByName( "serega_song_end" )
	if not ability then
		ability = caster:AddAbility( "serega_song_end" )
		if ability and not ability:IsNull() then
			ability:SetStolen( true )
		end
	end
	if not ability or ability:IsNull() then return end
	ability:SetLevel( 1 )
	ability.modifier = modifier
	if not self:IsHidden() then
		caster:SwapAbilities(
			self:GetAbilityName(),
			ability:GetAbilityName(),
			false,
			true
		)
	end
	ability:StartCooldown( ability:GetCooldown( 1 ) )
end

serega_song_end = class({})


function serega_song_end:IsStealable() return false end
function serega_song_end:OnSpellStart()
	if self.modifier and not self.modifier:IsNull() then
		self.modifier:End()
	else
		local caster = self:GetCaster()
		if caster and not caster:IsNull() then
			local mod = caster:FindModifierByName( "modifier_serega_song" )
			if mod and not mod:IsNull() then
				mod:End()
			else
				local main_ability = caster:FindAbilityByName( "serega_song" )
				if main_ability and not main_ability:IsNull() and main_ability:IsHidden() then
					caster:SwapAbilities( main_ability:GetAbilityName(), self:GetAbilityName(), true, false )
				else
					self:SetHidden( true )
				end
			end
		end
	end
	self.modifier = nil
end

modifier_serega_song = class({})

function modifier_serega_song:IsHidden()
	return false
end
function modifier_serega_song:IsDebuff()
	return false
end
function modifier_serega_song:IsPurgable()
	return false
end

function modifier_serega_song:OnCreated( kv )
	local ability = self:GetAbility()
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "radius" ) or 1200

	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local dur = self:GetDuration()
	local scepter_kv = (dur and dur > 0) and { duration = dur } or {}
	self.scepter = caster:AddNewModifier(
		caster,
		ability,
		"modifier_serega_song_scepter",
		scepter_kv
	)

	self:PlayEffects()
end

function modifier_serega_song:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.radius = ability:GetSpecialValueFor( "radius" )
	end
	if not IsServer() then return end
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		local dur = self:GetRemainingTime()
		local scepter_kv = (dur and dur > 0) and { duration = dur } or {}
		self.scepter = caster:AddNewModifier(
			caster,
			ability,
			"modifier_serega_song_scepter",
			scepter_kv
		)
	end
end

function modifier_serega_song:OnDestroy()
	if not IsServer() then return end
	if self.scepter and not self.scepter:IsNull() then
		self.scepter:Destroy()
		self.scepter = nil
	end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local end_ability = caster:FindAbilityByName( "serega_song_end" )
	if not end_ability or end_ability:IsNull() then return end
	end_ability.modifier = nil

	local main_ability = self:GetAbility()
	if main_ability and not main_ability:IsNull() then
		if not end_ability:IsHidden() then
			caster:SwapAbilities(
				main_ability:GetAbilityName(),
				end_ability:GetAbilityName(),
				true,
				false
			)
		end
	else
		end_ability:SetHidden( true )
	end
end

function modifier_serega_song:End()
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		local sound_cast = "serega_stop"
		local sound_stop = "Hero_NagaSiren.SongOfTheSiren.Cancel"
		StopSoundOn( sound_cast, caster )
		EmitSoundOn( sound_stop, caster )
	end
	self:Destroy()
end

function modifier_serega_song:IsAura()
	return true
end

function modifier_serega_song:GetModifierAura()
	return "modifier_serega_song_debuff"
end

function modifier_serega_song:GetAuraRadius()
	return self.radius or 0
end

function modifier_serega_song:GetAuraDuration()
	return 0.4
end

function modifier_serega_song:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_serega_song:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_serega_song:GetAuraSearchFlags()
	return DOTA_UNIT_TARGET_FLAG_INVULNERABLE
end

function modifier_serega_song:PlayEffects()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast1 = "particles/units/heroes/hero_siren/naga_siren_siren_song_cast.vpcf"
	local particle_cast2 = "particles/units/heroes/hero_siren/naga_siren_song_aura.vpcf"
	local sound_cast = "serega_stop"
	local effect_cast = ParticleManager:CreateParticle( particle_cast1, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	effect_cast = ParticleManager:CreateParticle( particle_cast2, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector(0,0,0),
		true
	)
	self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)
	if not global_sounds_muted then
		EmitSoundOn( sound_cast, caster )
	end
end


modifier_serega_song_scepter = class({})

function modifier_serega_song_scepter:IsHidden()
	return true
end
function modifier_serega_song_scepter:IsDebuff()
	return false
end
function modifier_serega_song_scepter:IsPurgable()
	return false
end
function modifier_serega_song_scepter:GetAttributes()
	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE 
end

function modifier_serega_song_scepter:CacheValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.regen = ability:GetSpecialValueFor( "regen_rate" )
		self.regen_self = ability:GetSpecialValueFor( "regen_rate_self" )
	else
		self.radius = self.radius or 1200
		self.regen = self.regen or 0
		self.regen_self = self.regen_self or 0
	end
end

function modifier_serega_song_scepter:OnCreated( kv )
	self:CacheValues()
	if not IsServer() then return end
end

function modifier_serega_song_scepter:OnRefresh( kv )
	self:CacheValues()
	if not IsServer() then return end	
end

function modifier_serega_song_scepter:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE,
	}
	return funcs
end

function modifier_serega_song_scepter:GetModifierHealthRegenPercentage()
	if self:GetParent()==self:GetCaster() then
		return self.regen_self or 0
	end
	return self.regen or 0
end

function modifier_serega_song_scepter:IsAura()
	return self:GetParent()==self:GetCaster()
end

function modifier_serega_song_scepter:GetModifierAura()
	return "modifier_serega_song_scepter"
end

function modifier_serega_song_scepter:GetAuraRadius()
	return self.radius or 0
end

function modifier_serega_song_scepter:GetAuraDuration()
	return 0.4
end

function modifier_serega_song_scepter:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_serega_song_scepter:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_serega_song_scepter:GetAuraSearchFlags()
	return DOTA_UNIT_TARGET_FLAG_INVULNERABLE
end

function modifier_serega_song_scepter:GetAuraEntityReject( hEntity )
	return false
end


modifier_serega_song_debuff = class({})

function modifier_serega_song_debuff:IsHidden()
	return false
end
function modifier_serega_song_debuff:IsDebuff()
	return true
end
function modifier_serega_song_debuff:IsStunDebuff()
	return false
end
function modifier_serega_song_debuff:IsPurgable()
	return false
end
function modifier_serega_song_debuff:GetAttributes()
	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE 
end

function modifier_serega_song_debuff:OnCreated( kv )
	local ability = self:GetAbility()
	self.rate = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "animation_rate" ) or 0.55
	if not IsServer() then return end
end

function modifier_serega_song_debuff:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.rate = ability:GetSpecialValueFor( "animation_rate" )
	end
end

function modifier_serega_song_debuff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION_RATE,
	}
end

function modifier_serega_song_debuff:GetOverrideAnimation()
	return ACT_DOTA_DISABLED
end

function modifier_serega_song_debuff:GetOverrideAnimationRate()
	return self.rate or 0.55
end

function modifier_serega_song_debuff:CheckState()
	return {
		[MODIFIER_STATE_NIGHTMARED] = true,
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_INVULNERABLE] = true,
	}
end

function modifier_serega_song_debuff:GetEffectName()
	return "particles/units/heroes/hero_siren/naga_siren_song_debuff.vpcf"
end

function modifier_serega_song_debuff:GetEffectAttachType()
	return PATTACH_OVERHEAD_FOLLOW
end

function modifier_serega_song_debuff:GetStatusEffectName()
	return "particles/status_fx/status_effect_siren_song.vpcf"
end

function modifier_serega_song_debuff:StatusEffectPriority()
	return MODIFIER_PRIORITY_NORMAL
end