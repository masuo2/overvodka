modifier_mellstroy_business_new = class({})

function modifier_mellstroy_business_new:IsHidden()
	return false
end
function modifier_mellstroy_business_new:IsDebuff()
	return true
end
function modifier_mellstroy_business_new:IsStunDebuff()
	return false
end
function modifier_mellstroy_business_new:IsPurgable()
	return true
end

function modifier_mellstroy_business_new:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "bonus_movespeed" )
		self.as = ability:GetSpecialValueFor( "bonus_attackspeed" )
	else
		self.slow = 0
		self.as = 0
	end
end

function modifier_mellstroy_business_new:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "bonus_movespeed" )
		self.as = ability:GetSpecialValueFor( "bonus_attackspeed" )
	end
end

function modifier_mellstroy_business_new:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}

	return funcs
end
function modifier_mellstroy_business_new:GetModifierMoveSpeedBonus_Percentage()
	return self.slow or 0
end

function modifier_mellstroy_business_new:GetModifierAttackSpeedBonus_Constant()
	return self.as or 0
end

function modifier_mellstroy_business_new:GetEffectName()
	return "particles/units/heroes/hero_bounty_hunter/bounty_hunter_jinda_slow.vpcf"
end

function modifier_mellstroy_business_new:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end
