LinkLuaModifier("modifier_invincible_w", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_HORIZONTAL)
LinkLuaModifier("modifier_invincible_w_debuff", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_invincible_w_end", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_invincible_w_start", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_invincible_w_visual", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_generic_knockback_invincible_knockback_cooldown", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier("modifier_invincible_w_buff_attack_speed", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_invincible_w_buff_attack", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_invincible_w_creep_damage", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_generic_knockback_invincible", "heroes/invincible/invincible_w", LUA_MODIFIER_MOTION_BOTH)

local INVINCIBLE_LOCKED_ABILITIES = {
    "invincible_q",
    "invincible_w",
    "invincible_e",
    "invincible_r",
}

local KNOCKBACK_STUN_EXCLUSIVE = {
    ["modifier_invincible_w"] = true,
    ["modifier_invincible_w_end"] = true,
    ["modifier_invincible_w_start"] = true,
    ["modifier_generic_knockback_invincible"] = true,
}

local function SetInvincibleAbilitiesActivated(unit, activated)
    if not IsValid(unit) then return end
    for _, name in ipairs(INVINCIBLE_LOCKED_ABILITIES) do
        local ab = unit:FindAbilityByName(name)
        if IsValid(ab) then
            ab:SetActivated(activated)
        end
    end
end

local function SafeNormalize2D(vec, fallback)
    local v = Vector(vec.x, vec.y, 0)
    if v:Length2D() < 1e-3 then
        if fallback then
            v = Vector(fallback.x, fallback.y, 0)
        end
    end
    if v:Length2D() < 1e-3 then
        return Vector(1, 0, 0)
    end
    return v:Normalized()
end

invincible_w = class({})

function invincible_w:Precache(context)
    PrecacheResource( "particle", 'particles/sxssss/drow_banshee_wail_parent.vpcf', context )
    PrecacheResource( "particle", 'particles/sxssss/drow_banshee_wail_explosion.vpcf', context )
    PrecacheResource( "particle", 'particles/generic_gameplay/generic_stunned.vpcf', context )
    PrecacheResource( "soundfile", "soundevents/heroes/invincible_sounds.vsndevts", context )
end

function invincible_w:GetAbilityTextureName()
    local caster = self:GetCaster()
    if IsValid(caster) and caster:HasArcana() then
        return "invincible_w_arcana"
    end
    return "invincible_w"
end

function invincible_w:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not IsValid(caster) or not caster:IsAlive() then return end

    caster:StartGesture(ACT_DOTA_POOF_END)
    EmitSoundOn("invincible_w_start", caster)
    local start_mod = caster:AddNewModifier(caster, self, "modifier_invincible_w_start", {duration = 0.8})

    local direction = SafeNormalize2D(caster:GetForwardVector() * -1, Vector(-1, 0, 0))
    local knockback = caster:AddNewModifier( caster, self, "modifier_generic_knockback_invincible", { direction_x = direction.x, direction_y = direction.y, distance = 150, height = 20, duration = 0.35 })

    if not IsValid(knockback) then
        if IsValid(start_mod) then
            start_mod.interrupt = true
            start_mod:Destroy()
        end
        return
    end

    local ability = self
    local callback = function( bInterrupted )
        if bInterrupted then return end
        if not IsValid(caster, ability) or not caster:IsAlive() then return end
        local cur_start = caster:FindModifierByName("modifier_invincible_w_start")
        if not IsValid(cur_start) or cur_start.interrupt then return end

        cur_start.hop2_timer = Timers:CreateTimer(FrameTime(), function()
            if IsValid(cur_start) then
                cur_start.hop2_timer = nil
            end
            if not IsValid(caster, ability) or not caster:IsAlive() then return end
            local active_start = caster:FindModifierByName("modifier_invincible_w_start")
            if not IsValid(active_start) or active_start.interrupt then return end

            caster:StartGesture(ACT_DOTA_POOF_END)
            local direction_f = SafeNormalize2D(caster:GetForwardVector(), Vector(1, 0, 0))
            local hop2 = caster:AddNewModifier( caster, ability, "modifier_generic_knockback_invincible", { direction_x = direction_f.x, direction_y = direction_f.y, distance = 380, height = 50, duration = 0.35, check_target = 1 })
            if not IsValid(hop2) then
                active_start.interrupt = true
                active_start:Destroy()
            end
        end)
    end

    knockback:SetEndCallback( callback )
end

modifier_invincible_w_start = class({})
function modifier_invincible_w_start:IsPurgable() return false end
function modifier_invincible_w_start:IsHidden() return true end

function modifier_invincible_w_start:OnCreated()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.fly_duration = ability:GetSpecialValueFor("duration")
    end
    SetInvincibleAbilitiesActivated(caster, false)
    self.interrupt = false
end

function modifier_invincible_w_start:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_DISABLE_TURNING,
    }
end

function modifier_invincible_w_start:GetModifierDisableTurning( params )
	return 1
end

function modifier_invincible_w_start:OnDestroy()
    if not IsServer() then return end
    if self.hop2_timer then
        Timers:RemoveTimer(self.hop2_timer)
        self.hop2_timer = nil
    end
    local caster = self:GetCaster()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    SetInvincibleAbilitiesActivated(caster, true)
    if self.interrupt then return end
    if not IsValid(parent, caster, ability) or not parent:IsAlive() then return end

    local fly_duration = ability:GetSpecialValueFor("duration")
    if fly_duration <= 0 then
        fly_duration = self.fly_duration or 0
    end
    if fly_duration <= 0 then return end

    local w_mod = parent:AddNewModifier(caster, ability, "modifier_invincible_w", {duration = fly_duration})
    if IsValid(w_mod) then
        parent:AddNewModifier(caster, ability, "modifier_invincible_w_visual", {duration = fly_duration + 0.5})
    end
end

function modifier_invincible_w_start:CheckState()
    return
    {
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
        [MODIFIER_STATE_DISARMED] = true,
        --[MODIFIER_STATE_SILENCED] = true,
        --[MODIFIER_STATE_MUTED] = true,
        [MODIFIER_STATE_STUNNED] = true,
    }
end

modifier_invincible_w = class({})

function modifier_invincible_w:IsPurgable() return false end
function modifier_invincible_w:IsPurgeException() return false end

function modifier_invincible_w:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_DISABLE_TURNING,
    }
end

function modifier_invincible_w:CheckState()
    return
    {
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_UNTARGETABLE_ENEMY] = true,
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
        [MODIFIER_STATE_DISARMED] = true,
        --[MODIFIER_STATE_SILENCED] = true,
        --[MODIFIER_STATE_MUTED] = true,
    }
end

function modifier_invincible_w:GetModifierDisableTurning( params )
	return 1
end

function modifier_invincible_w:OnCreated( kv )
	if not IsServer() then return end

    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(parent, caster, ability) then
        self.motion_failed = true
        self:Destroy()
        return
    end

    SetInvincibleAbilitiesActivated(caster, false)
    parent:RemoveGesture(ACT_DOTA_POOF_END)
    parent:StartGesture(ACT_DOTA_CAST_ABILITY_2)
	self.flCreationTime = GameRules:GetDOTATime( false, true )
	self.max_speed = ability:GetSpecialValueFor("speed")
	if self.max_speed <= 0 then
		self.max_speed = 1100
	end
	self.duration_slow = ability:GetSpecialValueFor("duration_slow")
	self.end_delay = ability:GetSpecialValueFor("end_delay")
	self.acceleration = 350
	self.deceleration = 500
	self.turn_rate_min = 360
	self.turn_rate_max = 360
	self.impact_radius = 150
	self.impact_stun = 0
	self.base_damage = 0
	self.damage_per_level = 0
	self.knockback_distance = 150
	self.knockback_duration = 0
	self.flCurrentSpeed = self.max_speed
	self.flDespawnTime = 0.5
	self.nTreeDestroyRadius = 75
	self.bMaxSpeedNotified = false
	self.bCrashScheduled = false
	self.hCrashScheduledUnit = nil
	self.friendly_tick = 0

	local vDir = SafeNormalize2D(parent:GetForwardVector(), Vector(1, 0, 0))
	local angles = VectorAngles( vDir )
	parent.flDesiredYaw = angles.y
	if self:ApplyHorizontalMotionController() == false then
		self.motion_failed = true
		self:Destroy()
		return
	end
	self.motion_applied = true
	self:StartIntervalThink( FrameTime() )
end

function modifier_invincible_w:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent, caster) or not parent:IsAlive() then
        self:Destroy()
        return
    end

    self.friendly_tick = (self.friendly_tick or 0) + 1
    if self.friendly_tick % 2 == 1 then
        local caster_origin = caster:GetAbsOrigin()
        local ability = self:GetAbility()
        local friendlys = FindUnitsInRadius(caster:GetTeamNumber(), caster_origin, nil, 100, DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO, 0, FIND_CLOSEST, false)
        for _, friendly in pairs(friendlys) do
            if IsValid(friendly) and friendly ~= caster and not friendly:HasModifier("modifier_generic_knockback_invincible_knockback_cooldown") then
                local direction = SafeNormalize2D(friendly:GetAbsOrigin() - caster_origin, caster:GetForwardVector())
                friendly:AddNewModifier(
                    caster,
                    ability,
                    "modifier_generic_knockback_lua",
                    {
                        direction_x = direction.x,
                        direction_y = direction.y,
                        distance = 70,
                        duration = 0.1,
                    }
                )
                friendly:AddNewModifier(friendly, nil, "modifier_generic_knockback_invincible_knockback_cooldown", {duration = 0.4})
            end
        end
    end

    self:CheckEnemies(100)
end

function modifier_invincible_w:CheckEnemies(radius)
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(parent, caster) then return end

    local duration_slow = IsValid(ability) and ability:GetSpecialValueFor("duration_slow") or (self.duration_slow or 0)
    local caster_origin = caster:GetAbsOrigin()
    local enemies = FindUnitsInRadius(caster:GetTeamNumber(), caster_origin, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, FIND_CLOSEST, false)

	for _, target in pairs(enemies) do
        if IsValid(target) and target:IsAlive() and target:IsHero() then
            local target_origin = target:GetAbsOrigin()
            local remaining = math.max(0, self:GetRemainingTime())
            if duration_slow > 0 then
                target:AddNewModifier(caster, ability, "modifier_invincible_w_debuff", {duration = duration_slow})
            end
            local modifier = caster:AddNewModifier( caster, ability, "modifier_invincible_w_buff_attack", {} )
            caster:PerformAttack( target, true, true, true, false, false, false, true )
            if IsValid(caster) then
                EmitSoundOn("invincible_w_hit", caster)
            end
            if IsValid(modifier) then
                modifier:Destroy()
            end
            if IsValid(caster) and caster:IsAlive() then
                caster:AddNewModifier( caster, ability, "modifier_invincible_w_buff_attack_speed", {duration = remaining + 0.3} )
            end
            self.enemy = true
            self:Destroy()
            if IsValid(parent, caster) and caster:IsAlive() then
                local victim_forward_vector = SafeNormalize2D(target_origin - caster_origin, parent:GetForwardVector())
                local attacker_new = GetGroundPosition(target_origin + victim_forward_vector * 175, parent)
                caster:SetAbsOrigin(attacker_new)
                FindClearSpaceForUnit(caster, attacker_new, true)
                caster:SetForwardVector(victim_forward_vector)
                if IsValid(target) and target:IsAlive() then
                    caster:MoveToTargetToAttack(target)
                end
            end
            return
        end
    end

    for _, target in pairs(enemies) do
        if not IsValid(self, caster) or not caster:IsAlive() then break end
        if IsValid(target) and target:IsAlive() and not target:IsHero() and not target:HasModifier("modifier_invincible_w_creep_damage") then
            if duration_slow > 0 then
                target:AddNewModifier(caster, ability, "modifier_invincible_w_debuff", {duration = duration_slow})
            end
            target:AddNewModifier(caster, ability, "modifier_invincible_w_creep_damage", {duration = 0.25})
            caster:PerformAttack( target, true, true, true, false, false, false, true )
        end
    end
end

function modifier_invincible_w:OnOrder( params )
	if not IsServer() then return end
	local parent = self:GetParent()
	if not params or not IsValid(parent) then return end
	if params.unit == parent then
		local validMoveOrders =
		{
			[DOTA_UNIT_ORDER_ATTACK_TARGET] = true,
			[DOTA_UNIT_ORDER_MOVE_TO_TARGET] = true,
			[DOTA_UNIT_ORDER_MOVE_TO_POSITION] = true,
			[DOTA_UNIT_ORDER_ATTACK_MOVE] = true,
			[DOTA_UNIT_ORDER_PICKUP_ITEM] = true,
			[DOTA_UNIT_ORDER_PICKUP_RUNE] = true,
		}
		if validMoveOrders[params.order_type] then
			local vTargetPos = params.new_pos
			if IsValid(params.target) then
				vTargetPos = params.target:GetAbsOrigin()
			end
			if not vTargetPos then return end
			local vMountOrigin = parent:GetOrigin()
			if self.angle_correction ~= nil and self.angle_correction > 0 then
				local flOrderDist = (vMountOrigin - vTargetPos):Length2D()
				vMountOrigin = vMountOrigin + parent:GetForwardVector() * math.min(self.angle_correction, flOrderDist * 0.75)
			end
			local vDir = vTargetPos - vMountOrigin
			vDir.z = 0
			if vDir:Length2D() < 1e-3 then return end
			vDir = vDir:Normalized()
			local angles = VectorAngles( vDir )
			parent.flDesiredYaw = angles.y
		end
	end
end

function modifier_invincible_w:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	local ability = self:GetAbility()

	SetInvincibleAbilitiesActivated(caster, true)

	if not IsValid(parent) then return end

    parent:RemoveGesture(ACT_DOTA_CAST_ABILITY_2)
    parent:StartGesture(ACT_DOTA_SPAWN)
	if self.motion_applied then
		parent:RemoveHorizontalMotionController( self )
	end

	local end_delay = IsValid(ability) and ability:GetSpecialValueFor("end_delay") or (self.end_delay or 0)
    if self.enemy == nil and not self.motion_failed and parent:IsAlive() and end_delay > 0 then
        local end_mod = parent:AddNewModifier(
            IsValid(caster) and caster or parent,
            ability,
            "modifier_invincible_w_end",
            {
                duration = end_delay,
                speed = self.flCurrentSpeed or self.max_speed or 1100,
                end_delay = end_delay,
            }
        )
        if not IsValid(end_mod) then
            parent:RemoveModifierByName("modifier_invincible_w_visual")
            FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
        end
    else
        local modifier_invincible_w_visual = parent:FindModifierByName("modifier_invincible_w_visual")
        if IsValid(modifier_invincible_w_visual) then
            modifier_invincible_w_visual:Destroy()
        end
        if self.enemy == nil then
            FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
        end
    end
end

function modifier_invincible_w:UpdateHorizontalMotion( me, dt )
	if not IsServer() or not IsValid(me) then return end
	local curAngles = me:GetAnglesAsVector()
	local desiredYaw = me.flDesiredYaw or curAngles.y
	local flAngleDiff = AngleDiff( desiredYaw, curAngles.y ) or 0
	local flTurnAmount = dt * ( self.turn_rate_min + self:GetSpeedMultiplier() * ( self.turn_rate_max - self.turn_rate_min ) )
	if self.flLastCrashTime ~= nil and GameRules:GetDOTATime(false, true) - self.flLastCrashTime <= 2.0 then
		flTurnAmount = flTurnAmount * 1.5
	end
	flTurnAmount = math.min( flTurnAmount, math.abs( flAngleDiff ) )
	if flAngleDiff < 0.0 then
		flTurnAmount = flTurnAmount * -1
	end
	if flAngleDiff ~= 0.0 then
		curAngles.y = curAngles.y + flTurnAmount
		me:SetAbsAngles( curAngles.x, curAngles.y, curAngles.z )
	end
	local flMaxSpeed = self.max_speed
	local flAcceleration = self.acceleration or -self.deceleration
	self.flCurrentSpeed = math.max( math.min( self.flCurrentSpeed + ( dt * flAcceleration ), flMaxSpeed ), 0 )
	local vNewPos = me:GetOrigin() + me:GetForwardVector() * ( dt * self.flCurrentSpeed )
	vNewPos = GetGroundPosition( vNewPos, me )
	me:SetOrigin( vNewPos )
end

function modifier_invincible_w:OnHorizontalMotionInterrupted()
	if not IsServer() then return end
	self:Destroy()
end

function modifier_invincible_w:GetSpeedMultiplier()
	if not self.max_speed or self.max_speed <= 0 then
		return 1.0
	end
	return 0.5 + 0.5 * (self.flCurrentSpeed / self.max_speed)
end

modifier_invincible_w_debuff = class({})

function modifier_invincible_w_debuff:IsHidden() return false end
function modifier_invincible_w_debuff:IsDebuff() return true end
function modifier_invincible_w_debuff:IsPurgable() return true end

function modifier_invincible_w_debuff:OnCreated()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.slow = ability:GetSpecialValueFor("slow_enemy")
    end
end

function modifier_invincible_w_debuff:OnRefresh()
    self:OnCreated()
end

function modifier_invincible_w_debuff:DeclareFunctions()
    return
    {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE
    }
end

function modifier_invincible_w_debuff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if IsValid(ability) then
        return ability:GetSpecialValueFor("slow_enemy")
    end
    return self.slow or 0
end

modifier_invincible_w_end = class({})
function modifier_invincible_w_end:IsHidden() return true end
function modifier_invincible_w_end:IsPurgeException() return false end
function modifier_invincible_w_end:IsPurgable() return false end
function modifier_invincible_w_end:CheckState()
    return
    {
        [MODIFIER_STATE_STUNNED] = true
    }
end

function modifier_invincible_w_end:OnCreated(kv)
    if not IsServer() then return end
    kv = kv or {}
    local parent = self:GetParent()
    if not IsValid(parent) then
        self:Destroy()
        return
    end
    parent:RemoveModifierByName("modifier_invincible_w_visual")
    parent:RemoveGesture(ACT_DOTA_POOF_END)
    parent:StartGestureWithPlaybackRate(ACT_DOTA_SPAWN, 1.0)
    local ability = self:GetAbility()
    self.speed = tonumber(kv.speed) or (IsValid(ability) and ability:GetSpecialValueFor("speed") or 0)
    self.end_delay = tonumber(kv.end_delay) or (IsValid(ability) and ability:GetSpecialValueFor("end_delay") or 0)
    if self.speed <= 0 or self.end_delay <= 0 then
        self:Destroy()
        return
    end
    self:StartIntervalThink(FrameTime())
end

function modifier_invincible_w_end:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) or not parent:IsAlive() then
        self:Destroy()
        return
    end
    if not self.end_delay or self.end_delay <= 0 then
        self:Destroy()
        return
    end
    self.speed = self.speed - (self.speed / self.end_delay * 0.01)
    if self.speed <= 0 then self:Destroy() return end
    local origin = parent:GetAbsOrigin() + parent:GetForwardVector() * self.speed * 0.01
    origin = GetGroundPosition(origin, parent)
    parent:SetAbsOrigin(origin)
end

function modifier_invincible_w_end:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) then
        FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
    end
end

modifier_invincible_w_visual = class({})
function modifier_invincible_w_visual:IsHidden() return true end
function modifier_invincible_w_visual:IsPurgable() return false end
function modifier_invincible_w_visual:IsPurgeException() return false end

function modifier_invincible_w_visual:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) then return end
    self.fx_timer = Timers:CreateTimer(FrameTime(), function()
        self.fx_timer = nil
        if not IsValid(self, parent) or not parent:IsAlive() then return end
        local origin = parent:GetOrigin()
        self.particle = ParticleManager:CreateParticle("particles/sxssss/drow_banshee_wail_parent.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
        ParticleManager:SetParticleControlEnt( self.particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", origin, true )
        ParticleManager:SetParticleControlEnt( self.particle, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", origin, true )
        self:AddParticle(self.particle, false, false, -1, false, false)

        local particle = ParticleManager:CreateParticle("particles/sxssss/drow_banshee_wail_explosion.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
        ParticleManager:SetParticleControlEnt( particle, 3, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", origin, true )
        ParticleManager:ReleaseParticleIndex(particle)
        parent:EmitSound("invincible_w_fly")
    end)
end

function modifier_invincible_w_visual:OnDestroy()
    if not IsServer() then return end
    if self.fx_timer then
        Timers:RemoveTimer(self.fx_timer)
        self.fx_timer = nil
    end
    local parent = self:GetParent()
    if not IsValid(parent) then return end
    parent:StopSound("invincible_w_fly")
    local particle = ParticleManager:CreateParticle("particles/sxssss/drow_banshee_wail_explosion.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControlEnt( particle, 3, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetOrigin(), true )
    ParticleManager:ReleaseParticleIndex(particle)
end

function modifier_invincible_w_visual:CheckState()
    return
    {
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_UNTARGETABLE_ENEMY] = true,
    }
end

modifier_generic_knockback_invincible_knockback_cooldown = class({})
function modifier_generic_knockback_invincible_knockback_cooldown:IsHidden() return true end
function modifier_generic_knockback_invincible_knockback_cooldown:IsPurgable() return false end
function modifier_generic_knockback_invincible_knockback_cooldown:IsPurgeException() return false end

modifier_invincible_w_buff_attack = class({})
function modifier_invincible_w_buff_attack:IsHidden()
	return true
end
function modifier_invincible_w_buff_attack:IsPurgable()
	return false
end
function modifier_invincible_w_buff_attack:OnCreated()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.damage_pct = ability:GetSpecialValueFor("damage_from_attack") - 100
    end
end
function modifier_invincible_w_buff_attack:OnRefresh()
    self:OnCreated()
end
function modifier_invincible_w_buff_attack:DeclareFunctions()
	local funcs = 
	{
		MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE,
	}

	return funcs
end
function modifier_invincible_w_buff_attack:GetModifierDamageOutgoing_Percentage( params )
	if IsServer() then
		local ability = self:GetAbility()
		if IsValid(ability) then
			return ability:GetSpecialValueFor( "damage_from_attack" ) - 100
		end
		return self.damage_pct or 0
	end
end

modifier_invincible_w_buff_attack_speed = class({})

function modifier_invincible_w_buff_attack_speed:IsPurgable() return false end

function modifier_invincible_w_buff_attack_speed:OnCreated()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.bonus_as = ability:GetSpecialValueFor("buff_attack_speed")
    end
end

function modifier_invincible_w_buff_attack_speed:OnRefresh()
    self:OnCreated()
end

function modifier_invincible_w_buff_attack_speed:CheckState()
    return
    {
        [MODIFIER_STATE_UNTARGETABLE_ENEMY] = true,
        -- [MODIFIER_STATE_UNSELECTABLE] = true,
    }
end

function modifier_invincible_w_buff_attack_speed:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT
    }
end

function modifier_invincible_w_buff_attack_speed:GetModifierAttackSpeedBonus_Constant()
    local ability = self:GetAbility()
    if IsValid(ability) then
        return ability:GetSpecialValueFor("buff_attack_speed")
    end
    return self.bonus_as or 0
end

modifier_invincible_w_creep_damage = class({})
function modifier_invincible_w_creep_damage:IsHidden() return true end

modifier_generic_knockback_invincible = class({})

function modifier_generic_knockback_invincible:IsHidden() return true end
function modifier_generic_knockback_invincible:IsPurgable() return false end
function modifier_generic_knockback_invincible:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_generic_knockback_invincible:OnCreated( kv )
	if IsServer() then
		kv = kv or {}
		local parent = self:GetParent()
		if not IsValid(parent) then
			self:Destroy()
			return
		end
		self.parent = parent
		self.distance = tonumber(kv.distance) or 0
        self.check_target = tonumber(kv.check_target) or 0
		self.height = tonumber(kv.height) or -1
		self.duration = tonumber(kv.duration) or 0
		if kv.direction_x and kv.direction_y then
			self.direction = SafeNormalize2D(Vector(tonumber(kv.direction_x) or 0, tonumber(kv.direction_y) or 0, 0), -parent:GetForwardVector())
		else
			self.direction = SafeNormalize2D(-parent:GetForwardVector(), Vector(1, 0, 0))
		end
		self.tree = tonumber(kv.tree_destroy_radius) or parent:GetHullRadius()

		local ability = self:GetAbility()
		if IsValid(ability) then
			self.duration_slow = ability:GetSpecialValueFor("duration_slow")
			self.fly_duration = ability:GetSpecialValueFor("duration")
		end

		if kv.IsStun then self.stun = kv.IsStun==1 else self.stun = false end
		if kv.IsFlail then self.flail = kv.IsFlail==1 else self.flail = true end
		if self.duration <= 0 then
			self:Destroy()
			return
		end
		self.origin = self.parent:GetOrigin()
		self.hVelocity = self.distance/self.duration
		local half_duration = self.duration/2
		self.gravity = 2*self.height/(half_duration*half_duration)
		self.vVelocity = self.gravity*half_duration
		if self.distance>0 then
			if self:ApplyHorizontalMotionController() == false then
				self.interrupted = true
				self:Destroy()
				return
			end
			self.h_motion_applied = true
		end
		if self.height>=0 then
			if self:ApplyVerticalMotionController() == false then
				self.interrupted = true
				self:Destroy()
				return
			end
			self.v_motion_applied = true
		end
		if self.flail then
			self:SetStackCount( 1 )
		elseif self.stun then
			self:SetStackCount( 2 )
		end
	else
		self.anim = self:GetStackCount()
		self:SetStackCount( 0 )
	end
end

function modifier_generic_knockback_invincible:OnDestroy()
	if not IsServer() then return end

	local parent = self:GetParent()
	if IsValid(parent) then
		if self.h_motion_applied then
			parent:RemoveHorizontalMotionController(self)
		end
		if self.v_motion_applied then
			parent:RemoveVerticalMotionController(self)
			if not self.hit_enemy and not self.external_interrupt then
				local pos = parent:GetOrigin()
				pos.z = GetGroundHeight(pos, parent)
				parent:SetOrigin(pos)
			end
		end

		if not self.interrupted then
			if self.tree and self.tree > 0 then
				GridNav:DestroyTreesAroundPoint( parent:GetOrigin(), self.tree, true )
			end
		end

		if self.interrupted then
			local modifier_invincible_w_start = parent:FindModifierByName("modifier_invincible_w_start")
			if IsValid(modifier_invincible_w_start) then
				modifier_invincible_w_start.interrupt = true
				modifier_invincible_w_start:Destroy()
			end
		end
	end

	if self.EndCallback then
		local cb = self.EndCallback
		self.EndCallback = nil
		cb( self.interrupted )
	end
end

function modifier_generic_knockback_invincible:SetEndCallback( func ) 
	self.EndCallback = func
end

function modifier_generic_knockback_invincible:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
	}
end

function modifier_generic_knockback_invincible:UpdateHorizontalMotion( me, dt )
	if not IsServer() or not IsValid(me) then return end
	if not self.duration or self.duration <= 0 then
		self:Destroy()
		return
	end
	local target = self.direction*self.distance*(dt/self.duration)
    if self:GetRemainingTime() <= 0.3 then
        if self.check_target == 1 then
            if self:CheckEnemies(100) then
                return
            end
        end
    end
    if self:CheckStun(me) or me:IsSilenced() then
        local caster = self:GetCaster()
        self.interrupted = true
        self:Destroy()
        if IsValid(caster) then
            local invincible_w = caster:FindAbilityByName("invincible_w")
            if IsValid(invincible_w) then
                invincible_w:EndCooldown()
            end
        end
        return
    end

	me:SetOrigin( me:GetOrigin() + target )
end

function modifier_generic_knockback_invincible:CheckStun(parent)
    if not IsValid(parent) then return false end
    for _, mod in pairs(parent:FindAllModifiers()) do
        if IsValid(mod) and KNOCKBACK_STUN_EXCLUSIVE[mod:GetName()] == nil then
            local tables = {}
            mod:CheckStateToTable(tables)
            for state_name, state_val in pairs(tables) do
                if state_val and tostring(state_name) == tostring(MODIFIER_STATE_STUNNED) then
                    return true
                end
            end
        end
    end
    return false
end

function modifier_generic_knockback_invincible:CheckEnemies(radius)
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(parent, caster) then return false end

    local duration_slow = IsValid(ability) and ability:GetSpecialValueFor("duration_slow") or (self.duration_slow or 0)
    local fly_duration = IsValid(ability) and ability:GetSpecialValueFor("duration") or (self.fly_duration or 0)
    local caster_origin = caster:GetAbsOrigin()
    local enemies = FindUnitsInRadius(caster:GetTeamNumber(), caster_origin, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO, 0, FIND_CLOSEST, false)
	for _, target in pairs(enemies) do
        if IsValid(target) and target:IsAlive() then
            local target_origin = target:GetAbsOrigin()
            if duration_slow > 0 then
                target:AddNewModifier(caster, ability, "modifier_invincible_w_debuff", {duration = duration_slow})
            end
            local modifier = caster:AddNewModifier( caster, ability, "modifier_invincible_w_buff_attack", {} )
            caster:PerformAttack( target, true, true, true, false, false, false, true )
            if IsValid(modifier) then
                modifier:Destroy()
            end
            self.interrupted = true
            self.hit_enemy = true
            self:Destroy()
            if IsValid(parent, caster) and caster:IsAlive() then
                local victim_forward_vector = SafeNormalize2D(target_origin - caster_origin, parent:GetForwardVector())
                local attacker_new = GetGroundPosition(target_origin + victim_forward_vector * 175, parent)
                caster:SetAbsOrigin(attacker_new)
                FindClearSpaceForUnit(caster, attacker_new, true)
                caster:SetForwardVector(victim_forward_vector)
                if IsValid(target) and target:IsAlive() then
                    caster:MoveToTargetToAttack(target)
                end
                caster:AddNewModifier( caster, ability, "modifier_invincible_w_buff_attack_speed", {duration = fly_duration + 0.3} )
            end
            return true
        end
    end
    return false
end

function modifier_generic_knockback_invincible:OnHorizontalMotionInterrupted()
	if IsServer() then
		self.interrupted = true
		self.external_interrupt = true
		self:Destroy()
	end
end

function modifier_generic_knockback_invincible:UpdateVerticalMotion( me, dt )
	if not IsServer() or not IsValid(me) then return end
	local pos = me:GetOrigin() + Vector( 0, 0, self.vVelocity * dt )
	local ground_z = GetGroundHeight(pos, me)
	if pos.z < ground_z then
		pos.z = ground_z
	end
	me:SetOrigin( pos )
	self.vVelocity = self.vVelocity - self.gravity * dt
end

function modifier_generic_knockback_invincible:OnVerticalMotionInterrupted()
	if IsServer() then
		self.interrupted = true
		self.external_interrupt = true
		self:Destroy()
	end
end

function modifier_generic_knockback_invincible:GetEffectName()
	if not IsServer() then return end
	if self.stun then
		return "particles/generic_gameplay/generic_stunned.vpcf"
	end
end

function modifier_generic_knockback_invincible:GetEffectAttachType()
	if not IsServer() then return end
	return PATTACH_OVERHEAD_FOLLOW
end