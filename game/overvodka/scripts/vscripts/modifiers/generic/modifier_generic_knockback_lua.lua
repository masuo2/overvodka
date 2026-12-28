modifier_generic_knockback_lua = class({})

function modifier_generic_knockback_lua:IsHidden()
	return true
end

function modifier_generic_knockback_lua:IsPurgable()
	return false
end

function modifier_generic_knockback_lua:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE
end

function modifier_generic_knockback_lua:OnCreated( kv )
	if IsServer() then
		local parent = self:GetParent()
		if not parent or parent:IsNull() or not kv then
			self:Destroy()
			return
		end
		self.parent = parent
		self.distance = kv.distance or 0
		self.height = kv.height or -1
		self.duration = kv.duration or 0
		if kv.direction_x and kv.direction_y then
			local v = Vector(kv.direction_x, kv.direction_y, 0)
			self.direction = v:Length2D() > 0.001 and v:Normalized() or -parent:GetForwardVector()
		else
			self.direction = -parent:GetForwardVector()
		end
		self.direction.z = 0
		if self.direction:Length2D() <= 0.001 then
			self.direction = Vector(1, 0, 0)
		else
			self.direction = self.direction:Normalized()
		end
		self.tree = kv.tree_destroy_radius or parent:GetHullRadius()
		if kv.IsStun then self.stun = kv.IsStun==1 else self.stun = false end
		if kv.IsFlail then self.flail = kv.IsFlail==1 else self.flail = true end
		if self.duration <= 0 then
			self:Destroy()
			return
		end
		self.origin = parent:GetOrigin()
		self.hVelocity = self.distance/self.duration
		local half_duration = self.duration/2
		self.gravity = 2*self.height/(half_duration*half_duration)
		self.vVelocity = self.gravity*half_duration
		if self.distance>0 then
			if self:ApplyHorizontalMotionController() == false then 
				self:Destroy()
				return
			end
			self._h_applied = true
		end
		if self.height>=0 then
			if self:ApplyVerticalMotionController() == false then 
				self:Destroy()
				return
			end
			self._v_applied = true
		end
		if self.flail then
			self:SetStackCount( 1 )
		elseif self.stun then
			self:SetStackCount( 2 )
		end
	else
		self.anim = self:GetStackCount()
		self:SetStackCount( 0 )
	end
end

function modifier_generic_knockback_lua:OnRefresh( kv )
	if not IsServer() then return end
end

function modifier_generic_knockback_lua:OnDestroy( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		if self._h_applied then
			parent:RemoveHorizontalMotionController( self )
			self._h_applied = false
		end
		if self._v_applied then
			parent:RemoveVerticalMotionController( self )
			self._v_applied = false
		end
		if not self.interrupted then
			if (self.tree or 0) > 0 then
				GridNav:DestroyTreesAroundPoint( parent:GetOrigin(), self.tree, true )
			end
		end
		local pos = parent:GetOrigin()
		local gz = GetGroundHeight( pos, parent )
		if pos.z < gz or (not self.interrupted and self.height and self.height >= 0) then
			pos.z = gz
			parent:SetOrigin( pos )
		end
	end
	if self.EndCallback then
		local cb = self.EndCallback
		self.EndCallback = nil
		cb( self.interrupted )
	end
end

function modifier_generic_knockback_lua:SetEndCallback( func ) 
	self.EndCallback = func
end

function modifier_generic_knockback_lua:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}

	return funcs
end

function modifier_generic_knockback_lua:GetOverrideAnimation( params )
	if self.anim==1 then
		return ACT_DOTA_FLAIL
	elseif self.anim==2 then
		return ACT_DOTA_DISABLED
	end
end

function modifier_generic_knockback_lua:CheckState()
	local state = {
		[MODIFIER_STATE_STUNNED] = self.stun,
	}

	return state
end

function modifier_generic_knockback_lua:UpdateHorizontalMotion( me, dt )
	local parent = self:GetParent()
	local target = self.direction*self.distance*(dt/self.duration)
	parent:SetOrigin( parent:GetOrigin() + target )
end

function modifier_generic_knockback_lua:OnHorizontalMotionInterrupted()
	if IsServer() then
		self.interrupted = true
		self:Destroy()
	end
end

function modifier_generic_knockback_lua:UpdateVerticalMotion( me, dt )
	local time = dt/self.duration
	self.parent:SetOrigin( self.parent:GetOrigin() + Vector( 0, 0, self.vVelocity*dt ) )
	self.vVelocity = self.vVelocity - self.gravity*dt
end

function modifier_generic_knockback_lua:OnVerticalMotionInterrupted()
	if IsServer() then
		self.interrupted = true
		self:Destroy()
	end
end

function modifier_generic_knockback_lua:GetEffectName()
	if not IsServer() then return end
	if self.stun then
		return "particles/generic_gameplay/generic_stunned.vpcf"
	end
end

function modifier_generic_knockback_lua:GetEffectAttachType()
	if not IsServer() then return end
	return PATTACH_OVERHEAD_FOLLOW
end