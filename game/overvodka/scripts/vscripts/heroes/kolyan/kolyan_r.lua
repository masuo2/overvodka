LinkLuaModifier("modifier_kolyan_r_trigger", "heroes/kolyan/kolyan_r", LUA_MODIFIER_MOTION_NONE)

kolyan_r = class({})

function kolyan_r:Precache(context)
    PrecacheUnitByNameSync("npc_kolyan_guard", context)
    PrecacheResource("particle", "particles/units/heroes/hero_winter_wyvern/wyvern_spawn.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/sniper/sniper_charlie/sniper_base_attack_charlie.vpcf", context)
    PrecacheResource("particle", "particles/heroes/kolyan/kolyan_r_summon_end.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/kolyan_sounds.vsndevts", context)
end

function kolyan_r:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        StopSoundOn( "kolyan_r_cast", caster )
    end
end

function kolyan_r:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        EmitSoundOn( "kolyan_r_cast", caster )
    end
    return true
end

function kolyan_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    if duration <= 0 then return end

    local forward = caster:GetForwardVector()
    local forward2D = Vector(forward.x, forward.y, 0)
    if forward2D:Length2D() > 0 then
        forward2D = forward2D:Normalized()
    else
        forward2D = Vector(1, 0, 0)
    end
    local right = Vector(-forward2D.y, forward2D.x, 0)
    local fv = right * 225
    local player_id = caster.GetPlayerOwnerID and caster:GetPlayerOwnerID() or -1
    local caster_origin = caster:GetAbsOrigin()

    if not global_sounds_muted then
        EmitSoundOn("kolyan_r", caster)
    end

    local function spawn_guard(spawn_pos)
        local guard = CreateUnitByName(
            "npc_kolyan_guard",
            spawn_pos,
            true,
            caster,
            caster:GetOwner(),
            caster:GetTeamNumber()
        )
        if not guard or guard:IsNull() then return end
        if player_id >= 0 then
            guard:SetControllableByPlayer(player_id, false)
        end
        guard:SetOwner(caster)
        guard:AddNewModifier(caster, self, "modifier_kill", { duration = duration + 1.0 })
        guard:AddNewModifier(caster, self, "modifier_kolyan_r_trigger", { duration = duration })
        local p = ParticleManager:CreateParticle("particles/units/heroes/hero_winter_wyvern/wyvern_spawn.vpcf", PATTACH_ABSORIGIN_FOLLOW, guard)
        ParticleManager:SetParticleControl(p, 0, guard:GetAbsOrigin())
        ParticleManager:ReleaseParticleIndex(p)
    end

    spawn_guard(caster_origin + fv)
    spawn_guard(caster_origin - fv)
    if self:GetSpecialValueFor("num") >= 3 then
        spawn_guard(caster_origin - forward2D * 225)
    end
end

modifier_kolyan_r_trigger = class({})

function modifier_kolyan_r_trigger:IsHidden()  return false end
function modifier_kolyan_r_trigger:IsPurgable()  return false end

function modifier_kolyan_r_trigger:OnCreated()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.damage = ab:GetSpecialValueFor("damage")
        self.radius = ab:GetSpecialValueFor("radius")
        self.lifesteal = ab:GetSpecialValueFor("lifesteal")
        self.has_facet = ab:GetSpecialValueFor("has_facet")
    else
        self.damage = 0
        self.radius = 800
        self.lifesteal = 0
        self.has_facet = 0
    end
    if not IsServer() then return end
    self.busy = false
    self.currentTarget = nil
    self:StartIntervalThink(0.2)
end

function modifier_kolyan_r_trigger:GetModifierPreAttack_BonusDamage()
    return self.damage or 0
end

function modifier_kolyan_r_trigger:GetModifierFixedAttackRate()
    return 0.2
end

function modifier_kolyan_r_trigger:DeclareFunctions()
    return { 
        MODIFIER_EVENT_ON_ATTACK_LANDED,  
        MODIFIER_PROPERTY_FIXED_ATTACK_RATE,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
        MODIFIER_PROPERTY_TRANSLATE_ATTACK_SOUND,
    }
end

function modifier_kolyan_r_trigger:GetAttackSound()
	return "kolyan_r_shoot"
end

function modifier_kolyan_r_trigger:OnIntervalThink()
    if not IsServer() then return end
    local ability = self:GetAbility()
    local guard = self:GetParent()
    local caster = self:GetCaster()
    if not ability or ability:IsNull() or not guard or guard:IsNull() or not caster or caster:IsNull() then
        self:Destroy()
        return
    end
    if not caster:IsAlive() then
        self:Destroy()
        return
    end

    local caster_pos = caster:GetAbsOrigin()
    local guard_pos = guard:GetAbsOrigin()

    if ability:GetSpecialValueFor("has_facet") > 0 then
        local everyone = FindUnitsInRadius(caster:GetTeamNumber(), guard_pos, nil, 600, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)
        for _, enemy in pairs(everyone) do
            if enemy and not enemy:IsNull() and enemy:IsAlive() then
                enemy:AddNewModifier(caster, ability, "modifier_truesight", { duration = 0.3 })
            end
        end
    end

    local dist = (guard_pos - caster_pos):Length2D()
    if not self.busy and dist >= 2000 then
        FindClearSpaceForUnit( guard, caster_pos + RandomVector(200), false )
        guard_pos = guard:GetAbsOrigin()
        dist = (guard_pos - caster_pos):Length2D()
    end
    if not self.busy and dist >= 300 then
        guard:MoveToPosition(caster_pos + RandomVector(200))
    end

    if self.busy then
        if not self.currentTarget or self.currentTarget:IsNull()
        or (not self.currentTarget:IsAlive())
        or not caster:CanEntityBeSeenByMyTeam( self.currentTarget )
        or self.currentTarget:IsAttackImmune()
        or not self.currentTarget:IsPositionInRange(caster_pos, self.radius + 500)
        or dist >= 700 then
            self:FinishRun()
            return
        end
    end

    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(), caster_pos, nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE + DOTA_UNIT_TARGET_FLAG_NOT_ATTACK_IMMUNE,
        FIND_CLOSEST,
        false
    )
    local target = nil
    local fallback_creep = nil
    for _, enemy in ipairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            if enemy:IsHero() then
                target = enemy
                break
            elseif not fallback_creep then
                fallback_creep = enemy
            end
        end
    end
    target = target or fallback_creep
    if not target then
        return
    end

    local target_changed = (not self.busy) or (self.currentTarget ~= target)
    self.busy = true
    self.currentTarget = target
    if target_changed or guard:GetAttackTarget() ~= target then
        guard:MoveToTargetToAttack(target)
    end
end

function modifier_kolyan_r_trigger:FinishRun()
    if not IsServer() then return end
    local guard = self:GetParent()
    local caster = self:GetCaster()
    self.busy = false
    self.currentTarget = nil
    if not guard or guard:IsNull() then return end
    guard:Stop()
    if caster and not caster:IsNull() then
        guard:MoveToPosition(caster:GetAbsOrigin() + RandomVector(200))
    end
end

function modifier_kolyan_r_trigger:OnAttackLanded(params)
    if not IsServer() then return end
    if params.attacker ~= self:GetParent() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not caster:IsAlive() then return end
    if not params.damage or params.damage <= 0 then return end
    if caster:HasScepter() then
        local ability = self:GetAbility()
        local valid_ability = (ability and not ability:IsNull()) and ability or nil
        local lifesteal = valid_ability and valid_ability:GetSpecialValueFor("lifesteal") or (self.lifesteal or 0)
        local heal = lifesteal * params.damage * 0.01
        if heal > 0 then
            caster:HealWithParams(heal, valid_ability, false, true, caster, false)
            SendOverheadEventMessage(nil, OVERHEAD_ALERT_HEAL, caster, heal, caster:GetPlayerOwner())
        end
    end
end

function modifier_kolyan_r_trigger:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
    local guard = self:GetParent()
    if not guard or guard:IsNull() then return end
    local pos = guard:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle("particles/heroes/kolyan/kolyan_r_summon_end.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(effect_cast, 0, pos)
    ParticleManager:SetParticleControl(effect_cast, 1, pos)
    ParticleManager:SetParticleControl(effect_cast, 3, pos)
    ParticleManager:ReleaseParticleIndex(effect_cast)
    guard:Stop()
    guard:AddNoDraw()
    guard:AddNewModifier(nil, nil, "modifier_invulnerable", { duration = 0.5 })
    Timers:CreateTimer(FrameTime(), function()
        if guard and not guard:IsNull() then
            UTIL_Remove(guard)
        end
    end)
end

function modifier_kolyan_r_trigger:CheckState()
    return {
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_UNSELECTABLE]      = true,
        [MODIFIER_STATE_INVULNERABLE]      = true,
        [MODIFIER_STATE_NO_HEALTH_BAR]     = true,
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
    }
end