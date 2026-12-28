modifier_arsen_baza = class({})

function modifier_arsen_baza:IsHidden() return false end
function modifier_arsen_baza:IsDebuff() return true end
function modifier_arsen_baza:IsStunDebuff() return false end
function modifier_arsen_baza:IsPurgable() return true end

function modifier_arsen_baza:OnCreated( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not ability or ability:IsNull() or not parent or parent:IsNull() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end
	self.damage = ability:GetSpecialValueFor( "burn_damage" )
	self.damage_pct = ability:GetSpecialValueFor( "burn_damage_pct" )
	local interval = 1
	self.damageTable = {
		victim = parent,
		attacker = caster,
		damage_type = ability:GetAbilityDamageType(),
		ability = ability,
	}
	self:StartIntervalThink( interval )
	self:PlayEffects()
end

function modifier_arsen_baza:OnRefresh( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if ability and not ability:IsNull() then
		self.damage = ability:GetSpecialValueFor( "burn_damage" )
		self.damage_pct = ability:GetSpecialValueFor( "burn_damage_pct" )
		if self.damageTable then
			self.damageTable.damage_type = ability:GetAbilityDamageType()
			self.damageTable.ability = ability
		end
	end
	if self.damageTable and caster and not caster:IsNull() then
		self.damageTable.attacker = caster
	end
	if not self.damageTable and parent and not parent:IsNull() and caster and not caster:IsNull() then
		self.damageTable = {
			victim = parent,
			attacker = caster,
			damage_type = (ability and not ability:IsNull()) and ability:GetAbilityDamageType() or DAMAGE_TYPE_MAGICAL,
			ability = (ability and not ability:IsNull()) and ability or nil,
		}
	end
	local interval = 1
	self:StartIntervalThink( interval )
	self:PlayEffects()
end

function modifier_arsen_baza:OnRemoved()
end

function modifier_arsen_baza:OnDestroy()
end

function modifier_arsen_baza:OnIntervalThink()
	if not IsServer() then return end
	if not self.damageTable then
		self:Destroy()
		return
	end
	local victim = self.damageTable.victim
	local attacker = self.damageTable.attacker
	if not victim or victim:IsNull() or not victim:IsAlive() or not attacker or attacker:IsNull() then
		self:Destroy()
		return
	end
	if self.damageTable.ability and self.damageTable.ability:IsNull() then
		self.damageTable.ability = nil
	end
	self.damageTable.damage = (self.damage or 0) + ((self.damage_pct or 0) / 100) * victim:GetMaxHealth()
	ApplyDamage( self.damageTable )
end

function modifier_arsen_baza:GetEffectName()
	return "particles/units/heroes/hero_doom_bringer/doom_infernal_blade_debuff.vpcf"
end

function modifier_arsen_baza:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_arsen_baza:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local particle_cast = "particles/econ/items/vengeful/vengeful_arcana/vengeful_arcana_nether_swap_v3_explosion.vpcf"
	local sound_cast = "baza"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, parent )
end