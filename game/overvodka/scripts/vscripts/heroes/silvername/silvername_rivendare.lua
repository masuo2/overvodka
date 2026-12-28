LinkLuaModifier( "modifier_rivendare_lua", "heroes/silvername/silvername_rivendare", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_rivendare_lua_debuff", "heroes/silvername/silvername_rivendare", LUA_MODIFIER_MOTION_NONE )

silvername_rivendare = class({})

function silvername_rivendare:Precache(context)
    PrecacheResource( "model", "models/heroes/abaddon/abaddon.vmdl", context )
    PrecacheResource( "particle", "particles/doom_bringer_doom_new.vpcf", context )
	PrecacheResource( "particle", "particles/status_fx/status_effect_beserkers_call.vpcf", context )
end

function silvername_rivendare:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function silvername_rivendare:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function silvername_rivendare:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function silvername_rivendare:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function silvername_rivendare:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        EmitSoundOn("baron", caster)
    end
    return true
end

function silvername_rivendare:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        StopSoundOn("baron", caster)
    end
end

function silvername_rivendare:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local point = self:GetCursorPosition()
    local duration = self:GetSpecialValueFor("duration")
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")
    local base_hp = self:GetSpecialValueFor("base_hp")
    local base_damage = self:GetSpecialValueFor("base_dmg")
    local true_hp = math.max(1, base_hp * 2)
    local rivendare = CreateUnitByName("npc_rivendare", point, true, caster, caster, caster:GetTeamNumber())
    if not rivendare or rivendare:IsNull() then return end
    FindClearSpaceForUnit(rivendare, point, true)
    rivendare:SetControllableByPlayer(caster:GetPlayerOwnerID(), false)
    rivendare:SetOwner(caster)
    rivendare:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    rivendare:SetMaximumGoldBounty(gold)
    rivendare:SetMinimumGoldBounty(gold)
    rivendare:SetBaseMaxHealth(true_hp)
    rivendare:SetMaxHealth(true_hp)
    rivendare:SetBaseDamageMin(base_damage)
    rivendare:SetBaseDamageMax(base_damage)
    rivendare:SetHealth(true_hp)
    rivendare:SetDeathXP(xp)
    rivendare:AddNewModifier(caster, self, "modifier_rivendare_lua", {})
end

modifier_rivendare_lua = class({})

function modifier_rivendare_lua:IsHidden()
	return true
end

function modifier_rivendare_lua:IsDebuff()
	return false
end

function modifier_rivendare_lua:IsPurgable()
	return false
end

function modifier_rivendare_lua:OnCreated( kv )
	local ability = self:GetAbility()
	self.base_hp = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "base_hp" ) or 1
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "radius" ) or 0
	if not IsServer() then return end
	self.health_increments = 1
	self.hero_attack_multiplier = 2
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		self.nFXIndex = ParticleManager:CreateParticle( "particles/doom_bringer_doom_new.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
		ParticleManager:SetParticleControl( self.nFXIndex, 1, Vector( self.radius, 1, self.radius ) )
		self:AddParticle( self.nFXIndex, false, false, -1, false, false )
	end
end

function modifier_rivendare_lua:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.base_hp = ability:GetSpecialValueFor( "base_hp" ) or self.base_hp
		self.radius = ability:GetSpecialValueFor( "radius" ) or self.radius
	end
	if not IsServer() then return end
	if self.nFXIndex then
		ParticleManager:SetParticleControl( self.nFXIndex, 1, Vector( self.radius, 1, self.radius ) )
	end
end

function modifier_rivendare_lua:OnDestroy( kv )
end

function modifier_rivendare_lua:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PROCATTACK_FEEDBACK,
		MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
        MODIFIER_PROPERTY_HEALTHBAR_PIPS,
        MODIFIER_PROPERTY_DISABLE_HEALING,
		MODIFIER_EVENT_ON_ATTACK_LANDED
	}

	return funcs
end
function modifier_rivendare_lua:OnAttackLanded(keys)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if keys.target == parent then
        local attacker = keys.attacker
        if not attacker or attacker:IsNull() then return end
        if attacker:GetTeamNumber() == parent:GetTeamNumber() then
            if parent:GetHealthPercent() > 50 then
                parent:SetHealth(math.max(1, parent:GetHealth() - 10))
            else 
                parent:Kill(nil, attacker)
            end
            return
        end
        local new_health = parent:GetHealth() - self.health_increments
        if attacker:IsRealHero() then
            new_health = parent:GetHealth() - (self.health_increments * self.hero_attack_multiplier)
        end
        new_health = math.floor(new_health)
        if new_health <= 0 then
            parent:Kill(nil, attacker)
        else
            parent:SetHealth(new_health)
        end
    end
end

function modifier_rivendare_lua:GetDisableHealing()
    return 1
end

function modifier_rivendare_lua:GetModifierHealthBarPips()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("base_hp")
    end
    return self.base_hp or 1
end

function modifier_rivendare_lua:GetAbsoluteNoDamageMagical()
    return 1
end

function modifier_rivendare_lua:GetAbsoluteNoDamagePhysical()
    return 1
end

function modifier_rivendare_lua:GetAbsoluteNoDamagePure()
    return 1
end

function modifier_rivendare_lua:IsAura() return true end

function modifier_rivendare_lua:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_rivendare_lua:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO
end

function modifier_rivendare_lua:GetModifierAura()
    return "modifier_rivendare_lua_debuff"
end

function modifier_rivendare_lua:GetAuraDuration()
    return 0
end

function modifier_rivendare_lua:GetAuraRadius()
    local ability = self:GetAbility()
    local parent = self:GetParent()
    if ability and not ability:IsNull() and parent and not parent:IsNull() then
        if not parent:IsAlive() or parent:IsOutOfGame() or parent:IsInvisible() then return 0 end
        return ability:GetSpecialValueFor("radius")
    end
    return 0
end

modifier_rivendare_lua_debuff = class({})

function modifier_rivendare_lua_debuff:IsHidden()
	return false
end

function modifier_rivendare_lua_debuff:IsDebuff()
	return true
end

function modifier_rivendare_lua_debuff:IsStunDebuff()
	return false
end

function modifier_rivendare_lua_debuff:IsPurgable()
	return false
end

function modifier_rivendare_lua_debuff:OnCreated( kv )
    if not IsServer() then return end
    local parent = self:GetParent()
    local auraOwner = self:GetAuraOwner()
    if not parent or parent:IsNull() or not auraOwner or auraOwner:IsNull() then
        self:Destroy()
        return
    end
    parent:SetForceAttackTarget( auraOwner )
    parent:MoveToTargetToAttack( auraOwner )
    self:StartIntervalThink(1)
    self:OnIntervalThink()
end

function modifier_rivendare_lua_debuff:OnIntervalThink()
    if not IsServer() then return end
    local auraOwner = self:GetAuraOwner()
    local parent = self:GetParent()
    if not auraOwner or auraOwner:IsNull() or not auraOwner:IsAlive() or not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local caster = auraOwner:GetOwner()
    if not caster or caster:IsNull() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return end
    if caster:HasTalent("special_bonus_unique_silvername_8") then
        local damage = caster:GetMaxHealth() * 8 * 0.01
        ApplyDamage({ attacker = caster, victim = parent, damage = damage, damage_type = DAMAGE_TYPE_PURE, ability = ability })
    end
end

function modifier_rivendare_lua_debuff:OnRefresh( kv )
end

function modifier_rivendare_lua_debuff:OnRemoved()
	if IsServer() then
		local parent = self:GetParent()
		if parent and not parent:IsNull() then
			parent:SetForceAttackTarget( nil )
		end
	end
end

function modifier_rivendare_lua_debuff:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		if parent and not parent:IsNull() then
			parent:SetForceAttackTarget( nil )
		end
	end
end

function modifier_rivendare_lua_debuff:CheckState()
	local state = {
		[MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_TAUNTED] = true,
	}
	return state
end

function modifier_rivendare_lua_debuff:GetStatusEffectName()
	return "particles/status_fx/status_effect_beserkers_call.vpcf"
end