LinkLuaModifier( "modifier_inator_stint",       "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_1",           "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_2",           "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_2_debuff",    "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_3",           "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_3_debuff",    "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_4",           "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_4_buff",      "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_5",           "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_5_buff",      "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_slow_aura",   "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_inator_slow_effect", "heroes/stint/stint_e", LUA_MODIFIER_MOTION_NONE )

stint_e = class({})

function stint_e:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/stint_sounds.vsndevts", context)
    PrecacheResource("model", "models/stint/inator.vmdl", context)
    PrecacheResource("particle", "particles/items2_fx/refresher.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_ringmaster/ringmaster_wheel_destroy.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_ringmaster/ringmaster_wheel_aoe.vpcf", context)
    PrecacheResource("particle", "particles/heroes/stint/stint_e_fire.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/wraith_king/wraith_king_ti6_bracer/wraith_king_ti6_hellfireblast_debuff_fire.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/naga/naga_ti10_immortal_head/naga_ti10_immortal_song_debuff.vpcf", context)
    PrecacheResource("particle", "particles/status_fx/status_effect_siren_song.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/naga/naga_ti10_immortal_head/naga_ti10_immortal_song_cast.vpcf", context)
    PrecacheResource("particle", "particles/heroes/stint/stint_e_sleep.vpcf", context)
    PrecacheResource("particle", "particles/heroes/stint/stint_e_invisibility.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_time_dialate_combined_v2_crimson.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_time_walk_v2_core_perturb.vpcf", context)
    PrecacheResource("particle", "particles/heroes/stint/stint_e_cooldown.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_sniper/sniper_headshot_slow.vpcf", context)
end

function stint_e:GetAOERadius()
    return self:GetSpecialValueFor( "radius" )
end

function stint_e:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function stint_e:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function stint_e:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function stint_e:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    local inators = math.min(5, math.max(1, math.floor(self:GetSpecialValueFor("inators"))))
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")
    local chance = self:GetSpecialValueFor("chance")
    local inator = CreateUnitByName("npc_inator", self:GetCursorPosition(), false, caster, caster, caster:GetTeamNumber())
    if not inator or inator:IsNull() then return end
    local playerID = caster:GetPlayerOwnerID()
    if playerID and playerID >= 0 then
        inator:SetControllableByPlayer(playerID, true)
    end
    inator:SetOwner(caster)
    inator:AddNewModifier(caster, self, "modifier_inator_stint", {})
    inator:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    inator:SetMaximumGoldBounty(gold)
    inator:SetMinimumGoldBounty(gold)
    inator:SetDeathXP(xp)
    local random_modifier = RandomInt(1, inators)
    inator:AddNewModifier(caster, self, "modifier_inator_"..random_modifier, {})
    if self:GetSpecialValueFor("slow") ~= 0 then
        inator:AddNewModifier(caster, self, "modifier_inator_slow_aura", {})
    end
    if caster:HasScepter() and inators > 1 then
        local random_modifier2 = RandomInt(1, inators - 1)
        if random_modifier2 >= random_modifier then
            random_modifier2 = random_modifier2 + 1
        end
        inator:AddNewModifier(caster, self, "modifier_inator_"..random_modifier2, {})
    end
    EmitSoundOnLocationWithCaster(inator:GetAbsOrigin(), "inator_deploy", caster)
    EmitSoundOn("inator_"..random_modifier, caster)
    if RandomInt(1, 100) <= chance then
        self:EndCooldown()
        local nFXIndex = ParticleManager:CreateParticle("particles/items2_fx/refresher.vpcf", PATTACH_CUSTOMORIGIN, caster)
		ParticleManager:SetParticleControlEnt(nFXIndex, 0, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0, 0, 0), true)
		ParticleManager:ReleaseParticleIndex(nFXIndex)
		EmitSoundOn("DOTA_Item.Refresher.Activate", caster)
    end
end

modifier_inator_slow_aura = class({})
function modifier_inator_slow_aura:IsHidden() return true end
function modifier_inator_slow_aura:IsPurgable() return false end
function modifier_inator_slow_aura:OnCreated()
    if not IsServer() then return end
end

function modifier_inator_slow_aura:IsAura() return true end

function modifier_inator_slow_aura:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_inator_slow_aura:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO
end

function modifier_inator_slow_aura:GetModifierAura()
    return "modifier_inator_slow_effect"
end

function modifier_inator_slow_aura:GetAuraDuration()
    return 0
end

function modifier_inator_slow_aura:GetAuraRadius()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("radius")
    end
    return 0
end

modifier_inator_slow_effect = class({})
function modifier_inator_slow_effect:IsHidden() return false end
function modifier_inator_slow_effect:IsDebuff() return true end
function modifier_inator_slow_effect:IsPurgable() return false end
function modifier_inator_slow_effect:OnCreated()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.slow = ab:GetSpecialValueFor("slow")
    end
end

function modifier_inator_slow_effect:OnRefresh()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.slow = ab:GetSpecialValueFor("slow")
    end
end

function modifier_inator_slow_effect:DeclareFunctions()
    return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE}
end

function modifier_inator_slow_effect:GetModifierMoveSpeedBonus_Percentage()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("slow")
    end
    return self.slow or 0
end

function modifier_inator_slow_effect:GetEffectName()
    return "particles/units/heroes/hero_sniper/sniper_headshot_slow.vpcf"
end

function modifier_inator_slow_effect:GetEffectAttachType()
    return PATTACH_OVERHEAD_FOLLOW
end

modifier_inator_stint = class({})

function modifier_inator_stint:OnCreated()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    self.hit_destroy = math.max(1, ab:GetSpecialValueFor("hit_destroy"))
    self.pct_damage = ab:GetSpecialValueFor("pct_damage")
    parent:SetBaseMaxHealth(self.hit_destroy)
    parent:SetMaxHealth(self.hit_destroy)
    parent:SetHealth(self.hit_destroy)
    self:StartIntervalThink(0.1)
end

function modifier_inator_stint:OnIntervalThink()
    if not IsServer() then return end
    local ab = self:GetAbility()
    if not ab or ab:IsNull() then
        self:Destroy()
        return
    end
end

function modifier_inator_stint:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    parent:AddNoDraw()
    Timers:CreateTimer(FrameTime(), function()
        if parent and not parent:IsNull() then
            UTIL_Remove(parent)
        end
    end)
end

function modifier_inator_stint:IsHidden() return true end
function modifier_inator_stint:IsPurgable() return false end

function modifier_inator_stint:CheckState()
    return 
    {
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true, 
    }
end

function modifier_inator_stint:DeclareFunctions()
    local decFuncs = 
    {
        MODIFIER_EVENT_ON_ATTACK_LANDED,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
        MODIFIER_PROPERTY_HEALTHBAR_PIPS,
        MODIFIER_PROPERTY_DISABLE_HEALING
    }
    return decFuncs
end

function modifier_inator_stint:OnAttackLanded(params)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if params.target ~= parent then return end
    local new_health = parent:GetHealth() - 1
    if new_health <= 0 then
        parent:Kill(nil, params.attacker)
    else
        parent:SetHealth(new_health)
    end
end

function modifier_inator_stint:GetDisableHealing()
    return 1
end

function modifier_inator_stint:GetModifierHealthBarPips()
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return 1 end
    return parent:GetMaxHealth()
end

function modifier_inator_stint:GetAbsoluteNoDamageMagical()
    return 1
end

function modifier_inator_stint:GetAbsoluteNoDamagePhysical()
    return 1
end

function modifier_inator_stint:GetAbsoluteNoDamagePure()
    return 1
end

modifier_inator_1 = class({})
function modifier_inator_1:IsHidden() return true end
function modifier_inator_1:IsPurgable() return false end
function modifier_inator_1:OnCreated()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    self.interval = 0.5
    self.radius = ab:GetSpecialValueFor("radius")
    local effect_cast = ParticleManager:CreateParticle("particles/units/heroes/hero_ringmaster/ringmaster_wheel_destroy.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(effect_cast)
    self:StartIntervalThink(self.interval)
    self:OnIntervalThink()
end

function modifier_inator_1:OnIntervalThink()
    if not IsServer() then return end
    local ability = self:GetAbility()
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not ability or ability:IsNull() or not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() then
        self:Destroy()
        return
    end
    local parent_origin = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle("particles/units/heroes/hero_ringmaster/ringmaster_wheel_aoe.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, parent_origin)
    ParticleManager:SetParticleControl(effect_cast, 1, Vector(self.radius, 0, 0))
    ParticleManager:ReleaseParticleIndex(effect_cast)
    local enemies = FindUnitsInRadius(caster:GetTeamNumber(), parent_origin, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
    local damage_table = {
        attacker = parent,
        damage = ability:GetSpecialValueFor("damage_first") * self.interval,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = ability,
    }
    for _,enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            damage_table.victim = enemy
            ApplyDamage(damage_table)
        end
    end
end

modifier_inator_2 = class({})
function modifier_inator_2:IsHidden() return true end
function modifier_inator_2:IsPurgable() return false end
function modifier_inator_2:OnCreated()
    if not IsServer() then return end
    self:StartIntervalThink(0.5)
    self:OnIntervalThink()
end

function modifier_inator_2:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local origin = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle("particles/heroes/stint/stint_e_fire.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, origin)
    ParticleManager:SetParticleControl(effect_cast, 1, origin)
    ParticleManager:SetParticleControl(effect_cast, 3, origin)
    ParticleManager:ReleaseParticleIndex(effect_cast)
end

function modifier_inator_2:IsAura() return true end

function modifier_inator_2:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_inator_2:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO
end

function modifier_inator_2:GetModifierAura()
    return "modifier_inator_2_debuff"
end

function modifier_inator_2:GetAuraDuration()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("fire_duration")
    end
    return 0
end

function modifier_inator_2:GetAuraRadius()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("radius")
    end
    return 0
end

modifier_inator_2_debuff = class({})
function modifier_inator_2_debuff:IsHidden() return false end
function modifier_inator_2_debuff:IsDebuff() return true end
function modifier_inator_2_debuff:IsPurgable() return false end
function modifier_inator_2_debuff:OnCreated()
    if not IsServer() then return end
    self.interval = 0.5
    self:StartIntervalThink(self.interval)
    self:OnIntervalThink()
end

function modifier_inator_2_debuff:OnIntervalThink()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local attacker = self:GetCaster()
    if not attacker or attacker:IsNull() then
        attacker = ab:GetCaster()
    end
    if not attacker or attacker:IsNull() then
        self:Destroy()
        return
    end
    local damage = ab:GetSpecialValueFor("damage_second") * self.interval * parent:GetMaxHealth() / 100
    ApplyDamage({
        victim = parent,
        attacker = attacker,
        damage = damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = ab
    })
end

function modifier_inator_2_debuff:GetEffectName()
    return "particles/econ/items/wraith_king/wraith_king_ti6_bracer/wraith_king_ti6_hellfireblast_debuff_fire.vpcf"
end

modifier_inator_3 = class({})

function modifier_inator_3:IsHidden() return true end
function modifier_inator_3:IsPurgable() return false end

function modifier_inator_3:OnCreated(kv)
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    self.radius = ab:GetSpecialValueFor("radius")
    self.debuff_duration = ab:GetSpecialValueFor("duration_third")
    self.applied = {}
    self:PlayEffects()
    self:StartIntervalThink(0.2)
end

function modifier_inator_3:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    local team   = parent:GetTeamNumber()
    local enemies = FindUnitsInRadius(
        team,
        parent:GetAbsOrigin(),
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_INVULNERABLE,
        FIND_ANY_ORDER,
        false
    )
    for _,unit in ipairs(enemies) do
        if unit and not unit:IsNull() and unit:IsAlive() then
            local idx = unit:entindex()
            if not self.applied[idx] then
                unit:AddNewModifier(parent, ability, "modifier_inator_3_debuff", {duration = self.debuff_duration})
                self.applied[idx] = true
            end
        end
    end
end

function modifier_inator_3:PlayEffects()
	local particle_cast1 = "particles/econ/items/naga/naga_ti10_immortal_head/naga_ti10_immortal_song_cast.vpcf"
	local particle_cast2 = "particles/heroes/stint/stint_e_sleep.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast1, PATTACH_ABSORIGIN_FOLLOW, self:GetParent() )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	effect_cast = ParticleManager:CreateParticle( particle_cast2, PATTACH_ABSORIGIN_FOLLOW, self:GetParent() )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		self:GetParent(),
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector(0,0,0),
		true
	)
	self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)
end

modifier_inator_3_debuff = class({})

function modifier_inator_3_debuff:IsHidden()
	return false
end
function modifier_inator_3_debuff:IsDebuff()
	return true
end
function modifier_inator_3_debuff:IsStunDebuff()
	return false
end
function modifier_inator_3_debuff:IsPurgable()
	return false
end
function modifier_inator_3_debuff:GetAttributes()
	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE 
end

function modifier_inator_3_debuff:OnCreated( kv )
	self.rate = 1.5
	if not IsServer() then return end
    local ab = self:GetAbility()
    if not ab or ab:IsNull() then
        self:Destroy()
        return
    end
    self.threshold = ab:GetSpecialValueFor("awake_damage")
    self.damageTaken = 0
end

function modifier_inator_3_debuff:OnRefresh( kv )
    if not IsServer() then return end
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.threshold = ab:GetSpecialValueFor("awake_damage")
    end
end
function modifier_inator_3_debuff:OnRemoved()
end
function modifier_inator_3_debuff:OnDestroy()
end

function modifier_inator_3_debuff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION_RATE,
        MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
	return funcs
end

function modifier_inator_3_debuff:GetOverrideAnimation()
	return ACT_DOTA_DISABLED
end

function modifier_inator_3_debuff:GetOverrideAnimationRate()
	return self.rate
end

function modifier_inator_3_debuff:CheckState()
	local state = {
		[MODIFIER_STATE_NIGHTMARED] = true,
		[MODIFIER_STATE_STUNNED] = true,
	}

	return state
end

function modifier_inator_3_debuff:GetEffectName()
	return "particles/econ/items/naga/naga_ti10_immortal_head/naga_ti10_immortal_song_debuff.vpcf"
end

function modifier_inator_3_debuff:GetEffectAttachType()
	return PATTACH_OVERHEAD_FOLLOW
end

function modifier_inator_3_debuff:GetStatusEffectName()
	return "particles/status_fx/status_effect_siren_song.vpcf"
end

function modifier_inator_3_debuff:StatusEffectPriority()
	return MODIFIER_PRIORITY_NORMAL
end

function modifier_inator_3_debuff:OnTakeDamage(params)
    if not IsServer() then return end
    if not self.threshold then return end
    if params.unit == self:GetParent() and params.damage and params.damage > 0 then
        self.damageTaken = (self.damageTaken or 0) + params.damage
        if self.damageTaken > self.threshold then
            self:Destroy()
        end
    end
end


modifier_inator_4 = class({})
function modifier_inator_4:IsHidden() return true end
function modifier_inator_4:IsPurgable() return false end

function modifier_inator_4:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    local origin = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle("particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_time_dialate_combined_v2_crimson.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, origin)
    ParticleManager:SetParticleControl(effect_cast, 1, origin)
    ParticleManager:ReleaseParticleIndex(effect_cast)
    self:StartIntervalThink(0.5)
end

function modifier_inator_4:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local effect_cast = ParticleManager:CreateParticle("particles/heroes/stint/stint_e_cooldown.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(effect_cast)
end

function modifier_inator_4:IsAura() return true end

function modifier_inator_4:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_inator_4:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO
end

function modifier_inator_4:GetModifierAura()
    return "modifier_inator_4_buff"
end

function modifier_inator_4:GetAuraDuration()
    return 0.5
end

function modifier_inator_4:GetAuraRadius()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("radius")
    end
    return 0
end

modifier_inator_4_buff = class({})

function modifier_inator_4_buff:IsHidden() return false end
function modifier_inator_4_buff:IsPurgable() return false end

function modifier_inator_4_buff:OnCreated()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    local effect_cast = ParticleManager:CreateParticle("particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_time_walk_v2_core_perturb.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 1, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(effect_cast)
    self.cdr_pct  = ab:GetSpecialValueFor("cdr_fourth") * 0.01
    self.last_cooldown_tick = GameRules:GetGameTime()
    self.interval = 0.1
    self:StartIntervalThink(self.interval)
end

function modifier_inator_4_buff:OnRefresh()
    if not IsServer() then return end
    self:OnIntervalThink()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.cdr_pct = ab:GetSpecialValueFor("cdr_fourth") * 0.01
    end
end

function modifier_inator_4_buff:OnIntervalThink()
    if not IsServer() or not self.cdr_pct or not Cooldowns then return end
    local now = GameRules:GetGameTime()
    local elapsed = math.max(0, now - (self.last_cooldown_tick or now))
    self.last_cooldown_tick = now
    if elapsed <= 0 then return end
    local parent = self:GetParent()
    if not IsValid(parent) then return end
    for i = 0, parent:GetAbilityCount() - 1 do
        local ab = parent:GetAbilityByIndex(i)
        if IsValid(ab) and not ab:IsItem() and ab:GetCooldownTimeRemaining() > 0 and ab:GetAbilityType() ~= ABILITY_TYPE_ULTIMATE then
            local cycle = Cooldowns:GetState(ab)
            local active_time = cycle and cycle.startedAt and math.min(elapsed, math.max(0, now - cycle.startedAt)) or elapsed
            Cooldowns:ReduceRemaining(ab, active_time * self.cdr_pct)
        end
    end
end

function modifier_inator_4_buff:OnDestroy()
    if not IsServer() then return end
    self:OnIntervalThink()
end


modifier_inator_5 = class({})
function modifier_inator_5:IsHidden() return true end
function modifier_inator_5:IsPurgable() return false end
function modifier_inator_5:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    local origin = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle("particles/heroes/stint/stint_e_invisibility.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, origin)
    ParticleManager:SetParticleControl(effect_cast, 1, origin)
    ParticleManager:SetParticleControl(effect_cast, 2, origin)
    ParticleManager:SetParticleControl(effect_cast, 3, origin)
    self:AddParticle(
        effect_cast,
        false,
        false,
        -1,
        false,
        false
    )
end

function modifier_inator_5:IsAura() return true end

function modifier_inator_5:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_inator_5:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO
end

function modifier_inator_5:GetModifierAura()
    return "modifier_inator_5_buff"
end

function modifier_inator_5:GetAuraDuration()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("duration_fifth")
    end
    return 0
end

function modifier_inator_5:GetAuraRadius()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("radius")
    end
    return 0
end

function modifier_inator_5:GetAuraEntityReject( target )
    if target == self:GetParent() then
        return true
    end
    return false
end

modifier_inator_5_buff = class({})

function modifier_inator_5_buff:IsHidden() return false end
function modifier_inator_5_buff:IsPurgable() return false end

function modifier_inator_5_buff:DeclareFunctions()
    local funcs = 
    { 
        MODIFIER_PROPERTY_INVISIBILITY_LEVEL, 
    }
    return funcs
end

function modifier_inator_5_buff:CheckState()
    local state = 
    {
        [MODIFIER_STATE_INVISIBLE] = true,
    }
    return state
end

function modifier_inator_5_buff:GetModifierInvisibilityLevel()
    return 1
end