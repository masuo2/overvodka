modifier_cheater_granades = class({})

function modifier_cheater_granades:IsHidden()
	return false
end

function modifier_cheater_granades:IsDebuff()
	return true
end

function modifier_cheater_granades:IsStunDebuff()
	return false
end

function modifier_cheater_granades:IsPurgable()
	return false
end

function modifier_cheater_granades:OnCreated( kv )
	local ability = self:GetAbility()
	local damage = 0
	if ability and not ability:IsNull() then
		damage = ability:GetSpecialValueFor( "damage" )
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.magic_resist = ability:GetSpecialValueFor( "magic_resistance" )
	else
		self.radius = self.radius or 500
		self.magic_resist = self.magic_resist or 0
	end

	self.owner = (kv and kv.isProvidedByAura ~= 1) or false

	if not IsServer() then return end

	local damage_type = DAMAGE_TYPE_MAGICAL
	if ability and not ability:IsNull() then
		damage_type = ability:GetAbilityDamageType()
	end

	if not self.owner then
		self.damageTable = {
			victim = self:GetParent(),
			attacker = self:GetCaster(),
			damage = damage,
			damage_type = damage_type,
			ability = (ability and not ability:IsNull()) and ability or nil,
		}
		self:StartIntervalThink( 1 )
	else
		self:PlayEffects()
	end

end

function modifier_cheater_granades:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		local damage = ability:GetSpecialValueFor( "damage" )
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.magic_resist = ability:GetSpecialValueFor( "magic_resistance" )
		if IsServer() and self.damageTable then
			self.damageTable.damage = damage
		end
	end
end

function modifier_cheater_granades:OnRemoved()
end

function modifier_cheater_granades:OnDestroy()
	if not IsServer() then return end
	if not self.owner then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	parent:AddNoDraw()
	Timers:CreateTimer(FrameTime(), function()
		if parent and not parent:IsNull() then
			UTIL_Remove( parent )
		end
	end)
end

function modifier_cheater_granades:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS
	}

	return funcs
end

function modifier_cheater_granades:GetModifierMagicalResistanceBonus()
	return self.magic_resist or 0
end

function modifier_cheater_granades:CheckState()
	local state = {
		[MODIFIER_STATE_PASSIVES_DISABLED] = true,
	}

	return state
end

function modifier_cheater_granades:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not self.damageTable or not self.damageTable.attacker or self.damageTable.attacker:IsNull() then return end
	if self.damageTable.ability and self.damageTable.ability:IsNull() then
		self.damageTable.ability = nil
	end
	ApplyDamage( self.damageTable )
	if parent and not parent:IsNull() then
		EmitSoundOn( "molotov_burn", parent )
	end
end

function modifier_cheater_granades:IsAura()
	return self.owner
end

function modifier_cheater_granades:GetModifierAura()
	return "modifier_cheater_granades"
end

function modifier_cheater_granades:GetAuraRadius()
	return self.radius or 0
end

function modifier_cheater_granades:GetAuraDuration()
	return 0.5
end

function modifier_cheater_granades:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_cheater_granades:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_cheater_granades:GetEffectName()
	if not self.owner then
		return "particles/heroes/cheater/cheater_granades_burn_debuff.vpcf"
	end
end

function modifier_cheater_granades:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_cheater_granades:PlayEffects()
	local particle_cast = "particles/heroes/cheater/cheater_granades_molotov_zone.vpcf"
	local sound_cast = "molotov_fire"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, self:GetParent():GetOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( self.radius, 1, 1 ) )
	self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)
	EmitSoundOn( sound_cast, self:GetParent() )
end