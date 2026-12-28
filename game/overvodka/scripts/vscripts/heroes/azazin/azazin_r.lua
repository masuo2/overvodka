LinkLuaModifier( "modifier_azazin_r", "heroes/azazin/azazin_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_azazin_r_debuff", "heroes/azazin/azazin_r", LUA_MODIFIER_MOTION_NONE )

azazin_r = class({})

function azazin_r:Precache(context)
    PrecacheResource( "particle", "particles/heroes/azazin/azazin_r_ambient.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/azazin/azazin_r_radius.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/azazin/azazin_r_debuff.vpcf", context )
    PrecacheResource( "particle", "particles/units/heroes/hero_dark_willow/dark_willow_base_attack.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_dark_willow.vsndevts", context )
    PrecacheResource( "soundfile", "soundevents/heroes/azazin_sounds.vsndevts", context )
    PrecacheResource( "model", "models/azazin/azazin_girl.vmdl", context )
end

function azazin_r:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end
function azazin_r:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function azazin_r:GetCastRange(location, target)
    return self:GetSpecialValueFor( "radius" )
end

function azazin_r:OnToggle()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local toggle = self:GetToggleState()

	if toggle then
		if self.modifier and not self.modifier:IsNull() then
			self.modifier:Destroy()
		end
		self.modifier = caster:AddNewModifier( caster, self, "modifier_azazin_r", {})
		self:EndCooldown()
	else
		if self.modifier and not self.modifier:IsNull() then
			self.modifier:Destroy()
		end
		self.modifier = nil
		self:UseResources(false, false, false, true)
	end
end

function azazin_r:OnOwnerDied()
	if not IsServer() then return end
	if self.modifier and not self.modifier:IsNull() then
		self.modifier:Destroy()
	end
	self.modifier = nil
	if self:GetToggleState() then
		self:ToggleAbility()
	end
end

function azazin_r:OnUnStolen()
	if not IsServer() then return end
	if self.modifier and not self.modifier:IsNull() then
		self.modifier:Destroy()
	end
	self.modifier = nil
end

modifier_azazin_r = class({})

function modifier_azazin_r:IsPurgable()
	return false
end

function modifier_azazin_r:RemoveOnDeath()
	return true
end

function modifier_azazin_r:IsAura()
	if not IsServer() then return true end
	local parent = self:GetParent()
	return parent ~= nil and not parent:IsNull() and parent:IsAlive()
end
function modifier_azazin_r:GetAuraRadius()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		return ability:GetSpecialValueFor("radius")
	end
	return self.radius or 0
end
function modifier_azazin_r:GetModifierAura() return "modifier_azazin_r_debuff" end
function modifier_azazin_r:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_azazin_r:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end

function modifier_azazin_r:OnCreated( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.parent = parent
	self.radius = ability:GetSpecialValueFor( "radius" )
	self.manacost = ability:GetSpecialValueFor( "mana_cost_per_second" )
	self.gold_per_second = ability:GetSpecialValueFor( "gold_per_second" )
	self.radius_particle = ParticleManager:CreateParticle("particles/heroes/azazin/azazin_r_radius.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControl(self.radius_particle, 1, Vector(self.radius + 25, self.radius + 25, self.radius + 25))
	self:AddParticle(self.radius_particle, false, false, -1, false, false)
	self.damageTable = {
		attacker = parent,
		damage = ability:GetSpecialValueFor( "damage" ),
		damage_type = ability:GetAbilityDamageType(),
		ability = ability,
	}
	local interval = 1
	self:Burn()
	self:StartIntervalThink( interval )
	ability.sound_index = ability.sound_index or 0
	if ability.sound_index == 0 then
		EmitSoundOnLocationWithCaster(self.parent:GetAbsOrigin(), "azazin_r_1", self.parent)
		ability.sound_index = 1
	else
		EmitSoundOnLocationWithCaster(self.parent:GetAbsOrigin(), "azazin_r_2", self.parent)
		ability.sound_index = 0
	end
	EmitSoundOn("azazin_r", self.parent)
end

function modifier_azazin_r:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_MODEL_CHANGE,
        MODIFIER_PROPERTY_PROJECTILE_NAME,
        MODIFIER_PROPERTY_TRANSLATE_ATTACK_SOUND
    }
    return funcs
end

function modifier_azazin_r:GetModifierProjectileName()
    return "particles/units/heroes/hero_dark_willow/dark_willow_base_attack.vpcf"
end

function modifier_azazin_r:GetModifierModelChange()
    return "models/azazin/azazin_girl.vmdl"
end

function modifier_azazin_r:GetAttackSound()
	return "Hero_DarkWillow.Attack"
end

function modifier_azazin_r:OnDestroy()
	if not IsServer() then return end
	if self.parent and not self.parent:IsNull() then
		StopSoundOn("azazin_r", self.parent)
	end
end

function modifier_azazin_r:OnIntervalThink()
	if not IsServer() then return end
	local parent = self.parent
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.manacost = ability:GetSpecialValueFor( "mana_cost_per_second" )
	local new_radius = ability:GetSpecialValueFor( "radius" )
	if new_radius ~= self.radius then
		self.radius = new_radius
		if self.radius_particle then
			ParticleManager:SetParticleControl(self.radius_particle, 1, Vector(self.radius + 25, self.radius + 25, self.radius + 25))
		end
	end
	self.gold_per_second = ability:GetSpecialValueFor( "gold_per_second" )
	self.damageTable.damage = ability:GetSpecialValueFor( "damage" )
	self.damageTable.damage_type = ability:GetAbilityDamageType()
	self.damageTable.ability = ability

	local mana = parent:GetMana()
	if mana < self.manacost then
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

function modifier_azazin_r:Burn()
	local parent = self.parent
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then return end
	parent:SpendMana( self.manacost, ability )

	local enemies = FindUnitsInRadius( parent:GetTeamNumber(), parent:GetOrigin(), nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)

	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			self.damageTable.victim = enemy
			ApplyDamage( self.damageTable )
			if enemy and not enemy:IsNull() and enemy:IsRealHero() and not enemy:IsIllusion() and not enemy:IsTempestDouble() and not enemy:IsClone() then
				local enemy_pid = enemy:GetPlayerID()
				if enemy_pid and enemy_pid >= 0 then
					PlayerResource:SpendGold(enemy_pid, self.gold_per_second, 4)
					if parent and not parent:IsNull() then
						parent:ModifyGold(self.gold_per_second, false, 0)
					end
				end
			end
		end
	end
end

function modifier_azazin_r:GetEffectName()
	return "particles/heroes/azazin/azazin_r_ambient.vpcf"
end

function modifier_azazin_r:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

modifier_azazin_r_debuff = class({})

function modifier_azazin_r_debuff:IsDebuff()
    return true
end

function modifier_azazin_r_debuff:IsPurgable()
    return false
end

function modifier_azazin_r_debuff:OnCreated()
    self:CacheAbilityValues()
end

function modifier_azazin_r_debuff:OnRefresh()
    self:CacheAbilityValues()
end

function modifier_azazin_r_debuff:CacheAbilityValues()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.movespeed_slow = ability:GetSpecialValueFor("movespeed_slow")
        self.attack_speed_slow = ability:GetSpecialValueFor("attack_speed_slow")
    end
end

function modifier_azazin_r_debuff:DeclareFunctions()
    return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
            MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT}
end

function modifier_azazin_r_debuff:GetEffectName()
    return "particles/heroes/azazin/azazin_r_debuff.vpcf"
end

function modifier_azazin_r_debuff:GetEffectAttachType()
    return PATTACH_OVERHEAD_FOLLOW
end

function modifier_azazin_r_debuff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("movespeed_slow")
    end
    return self.movespeed_slow or 0
end

function modifier_azazin_r_debuff:GetModifierAttackSpeedBonus_Constant()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("attack_speed_slow")
    end
    return self.attack_speed_slow or 0
end