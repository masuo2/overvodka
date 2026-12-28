LinkLuaModifier( "modifier_chillguy_r", "heroes/chillguy/chillguy_r", LUA_MODIFIER_MOTION_NONE )

chillguy_r = class({})

function chillguy_r:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/chillguy_sounds.vsndevts", context)
end

function chillguy_r:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if not global_sounds_muted then
		EmitSoundOn( "chillguy_r", caster )
	end
	caster:AddNewModifier( caster, self, "modifier_chillguy_r", { duration = self:GetSpecialValueFor( "duration" ) } )
end

modifier_chillguy_r = class({})

function modifier_chillguy_r:IsPurgable() return false end

function modifier_chillguy_r:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_hpregen = ability:GetSpecialValueFor( "bonus_hpregen" )
		self.model_scale = ability:GetSpecialValueFor( "model_scale" )
		self.bonus_ms = ability:GetSpecialValueFor( "bonus_ms" )
		self.spell_amp = ability:GetSpecialValueFor( "spell_amp" )
	else
		self.bonus_hpregen = self.bonus_hpregen or 0
		self.model_scale = self.model_scale or 0
		self.bonus_ms = self.bonus_ms or 0
		self.spell_amp = self.spell_amp or 0
	end
end

function modifier_chillguy_r:OnRefresh()
	self:OnCreated()
end

function modifier_chillguy_r:OnDestroy()
	if not IsServer() then return end
end

function modifier_chillguy_r:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
	}
end

function modifier_chillguy_r:GetModifierModelScale()
	return self.model_scale or 0
end

function modifier_chillguy_r:GetModifierConstantHealthRegen()
	return self.bonus_hpregen or 0
end

function modifier_chillguy_r:GetModifierMoveSpeedBonus_Constant()
	return self.bonus_ms or 0
end

function modifier_chillguy_r:GetModifierSpellAmplify_Percentage()
	return self.spell_amp or 0
end