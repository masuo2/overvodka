LinkLuaModifier( "modifier_azazin_q_pull",           "heroes/azazin/azazin_q", LUA_MODIFIER_MOTION_HORIZONTAL )
LinkLuaModifier( "modifier_azazin_q_tree_walk_aura", "heroes/azazin/azazin_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_azazin_q_tree_walk",      "heroes/azazin/azazin_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_azazin_tether_aura",      "heroes/azazin/azazin_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_azazin_tether",           "heroes/azazin/azazin_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_azazin_q_hook",           "heroes/azazin/azazin_q", LUA_MODIFIER_MOTION_HORIZONTAL )
LinkLuaModifier( "modifier_azazin_q_hook_self",      "heroes/azazin/azazin_q", LUA_MODIFIER_MOTION_NONE )

azazin_q = class({})

local function SpawnAzazinTreeRing( caster, ability, point, ring_radius, ring_duration, has_shard, has_tether, team )
    if not IsServer() then return end
    if not point or not ring_duration or ring_duration <= 0 then return end
    ring_radius = ring_radius or 450
    local num_trees = 24
    for i = 1, num_trees do
        local angle = math.rad((360 / num_trees) * i)
        local treePos = point + Vector(math.cos(angle), math.sin(angle), 0) * ring_radius
        CreateTempTreeWithModel(treePos, ring_duration, "models/props_tree/ti7/ggbranch.vmdl")
    end
    GridNav:DestroyTreesAroundPoint( point, math.max(0, ring_radius - 50), false )

    local valid_caster = (caster and not caster:IsNull()) and caster or nil
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    local caster_team = team or (valid_caster and valid_caster:GetTeamNumber())
    if caster_team then
        AddFOWViewer(caster_team, point, ring_radius, ring_duration, false)
        if valid_caster then
            if has_shard then
                CreateModifierThinker(valid_caster, valid_ability, "modifier_azazin_q_tree_walk_aura", { duration = ring_duration, radius = ring_radius }, point, caster_team, false)
            end
            if has_tether then
                CreateModifierThinker(valid_caster, valid_ability, "modifier_azazin_tether_aura", { duration = ring_duration, radius = ring_radius }, point, caster_team, false)
            end
        end
    end
end

function azazin_q:Precache( context )
    PrecacheResource( "particle", "particles/heroes/azazin/azazin_q_projectile.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/azazin/azazin_q_hook_projectile.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_pudge.vsndevts", context )
    PrecacheResource( "soundfile", "soundevents/heroes/azazin_sounds.vsndevts", context )
    PrecacheResource( "model", "models/props_tree/ti7/ggbranch.vmdl", context )
end

function azazin_q:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_UNIT_TARGET
end

function azazin_q:GetCastRange( location, target )
    return self:GetSpecialValueFor( "cast_range" )
end

function azazin_q:GetCastPoint()
    return self:GetSpecialValueFor( "cast_point" )
end

function azazin_q:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    self.is_hook = self:GetAbilityName() == "azazin_q_hook"
    if self.is_hook then
        local point = self:GetCursorPosition()
        local projectile_name = ""
        local projectile_distance = self:GetSpecialValueFor( "hook_distance" ) + caster:GetCastRangeBonus()
        if caster:HasTalent("special_bonus_unique_azazin_3") then
            projectile_distance = projectile_distance + 150
        end
        local projectile_speed = self:GetSpecialValueFor( "hook_speed" )
        if projectile_speed <= 0 then projectile_speed = 1450 end
        local projectile_radius = self:GetSpecialValueFor( "hook_width" )
        local origin = caster:GetAbsOrigin()
        local dir = point - origin
        dir.z = 0
        if dir:Length2D() < 1 then
            dir = caster:GetForwardVector()
            dir.z = 0
        end
        if dir:Length2D() < 0.001 then
            dir = Vector(1, 0, 0)
        end
        local projectile_direction = dir:Normalized()

        local target = origin + projectile_direction * projectile_distance

        local info = {
            Source = caster,
            Ability = self,
            vSpawnOrigin = origin,

            bDeleteOnHit = true,

            iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_BOTH,
            iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
            iUnitTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,

            EffectName = projectile_name,
            fDistance = projectile_distance,
            fStartRadius = projectile_radius,
            fEndRadius = projectile_radius,
            vVelocity = projectile_direction * projectile_speed,
        }
        local id = ProjectileManager:CreateLinearProjectile(info)

        local data = {}
        data.cast_location = origin
        self:GetProjectileStorage()[id] = data

        caster:AddNewModifier(caster, self, "modifier_azazin_q_hook_self", { duration = 0.59 })

        self:PlayEffects( target, data )
    else
        local target = self:GetCursorTarget()
        if not target or target:IsNull() or target:IsInvulnerable() then
            return
        end

        local info = {
            Target = target,
            Source = caster,
            Ability = self,
            EffectName = "particles/heroes/azazin/azazin_q_projectile.vpcf",
            iMoveSpeed = 1600,
            bDodgeable = true,
            bProvidesVision = false,
        }
        ProjectileManager:CreateTrackingProjectile(info)
    end
    EmitSoundOn("azazin_q", caster)
    self.sound_index = self.sound_index or 0
    if self.sound_index == 0 then
        EmitSoundOnLocationWithCaster(caster:GetAbsOrigin(), "azazin_q_1", caster)
        self.sound_index = 1
    elseif self.sound_index == 1 then
        EmitSoundOnLocationWithCaster(caster:GetAbsOrigin(), "azazin_q_2", caster)
        self.sound_index = 2
    else
        EmitSoundOnLocationWithCaster(caster:GetAbsOrigin(), "azazin_q_3", caster)
        self.sound_index = 0
    end
end

function azazin_q:PlayEffects( point, data )
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local speed = self:GetSpecialValueFor( "hook_speed" )
    if speed <= 0 then speed = 1450 end
    local distance = self:GetSpecialValueFor( "hook_distance" ) + caster:GetCastRangeBonus()
    if caster:HasTalent("special_bonus_unique_azazin_3") then
        distance = distance + 150
    end
    local radius = self:GetSpecialValueFor( "hook_width" )
    local duration = distance / speed * 2

    local effect_cast = ParticleManager:CreateParticle( "particles/heroes/azazin/azazin_q_hook_projectile.vpcf", PATTACH_CUSTOMORIGIN, caster )
    ParticleManager:SetParticleControlEnt( effect_cast, 0, caster, PATTACH_POINT_FOLLOW, "attach_attack2", Vector(0,0,0), true )
    ParticleManager:SetParticleControl( effect_cast, 1, point )
    ParticleManager:SetParticleControl( effect_cast, 2, Vector( speed, distance, radius ) )
    ParticleManager:SetParticleControl( effect_cast, 3, Vector( duration, 0, 0 ) )
    ParticleManager:SetParticleControl( effect_cast, 4, Vector( 1, 0, 0 ) )
    ParticleManager:SetParticleControl( effect_cast, 5, Vector( 0, 0, 0 ) )
    ParticleManager:SetParticleControlEnt( effect_cast, 7, caster, PATTACH_CUSTOMORIGIN, "attach_hitloc", Vector(0,0,0), true )
    ParticleManager:SetParticleAlwaysSimulate( effect_cast )
    ParticleManager:SetParticleShouldCheckFoW( effect_cast, false )

    data.effect_cast = effect_cast
end

function azazin_q:SetEffects1( data )
    if not data or not data.effect_cast then return end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        ParticleManager:SetParticleControlEnt( data.effect_cast, 1, caster, PATTACH_POINT_FOLLOW, "attach_attack1", Vector(0,0,0), true )
    else
        ParticleManager:DestroyParticle( data.effect_cast, true )
    end
    ParticleManager:ReleaseParticleIndex( data.effect_cast )
    data.effect_cast = nil
end

function azazin_q:SetEffects2( data, target )
    if not data or not data.effect_cast then return end
    local caster = self:GetCaster()
    if target and not target:IsNull() then
        ParticleManager:SetParticleControlEnt( data.effect_cast, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
        EmitSoundOn( "Hero_Pudge.AttackHookImpact", target )
    end
    ParticleManager:SetParticleControl( data.effect_cast, 4, Vector( 0, 0, 0 ) )
    ParticleManager:SetParticleControl( data.effect_cast, 5, Vector( 1, 0, 0 ) )

    if caster and not caster:IsNull() then
        EmitSoundOn( "Hero_Pudge.AttackHookRetract", caster )
    end
end

function azazin_q:OnProjectileHitHandle( target, location, handle )
    if not IsServer() then return true end
    if self:GetAbilityName() == "azazin_q_hook" or self.is_hook then
        return self:HookHit( target, location, handle )
    else
        self:BaseHit( target, location )
        return true
    end
end

function azazin_q:BaseHit( target, location )
    if not IsServer() then return end
    if not target or target:IsNull() or not target:IsAlive() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not caster:IsAlive() then return end
    if target:TriggerSpellAbsorb(self) then return end

    local min_pull = self:GetSpecialValueFor("min_pull")
    local max_pull = self:GetSpecialValueFor("max_pull")
    local pull_duration = 0.25
    local diff = target:GetAbsOrigin() - caster:GetAbsOrigin()
    diff.z = 0
    local current_distance = diff:Length2D()
    local effective_distance = math.min(current_distance, max_pull)
    local pull_distance = effective_distance - min_pull
    if pull_distance <= 0 then
        pull_distance = -pull_distance
    end

    local directionCaster
    if current_distance > 0.001 then
        directionCaster = diff:Normalized()
    else
        local fwd = caster:GetForwardVector()
        fwd.z = 0
        directionCaster = fwd:Length2D() > 0.001 and fwd:Normalized() or Vector(1, 0, 0)
    end

    if target:IsMagicImmune() or target:IsDebuffImmune() then
        caster:AddNewModifier(caster, self, "modifier_azazin_q_pull", {
            duration = pull_duration,
            distance = pull_distance,
            dir_x = directionCaster.x,
            dir_y = directionCaster.y,
            other_ent = target:entindex(),
            spawn_ring = 1
        })
        caster:EmitSound("Hero_Pudge.AttackHookImpact")
        return
    end

    if target:IsInvulnerable() then return end
    local directionTarget = -directionCaster

    caster:AddNewModifier(caster, self, "modifier_azazin_q_pull", {
        duration = pull_duration,
        distance = pull_distance,
        dir_x = directionCaster.x,
        dir_y = directionCaster.y,
        other_ent = target:entindex(),
        spawn_ring = 1
    })
    target:AddNewModifier(caster, self, "modifier_azazin_q_pull", {
        duration = pull_duration,
        distance = pull_distance,
        dir_x = directionTarget.x,
        dir_y = directionTarget.y,
        other_ent = caster:entindex(),
        spawn_ring = 0
    })

    caster:EmitSound("Hero_Pudge.AttackHookImpact")
    target:EmitSound("Hero_Pudge.AttackHookImpact")
end

function azazin_q:GetProjectileStorage()
    self.projectiles = self.projectiles or {}
    return self.projectiles
end

function azazin_q:HookHit( target, location, handle )
    local projectiles = self:GetProjectileStorage()
    local data = projectiles[handle]
    if not data then return true end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then
        projectiles[handle] = nil
        if data.effect_cast then
            ParticleManager:DestroyParticle( data.effect_cast, true )
            ParticleManager:ReleaseParticleIndex( data.effect_cast )
            data.effect_cast = nil
        end
        return true
    end

    if not target or target:IsNull() then
        projectiles[handle] = nil
        self:SetEffects1( data )
        return true
    end

    if target == caster then
        return false
    end

    caster:RemoveModifierByName("modifier_azazin_q_hook_self")
    local hook_mod = target:AddNewModifier( caster, self, "modifier_azazin_q_hook", { handle = handle } )
    if not hook_mod or hook_mod:IsNull() then
        projectiles[handle] = nil
        if data.effect_cast then
            ParticleManager:DestroyParticle( data.effect_cast, true )
            ParticleManager:ReleaseParticleIndex( data.effect_cast )
            data.effect_cast = nil
        end
        return true
    end

    if target:GetTeamNumber() ~= caster:GetTeamNumber() then
        ApplyDamage( { victim = target, attacker = caster, damage = self:GetSpecialValueFor( "damage" ), damage_type = DAMAGE_TYPE_PURE, ability = self } )
        if target and not target:IsNull() and target:IsAlive() then
            if target:IsCreep() and not target:IsCreepHero() and not target:IsAncient() then
                target:Kill( self, caster )
            end
        end
    end
    if target and not target:IsNull() and caster and not caster:IsNull() then
        local radius = self:GetSpecialValueFor( "vision_radius" )
        local duration = self:GetSpecialValueFor( "vision_duration" )
        AddFOWViewer( caster:GetTeamNumber(), target:GetAbsOrigin(), radius, duration, false )
        self:SetEffects2( data, target )
    end
    return true
end

function azazin_q:SpawnTreeRing( point )
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ring_radius = self:GetSpecialValueFor("radius")
    local ring_duration = self:GetSpecialValueFor("ring_duration")
    local team = (caster and not caster:IsNull()) and caster:GetTeamNumber() or nil
    SpawnAzazinTreeRing(caster, self, point, ring_radius, ring_duration, false, false, team)
end


modifier_azazin_q_pull = class({})

function modifier_azazin_q_pull:IsHidden() return true end
function modifier_azazin_q_pull:IsPurgable() return false end
function modifier_azazin_q_pull:RemoveOnDeath() return true end
function modifier_azazin_q_pull:GetAttributes() return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE end

function modifier_azazin_q_pull:OnCreated(kv)
    if not IsServer() then return end
    self:InitMotion(kv)
    if not self:ApplyHorizontalMotionController() then
        self:Destroy()
    end
end

function modifier_azazin_q_pull:OnRefresh(kv)
    if not IsServer() then return end
    self:InitMotion(kv)
end

function modifier_azazin_q_pull:InitMotion(kv)
    self.distance = tonumber(kv.distance) or 0
    self.duration = tonumber(kv.duration) or 0.3
    if self.duration <= 0 then self.duration = 0.01 end
    local dir = Vector(tonumber(kv.dir_x) or 0, tonumber(kv.dir_y) or 0, 0)
    self.dir = dir:Length2D() > 0.001 and dir:Normalized() or Vector(0, 0, 0)
    self.speed = self.distance / self.duration
    self.elapsed = 0
    self.spawn_ring = tonumber(kv.spawn_ring) == 1
    if kv.other_ent then
        self.other_ent = EntIndexToHScript(tonumber(kv.other_ent))
    end

    local caster = self:GetCaster()
    local ability = self:GetAbility()
    self.caster_team = (caster and not caster:IsNull()) and caster:GetTeamNumber() or nil
    self.has_shard = (caster and not caster:IsNull()) and caster:HasShard() or false
    if ability and not ability:IsNull() then
        self.ring_radius = ability:GetSpecialValueFor("radius")
        self.ring_duration = ability:GetSpecialValueFor("ring_duration")
        self.has_tether = ability:GetSpecialValueFor("tether") == 1
    else
        self.ring_radius = self.ring_radius or 450
        self.ring_duration = self.ring_duration or 3.0
        self.has_tether = self.has_tether or false
    end
end

function modifier_azazin_q_pull:UpdateHorizontalMotion(unit, dt)
    if not IsServer() then return end
    if not unit or unit:IsNull() or not unit:IsAlive() then
        self:Destroy()
        return
    end
    self.elapsed = self.elapsed + dt
    if self.elapsed >= self.duration then
        dt = math.max(0, self.duration - (self.elapsed - dt))
        local newPos = GetGroundPosition(unit:GetAbsOrigin() + self.dir * self.speed * dt, unit)
        unit:SetAbsOrigin(newPos)
        self:Destroy()
        return
    end
    local newPos = GetGroundPosition(unit:GetAbsOrigin() + self.dir * self.speed * dt, unit)
    unit:SetAbsOrigin(newPos)
end

function modifier_azazin_q_pull:OnHorizontalMotionInterrupted(unit)
    if not IsServer() then return end
    self:Destroy()
end

function modifier_azazin_q_pull:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()

    if parent and not parent:IsNull() then
        parent:RemoveHorizontalMotionController(self)
        if parent:IsAlive() then
            FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
        end
    end

    if self.spawn_ring and caster and not caster:IsNull() then
        caster:StopSound("azazin_q")
    end

    if parent and not parent:IsNull() and self.other_ent and not self.other_ent:IsNull() then
        local diff = self.other_ent:GetAbsOrigin() - parent:GetAbsOrigin()
        diff.z = 0
        if parent:IsRealHero() and parent:IsAlive() then
            if diff:Length2D() > 0.001 then
                parent:SetForwardVector(diff:Normalized())
            end
            if self.other_ent:IsAlive() then
                parent:MoveToTargetToAttack(self.other_ent)
            end
        end
        if self.spawn_ring then
            local midpoint = (parent:GetAbsOrigin() + self.other_ent:GetAbsOrigin()) * 0.5
            local has_shard = (caster and not caster:IsNull()) and caster:HasShard() or self.has_shard
            SpawnAzazinTreeRing(caster, ability, midpoint, self.ring_radius, self.ring_duration, has_shard, self.has_tether, self.caster_team)
        end
    end
end

function modifier_azazin_q_pull:CheckState()
    return {
        [MODIFIER_STATE_STUNNED] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
    }
end

modifier_azazin_q_tree_walk_aura = class({})
function modifier_azazin_q_tree_walk_aura:IsHidden() return true end
function modifier_azazin_q_tree_walk_aura:IsPurgable() return false end
function modifier_azazin_q_tree_walk_aura:IsAura() return true end
function modifier_azazin_q_tree_walk_aura:GetModifierAura() return "modifier_azazin_q_tree_walk" end
function modifier_azazin_q_tree_walk_aura:GetAuraDuration() return 0.1 end
function modifier_azazin_q_tree_walk_aura:OnCreated(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("radius")
    else
        self.radius = (kv and tonumber(kv.radius)) or 450
    end
end
function modifier_azazin_q_tree_walk_aura:GetAuraRadius()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("radius") + 100
    end
    return (self.radius or 450) + 100
end
function modifier_azazin_q_tree_walk_aura:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_FRIENDLY end
function modifier_azazin_q_tree_walk_aura:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO end
function modifier_azazin_q_tree_walk_aura:GetAuraSearchFlags() return 0 end
function modifier_azazin_q_tree_walk_aura:GetAuraEntityReject(hEntity)
    return hEntity ~= self:GetCaster()
end

modifier_azazin_q_tree_walk = class({})
function modifier_azazin_q_tree_walk:IsHidden() return true end
function modifier_azazin_q_tree_walk:IsPurgable() return false end
function modifier_azazin_q_tree_walk:CheckState()
    local caster = self:GetCaster()
    local parent = self:GetParent()
    return {
        [MODIFIER_STATE_ALLOW_PATHING_THROUGH_TREES] = (caster ~= nil and parent ~= nil and caster == parent),
    }
end

modifier_azazin_tether_aura = class({})
function modifier_azazin_tether_aura:IsHidden() return true end
function modifier_azazin_tether_aura:IsPurgable() return false end
function modifier_azazin_tether_aura:IsAura() return true end
function modifier_azazin_tether_aura:GetModifierAura() return "modifier_azazin_tether" end
function modifier_azazin_tether_aura:GetAuraDuration() return 0.1 end
function modifier_azazin_tether_aura:OnCreated(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("radius")
    else
        self.radius = (kv and tonumber(kv.radius)) or 450
    end
end
function modifier_azazin_tether_aura:GetAuraRadius()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("radius") + 25
    end
    return (self.radius or 450) + 25
end
function modifier_azazin_tether_aura:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_azazin_tether_aura:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end
function modifier_azazin_tether_aura:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES end

modifier_azazin_tether = class({})
function modifier_azazin_tether:IsHidden() return false end
function modifier_azazin_tether:IsDebuff() return true end
function modifier_azazin_tether:IsPurgable() return false end
function modifier_azazin_tether:CheckState()
    return {
        [MODIFIER_STATE_TETHERED] = true,
    }
end


modifier_azazin_q_hook = class({})

function modifier_azazin_q_hook:IsHidden() return false end
function modifier_azazin_q_hook:IsDebuff() return self.enemy == true end
function modifier_azazin_q_hook:IsStunDebuff() return true end
function modifier_azazin_q_hook:IsPurgable() return true end
function modifier_azazin_q_hook:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end
function modifier_azazin_q_hook:RemoveOnDeath() return false end

function modifier_azazin_q_hook:OnCreated( kv )
    self.caster = self:GetCaster()
    self.parent = self:GetParent()
    self.ability = self:GetAbility()

    self.offset = 80
    self.threshold = 80
    if self.parent and not self.parent:IsNull() and self.caster and not self.caster:IsNull() then
        self.enemy = self.parent:GetTeamNumber() ~= self.caster:GetTeamNumber()
        self.stunned = self.enemy and (not self.parent:IsMagicImmune())
    else
        self.enemy = false
        self.stunned = false
    end

    if self.ability and not self.ability:IsNull() then
        self.speed = self.ability:GetSpecialValueFor( "hook_speed" )
        self.ring_radius = self.ability:GetSpecialValueFor( "radius" )
        self.ring_duration = self.ability:GetSpecialValueFor( "ring_duration" )
        self.has_tether = self.ability:GetSpecialValueFor( "tether" ) == 1
    end
    if not self.speed or self.speed <= 0 then
        self.speed = 1450
    end
    self.ring_radius = self.ring_radius or 450
    self.ring_duration = self.ring_duration or 3.0

    if not IsServer() then return end

    if not self.ability or self.ability:IsNull() or not self.parent or self.parent:IsNull() or not self.caster or self.caster:IsNull() then
        self.failed = true
        self:Destroy()
        return
    end

    local projectiles = self.ability:GetProjectileStorage()
    local handle = tonumber(kv.handle) or kv.handle
    self.data = projectiles[handle]
    if not self.data then
        self.failed = true
        self:Destroy()
        return
    end
    self.origin = self.data.cast_location
    projectiles[handle] = nil

    self.caster_team = self.caster:GetTeamNumber()
    self.has_shard = self.caster:HasShard()
    self.interrupted = false
    self.no_motion = false
    self.cp0_detached = false

    self.direction = self.origin - self.parent:GetAbsOrigin()
    self.direction.z = 0
    local raw_distance = self.direction:Length2D()
    self.distance = math.max(0, raw_distance - self.offset)
    if raw_distance > 0.001 then
        self.direction = self.direction:Normalized()
    else
        local fwd = self.caster:GetForwardVector()
        fwd.z = 0
        self.direction = fwd:Length2D() > 0.001 and fwd:Normalized() or Vector(1, 0, 0)
    end

    self.duration = math.max(FrameTime(), self.distance / self.speed)
    self:SetDuration(self.duration, true)

    if self.direction:Length2D() > 0.001 then
        self.parent:SetForwardVector( self.direction )
    end

    if self.distance > 0 then
        if not self:ApplyHorizontalMotionController() then
            self.interrupted = true
        end
    else
        self.no_motion = true
    end
end

function modifier_azazin_q_hook:OnDestroy()
    if not IsServer() then return end
    if self.caster and not self.caster:IsNull() then
        StopSoundOn("azazin_q", self.caster)
    end
    if self.failed then return end

    if self.data and self.data.effect_cast then
        ParticleManager:DestroyParticle( self.data.effect_cast, true )
        ParticleManager:ReleaseParticleIndex( self.data.effect_cast )
        self.data.effect_cast = nil
    end

    if self.parent and not self.parent:IsNull() then
        if not self.interrupted and not self.no_motion then
            self.parent:RemoveHorizontalMotionController( self )
        end

        if self.parent:IsAlive() then
            if not self.interrupted and self.distance and self.distance > 0 then
                FindClearSpaceForUnit( self.parent, self.origin - self.direction * self.offset, true )
            else
                FindClearSpaceForUnit( self.parent, self.parent:GetAbsOrigin(), true )
            end
        end

        if self.enemy then
            local midpoint = self.parent:GetAbsOrigin()
            local has_shard = (self.caster and not self.caster:IsNull()) and self.caster:HasShard() or self.has_shard
            SpawnAzazinTreeRing(self.caster, self.ability, midpoint, self.ring_radius, self.ring_duration, has_shard, self.has_tether, self.caster_team)
        end

        if self.caster and not self.caster:IsNull() then
            EmitSoundOn( "Hero_Pudge.AttackHookRetractStop", self.caster )
        end
    end
end

function modifier_azazin_q_hook:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
    }
end

function modifier_azazin_q_hook:GetOverrideAnimation()
    return ACT_DOTA_FLAIL
end

function modifier_azazin_q_hook:CheckState()
    return {
        [MODIFIER_STATE_STUNNED] = self.stunned == true,
    }
end

function modifier_azazin_q_hook:UpdateHorizontalMotion( me, dt )
    if not IsServer() then return end
    if self.interrupted then return end
    if not me or me:IsNull() then
        self:Destroy()
        return
    end

    local nextpos = me:GetAbsOrigin() + self.direction * self.speed * dt
    nextpos = GetGroundPosition( nextpos, me )
    me:SetOrigin( nextpos )

    if not self.cp0_detached and self.data and self.data.effect_cast and self.caster and not self.caster:IsNull() then
        if (self.caster:GetAbsOrigin() - self.origin):Length2D() > self.threshold then
            self.cp0_detached = true
            ParticleManager:SetParticleControlEnt( self.data.effect_cast, 0, self.caster, PATTACH_WORLDORIGIN, "attach_hitloc", self.origin, true )
            ParticleManager:SetParticleControl( self.data.effect_cast, 0, self.origin )
        end
    end
end

function modifier_azazin_q_hook:OnHorizontalMotionInterrupted()
    if not IsServer() then return end
    if self.data and self.data.effect_cast and self.caster and not self.caster:IsNull() then
        ParticleManager:SetParticleControlEnt( self.data.effect_cast, 0, self.caster, PATTACH_WORLDORIGIN, "attach_hitloc", self.origin, true )
        ParticleManager:SetParticleControlEnt( self.data.effect_cast, 1, self.caster, PATTACH_WORLDORIGIN, "attach_hitloc", self.origin, true )
        ParticleManager:SetParticleControl( self.data.effect_cast, 0, self.origin )
        ParticleManager:SetParticleControl( self.data.effect_cast, 1, self.origin )
    end

    local parent = self:GetParent()
    if parent and not parent:IsNull() then
        parent:RemoveHorizontalMotionController( self )
    end
    self.interrupted = true
end


modifier_azazin_q_hook_self = class({})

function modifier_azazin_q_hook_self:IsHidden() return true end
function modifier_azazin_q_hook_self:IsDebuff() return false end
function modifier_azazin_q_hook_self:IsPurgable() return false end

function modifier_azazin_q_hook_self:CheckState()
    return {
        [MODIFIER_STATE_STUNNED] = true
    }
end

azazin_q_hook = class(azazin_q)

function azazin_q_hook:Spawn()
    if not CustomIndicator then return end
    CustomIndicator:RegisterLinear(self, { radius = "hook_width", range = function(ability)
        if not ability or ability:IsNull() then return 0 end
        local caster = ability:GetCaster()
        if not caster or caster:IsNull() then return 0 end
        return ability:GetSpecialValueFor("hook_distance") + caster:GetCastRangeBonus()
            + (caster:HasTalent("special_bonus_unique_azazin_3") and 150 or 0)
    end })
end

function azazin_q_hook:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_POINT + DOTA_ABILITY_BEHAVIOR_IGNORE_BACKSWING + DOTA_ABILITY_BEHAVIOR_AOE
end

function azazin_q_hook:GetCastRange( location, target )
    if IsClient() then
        return self:GetSpecialValueFor( "cast_range" )
    end
end
