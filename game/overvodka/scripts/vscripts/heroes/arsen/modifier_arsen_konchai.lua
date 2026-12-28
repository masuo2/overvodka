modifier_arsen_konchai = class({})

function modifier_arsen_konchai:IsHidden() return false end
function modifier_arsen_konchai:IsDebuff() return true end
function modifier_arsen_konchai:IsStunDebuff() return false end
function modifier_arsen_konchai:IsPurgable() return true end

function modifier_arsen_konchai:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.armor_stack = ability:GetSpecialValueFor( "armor_per_stack" )
		self.slow_base = ability:GetSpecialValueFor( "base_move_slow" )
		self.slow_stack = ability:GetSpecialValueFor( "move_slow_per_stack" )
		self.max_stack = ability:GetSpecialValueFor( "stack_limit" )
	else
		self.armor_stack = 0
		self.slow_base = 0
		self.slow_stack = 0
		self.max_stack = 1
	end

	if IsServer() then
		self:SetStackCount(1)
	end
end

function modifier_arsen_konchai:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.armor_stack = ability:GetSpecialValueFor( "armor_per_stack" )
		self.slow_base = ability:GetSpecialValueFor( "base_move_slow" )
		self.slow_stack = ability:GetSpecialValueFor( "move_slow_per_stack" )
		self.max_stack = ability:GetSpecialValueFor( "stack_limit" )
	end
	local max_stack = self.max_stack or 1

	if IsServer() then
		if self:GetStackCount() < max_stack then
			self:IncrementStackCount()
		end
	end
end

function modifier_arsen_konchai:OnDestroy( kv )

end

function modifier_arsen_konchai:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}

	return funcs
end
function modifier_arsen_konchai:GetModifierPhysicalArmorBonus()
	return -(self.armor_stack or 0) * self:GetStackCount()
end
function modifier_arsen_konchai:GetModifierMoveSpeedBonus_Percentage()
	return -((self.slow_base or 0) + (self.slow_stack or 0) * self:GetStackCount())
end

function modifier_arsen_konchai:GetEffectName()
	return "particles/heroes/arsen/arsen_konchai_debuff.vpcf"
end

function modifier_arsen_konchai:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end