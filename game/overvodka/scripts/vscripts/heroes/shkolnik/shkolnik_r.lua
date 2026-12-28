LinkLuaModifier("modifier_shkolnik_r", "heroes/shkolnik/shkolnik_r", LUA_MODIFIER_MOTION_NONE)

shkolnik_r = class({})

function shkolnik_r:Precache( context )
    PrecacheResource( "particle", "particles/heroes/shkolnik/shkolnik_r_projectile.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/heroes/shkolnik_sounds.vsndevts", context )
end

function shkolnik_r:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function shkolnik_r:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function shkolnik_r:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_DIRECTIONAL + DOTA_ABILITY_BEHAVIOR_POINT
end

function shkolnik_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    self.point = self:GetCursorPosition()
    local sound_name = "drake_r_"..RandomInt(1,5)
    if not global_sounds_muted then
        EmitSoundOn(sound_name, caster)
    end
    self.modifier = caster:AddNewModifier(
        caster,
        self,
        "modifier_shkolnik_r",
        {
            duration = self:GetSpecialValueFor("duration"),
            point_x = self.point.x,
            point_y = self.point.y,
            sound_name = sound_name,
        }
    )
end

modifier_shkolnik_r = class ({})

function modifier_shkolnik_r:IsPurgable()
    return false
end

function modifier_shkolnik_r:OnCreated(kv)
    if not IsServer() then return end
    self.parent = self:GetParent()
    local ability = self:GetAbility()
    if not self.parent or self.parent:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    self.sound_name = kv and kv.sound_name or nil
    self.turn_rate = 120
    self.projectile_distance = ability:GetSpecialValueFor("distance")
    self.projectile_speed = ability:GetSpecialValueFor("speed")
    self.projectile_start_radius = ability:GetSpecialValueFor("starting_aoe")
    self.projectile_end_radius = ability:GetSpecialValueFor("final_aoe")

    local init_point
    if kv and kv.point_x ~= nil and kv.point_y ~= nil then
        init_point = Vector(kv.point_x, kv.point_y, 0)
    elseif ability.point then
        init_point = Vector(ability.point.x, ability.point.y, 0)
    else
        init_point = self.parent:GetAbsOrigin() + self.parent:GetForwardVector() * 100
    end
    self:SetDirection( init_point )
    self.current_dir = self.target_dir
    self.turn_speed = FrameTime()*self.turn_rate
    self.proj_time = 0
    self:StartIntervalThink(FrameTime())
    self:OnIntervalThink()
end

function modifier_shkolnik_r:OnRefresh(kv)
    if not IsServer() then return end
    self.parent = self:GetParent()
    local ability = self:GetAbility()
    if not self.parent or self.parent:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    self.sound_name = kv and kv.sound_name or nil
    self.projectile_distance = ability:GetSpecialValueFor("distance")
    self.projectile_speed = ability:GetSpecialValueFor("speed")
    self.projectile_start_radius = ability:GetSpecialValueFor("starting_aoe")
    self.projectile_end_radius = ability:GetSpecialValueFor("final_aoe")

    local init_point
    if kv and kv.point_x ~= nil and kv.point_y ~= nil then
        init_point = Vector(kv.point_x, kv.point_y, 0)
    elseif ability.point then
        init_point = Vector(ability.point.x, ability.point.y, 0)
    end
    if init_point then
        self:SetDirection( init_point )
        self.current_dir = self.target_dir
    end
    self.proj_time = 0
end

function modifier_shkolnik_r:OnDestroy()
    if not IsServer() then return end
end

function modifier_shkolnik_r:DeclareFunctions()
    return
    {
        MODIFIER_PROPERTY_DISABLE_TURNING,
        MODIFIER_PROPERTY_MOVESPEED_LIMIT,
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
    }
end

function modifier_shkolnik_r:GetModifierMoveSpeed_Limit()
    return 0.1
end

function modifier_shkolnik_r:GetModifierDisableTurning()
    return 1
end

function modifier_shkolnik_r:OnOrder( params )
    if not IsServer() then return end
    if not params then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or params.unit ~= parent then return end

    if params.order_type == DOTA_UNIT_ORDER_STOP or params.order_type == DOTA_UNIT_ORDER_HOLD_POSITION or params.order_type == DOTA_UNIT_ORDER_CONTINUE then
        if self.sound_name then
            StopSoundOn(self.sound_name, parent)
        end
        self:Destroy()
        if not parent:IsNull() then
            parent:Stop()
        end
        return
    end

    if  params.order_type==DOTA_UNIT_ORDER_MOVE_TO_POSITION or
        params.order_type==DOTA_UNIT_ORDER_MOVE_TO_DIRECTION
    then
        if params.new_pos then
            self:SetDirection( params.new_pos )
        end
    elseif 
        params.order_type==DOTA_UNIT_ORDER_MOVE_TO_TARGET or
        params.order_type==DOTA_UNIT_ORDER_ATTACK_TARGET
    then
        if params.target and not params.target:IsNull() then
            self:SetDirection( params.target:GetOrigin() )
        end
    end
end

function modifier_shkolnik_r:GetOverrideAnimation()
    return ACT_DOTA_CAST_ABILITY_6
end

function modifier_shkolnik_r:SetDirection( vec )
    if not vec or not self.parent or self.parent:IsNull() then return end
    local origin = self.parent:GetOrigin()
    local diff = Vector(vec.x - origin.x, vec.y - origin.y, 0)
    if diff:Length2D() < 0.01 then
        local fwd = self.parent:GetForwardVector()
        diff = Vector(fwd.x, fwd.y, 0)
        if diff:Length2D() < 0.01 then
            diff = Vector(1, 0, 0)
        end
    end
    self.target_dir = diff:Normalized()
    self.face_target = false
end

function modifier_shkolnik_r:TurnLogic()
    if self.face_target then return end
    if not self.parent or self.parent:IsNull() or not self.current_dir or not self.target_dir then return end
    local current_angle = VectorToAngles( self.current_dir ).y
    local target_angle = VectorToAngles( self.target_dir ).y
    local angle_diff = AngleDiff( current_angle, target_angle )
    local sign = -1
    if angle_diff<0 then sign = 1 end
    if math.abs( angle_diff )<1.1*self.turn_speed then
        self.current_dir = self.target_dir
        self.face_target = true
    else
        self.current_dir = RotatePosition( Vector(0,0,0), QAngle(0, sign*self.turn_speed, 0), self.current_dir )
    end
    local a = self.parent:IsCurrentlyHorizontalMotionControlled()
    local b = self.parent:IsCurrentlyVerticalMotionControlled()
    if not (a or b) then
        self.parent:SetForwardVector( self.current_dir )
    end
end

function modifier_shkolnik_r:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive()
        or not caster or caster:IsNull()
        or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    if caster:HasShard() then
        self:TurnLogic()
    end

    self.proj_time = self.proj_time + FrameTime()

    if self.proj_time >= 0.25 then
        self.proj_time = 0
        local projectile_direction = parent:GetForwardVector()
        projectile_direction.z = 0
        if projectile_direction:Length2D() > 0.01 then
            projectile_direction = projectile_direction:Normalized()
        else
            projectile_direction = Vector(1, 0, 0)
        end
        local info = 
        {
            Source = caster,
            Ability = ability,
            vSpawnOrigin = caster:GetAbsOrigin(),
            fDistance = self.projectile_distance,
            fStartRadius = self.projectile_start_radius,
            fEndRadius = self.projectile_end_radius,
            bHasFrontalCone = false,
            vVelocity = projectile_direction * self.projectile_speed,
            bDeleteOnHit = false,
            bReplaceExisting = false,
            iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY,
            iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
            iUnitTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
            bProvidesVision = false,
        }
        ability:PlayProjectile( info )
        ProjectileManager:CreateLinearProjectile(info)
    end
end

function modifier_shkolnik_r:CheckState()
    local caster = self:GetCaster()
    local no_shard = not (caster and not caster:IsNull() and caster.HasShard and caster:HasShard())
    return {
        [MODIFIER_STATE_DISARMED] = true,
        [MODIFIER_STATE_ROOTED] = true,
        [MODIFIER_STATE_SILENCED] = no_shard,
        [MODIFIER_STATE_MUTED] = no_shard,
    }
end

function shkolnik_r:PlayProjectile( info )
    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not info then return end
    local effect_cast = ParticleManager:CreateParticle("particles/heroes/shkolnik/shkolnik_r_projectile.vpcf", PATTACH_CUSTOMORIGIN, nil)
    ParticleManager:SetParticleControl( effect_cast, 0, caster:GetOrigin() )
    ParticleManager:SetParticleControlForward( effect_cast, 0, caster:GetForwardVector() )
    ParticleManager:SetParticleControl( effect_cast, 1, info.vVelocity )
    ParticleManager:SetParticleAlwaysSimulate( effect_cast )
	ParticleManager:SetParticleShouldCheckFoW( effect_cast, false )
    ParticleManager:ReleaseParticleIndex( effect_cast )
end

function shkolnik_r:OnProjectileHit( target, location )
    if not IsServer() then return end
    if not target or target:IsNull() or not target:IsAlive() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local damage = self:GetSpecialValueFor("damage")
    if target:HasModifier("modifier_black_king_bar_immune") or target:IsMagicImmune() or target:IsDebuffImmune() then damage = damage * 0.2 end
    local damageTable = 
    {
        victim          = target,
        damage          = damage,
        damage_type     = DAMAGE_TYPE_MAGICAL,
        attacker        = caster,
        ability         = self
    }
    
    ApplyDamage(damageTable)
end