modifier_golovach_e = class({})

function modifier_golovach_e:IsHidden()
	return false
end

function modifier_golovach_e:IsDebuff()
	return true
end

function modifier_golovach_e:IsStunDebuff()
	return false
end

function modifier_golovach_e:IsPurgable()
	return true
end

function modifier_golovach_e:OnCreated( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.damage = ability:GetSpecialValueFor( "freeze_damage" )
	self.duration = ability:GetSpecialValueFor( "freeze_duration" )
	self.cooldown = ability:GetSpecialValueFor( "freeze_cooldown" )
	self.threshold = ability:GetSpecialValueFor( "damage_trigger" )
	self.hui_chance = ability:GetSpecialValueFor( "hui_chance" )
	self.onCooldown = false
end

function modifier_golovach_e:OnRefresh( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end
	self.damage = ability:GetSpecialValueFor( "freeze_damage" )
	self.duration = ability:GetSpecialValueFor( "freeze_duration" )
	self.cooldown = ability:GetSpecialValueFor( "freeze_cooldown" )
	self.threshold = ability:GetSpecialValueFor( "damage_trigger" )
	self.hui_chance = ability:GetSpecialValueFor( "hui_chance" )
end
 
function modifier_golovach_e:OnDestroy( kv )

end

function modifier_golovach_e:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

function modifier_golovach_e:OnTakeDamage( params )
	if not IsServer() then return end
	if not params or not params.unit or params.unit:IsNull() or not params.attacker or params.attacker:IsNull() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not caster or caster:IsNull() then return end
	if params.unit ~= parent then return end
	if params.attacker ~= caster then return end
	if not params.damage or params.damage < (self.threshold or 0) then return end
	if self.onCooldown then return end

	local hui_chance = self.hui_chance or 0
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		hui_chance = ability:GetSpecialValueFor("hui_chance")
	end

	local random_chance = RandomInt(1, 100)
	if random_chance <= hui_chance then
		EmitSoundOn( "golovach_e_fail", parent )
		return
	end
	self:Freeze()

	self:PlayEffects( params.attacker )
	self:PlayEffects1( params.unit )
end

function modifier_golovach_e:OnIntervalThink()
	self.onCooldown = false
	self:StartIntervalThink(-1)
end

function modifier_golovach_e:Freeze()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not caster or caster:IsNull() then caster = parent end
	local ability = self:GetAbility()
	if ability and ability:IsNull() then ability = nil end

	self.onCooldown = true
	parent:AddNewModifier(
		caster,
		ability,
		"modifier_generic_stunned_lua",
		{ duration = self.duration or 0.25 }
	)
	self:StartIntervalThink( self.cooldown or 0.4 )
end

function modifier_golovach_e:GetEffectName()
	return "particles/units/heroes/hero_invoker/invoker_cold_snap_status.vpcf"
end

function modifier_golovach_e:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_golovach_e:PlayEffects( attacker )
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not attacker or attacker:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_invoker/invoker_cold_snap.vpcf"
	local sound_cast = "golovach_e"
	local direction = parent:GetOrigin() - attacker:GetOrigin()
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_POINT_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		parent,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector(0,0,0), 
		true
	)
	ParticleManager:SetParticleControl( effect_cast, 1, parent:GetOrigin() + direction )
	ParticleManager:ReleaseParticleIndex( effect_cast )

	EmitSoundOn( sound_cast, parent )
end

function modifier_golovach_e:PlayEffects1(target)
	local caster = self:GetCaster()
	if not target or target:IsNull() or not caster or caster:IsNull() then return end
	local particle_cast = "particles/econ/items/antimage/antimage_weapon_basher_ti5_gold/am_basher_c_gold.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_POINT_FOLLOW, target )
	local direction = target:GetAbsOrigin() - caster:GetAbsOrigin()
	direction.z = 0
	if direction:Length2D() > 0.001 then
		direction = direction:Normalized()
	else
		direction = target:GetForwardVector()
	end
	ParticleManager:SetParticleControlForward(effect_cast, 0, direction)
	ParticleManager:SetParticleControlForward(effect_cast, 1, direction)
	ParticleManager:ReleaseParticleIndex(effect_cast)
end