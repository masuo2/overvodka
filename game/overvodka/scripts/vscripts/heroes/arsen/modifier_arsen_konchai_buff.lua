modifier_arsen_konchai_buff = class({})

function modifier_arsen_konchai_buff:IsHidden() return false end
function modifier_arsen_konchai_buff:IsDebuff() return false end
function modifier_arsen_konchai_buff:IsStunDebuff() return false end
function modifier_arsen_konchai_buff:IsPurgable() return true end

function modifier_arsen_konchai_buff:OnCreated( kv )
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

function modifier_arsen_konchai_buff:OnRefresh( kv )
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

function modifier_arsen_konchai_buff:OnDestroy( kv )
end

function modifier_arsen_konchai_buff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
	}

	return funcs
end
function modifier_arsen_konchai_buff:GetModifierPhysicalArmorBonus()
	return (self.armor_stack or 0) * self:GetStackCount()
end
