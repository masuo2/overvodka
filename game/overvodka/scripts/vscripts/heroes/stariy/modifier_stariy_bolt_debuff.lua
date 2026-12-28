modifier_stariy_bolt_debuff = class({})

function modifier_stariy_bolt_debuff:IsHidden()
	return false
end

function modifier_stariy_bolt_debuff:IsDebuff()
	return true
end

function modifier_stariy_bolt_debuff:IsPurgable()
	return false
end

function modifier_stariy_bolt_debuff:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.ms = ability:GetSpecialValueFor( "ms" )
	end
end

function modifier_stariy_bolt_debuff:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.ms = ability:GetSpecialValueFor( "ms" )
	end
end

function modifier_stariy_bolt_debuff:OnDestroy( kv )

end

function modifier_stariy_bolt_debuff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}

	return funcs
end


function modifier_stariy_bolt_debuff:GetModifierMoveSpeedBonus_Percentage( params )
	return self.ms or 0
end
