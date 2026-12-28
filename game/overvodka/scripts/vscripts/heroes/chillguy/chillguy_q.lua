LinkLuaModifier("modifier_chillguy_q_slow", "heroes/chillguy/chillguy_q", LUA_MODIFIER_MOTION_NONE )

chillguy_q = class({})

function chillguy_q:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/chillguy_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/chillguy/chillguy_q_projectile.vpcf", context)
    PrecacheResource("particle", "particles/common/debuffs/hellfire/hellfire_debuff.vpcf", context)
end

function chillguy_q:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	local info = {
		EffectName = "particles/heroes/chillguy/chillguy_q_projectile.vpcf",
		Ability = self,
		iMoveSpeed = self:GetSpecialValueFor("blast_speed"),
		Source = caster,
		Target = target,
		iSourceAttachment = DOTA_PROJECTILE_ATTACHMENT_ATTACK_1
	}
	ProjectileManager:CreateTrackingProjectile( info )
	EmitSoundOn( "vibes", caster )
end

function chillguy_q:OnProjectileHit( hTarget, vLocation )
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return true end
	if hTarget ~= nil and not hTarget:IsNull() and hTarget:IsAlive() and ( not hTarget:IsInvulnerable() ) and ( not hTarget:IsMagicImmune() ) and ( not hTarget:TriggerSpellAbsorb( self ) ) then
		local stun_duration = self:GetSpecialValueFor( "blast_stun_duration" )
		local stun_damage = self:GetAbilityDamage()
		local dot_duration = self:GetSpecialValueFor( "blast_dot_duration" )
		if stun_duration > 0 then
			hTarget:AddNewModifier( caster, self, "modifier_generic_stunned_lua", { duration = stun_duration } )
		end
		local slow_duration = dot_duration * (1 - hTarget:GetStatusResistance())
		if slow_duration > 0 then
			hTarget:AddNewModifier( caster, self, "modifier_chillguy_q_slow", { duration = slow_duration } )
		end
		EmitSoundOn( "klonk", hTarget )
		ApplyDamage( { victim = hTarget, attacker = caster, damage = stun_damage, damage_type = DAMAGE_TYPE_MAGICAL, ability = self } )
	end
	return true
end


modifier_chillguy_q_slow = class({})

function modifier_chillguy_q_slow:IsPurgable() return true end
function modifier_chillguy_q_slow:IsDebuff() return true end

function modifier_chillguy_q_slow:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.dot_damage = ability:GetSpecialValueFor( "blast_dot_damage" )
		self.dot_slow = ability:GetSpecialValueFor( "blast_slow" )
	else
		self.dot_damage = self.dot_damage or 0
		self.dot_slow = self.dot_slow or 0
	end
	if not IsServer() then return end
	self.tick = 0
	local raw_duration = (kv and kv.duration) or self:GetDuration()
	if not raw_duration or raw_duration <= 0 then
		raw_duration = self:GetRemainingTime()
	end
	self.duration = raw_duration or 0
	local remaining = self:GetRemainingTime()
	if self.duration > 0 and remaining > 0 then
		self.interval = remaining / self.duration
		if self.interval < 0.05 then
			self.interval = 0.05
		end
		self:StartIntervalThink( self.interval )
	else
		self.interval = 1.0
		self:StartIntervalThink( -1 )
	end
end

function modifier_chillguy_q_slow:OnRefresh( kv )
	self:OnCreated( kv )
end

function modifier_chillguy_q_slow:OnDestroy()
	if not IsServer() then return end
	if (self.tick or 0) < (self.duration or 0) then
		self:OnIntervalThink()
	end
end

function modifier_chillguy_q_slow:DeclareFunctions()	
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_chillguy_q_slow:GetModifierMoveSpeedBonus_Percentage()
	return self.dot_slow or 0
end

function modifier_chillguy_q_slow:OnIntervalThink()
	if not IsServer() then return end
	self.tick = (self.tick or 0) + 1
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not caster or caster:IsNull() then return end
	local ability = self:GetAbility()
	if ability and ability:IsNull() then
		ability = nil
	end
	ApplyDamage( { victim = parent, attacker = caster, damage = self.dot_damage or 0, damage_type = DAMAGE_TYPE_MAGICAL, ability = ability } )
end

function modifier_chillguy_q_slow:GetEffectName()
	return "particles/common/debuffs/hellfire/hellfire_debuff.vpcf"
end

function modifier_chillguy_q_slow:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end