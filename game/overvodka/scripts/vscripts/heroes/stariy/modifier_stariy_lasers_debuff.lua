
modifier_stariy_lasers_debuff = class({})

function modifier_stariy_lasers_debuff:IsHidden()
	return true
end

function modifier_stariy_lasers_debuff:IsPurgable()
	return false
end

function modifier_stariy_lasers_debuff:OnCreated( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.beam_dps = ability:GetSpecialValueFor( "beam_dps" )
	local lasers_ability = caster:FindAbilityByName( "stariy_lasers" )
	if lasers_ability and not lasers_ability:IsNull() then
		self.beam_dps_pct = lasers_ability:GetSpecialValueFor( "beam_dps_pct" )
	else
		self.beam_dps_pct = ability:GetSpecialValueFor( "beam_dps_pct" ) or 0
	end
	self.damage_interval = ability:GetSpecialValueFor( "damage_interval" )
	if not self.damage_interval or self.damage_interval <= 0 then
		self.damage_interval = 0.1
	end
	self.fx_tick = 0
	self.fx_step = parent:IsHero() and 3 or 5
	EmitSoundOn( "Hero_Huskar.Burning_Spear", parent )
	self.sound_started = true
	self:StartIntervalThink( self.damage_interval )
	self:OnIntervalThink()
end

function modifier_stariy_lasers_debuff:OnRefresh( kv )
	if not IsServer() then return end
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not ability or ability:IsNull() then return end
	self.beam_dps = ability:GetSpecialValueFor( "beam_dps" )
	local lasers_ability = caster:FindAbilityByName( "stariy_lasers" )
	if lasers_ability and not lasers_ability:IsNull() then
		self.beam_dps_pct = lasers_ability:GetSpecialValueFor( "beam_dps_pct" )
	else
		self.beam_dps_pct = ability:GetSpecialValueFor( "beam_dps_pct" ) or 0
	end
end

function modifier_stariy_lasers_debuff:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if self.sound_started and parent and not parent:IsNull() then
		StopSoundOn( "Hero_Huskar.Burning_Spear", parent )
	end
	self.sound_started = false
end

function modifier_stariy_lasers_debuff:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end
	local ability = self:GetAbility()
	if ability and ability:IsNull() then
		ability = nil
	end
	local flHealthPctDamage = (self.beam_dps_pct or 0) * parent:GetMaxHealth() * 0.01
	local flDamage = (self.beam_dps or 0) + flHealthPctDamage
	local damageInfo = {
		victim = parent,
		attacker = caster,
		damage = flDamage * (self.damage_interval or 0.1),
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = ability,
	}
	if (self.fx_tick or 0) % (self.fx_step or 3) == 0 then
		local nFXIndex = ParticleManager:CreateParticle( "particles/creatures/aghanim/aghanim_beam_burn.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
		ParticleManager:SetParticleControlEnt( nFXIndex, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true )
		ParticleManager:ReleaseParticleIndex( nFXIndex )
	end
	self.fx_tick = (self.fx_tick or 0) + 1
	ApplyDamage( damageInfo )
end