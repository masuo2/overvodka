shkolnik_innate = class({})

function shkolnik_innate:Precache(context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_enchantress.vsndevts", context)
	PrecacheResource("particle", "particles/units/heroes/hero_enchantress/enchantress_untouchable.vpcf", context)
end


LinkLuaModifier( "modifier_shkolnik_innate", "heroes/shkolnik/shkolnik_innate", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_shkolnik_innate_debuff", "heroes/shkolnik/shkolnik_innate", LUA_MODIFIER_MOTION_NONE )

function shkolnik_innate:GetIntrinsicModifierName()
	return "modifier_shkolnik_innate"
end

modifier_shkolnik_innate = class({})

function modifier_shkolnik_innate:IsHidden()
	return true
end

function modifier_shkolnik_innate:IsPurgable()
	return false
end

function modifier_shkolnik_innate:OnCreated( kv )
end

function modifier_shkolnik_innate:OnRefresh( kv )
end

function modifier_shkolnik_innate:OnDestroy( kv )
end

function modifier_shkolnik_innate:DeclareFunctions()
	local funcs = {
		MODIFIER_EVENT_ON_ATTACK_START,
	}

	return funcs
end

function modifier_shkolnik_innate:OnAttackStart( params )
	if not IsServer() then return end
	if not params then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if params.target ~= parent then return end
	local attacker = params.attacker
	if not attacker or attacker:IsNull() then return end
	if attacker:IsMagicImmune() then return end
	if attacker:IsDebuffImmune() then return end
	if attacker:IsBuilding() then return end
	if parent:PassivesDisabled() then return end
	attacker:AddNewModifier(
		parent, 
		ability,
		"modifier_shkolnik_innate_debuff",
		{}
	)
end

modifier_shkolnik_innate_debuff = class({})

function modifier_shkolnik_innate_debuff:IsHidden()
	return false
end
function modifier_shkolnik_innate_debuff:IsDebuff()
	return true
end
function modifier_shkolnik_innate_debuff:IsStunDebuff()
	return false
end
function modifier_shkolnik_innate_debuff:IsPurgable()
	return true
end

function modifier_shkolnik_innate_debuff:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "slow_attack_speed" )
		self.duration = ability:GetSpecialValueFor( "slow_duration" )
	else
		self.slow = 0
		self.duration = 0
	end
end

function modifier_shkolnik_innate_debuff:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "slow_attack_speed" )
		self.duration = ability:GetSpecialValueFor( "slow_duration" )
	end
	self.attackOther = false
end

function modifier_shkolnik_innate_debuff:OnDestroy( kv )
end

function modifier_shkolnik_innate_debuff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PRE_ATTACK,
		MODIFIER_EVENT_ON_ATTACK,
		MODIFIER_EVENT_ON_ATTACK_FINISHED,
		MODIFIER_EVENT_ON_ATTACK_CANCELLED,

		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}

	return funcs
end

function modifier_shkolnik_innate_debuff:GetModifierPreAttack( params )
	if not IsServer() then return end
	if not params then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then
		self.attackOther = true
		return
	end
	if params.target == caster then
		self.record = params.record
		self.attackOther = false
	else
		self.attackOther = true
	end
end

function modifier_shkolnik_innate_debuff:OnAttack( params )
	if not IsServer() then return end
	if not params then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or params.attacker ~= parent then return end
	if not self.record or params.record ~= self.record then return end
	if self.duration and self.duration > 0 then
		self:SetDuration(self.duration, true)
		self.HasAttacked = true
	else
		self:Destroy()
	end
end

function modifier_shkolnik_innate_debuff:OnAttackFinished( params )
	if not IsServer() then return end
	if not params then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or params.attacker ~= parent then return end
	if not self.HasAttacked then
		self:Destroy()
		return
	end
	if self.attackOther then
		self:Destroy()
	end
end

function modifier_shkolnik_innate_debuff:OnAttackCancelled( params )
	if not IsServer() then return end
	if not params then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or params.attacker ~= parent then return end
	if not self.HasAttacked then
		self:Destroy()
	end
end

function modifier_shkolnik_innate_debuff:GetModifierAttackSpeedBonus_Constant()
	if IsServer() then
		local parent = self:GetParent()
		local caster = self:GetCaster()
		if parent and not parent:IsNull() and caster and not caster:IsNull() and parent:GetAggroTarget() == caster then
			return self.slow or 0
		else
			return 0
		end
	end

	return self.slow or 0
end

function modifier_shkolnik_innate_debuff:GetEffectName()
	return "particles/units/heroes/hero_enchantress/enchantress_untouchable.vpcf"
end

function modifier_shkolnik_innate_debuff:GetEffectAttachType()
	return PATTACH_OVERHEAD_FOLLOW
end