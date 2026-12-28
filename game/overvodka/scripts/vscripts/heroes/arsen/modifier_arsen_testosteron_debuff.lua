modifier_arsen_testosteron_debuff = class({})

function modifier_arsen_testosteron_debuff:IsHidden() return false end
function modifier_arsen_testosteron_debuff:IsDebuff() return true end
function modifier_arsen_testosteron_debuff:IsStunDebuff() return false end
function modifier_arsen_testosteron_debuff:IsPurgable() return false end

function modifier_arsen_testosteron_debuff:OnCreated( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() or not caster:IsAlive() then
		self:Destroy()
		return
	end
	parent:SetForceAttackTarget( caster )
	parent:MoveToTargetToAttack( caster )
	self:StartIntervalThink( 0.1 )
end

function modifier_arsen_testosteron_debuff:OnRefresh( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() or not caster:IsAlive() then
		self:Destroy()
		return
	end
	parent:SetForceAttackTarget( caster )
	parent:MoveToTargetToAttack( caster )
end

function modifier_arsen_testosteron_debuff:OnIntervalThink()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not caster:IsAlive() then
		self:Destroy()
	end
end

function modifier_arsen_testosteron_debuff:OnRemoved()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:SetForceAttackTarget( nil )
	end
end

function modifier_arsen_testosteron_debuff:OnDestroy()
end

function modifier_arsen_testosteron_debuff:CheckState()
	local state = {
		[MODIFIER_STATE_COMMAND_RESTRICTED] = true,
	}
	return state
end

function modifier_arsen_testosteron_debuff:GetStatusEffectName()
	return "particles/status_fx/status_effect_beserkers_call.vpcf"
end

function modifier_arsen_testosteron_debuff:GetEffectName()
	return "particles/generic_gameplay/outpost_reward.vpcf"
end

function modifier_arsen_testosteron_debuff:GetEffectAttachType()
	return PATTACH_OVERHEAD_FOLLOW
end