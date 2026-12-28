mellstroy_shavel = class({})
LinkLuaModifier( "modifier_mellstroy_shavel", "heroes/mellstroy/mellstroy_shavel", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_mellstroy_shavel_debuff", "heroes/mellstroy/mellstroy_shavel", LUA_MODIFIER_MOTION_BOTH )

function mellstroy_shavel:Precache( context )
	PrecacheResource( "particle", "particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/heroes/mellstroy_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_primal_beast.vsndevts", context )
end

function mellstroy_shavel:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
        return "shavel_arcana"
    end
    return "shavel"
end

function mellstroy_shavel:GetGoldCost(iLevel)
    local base = self:GetSpecialValueFor( "gold_cost" )
    local caster = self:GetCaster()
    local low = (caster and not caster:IsNull()) and (tonumber( caster._low_gold ) or 0) or 0
    if low == 1 then
        return math.floor( base * 0.75 + 0.5 )
    end

    return base
end

function mellstroy_shavel:Spawn()
	if not IsServer() then return end
	self.modifiers = {}
end

function mellstroy_shavel:GetChannelAnimation()
	return ACT_DOTA_GENERIC_CHANNEL_1
end

function mellstroy_shavel:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	if target:TriggerSpellAbsorb( self ) then
		caster:Interrupt()
		return
	end
	local duration = self:GetSpecialValueFor( "channel_time" )
	target:RemoveModifierByName( "modifier_generic_motion" )
	target:RemoveModifierByName( "modifier_knockback" )
	target:RemoveModifierByName( "modifier_generic_knockback_lua" )

	self.modifiers = self.modifiers or {}
	local mod = target:AddNewModifier( caster, self, "modifier_mellstroy_shavel_debuff", { duration = duration } )
	if mod and not mod:IsNull() then
		self.modifiers[mod] = true
		caster:AddNewModifier( caster, self, "modifier_mellstroy_shavel", { duration = duration } )
		EmitSoundOn( "shavel", caster )
	else
		self:EndChannel( true )
	end
end

function mellstroy_shavel:GetChannelTime()
	return self:GetSpecialValueFor( "channel_time" )
end

function mellstroy_shavel:OnChannelFinish( bInterrupted )
	if not IsServer() then return end
	self._finishing_channel = true
	local mods = self.modifiers
	self.modifiers = {}
	if mods then
		for mod,_ in pairs( mods ) do
			if mod and not mod:IsNull() then
				mod:Destroy()
			end
		end
	end

	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		local self_mod = caster:FindModifierByName( "modifier_mellstroy_shavel" )
		if self_mod and not self_mod:IsNull() then
			self_mod:Destroy()
		end
	end
	self._finishing_channel = false
end

function mellstroy_shavel:RemoveModifier( mod )
	if not IsServer() then return end
	if not self.modifiers or not mod then return end
	if not self.modifiers[mod] then return end
	self.modifiers[mod] = nil

	if self._finishing_channel then return end

	local has_enemies = false
	for m,_ in pairs( self.modifiers ) do
		if m and not m:IsNull() then
			has_enemies = true
			break
		else
			self.modifiers[m] = nil
		end
	end

	if not has_enemies and self:IsChanneling() then
		self:EndChannel( true )
	end
end

modifier_mellstroy_shavel = class({})

function modifier_mellstroy_shavel:IsHidden() return false end
function modifier_mellstroy_shavel:IsDebuff() return false end
function modifier_mellstroy_shavel:IsPurgable() return false end

function modifier_mellstroy_shavel:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_DISABLE_TURNING,
	}
end

function modifier_mellstroy_shavel:GetModifierDisableTurning()
	return 1
end

modifier_mellstroy_shavel_debuff = class({})

function modifier_mellstroy_shavel_debuff:IsHidden() return false end
function modifier_mellstroy_shavel_debuff:IsDebuff() return true end
function modifier_mellstroy_shavel_debuff:IsPurgable() return true end
function modifier_mellstroy_shavel_debuff:IsStunDebuff() return true end

function modifier_mellstroy_shavel_debuff:OnCreated( kv )
    self.parent = self:GetParent()
    self.caster = self:GetCaster()
    self.ability = self:GetAbility()
    if not self.parent or self.parent:IsNull() or not self.caster or self.caster:IsNull() or not self.ability or self.ability:IsNull() then
        if IsServer() then
            self:Destroy()
        end
        return
    end
    self.isRoshan = self.parent:GetUnitName() == "npc_dota_roshan"

    self.interval   = self.ability:GetSpecialValueFor( "interval" )
    if not self.interval or self.interval <= 0 then
        self.interval = 0.4
    end
    self.radius     = self.ability:GetSpecialValueFor( "splash_radius" )
    self.ministun   = self.ability:GetSpecialValueFor( "ministun" )
    self.animrate   = self.ability:GetSpecialValueFor( "animation_rate" )
    self.lift_height = 250
    self.elapsed_motion = 0
    local duration = math.max( 0, self:GetDuration() )
    self.total_hits = math.max( 1, math.floor( ( duration / self.interval ) + 0.001 ) )
    self.motion_duration = self.total_hits * self.interval

    if not IsServer() then return end
    self.damage = self.ability:GetAbilityDamage()
    self.abilityDamageType = self.ability:GetAbilityDamageType()
    self.abilityTargetTeam = self.ability:GetAbilityTargetTeam()
    self.abilityTargetType = self.ability:GetAbilityTargetType()
    self.abilityTargetFlags = self.ability:GetAbilityTargetFlags()

    self.cast_pos = self.caster:GetOrigin()
    self.pos_threshold = 100

    if not self:ApplyHorizontalMotionController() then
        if not self.isRoshan then self:Destroy(); return end
    end
    if not self:ApplyVerticalMotionController() then
        if not self.isRoshan then self:Destroy(); return end
    end

    if self.SetPriority then
        self:SetPriority( DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST )
    end

    self:StartIntervalThink( self.interval )
end

function modifier_mellstroy_shavel_debuff:OnRefresh( kv )
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.caster or self.caster:IsNull() or not self.ability or self.ability:IsNull() then return end
    self.interval = self.ability:GetSpecialValueFor( "interval" )
    if not self.interval or self.interval <= 0 then
        self.interval = 0.4
    end
    self.radius = self.ability:GetSpecialValueFor( "splash_radius" )
    self.ministun = self.ability:GetSpecialValueFor( "ministun" )
    self.damage = self.ability:GetAbilityDamage()
    self.elapsed_motion = 0
    local duration = math.max( 0, self:GetDuration() )
    self.total_hits = math.max( 1, math.floor( ( duration / self.interval ) + 0.001 ) )
    self.motion_duration = self.total_hits * self.interval
    self.cast_pos = self.caster:GetOrigin()
end

function modifier_mellstroy_shavel_debuff:OnDestroy()
    if not IsServer() then return end

    if self.parent and not self.parent:IsNull() then
        self.parent:RemoveHorizontalMotionController( self )
        self.parent:RemoveVerticalMotionController( self )
        if self.parent:IsAlive() then
            local pos = self.parent:GetAbsOrigin()
            FindClearSpaceForUnit( self.parent, GetGroundPosition( pos, self.parent ), false )
        end
    end

    if self.ability and not self.ability:IsNull() and self.ability.RemoveModifier then
        self.ability:RemoveModifier( self )
    end
end

function modifier_mellstroy_shavel_debuff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION_RATE,
	}
end

function modifier_mellstroy_shavel_debuff:GetOverrideAnimation()
	if self.isRoshan then
		return ACT_DOTA_DISABLED
	end
	return ACT_DOTA_FLAIL
end

function modifier_mellstroy_shavel_debuff:GetOverrideAnimationRate()
	return self.animrate or 1.5
end

function modifier_mellstroy_shavel_debuff:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_CANNOT_BE_MOTION_CONTROLLED] = true,
	}
end

function modifier_mellstroy_shavel_debuff:OnIntervalThink()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() then
        self:Destroy()
        return
    end
    if not self.caster or self.caster:IsNull() or not self.caster:IsAlive() then
        self:Destroy()
        return
    end

    local origin = self.parent:GetOrigin()
    local valid_ability = (self.ability and not self.ability:IsNull()) and self.ability or nil
    local enemies = FindUnitsInRadius(
        self.caster:GetTeamNumber(),
        origin, nil, self.radius,
        self.abilityTargetTeam, self.abilityTargetType,
        self.abilityTargetFlags, 0, false
    )

    local damageTable = {
        attacker = self.caster,
        damage = self.damage,
        damage_type = self.abilityDamageType,
        ability = valid_ability,
        damage_flags = DOTA_DAMAGE_FLAG_NONE,
    }

    local hit_any = false
    for _,enemy in pairs(enemies) do
        if not self.caster or self.caster:IsNull() then break end
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            hit_any = true
            enemy:AddNewModifier( self.caster, valid_ability, "modifier_generic_stunned_lua", { duration = self.ministun } )
            if not enemy:IsNull() and enemy:IsAlive() then
                damageTable.victim = enemy
                ApplyDamage(damageTable)
            end
        end
    end

    if hit_any and self.caster and not self.caster:IsNull() then
        EmitSoundOn( "Hero_PrimalBeast.Pulverize.Stun", self.caster )
    end

    self:PlayEffects( origin, self.radius )

    if self:IsNull() or not self.caster or self.caster:IsNull() or not self.caster:IsAlive() then
        return
    end
    if (self.caster:GetOrigin()-self.cast_pos):Length2D()>self.pos_threshold then
        self:Destroy()
        return
    end
end

function modifier_mellstroy_shavel_debuff:UpdateHorizontalMotion( me, dt )
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() or not self.caster or self.caster:IsNull() or not self.caster:IsAlive() then
        self:Destroy()
        return
    end
end

function modifier_mellstroy_shavel_debuff:OnHorizontalMotionInterrupted()
    if not IsServer() then return end
    self:Destroy()
end

function modifier_mellstroy_shavel_debuff:UpdateVerticalMotion( me, dt )
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() or not self.caster or self.caster:IsNull() or not self.caster:IsAlive() then
        self:Destroy()
        return
    end

    self.elapsed_motion = math.min( self.elapsed_motion + dt, self.motion_duration )

    local height = 0
    if self.interval > 0 and self.elapsed_motion < self.motion_duration then
        local cycle_elapsed = self.elapsed_motion % self.interval
        local phase = cycle_elapsed / self.interval
        height = math.sin( phase * math.pi ) * self.lift_height
    end

    local pos = self.parent:GetAbsOrigin()
    local ground = GetGroundPosition( pos, self.parent )
    pos.x = ground.x
    pos.y = ground.y
    pos.z = ground.z + height

    self.parent:SetAbsOrigin( pos )
end

function modifier_mellstroy_shavel_debuff:OnVerticalMotionInterrupted()
    if not IsServer() then return end
    self:Destroy()
end

function modifier_mellstroy_shavel_debuff:GetPriority()
	return DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST
end

function modifier_mellstroy_shavel_debuff:GetMotionPriority()
	return DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST
end

function modifier_mellstroy_shavel_debuff:PlayEffects( origin, radius )
	local effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf", PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, origin )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector(radius, radius, radius) )
	ParticleManager:DestroyParticle( effect_cast, false )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	if self.caster and not self.caster:IsNull() then
		EmitSoundOnLocationWithCaster( origin, "Hero_PrimalBeast.Pulverize.Impact", self.caster )
	end
end