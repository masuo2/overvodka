modifier_arsen_testosteron = class({})

function modifier_arsen_testosteron:IsHidden() return false end
function modifier_arsen_testosteron:IsDebuff() return false end
function modifier_arsen_testosteron:IsPurgable() return true end

function modifier_arsen_testosteron:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.armor = ability:GetSpecialValueFor( "bonus_armor" )
		self.str = ability:GetSpecialValueFor( "bonus_str" )
	else
		self.armor = 0
		self.str = 0
	end
end

function modifier_arsen_testosteron:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.armor = ability:GetSpecialValueFor( "bonus_armor" )
		self.str = ability:GetSpecialValueFor( "bonus_str" )
	end
end

function modifier_arsen_testosteron:OnRemoved()
end

function modifier_arsen_testosteron:OnDestroy()
end

function modifier_arsen_testosteron:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
	}

	return funcs
end

function modifier_arsen_testosteron:GetModifierPhysicalArmorBonus()
	return self.armor or 0
end

function modifier_arsen_testosteron:GetModifierModelScale()
	return 40
end

function modifier_arsen_testosteron:GetModifierBonusStats_Strength()
	return self.str or 0
end

function modifier_arsen_testosteron:GetEffectName()
	return "particles/econ/items/ogre_magi/ogre_ti8_immortal_weapon/ogre_ti8_immortal_bloodlust_buff.vpcf"
end

function modifier_arsen_testosteron:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end


