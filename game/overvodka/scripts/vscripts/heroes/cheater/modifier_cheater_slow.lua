modifier_cheater_slow = class({})

--------------------------------------------------------------------------------
function modifier_cheater_slow:IsHidden()
	return false
end

function modifier_cheater_slow:IsDebuff()
	return true
end

function modifier_cheater_slow:IsStunDebuff()
	return false
end

function modifier_cheater_slow:IsPurgable()
	return false
end

--------------------------------------------------------------------------------
function modifier_cheater_slow:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "slow" )
	else
		self.slow = self.slow or 0
	end
end

function modifier_cheater_slow:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "slow" )
	end
end

function modifier_cheater_slow:OnRemoved()
end

function modifier_cheater_slow:OnDestroy()
end

--------------------------------------------------------------------------------
function modifier_cheater_slow:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE
	}

	return funcs
end

function modifier_cheater_slow:GetModifierMoveSpeedBonus_Percentage()
	return -(self.slow or 0)
end