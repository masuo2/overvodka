modifier_dark_seer_vacuum_lit = class({})

function modifier_dark_seer_vacuum_lit:IsHidden()
	return false
end
function modifier_dark_seer_vacuum_lit:IsDebuff()
	return true
end
function modifier_dark_seer_vacuum_lit:IsStunDebuff()
	return true
end
function modifier_dark_seer_vacuum_lit:IsPurgable()
	return true
end

function modifier_dark_seer_vacuum_lit:OnCreated( kv )
	local ability = self:GetAbility()
	self.damage = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "damage" ) or 0
	if not IsServer() then return end

	self.abilityDamageType = (ability and not ability:IsNull()) and ability:GetAbilityDamageType() or DAMAGE_TYPE_MAGICAL
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not kv or kv.x == nil or kv.y == nil then
		self.invalid_init = true
		self:Destroy()
		return
	end
	self.invalid_init = false

	local center = Vector( kv.x, kv.y, 0 )
	self.direction = center - parent:GetOrigin()
	self.direction.z = 0
	local dist = self.direction:Length2D()
	local dur = self:GetDuration()
	if dist > 0.01 and dur and dur > 0.01 then
		self.speed = dist / dur
		self.direction = self.direction:Normalized()
	else
		self.speed = 0
		self.direction = Vector( 0, 0, 0 )
	end

	if not self.motion_applied then
		if not self:ApplyHorizontalMotionController() then
			self:Destroy()
			return
		end
		self.motion_applied = true
	end
end

function modifier_dark_seer_vacuum_lit:OnRefresh( kv )
	self:OnCreated( kv )
end
function modifier_dark_seer_vacuum_lit:OnRemoved()
end

function modifier_dark_seer_vacuum_lit:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	if self.motion_applied then
		parent:RemoveHorizontalMotionController( self )
		self.motion_applied = false
	end

	local pos = GetGroundPosition( parent:GetAbsOrigin(), parent )
	parent:SetOrigin( pos )
	ResolveNPCPositions( pos, 128 )

	if self.invalid_init then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not parent:IsAlive() then return end

	local ability = self:GetAbility()
	if ability and ability:IsNull() then
		ability = nil
	end

	local damageTable = {
		victim = parent,
		attacker = caster,
		damage = self.damage or 0,
		damage_type = self.abilityDamageType or DAMAGE_TYPE_MAGICAL,
		ability = ability,
	}
	ApplyDamage(damageTable)
end

function modifier_dark_seer_vacuum_lit:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
	return funcs
end

function modifier_dark_seer_vacuum_lit:GetOverrideAnimation()
	return ACT_DOTA_FLAIL
end

function modifier_dark_seer_vacuum_lit:CheckState()
	local state = {
		[MODIFIER_STATE_STUNNED] = true,
	}

	return state
end

function modifier_dark_seer_vacuum_lit:UpdateHorizontalMotion( me, dt )
	if not me or me:IsNull() or not self.direction or not self.speed then
		self:Destroy()
		return
	end
	local target = me:GetOrigin() + self.direction * self.speed * dt
	target = GetGroundPosition( target, me )
	me:SetOrigin( target )
end

function modifier_dark_seer_vacuum_lit:OnHorizontalMotionInterrupted()
	self:Destroy()
end