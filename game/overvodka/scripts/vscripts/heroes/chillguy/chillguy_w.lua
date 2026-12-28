chillguy_w = class({})

function chillguy_w:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/chillguy_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_leshrac.vsndevts", context)
	PrecacheResource("particle", "particles/heroes/chillguy/chillguy_w_buff.vpcf", context)
	PrecacheResource("particle", "particles/econ/events/fall_2021/bottle_fall_2021_ring_green.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_leshrac/leshrac_pulse_nova.vpcf", context)
end


LinkLuaModifier( "modifier_chillguy_w", "heroes/chillguy/chillguy_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_chillguy_w_debuff", "heroes/chillguy/chillguy_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_chillguy_w_shard", "heroes/chillguy/chillguy_w", LUA_MODIFIER_MOTION_NONE )

function chillguy_w:OnSpellStart()
end

function chillguy_w:OnToggle()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local toggle = self:GetToggleState()
	if toggle then
		if self.modifier and not self.modifier:IsNull() then
			self.modifier:Destroy()
		end
		self.modifier = caster:AddNewModifier( caster, self, "modifier_chillguy_w", {} )
	else
		if self.modifier and not self.modifier:IsNull() then
			self.modifier:Destroy()
		else
			caster:RemoveModifierByName( "modifier_chillguy_w" )
		end
		self.modifier = nil
	end
end

function chillguy_w:OnOwnerDied()
	if not IsServer() then return end
	if self.modifier and not self.modifier:IsNull() then
		self.modifier:Destroy()
	end
	self.modifier = nil
	if self:GetToggleState() then
		self:ToggleAbility()
	end
end

function chillguy_w:OnUnStolen()
	if not IsServer() then return end
	if self.modifier and not self.modifier:IsNull() then
		self.modifier:Destroy()
	end
	self.modifier = nil
end

modifier_chillguy_w = class({})

function modifier_chillguy_w:IsHidden() return true end
function modifier_chillguy_w:IsDebuff() return false end
function modifier_chillguy_w:IsPurgable() return false end
function modifier_chillguy_w:RemoveOnDeath() return true end

function modifier_chillguy_w:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.manacost = ability:GetSpecialValueFor( "mana_cost_per_second" )
		self.manacost_percent = ability:GetSpecialValueFor( "mana_cost_percent" )
	else
		self.radius = 0
		self.manacost = 0
		self.manacost_percent = 0
	end
	self.parent = self:GetParent()
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.parent:AddNewModifier(self.parent, ability, "modifier_chillguy_w_debuff", {})
	self:Burn()
	if self:IsNull() or not self.parent or self.parent:IsNull() or not self.parent:IsAlive() then return end
	self:StartIntervalThink( 1.0 )
	EmitSoundOn( "chillguy_music", self.parent )
end

function modifier_chillguy_w:OnDestroy()
	if not IsServer() then return end
	if self.parent and not self.parent:IsNull() then
		self.parent:RemoveModifierByName("modifier_chillguy_w_debuff")
		StopSoundOn( "chillguy_music", self.parent )
	end
end

function modifier_chillguy_w:OnIntervalThink()
	if not IsServer() then return end
	local parent = self.parent
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.manacost = ability:GetSpecialValueFor( "mana_cost_per_second" )
	self.manacost_percent = ability:GetSpecialValueFor( "mana_cost_percent" )
	local mana = parent:GetMana()
	self.mp = self.manacost + self.manacost_percent * parent:GetMaxMana() * 0.01
	if mana < self.mp then
		if ability:GetToggleState() then
			ability:ToggleAbility()
		end
		if not self:IsNull() then
			self:Destroy()
		end
		return
	end
	self:Burn()
end

function modifier_chillguy_w:Burn()
	if not IsServer() then return end
	local parent = self.parent
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.radius = ability:GetSpecialValueFor( "radius" )
	self.manacost = ability:GetSpecialValueFor( "mana_cost_per_second" )
	self.manacost_percent = ability:GetSpecialValueFor( "mana_cost_percent" )
	self.mp = self.manacost + self.manacost_percent * parent:GetMaxMana() * 0.01
	parent:SpendMana( self.mp, ability )
	local enemies = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetOrigin(), nil,
		self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0, 0, false
	)
	local damage = ability:GetSpecialValueFor( "damage" )
	local damage_pct = ability:GetSpecialValueFor( "damage_pct" )
	local heal_pct = ability:GetSpecialValueFor("heal")
	local damageTable = {
		attacker = parent,
		damage_type = ability:GetAbilityDamageType(),
		ability = ability,
	}
	for _,enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			local damage_new = damage_pct * enemy:GetMaxHealth() * 0.01 + damage
			damageTable.victim = enemy
			damageTable.damage = damage_new
			ApplyDamage( damageTable )
			if not enemy:IsNull() then
				self:PlayEffects( enemy )
			end
		end
	end
	if parent:IsNull() or not parent:IsAlive() or ability:IsNull() then return end
	local friends = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetOrigin(), nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_FRIENDLY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_ANY_ORDER, false
	)
	for _,ally in pairs(friends) do
		if ally and not ally:IsNull() and ally:IsAlive() and ally ~= parent then
			local heal = (damage_pct * ally:GetMaxHealth() * 0.01 + damage) * heal_pct * 0.01
			if heal > 0 then
				ally:HealWithParams(heal, ability, false, true, parent, false)
				SendOverheadEventMessage( nil, OVERHEAD_ALERT_HEAL, ally, heal, nil )
			end
		end
	end
end

function modifier_chillguy_w:GetEffectName()
	return "particles/heroes/chillguy/chillguy_w_buff.vpcf"
end

function modifier_chillguy_w:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_chillguy_w:PlayEffects( target )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_leshrac/leshrac_pulse_nova.vpcf"
	local sound_cast = "Hero_Leshrac.Pulse_Nova_Strike"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControlEnt( effect_cast, 0, target, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector(100, 0, 0) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, target )
end


modifier_chillguy_w_debuff = class({})

function modifier_chillguy_w_debuff:IsHidden() return true end
function modifier_chillguy_w_debuff:IsDebuff() return false end
function modifier_chillguy_w_debuff:IsPurgable() return false end
function modifier_chillguy_w_debuff:RemoveOnDeath() return true end

function modifier_chillguy_w_debuff:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("radius")
    else
        self.radius = 0
    end
end

function modifier_chillguy_w_debuff:OnRefresh()
    self:OnCreated()
end

function modifier_chillguy_w_debuff:IsAura()
    if not IsServer() then return true end
    local parent = self:GetParent()
    return parent ~= nil and not parent:IsNull() and parent:IsAlive()
end
function modifier_chillguy_w_debuff:GetAuraRadius()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("radius")
    end
    return self.radius or 0
end
function modifier_chillguy_w_debuff:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_chillguy_w_debuff:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end
function modifier_chillguy_w_debuff:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES end
function modifier_chillguy_w_debuff:GetModifierAura() return "modifier_chillguy_w_shard" end


modifier_chillguy_w_shard = class({})

function modifier_chillguy_w_shard:IsDebuff() return true end
function modifier_chillguy_w_shard:IsStunDebuff() return true end

function modifier_chillguy_w_shard:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor("slow")
		self.slow_as = ability:GetSpecialValueFor("slow_as")
		self.slow_proj = ability:GetSpecialValueFor("slow_proj")
	else
		self.slow = self.slow or 0
		self.slow_as = self.slow_as or 0
		self.slow_proj = self.slow_proj or 0
	end
	local caster = self:GetCaster()
	self.shard = caster ~= nil and not caster:IsNull() and caster:HasScepter()
end

function modifier_chillguy_w_shard:OnRefresh()
	self:OnCreated()
end

function modifier_chillguy_w_shard:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}
end
function modifier_chillguy_w_shard:GetModifierMoveSpeedBonus_Percentage()
	return self.slow or 0
end

function modifier_chillguy_w_shard:GetModifierAttackSpeedBonus_Constant()
	return self.slow_as or 0
end

function modifier_chillguy_w_shard:GetEffectName()
	return "particles/econ/events/fall_2021/bottle_fall_2021_ring_green.vpcf"
end

function modifier_chillguy_w_shard:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end