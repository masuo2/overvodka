modifier_litvin_litenergy = class({})
--------------------------------------------------------------------------------
function modifier_litvin_litenergy:IsPurgable()
	return false
end

function modifier_litvin_litenergy:UpdateValues()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		self.base_hp = self.base_hp or 0
		self.base_mana = self.base_mana or 0
		self.base_miss = self.base_miss or 0
		self.ms = self.ms or 0
		return
	end
	self.base_hp = ability:GetSpecialValueFor( "base_hp" )
	self.base_mana = ability:GetSpecialValueFor( "base_mana" )
	self.base_miss = ability:GetSpecialValueFor( "base_miss" )
	self.ms = ability:GetSpecialValueFor( "ms" )
end

function modifier_litvin_litenergy:OnCreated( kv )
	self:UpdateValues()
end

function modifier_litvin_litenergy:OnRefresh( kv )
	self:UpdateValues()
end

function modifier_litvin_litenergy:GetTexture()
	return "litenergy"
end

--------------------------------------------------------------------------------

function modifier_litvin_litenergy:DeclareFunctions()
	local funcs = 
	{
		MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
		MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
		MODIFIER_PROPERTY_EVASION_CONSTANT,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
	return funcs
end

function modifier_litvin_litenergy:GetModifierConstantHealthRegen()
	return self.base_hp or 0
end

function modifier_litvin_litenergy:GetModifierConstantManaRegen()
	return self.base_mana or 0
end

function modifier_litvin_litenergy:GetModifierEvasion_Constant()
	return self.base_miss or 0
end

function modifier_litvin_litenergy:GetModifierMoveSpeedBonus_Percentage()
	return self.ms or 0
end
--------------------------------------------------------------------------------
