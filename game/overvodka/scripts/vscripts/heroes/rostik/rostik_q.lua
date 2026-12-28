LinkLuaModifier( "modifier_rostik_q", "heroes/rostik/rostik_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier("modifier_rostik_q_swap_state", "heroes/rostik/rostik_q", LUA_MODIFIER_MOTION_NONE)

modifier_rostik_q_swap_state = class({})

function modifier_rostik_q_swap_state:IsHidden() return true end
function modifier_rostik_q_swap_state:IsPurgable() return false end
function modifier_rostik_q_swap_state:RemoveOnDeath() return true end

local function Rostik_EnsureThrow(caster, base)
    if not IsServer() then return nil end
    if not caster or caster:IsNull() then return nil end

    local throw_ab = caster:FindAbilityByName("rostik_q_throw")
    if not throw_ab then
        throw_ab = caster:AddAbility("rostik_q_throw")
        if throw_ab then
            throw_ab:SetStolen(true)
        end
    end
    if not throw_ab or throw_ab:IsNull() then return nil end

    if base and not base:IsNull() then
        throw_ab:SetLevel(base:GetLevel())
    end

    throw_ab:SetHidden(true)
    throw_ab:SetActivated(false)
    return throw_ab
end

local function Rostik_CleanupThrow(caster)
    if not IsServer() then return end
    if not caster or caster:IsNull() then return end

    if not caster:HasModifier("modifier_rostik_q_swap_state") then
        local throw_ab = caster:FindAbilityByName("rostik_q_throw")
        if throw_ab and not throw_ab:IsNull() then
            throw_ab:SetHidden(true)
            throw_ab:SetActivated(false)
            throw_ab.stored_brew_time = nil
            throw_ab.brew_time = nil
        end
        if _G.rostik_q_throw then
            rostik_q_throw.reflected_brew_time = nil
        end
        return
    end

    local base = caster:FindAbilityByName("rostik_q")
    local throw_ab = caster:FindAbilityByName("rostik_q_throw")

    if not base or base:IsNull() then
        if throw_ab and not throw_ab:IsNull() then
            throw_ab:SetHidden(true)
            throw_ab:SetActivated(false)
            throw_ab.stored_brew_time = nil
            throw_ab.brew_time = nil
        end
        if _G.rostik_q_throw then
            rostik_q_throw.reflected_brew_time = nil
        end
        caster:RemoveModifierByName("modifier_rostik_q_swap_state")
        return
    end

    if throw_ab and not throw_ab:IsNull() then
        caster:SwapAbilities(base:GetAbilityName(), throw_ab:GetAbilityName(), true, false)
        throw_ab:SetHidden(true)
        throw_ab:SetActivated(false)
        throw_ab.stored_brew_time = nil
        throw_ab.brew_time = nil
    end

    base:SetHidden(false)
    base:SetActivated(true)

    if _G.rostik_q_throw then
        rostik_q_throw.reflected_brew_time = nil
    end

    caster:RemoveModifierByName("modifier_rostik_q_swap_state")
end

local function Rostik_ExplodeAt(caster, ability, origin, brew_time)
    if not caster or caster:IsNull() then return end
    if not ability or ability:IsNull() then return end
    if not origin then return end

    local max_brew   = ability:GetSpecialValueFor("brew_time")
    local min_stun   = ability:GetSpecialValueFor("min_stun")
    local max_stun   = ability:GetSpecialValueFor("max_stun")
    local min_damage = ability:GetSpecialValueFor("min_damage")
    local max_damage = ability:GetSpecialValueFor("max_damage")

    local radius = ability:GetSpecialValueFor("midair_explosion_radius")
    if radius <= 0 then
        radius = ability:GetSpecialValueFor("radius")
    end
    if radius <= 0 then radius = 300 end

    if max_brew <= 0 then max_brew = 1 end
    brew_time = math.max(0, math.min(brew_time or 0, max_brew))

    local stun = (brew_time / max_brew) * (max_stun - min_stun) + min_stun
    local damage = (brew_time / max_brew) * (max_damage - min_damage) + min_damage

    local particle_cast = "particles/rostik_q_exp.vpcf"
    local sound_cast = "rostik_q_exp"
    local fx = ParticleManager:CreateParticle(particle_cast, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(fx, 0, origin)
    ParticleManager:ReleaseParticleIndex(fx)
    EmitSoundOnLocationWithCaster(origin, sound_cast, caster)

    local damageTable = {attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL, ability = ability}

    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(), origin,
		nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        0, 0, false
    )
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            damageTable.victim = enemy
            ApplyDamage(damageTable)
            if enemy and not enemy:IsNull() and enemy:IsAlive() and caster and not caster:IsNull() and ability and not ability:IsNull() and stun > 0 then
                enemy:AddNewModifier(caster, ability, "modifier_generic_stunned_lua", { duration = stun })
            end
        end
    end
end

rostik_q = class({})

function rostik_q:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/rostik_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/rostik_q_exp.vpcf", context)
    PrecacheResource("particle", "particles/rostik_q.vpcf", context)
    PrecacheResource("particle", "particles/rostik_q_timer.vpcf", context)
    PrecacheResource("particle", "particles/rostik_q_2.vpcf", context)
end

function rostik_q:OnOwnerSpawned()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    Timers:CreateTimer(0, function()
        if not caster or caster:IsNull() then return end
        Rostik_CleanupThrow(caster)
    end)
end

function rostik_q:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    if caster:HasModifier("modifier_rostik_q") then return end

    local duration = self:GetSpecialValueFor("brew_explosion")
    if duration <= 0 then duration = 4.5 end
    caster:AddNewModifier(caster, self, "modifier_rostik_q", { duration = duration })

    local base = self
    local throw_ab = Rostik_EnsureThrow(caster, base)
    if not throw_ab then return end

    throw_ab:SetHidden(false)
    throw_ab:SetActivated(true)
    throw_ab:EndCooldown()

    caster:SwapAbilities(base:GetAbilityName(), throw_ab:GetAbilityName(), false, true)
	caster:AddNewModifier(caster, self, "modifier_rostik_q_swap_state", {})

end

rostik_q_throw = class({})



function rostik_q_throw:GetAOERadius()
	return self:GetSpecialValueFor( "midair_explosion_radius" )
end
function rostik_q_throw:OnUpgrade()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local ability = caster:FindAbilityByName( "rostik_q" )
	if ability and not ability:IsNull() and ability:GetLevel() ~= self:GetLevel() then
		ability:SetLevel( self:GetLevel() )
	end
end

function rostik_q_throw:CastFilterResultLocation(location)
	return UF_SUCCESS
end

function rostik_q_throw:IsStealable()
	return false
end

function rostik_q_throw:OnOwnerSpawned()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    Timers:CreateTimer(0, function()
        if not caster or caster:IsNull() then return end

        local base = caster:FindAbilityByName("rostik_q")
        if (not caster:HasModifier("modifier_rostik_q")) or (not base or base:IsNull()) then
            self:SetHidden(true)
            self:SetActivated(false)
            self.stored_brew_time = nil
            self.brew_time = nil
        end
    end)
end


function rostik_q_throw:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if not caster:HasModifier("modifier_rostik_q") and not rostik_q_throw.reflected_brew_time and not self.stored_brew_time then
		Rostik_CleanupThrow(caster)
		return
	end
	local target = self:GetCursorTarget()
	local point = self:GetCursorPosition()
	local max_brew = self:GetSpecialValueFor("brew_time")
	if max_brew <= 0 then max_brew = 1 end
	local projectile_name = "particles/rostik_q.vpcf"
	local projectile_name_2 = "particles/rostik_q_2.vpcf"
	local projectile_speed = self:GetSpecialValueFor("movement_speed")
	if projectile_speed <= 0 then projectile_speed = 900 end
	local projectile_vision = self:GetSpecialValueFor("vision_range")
	local brew_time

	local modifier = caster:FindModifierByName("modifier_rostik_q")
	if modifier and not modifier:IsNull() then
		brew_time = math.min(GameRules:GetGameTime() - modifier:GetCreationTime(), max_brew)
		modifier:Destroy()
	elseif rostik_q_throw.reflected_brew_time then
		brew_time = rostik_q_throw.reflected_brew_time
	elseif self.stored_brew_time then
		brew_time = self.stored_brew_time
	else
		brew_time = 0
	end
	brew_time = math.max(0, math.min(brew_time or 0, max_brew))
	self.brew_time = brew_time

	local info = {
		Source = caster,
		Ability = self,
		bVisibleToEnemies = true,
		bProvidesVision = true,
		iVisionRadius = projectile_vision,
		iVisionTeamNumber = caster:GetTeamNumber(),
		ExtraData = {
			brew_time = brew_time,
		}
	}

	if target and not target:IsNull() then
		info.Target = target
		info.iMoveSpeed = projectile_speed
		info.bDodgeable = false
		info.EffectName = projectile_name
		ProjectileManager:CreateTrackingProjectile(info)
	else
		local origin = caster:GetAbsOrigin()
		local dir = (point or origin) - origin
		dir.z = 0
		local dist = dir:Length2D()
		if dist < 1 then
			dir = caster:GetForwardVector()
			dir.z = 0
			if dir:Length2D() < 1e-3 then
				dir = Vector(1, 0, 0)
			end
			dist = 1
		end
		info.vVelocity = dir:Normalized() * projectile_speed
		info.fDistance = dist
		info.vSpawnOrigin = origin
		info.EffectName = projectile_name_2
		ProjectileManager:CreateLinearProjectile(info)
	end

	local sound_cast = "rostik_q_fly"
	EmitSoundOn(sound_cast, caster)

	if caster:HasModifier("modifier_rostik_q_swap_state") then
		Rostik_CleanupThrow(caster)
	end
end

function rostik_q_throw:OnProjectileHit_ExtraData(target, location, ExtraData)
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local has_target = target and not target:IsNull()
	local hit_loc = location or (has_target and target:GetAbsOrigin())
	if not hit_loc then return end

	local sound_cast = "rostik_q_fly"
	StopSoundOn(sound_cast, caster)

	local brew_time = (ExtraData and ExtraData.brew_time) or self.brew_time or 0
	rostik_q_throw.reflected_brew_time = brew_time
	local TRIGGERED = has_target and target:TriggerSpellAbsorb(self)
	rostik_q_throw.reflected_brew_time = nil
	if TRIGGERED then return end

	if caster:IsNull() or self:IsNull() then return end

	local max_brew = self:GetSpecialValueFor("brew_time")
	if max_brew <= 0 then max_brew = 1 end
	brew_time = math.max(0, math.min(brew_time, max_brew))
	local min_stun = self:GetSpecialValueFor("min_stun")
	local max_stun = self:GetSpecialValueFor("max_stun")
	local min_damage = self:GetSpecialValueFor("min_damage")
	local max_damage = self:GetSpecialValueFor("max_damage")
	local radius = self:GetSpecialValueFor("midair_explosion_radius")
	if radius <= 0 then radius = self:GetSpecialValueFor("radius") end
	local stun = (brew_time / max_brew) * (max_stun - min_stun) + min_stun
	local damage = (brew_time / max_brew) * (max_damage - min_damage) + min_damage
	local damageTable = {
		attacker = caster,
		damage = damage,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = self,
	}
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		hit_loc,
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE,
		0,
		false
	)

	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			damageTable.victim = enemy
			ApplyDamage(damageTable)
			if enemy and not enemy:IsNull() and enemy:IsAlive() and not caster:IsNull() and not self:IsNull() and stun > 0 then
				enemy:AddNewModifier(caster, self, "modifier_generic_stunned_lua", { duration = stun })
			end
		end
	end
	self:PlayEffects(hit_loc)
end

function rostik_q_throw:PlayEffects( location )
	if not location then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/rostik_q_exp.vpcf"
	local sound_cast = "rostik_q_exp"
	local effect_cast = ParticleManager:CreateParticle(particle_cast, PATTACH_WORLDORIGIN, nil)
	ParticleManager:SetParticleControl(effect_cast, 0, location)
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOnLocationWithCaster( location, sound_cast, caster )
end

modifier_rostik_q = class({})

function modifier_rostik_q:IsHidden() return true end
function modifier_rostik_q:IsDebuff() return false end
function modifier_rostik_q:IsStunDebuff() return false end
function modifier_rostik_q:IsPurgable() return false end
function modifier_rostik_q:RemoveOnDeath() return true end

function modifier_rostik_q:OnCreated( kv )
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		if IsServer() then self:Destroy() end
		return
	end
	self.min_stun = ability:GetSpecialValueFor( "min_stun" )
	self.max_stun = ability:GetSpecialValueFor( "max_stun" )
	self.min_damage = ability:GetSpecialValueFor( "min_damage" )
	self.max_damage = ability:GetSpecialValueFor( "max_damage" )
	self.radius = ability:GetSpecialValueFor( "radius" )
	self.fail_damage = ability:GetSpecialValueFor( "fail_damage" )
	if not IsServer() then return end
	self.damage_type = ability:GetAbilityDamageType()
	self.tick_interval = 0.5
	self.tick = (kv and kv.duration) or ability:GetSpecialValueFor( "brew_explosion" )
	if not self.tick or self.tick <= 0 then self.tick = 4.5 end
	self.tick_halfway = true
	self:StartIntervalThink( self.tick_interval )
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		EmitSoundOn( "rostik_q_start", parent )
		EmitSoundOn( "rostik_q_start_fitil", parent )
	end
end

function modifier_rostik_q:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_DEATH,
    }
end

function modifier_rostik_q:OnDeath(params)
    if not IsServer() then return end
    if not params or params.unit ~= self:GetParent() then return end
    if self._cleaned then return end
    self._cleaned = true

    local caster = self:GetCaster()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() then return end
    if not ability or ability:IsNull() then
        Rostik_CleanupThrow(caster)
        return
    end

    local max_brew = ability:GetSpecialValueFor("brew_time")
    if max_brew <= 0 then max_brew = 1 end
    local brew_time = math.min(GameRules:GetGameTime() - self:GetCreationTime(), max_brew)

    Rostik_ExplodeAt(caster, ability, parent:GetAbsOrigin(), brew_time)
    Rostik_CleanupThrow(caster)
end

function modifier_rostik_q:OnDestroy()
    if not IsServer() then return end

    local parent = self:GetParent()
    if parent and not parent:IsNull() then
        StopSoundOn("rostik_q_start", parent)
        StopSoundOn("rostik_q_start_fitil", parent)
    end

    if not self._cleaned then
        self._cleaned = true
        Rostik_CleanupThrow(self:GetCaster())
    end
end

function modifier_rostik_q:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end

	self.tick = self.tick - self.tick_interval
	if self.tick > 0 then
		self.tick_halfway = not self.tick_halfway
		self:PlayEffects2()
		return
	end

	self._cleaned = true
	self:StartIntervalThink( -1 )

	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	local damage_type = (valid_ability and valid_ability:GetAbilityDamageType()) or self.damage_type or DAMAGE_TYPE_MAGICAL
	local fail_damage = (valid_ability and valid_ability:GetSpecialValueFor( "fail_damage" )) or self.fail_damage or 30

	local damageTable = {
		attacker = caster,
		damage = self.max_damage or 0,
		damage_type = damage_type,
		ability = valid_ability,
	}
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		parent:GetAbsOrigin(), nil,
		self.radius or 400, DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0, 0, false
	)
	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			damageTable.victim = enemy
			ApplyDamage( damageTable )
			if enemy and not enemy:IsNull() and enemy:IsAlive() and not caster:IsNull() and (self.max_stun or 0) > 0 then
				local ab = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
				enemy:AddNewModifier(caster, ab, "modifier_generic_stunned_lua", { duration = self.max_stun })
			end
		end
	end

	self:PlayEffects1(parent)

	if not parent:IsNull() and parent:IsAlive() and not parent:IsInvulnerable() then
		damageTable.damage = fail_damage * parent:GetMaxHealth() * 0.01
		damageTable.victim = parent
		damageTable.damage_type = DAMAGE_TYPE_PURE
		damageTable.damage_flags = DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS
		damageTable.ability = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
		ApplyDamage( damageTable )
		if not parent:IsNull() and parent:IsAlive() and (self.max_stun or 0) > 0 then
			local ab = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
			parent:AddNewModifier(parent, ab, "modifier_generic_stunned_lua", { duration = self.max_stun })
		end
	end
	Rostik_CleanupThrow(caster)

	if not self:IsNull() then
		self:Destroy()
	end
end

function modifier_rostik_q:PlayEffects1( target )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/rostik_q_exp.vpcf"
	local sound_cast = "rostik_q_exp"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		target,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector(0,0,0),
		true
	)
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, target )
end

function modifier_rostik_q:PlayEffects2()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local particle_cast = "particles/rostik_q_timer.vpcf"
	local time = math.floor( self.tick )
	local mid = 1
	if self.tick_halfway then mid = 8 end
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_OVERHEAD_FOLLOW, parent )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( 1, time, mid ) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( 2, 0, 0 ) )
	if time<1 then
		ParticleManager:SetParticleControl( effect_cast, 2, Vector( 1, 0, 0 ) )
	end
	ParticleManager:ReleaseParticleIndex( effect_cast )
end