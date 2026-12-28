modifier_golovach_r_recovery = class({})

function modifier_golovach_r_recovery:IsHidden()
	return false
end

function modifier_golovach_r_recovery:IsDebuff()
	return true
end

function modifier_golovach_r_recovery:IsPurgable()
	return false
end

function modifier_golovach_r_recovery:OnCreated( kv )
	self.parent = self:GetParent()
	local ability = self:GetAbility()
	self.rate = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "recovery_fixed_attack_rate" ) or 2.0

	if not IsServer() then return end
	self.success = kv and kv.success == 1
end

function modifier_golovach_r_recovery:OnRefresh( kv )
	self:OnCreated( kv )
end

function modifier_golovach_r_recovery:OnRemoved()
end

function modifier_golovach_r_recovery:OnDestroy()
	if not IsServer() then return end
	local parent = self.parent or self:GetParent()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	local main = parent:FindModifierByNameAndCaster( "modifier_golovach_r", parent )
	if not main or main:IsNull() then return end
	if self.forced then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end
	parent:AddNewModifier(
		parent,
		ability,
		"modifier_golovach_r_fury",
		{}
	)
end

function modifier_golovach_r_recovery:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_FIXED_ATTACK_RATE,
	}

	return funcs
end

function modifier_golovach_r_recovery:GetModifierFixedAttackRate( params )
	return self.rate or 2.0
end

function modifier_golovach_r_recovery:ForceDestroy()
	self.forced = true
	self:Destroy()
end
