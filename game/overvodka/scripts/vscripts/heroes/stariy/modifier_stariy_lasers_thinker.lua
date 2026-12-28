
modifier_stariy_lasers_thinker = class({})

-----------------------------------------------------------------------------

function modifier_stariy_lasers_thinker:IsHidden()
	return true
end

function modifier_stariy_lasers_thinker:IsPurgable()
	return false
end

function modifier_stariy_lasers_thinker:OnCreated( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.linger_time = ability:GetSpecialValueFor( "linger_time" )
	self.linger_create_interval = math.max( ability:GetSpecialValueFor( "linger_create_interval" ), 0.1 )
	local beam_radius = ability:GetSpecialValueFor( "beam_radius" )
	self.min_spacing = math.max( beam_radius * 0.35, 60 )
	self.last_linger_thinker = nil
	self.last_linger_pos = nil
	self:StartIntervalThink( self.linger_create_interval )
	self:OnIntervalThink()
end

-----------------------------------------------------------------------------

function modifier_stariy_lasers_thinker:OnIntervalThink()
	if not IsServer() then return end
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not ability or ability:IsNull() or not caster or caster:IsNull() or not parent or parent:IsNull() then
		self:Destroy()
		return
	end
	local pos = parent:GetAbsOrigin()
	if self.last_linger_thinker and not self.last_linger_thinker:IsNull() and self.last_linger_pos then
		local dist = (pos - self.last_linger_pos):Length2D()
		if dist < self.min_spacing then
			local linger_mod = self.last_linger_thinker:FindModifierByName( "modifier_stariy_lasers_linger_thinker" )
			if linger_mod and not linger_mod:IsNull() then
				linger_mod:SetDuration( self.linger_time, true )
				return
			end
		end
	end
	local no_sound = (self.last_linger_thinker and not self.last_linger_thinker:IsNull()) and 1 or 0
	self.last_linger_thinker = CreateModifierThinker(
		caster,
		ability,
		"modifier_stariy_lasers_linger_thinker",
		{ duration = self.linger_time, no_sound = no_sound },
		pos,
		caster:GetTeamNumber(),
		false
	)
	self.last_linger_pos = pos
end

-----------------------------------------------------------------------------

function modifier_stariy_lasers_thinker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:AddNoDraw()
		Timers:CreateTimer( FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end )
	end
end

-----------------------------------------------------------------------------