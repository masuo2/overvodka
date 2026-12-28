modifier_golovach_r_debuff = class({})

function modifier_golovach_r_debuff:IsHidden()
	return false
end
function modifier_golovach_r_debuff:IsDebuff()
	return true
end
function modifier_golovach_r_debuff:IsPurgable()
	return true
end

function modifier_golovach_r_debuff:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.as_slow = -ability:GetSpecialValueFor( "pulse_attack_slow_pct" )
		self.ms_slow = -ability:GetSpecialValueFor( "pulse_move_slow_pct" )
	else
		self.as_slow = tonumber(kv and kv.as_slow) or self.as_slow or 0
		self.ms_slow = tonumber(kv and kv.ms_slow) or self.ms_slow or 0
	end
	if not IsServer() then return end
end

function modifier_golovach_r_debuff:OnRefresh( kv )
	self:OnCreated( kv )
end

function modifier_golovach_r_debuff:OnRemoved()
end

function modifier_golovach_r_debuff:OnDestroy()
end

function modifier_golovach_r_debuff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
	return funcs
end

function modifier_golovach_r_debuff:GetModifierAttackSpeedBonus_Constant()
	return self.as_slow or 0
end

function modifier_golovach_r_debuff:GetModifierMoveSpeedBonus_Percentage()
	return self.ms_slow or 0
end

function modifier_golovach_r_debuff:GetEffectName()
	return "particles/units/heroes/hero_marci/marci_unleash_pulse_debuff.vpcf"
end

function modifier_golovach_r_debuff:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_golovach_r_debuff:GetStatusEffectName()
	return "particles/status_fx/status_effect_snapfire_slow.vpcf"
end

function modifier_golovach_r_debuff:StatusEffectPriority()
	return MODIFIER_PRIORITY_NORMAL
end