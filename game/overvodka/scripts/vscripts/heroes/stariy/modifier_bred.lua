modifier_bred = class({})

function modifier_bred:IsHidden() return false end
function modifier_bred:IsDebuff() return false end
function modifier_bred:IsPurgable() return true end

function modifier_bred:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.resist = ability:GetSpecialValueFor( "resist" )
		self.as_slow = ability:GetSpecialValueFor( "as_slow" )
		self.ms = ability:GetSpecialValueFor( "bonus_ms" )
		self.regen = ability:GetSpecialValueFor( "regen" )
		self.spell_amp = ability:GetSpecialValueFor( "spell_amp" )
	end
	if IsServer() then
		self:PlayEffectsNew( self:GetParent() )
	end
end

function modifier_bred:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.resist = ability:GetSpecialValueFor( "resist" )
		self.as_slow = ability:GetSpecialValueFor( "as_slow" )
		self.ms = ability:GetSpecialValueFor( "bonus_ms" )
		self.regen = ability:GetSpecialValueFor( "regen" )
		self.spell_amp = ability:GetSpecialValueFor( "spell_amp" )
	end
	if IsServer() then
		self:PlayEffectsNew( self:GetParent() )
	end
end

function modifier_bred:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE,
		MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_PERCENTAGE,
	}
end
function modifier_bred:GetEffectName()
	return "particles/items2_fx/vindicators_axe_armor.vpcf"
end
function modifier_bred:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end
function modifier_bred:GetModifierHealthRegenPercentage()
	return self.regen or 0
end
function modifier_bred:GetModifierSpellAmplify_Percentage()
	return self.spell_amp or 0
end
function modifier_bred:GetModifierMoveSpeedBonus_Percentage()
	return self.ms or 0
end
function modifier_bred:GetModifierIncomingDamage_Percentage()
	return self.resist or 0
end
function modifier_bred:GetModifierAttackSpeedPercentage()
	return self.as_slow or -30
end

function modifier_bred:PlayEffectsNew( target )
	if not target or target:IsNull() then return end
	local effect_cast_new = ParticleManager:CreateParticle( "particles/events/muerta_ofrenda/muerta_death_reckoning_flames_green.vpcf", PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:ReleaseParticleIndex( effect_cast_new )
end