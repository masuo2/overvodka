LinkLuaModifier( "modifier_otec", "heroes/lev/lev_otec", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_otec_start", "heroes/lev/lev_otec", LUA_MODIFIER_MOTION_NONE )
Lev_Otec = class({})

function Lev_Otec:Precache(context)
	PrecacheResource( "soundfile", "soundevents/heroes/lev_sounds.vsndevts", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_nyx_assassin/nyx_assassin_vendetta_start.vpcf", context )
end

function Lev_Otec:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	EmitGlobalSound( "lev_r_start" )
	caster:AddNewModifier( caster, self, "modifier_otec_start", { duration = self:GetSpecialValueFor("duration") } )
	self:EndCooldown()
end

modifier_otec_start = class({})

function modifier_otec_start:IsPurgable() return false end
function modifier_otec_start:RemoveOnDeath() return true end

function modifier_otec_start:CacheAbilityValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.move_speed_start = ability:GetSpecialValueFor( "move_speed_start" )
		self.bonus_intellect = ability:GetSpecialValueFor( "bonus_intellect" )
		self.duration = ability:GetSpecialValueFor( "duration" )
	end
end

function modifier_otec_start:OnCreated()
	self:CacheAbilityValues()
	if not IsServer() then return end

	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local particle = ParticleManager:CreateParticle( "particles/units/heroes/hero_nyx_assassin/nyx_assassin_vendetta_start.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControl( particle, 0, parent:GetAbsOrigin() )
	ParticleManager:ReleaseParticleIndex( particle )
	parent:GiveMana( 300 )

	self.disabled_abilities = {}
	for i = 1, 6 do
		local ability = parent:GetAbilityByIndex(i)
		if ability and not ability:IsNull() and ability:IsActivated() then
			ability:SetActivated(false)
			table.insert(self.disabled_abilities, ability)
		end
	end
end

function modifier_otec_start:OnRefresh()
	self:CacheAbilityValues()
end

function modifier_otec_start:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_MUTED] = true,
		[MODIFIER_STATE_INVISIBLE] = true,
	}
end

function modifier_otec_start:OnDestroy()
	if not IsServer() then return end

	if self.disabled_abilities then
		for _, ability in ipairs(self.disabled_abilities) do
			if ability and not ability:IsNull() then
				ability:SetActivated(true)
			end
		end
		self.disabled_abilities = nil
	end

	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		ability:UseResources( false, false, false, true )
	end
end

function modifier_otec_start:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE,
		MODIFIER_PROPERTY_INVISIBILITY_LEVEL,
		MODIFIER_EVENT_ON_ABILITY_FULLY_CAST,
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
	}
end

function modifier_otec_start:GetModifierMoveSpeed_Absolute()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.move_speed_start = ability:GetSpecialValueFor( "move_speed_start" )
	end
	return self.move_speed_start or 0
end

function modifier_otec_start:GetModifierBonusStats_Intellect()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_intellect = ability:GetSpecialValueFor( "bonus_intellect" )
	end
	return self.bonus_intellect or 0
end

function modifier_otec_start:GetModifierInvisibilityLevel()
	return 2
end

function modifier_otec_start:OnAbilityFullyCast( params )
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if params.unit ~= parent then return end

	local first_ability = parent:GetAbilityByIndex(0)
	if not first_ability or params.ability ~= first_ability then return end

	local ability = self:GetAbility()
	if ability and ability:IsNull() then
		ability = nil
	end
	local duration = (ability and ability:GetSpecialValueFor("duration")) or self.duration or 0

	parent:AddNewModifier( parent, ability, "modifier_otec", { duration = duration } )
	if not global_sounds_muted then
		EmitSoundOn( "lev_r", parent )
	end
	self:Destroy()
end

modifier_otec = class({})

function modifier_otec:IsPurgable() return false end

function modifier_otec:CacheAbilityValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.model_scale = ability:GetSpecialValueFor( "model_scale" )
		self.bonus_strength = ability:GetSpecialValueFor( "bonus_strength" )
		self.move_speed = ability:GetSpecialValueFor( "move_speed" )
		self.bonus_agility = ability:GetSpecialValueFor( "bonus_agility" )
	end
end

function modifier_otec:OnCreated()
	self:CacheAbilityValues()
end

function modifier_otec:OnRefresh()
	self:CacheAbilityValues()
end

function modifier_otec:OnDestroy()
	if not IsServer() then return end
end

function modifier_otec:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
		MODIFIER_PROPERTY_MOVESPEED_LIMIT,
		MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
	}
end

function modifier_otec:GetModifierModelScale()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.model_scale = ability:GetSpecialValueFor( "model_scale" )
	end
	return self.model_scale or 0
end

function modifier_otec:GetModifierBonusStats_Strength()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_strength = ability:GetSpecialValueFor( "bonus_strength" )
	end
	return self.bonus_strength or 0
end

function modifier_otec:GetModifierMoveSpeed_Limit()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.move_speed = ability:GetSpecialValueFor( "move_speed" )
	end
	return self.move_speed or 0
end

function modifier_otec:GetModifierBonusStats_Agility()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_agility = ability:GetSpecialValueFor( "bonus_agility" )
	end
	return self.bonus_agility or 0
end