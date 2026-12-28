
modifier_stariy_lasers_linger_thinker = class({})

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:IsHidden()
	return true
end

function modifier_stariy_lasers_linger_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:IsAura()
	return true
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:GetModifierAura()
	return "modifier_stariy_lasers_debuff"
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_ENEMY
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_CREEP
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:GetAuraRadius()
	return self.beam_radius or 200
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:OnCreated( kv )
	local ability = self:GetAbility()
	self.beam_radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "beam_radius" ) or 200
	if IsServer() then
		local parent = self:GetParent()
		if not parent or parent:IsNull() then return end
		if not kv or kv.no_sound ~= 1 then
			EmitSoundOn( "n_black_dragon.Fireball.Target", parent )
			self.sound_started = true
		end
		self.nFXIndex = ParticleManager:CreateParticle( "particles/creatures/aghanim/staff_beam_linger.vpcf", PATTACH_CUSTOMORIGIN, nil )
		ParticleManager:SetParticleControl( self.nFXIndex, 0, parent:GetAbsOrigin() + Vector( 0, 0, 500 ) )
		ParticleManager:SetParticleControl( self.nFXIndex, 1, Vector( self.beam_radius, 1, 1 ) + Vector( 0, 0, 500 ) )
	end
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if self.sound_started and parent and not parent:IsNull() then
		StopSoundOn( "n_black_dragon.Fireball.Target", parent )
	end
	self.sound_started = false
	if self.nFXIndex then
		ParticleManager:DestroyParticle( self.nFXIndex, false )
		ParticleManager:ReleaseParticleIndex( self.nFXIndex )
		self.nFXIndex = nil
	end
	if parent and not parent:IsNull() then
		parent:AddNoDraw()
		Timers:CreateTimer( FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end )
	end
end

--------------------------------------------------------------------------------

function modifier_stariy_lasers_linger_thinker:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.beam_radius = ability:GetSpecialValueFor( "beam_radius" )
	end
end

--------------------------------------------------------------------------------
