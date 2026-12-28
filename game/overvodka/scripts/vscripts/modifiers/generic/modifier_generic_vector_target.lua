modifier_generic_vector_target = class({})

function modifier_generic_vector_target:IsHidden()
	return true
end

function modifier_generic_vector_target:IsPurgable()
	return false
end

function modifier_generic_vector_target:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_generic_vector_target:OnOrder( params )
	if not IsServer() then return end
	if not params or params.unit~=self:GetParent() then return end

	if params.order_type==DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION then
		local ability = self:GetAbility()
		if ability and not ability:IsNull() then
			ability.vector_position = params.new_pos
		end
	end
end