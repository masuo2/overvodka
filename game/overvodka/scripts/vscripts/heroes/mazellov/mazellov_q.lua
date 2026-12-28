mazellov_q = class({})

function mazellov_q:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/mazellov_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/mazellov/mazellov_q_destroy.vpcf", context)
end
LinkLuaModifier("modifier_factory", "heroes/mazellov/mazellov_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_worker_ai", "heroes/mazellov/mazellov_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_worker_disarmed", "heroes/mazellov/mazellov_q", LUA_MODIFIER_MOTION_NONE)

local function RetireUnit(unit)
    if not IsValid(unit) then return end
    unit:AddNoDraw()
    if unit:IsAlive() then unit:ForceKill(false) end
end

function mazellov_q:OnAbilityPhaseStart()
    if not IsServer() then return true end

    local point = self:GetCursorPosition()
    local caster = self:GetCaster()

    self.precast_particle = ParticleManager:CreateParticle(
        "particles/techies_minefield_hammer_new.vpcf",
        PATTACH_WORLDORIGIN,
        nil
    )
    ParticleManager:SetParticleControl(self.precast_particle, 0, point)
    ParticleManager:SetParticleControl(self.precast_particle, 1, point)
    ParticleManager:SetParticleControl(self.precast_particle, 2, point)

    self.precast_point = point

    return true
end

function mazellov_q:OnAbilityPhaseInterrupted()
    if not IsServer() then return end

    if self.precast_particle then
        ParticleManager:DestroyParticle(self.precast_particle, false)
        ParticleManager:ReleaseParticleIndex(self.precast_particle)
        self.precast_particle = nil
    end
end

function mazellov_q:OnSpellStart()
    if not IsServer() then return end
    local point = self:GetCursorPosition()
    local caster = self:GetCaster()
    local duration = self:GetSpecialValueFor("factory_lifetime")

    if self.precast_particle then
        ParticleManager:DestroyParticle(self.precast_particle, false)
        ParticleManager:ReleaseParticleIndex(self.precast_particle)
        self.precast_particle = nil
    end

    local factory = CreateUnitByName("npc_factory", point, true, caster, caster, caster:GetTeam())
    if not IsValid(factory) then return end
    factory:SetControllableByPlayer(caster:GetPlayerID(), true)
    factory:SetOwner(caster)

    if not IsValid(factory:AddNewModifier(caster, self, "modifier_factory", {})) then
        RetireUnit(factory)
        return
    end
    self:AttachParticlesToFactory(factory)
    factory:AddNewModifier(caster, nil, "modifier_kill", {duration = duration})
end

function mazellov_q:AttachParticlesToFactory(factory)
    local particle_name = "models/heroes/dawnbreaker/debut/particles/battlemaiden_debut_intro_burst_smoke_vertical.vpcf"
    
    local attachments = {
        "particle1",
        "particle2",
        "particle3"
    }
    
    for _, attach_point in pairs(attachments) do
        local attach_id = factory:ScriptLookupAttachment(attach_point)
        if attach_id ~= 0 then
            local particle = ParticleManager:CreateParticle(particle_name, PATTACH_POINT_FOLLOW, factory)
            ParticleManager:SetParticleControlEnt(particle, 0, factory, PATTACH_POINT_FOLLOW, attach_point, factory:GetAbsOrigin(), true)
            factory.particle_effects = factory.particle_effects or {}
            table.insert(factory.particle_effects, particle)
        end
    end
end


modifier_factory = class({})

function modifier_factory:IsHidden() return true end
function modifier_factory:IsPurgable() return false end

function modifier_factory:OnCreated()
    if not IsServer() then return end
    if not IsValid(self:GetAbility(), self:GetCaster()) then
        RetireUnit(self:GetParent())
        self:Destroy()
        return
    end

    self.hits_to_destroy = self:GetAbility():GetSpecialValueFor("factory_hit_count")
    self.interval = self:GetAbility():GetSpecialValueFor("worker_spawn_interval")
    local gold = self:GetAbility():GetSpecialValueFor("gold_bounty")
    local xp = self:GetAbility():GetSpecialValueFor("xp_bounty")
    self.interval = math.max(0.1, self.interval)
    self.spawn_attachment = self:GetParent():ScriptLookupAttachment("spawn_worker")
    self:GetParent():SetMaxHealth(self.hits_to_destroy)
    self:GetParent():SetBaseMaxHealth(self.hits_to_destroy)
    self:GetParent():SetHealth(self.hits_to_destroy)
    self:GetParent():SetMaximumGoldBounty(gold)
    self:GetParent():SetMinimumGoldBounty(gold)
    self:GetParent():SetDeathXP(xp)
    self:StartIntervalThink(self.interval)
    if not global_sounds_muted then
        EmitSoundOn("mazellov_q_start", self:GetParent())
    end
end


function modifier_factory:OnIntervalThink()
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(parent) or not parent:IsAlive() then return end
    if not IsValid(caster, ability) then
        self:StartIntervalThink(-1)
        RetireUnit(parent)
        self:Destroy()
        return
    end

    local enemies = FindUnitsInRadius(
        parent:GetTeamNumber(), parent:GetAbsOrigin(), nil,
        ability:GetSpecialValueFor("worker_spawn_radius"),
        DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false
    )
    if #enemies == 0 then return end

    local spawn_pos = self.spawn_attachment > 0 and parent:GetAttachmentOrigin(self.spawn_attachment) or parent:GetAbsOrigin()

    local worker = CreateUnitByName("npc_worker", spawn_pos, true, caster, nil, caster:GetTeamNumber())
    if not IsValid(worker) then return end

    local hp = ability:GetSpecialValueFor("worker_hp")
    local armor = ability:GetSpecialValueFor("worker_armor")
    local magres = ability:GetSpecialValueFor("worker_magres")
    local movespeed = ability:GetSpecialValueFor("worker_movespeed")

    worker:SetMaxHealth(hp)
    worker:SetBaseMaxHealth(hp)
    worker:SetHealth(hp)
    worker:SetPhysicalArmorBaseValue(armor)
    worker:SetBaseMagicalResistanceValue(magres)
    worker:SetBaseMoveSpeed(movespeed)
    worker:AddNewModifier(caster, ability, "modifier_worker_disarmed", {})
    if not IsValid(worker:AddNewModifier(caster, ability, "modifier_worker_ai", {duration = ability:GetSpecialValueFor("worker_lifetime")})) then RetireUnit(worker) end
end

function modifier_factory:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_ATTACK_LANDED,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
        MODIFIER_PROPERTY_DISABLE_HEALING,
        MODIFIER_PROPERTY_HEALTHBAR_PIPS, 
    }
end

function modifier_factory:CheckState()
	return {[MODIFIER_STATE_MAGIC_IMMUNE] = true}
end

function modifier_factory:OnAttackLanded(keys)
    if not IsServer() then return end
    if keys.target == self:GetParent() and self:GetParent():IsAlive() and IsValid(keys.attacker) then
        if keys.attacker:GetTeamNumber() == self:GetParent():GetTeamNumber() then
            if self:GetParent():GetHealthPercent() > 50 then
                local health = self:GetParent():GetHealth() - 10
                if health <= 0 then self:GetParent():Kill(nil, keys.attacker)
                else self:GetParent():SetHealth(health) end
            else 
                self:GetParent():Kill(nil, keys.attacker)
            end
            return
        end
        local new_health = self:GetParent():GetHealth() - 1
        new_health = math.floor(new_health)
        if new_health <= 0 then
            self:GetParent():Kill(nil, keys.attacker)
        else
            self:GetParent():SetHealth(new_health)
        end
    end
end

function modifier_factory:GetModifierHealthBarPips(params)
    return self:GetParent():GetMaxHealth()
end

function modifier_factory:GetDisableHealing()
    return 1
end

function modifier_factory:GetAbsoluteNoDamageMagical()
    return 1
end

function modifier_factory:GetAbsoluteNoDamagePhysical()
    return 1
end

function modifier_factory:GetAbsoluteNoDamagePure()
    return 1
end

function modifier_factory:OnDestroy()
    if not IsServer() then return end
    if not IsValid(self:GetParent()) then return end

    StopSoundOn("mazellov_q_start", self:GetParent())

    local factory = self:GetParent()
    local point = factory:GetAbsOrigin()
    factory:AddNoDraw()
    local particle = ParticleManager:CreateParticle("particles/heroes/mazellov/mazellov_q_destroy.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 0, point)
    ParticleManager:SetParticleControl(particle, 3, point)
    ParticleManager:ReleaseParticleIndex(particle)
    if factory.particle_effects then
        for _, particle in pairs(factory.particle_effects) do
            ParticleManager:DestroyParticle(particle, false)
            ParticleManager:ReleaseParticleIndex(particle)
        end
        factory.particle_effects = nil
    end
end

modifier_worker_ai = class({})

function modifier_worker_ai:IsHidden() return true end
function modifier_worker_ai:IsPurgable() return false end
function modifier_worker_ai:RemoveOnDeath() return false end

function modifier_worker_ai:OnCreated()
    if not IsServer() then return end

    local ability = self:GetAbility()
    if not IsValid(ability, self:GetCaster()) then
        self.finished = true
        RetireUnit(self:GetParent())
        self:Destroy()
        return
    end
    
    self.explode_radius = ability:GetSpecialValueFor("explode_radius")
    self.explode_damage = ability:GetSpecialValueFor("explode_damage")
    self.next_search = 0
    
    self:StartIntervalThink(0.1)
end

function modifier_worker_ai:OnDestroy()
    if not IsServer() or self.finished then return end
    self.finished = true
    self:Explode()
    RetireUnit(self:GetParent())
end

function modifier_worker_ai:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_DEATH,
    }
end

function modifier_worker_ai:OnDeath(params)
    if not IsServer() then return end
    if params.unit ~= self:GetParent() then return end
    self:Detonate()
end

function modifier_worker_ai:Detonate()
    if self.finished then return end
    self.finished = true
    self:StartIntervalThink(-1)
    self:Explode()
    RetireUnit(self:GetParent())
    self:Destroy()
end

function modifier_worker_ai:OnIntervalThink()
    local unit = self:GetParent()
    if self.finished or not IsValid(unit) or not unit:IsAlive() then return end
    if not IsValid(self:GetCaster(), self:GetAbility()) then
        self.finished = true
        self:StartIntervalThink(-1)
        RetireUnit(unit)
        self:Destroy()
        return
    end
    local now = GameRules:GetGameTime()
    if not IsValid(self.target) or not self.target:IsAlive() or self.target:IsInvisible() or self.target:GetTeamNumber() == unit:GetTeamNumber()
        or (unit:GetAbsOrigin() - self.target:GetAbsOrigin()):Length2D() > 3000 then
        self.target = nil
    end
    if now >= self.next_search then
        self.next_search = now + 0.4
        local enemies = FindUnitsInRadius(
        unit:GetTeamNumber(),
        unit:GetAbsOrigin(),
        nil,
        3000,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NO_INVIS,
        FIND_CLOSEST,
        false
        )
        self.target = enemies[1]
        if IsValid(self.target) then
            local position = self.target:GetAbsOrigin()
            if self.order_target ~= self.target or not self.order_position or (position-self.order_position):Length2D() >= 64 then
                unit:MoveToPosition(position)
                self.order_target = self.target
                self.order_position = position
            end
        elseif self.order_target then
            unit:Stop()
            self.order_target = nil
            self.order_position = nil
        end
    end

    if IsValid(self.target) then
        if (unit:GetAbsOrigin() - self.target:GetAbsOrigin()):Length2D() <= 225 then
            self:Detonate()
        end
    end
end

function modifier_worker_ai:Explode()
    local unit = self:GetParent()
    local ability = self:GetAbility()
    local caster = self:GetCaster()
    if not IsValid(unit, ability, caster) then return end
    local point = unit:GetAbsOrigin()
    local damage = self.explode_damage
    local has_talent = caster:HasTalent("special_bonus_unique_mazellov_5")
    local health_pct_damage = has_talent and 0.02 or 0

    local enemies = FindUnitsInRadius(
        unit:GetTeamNumber(),
        point,
        nil,
        self.explode_radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )

    local damage_table = {
        attacker = caster,
        ability = ability,
        damage_type = DAMAGE_TYPE_MAGICAL
    }
    for _, enemy in pairs(enemies) do
        local total_damage = damage
        if has_talent then
            total_damage = total_damage + (enemy:GetMaxHealth() * health_pct_damage)
        end

        damage_table.victim = enemy
        damage_table.damage = total_damage
        ApplyDamage(damage_table)
    end

    local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_techies/techies_suicide_base.vpcf", PATTACH_WORLDORIGIN, caster)
    ParticleManager:SetParticleControl(particle, 0, point)
    ParticleManager:ReleaseParticleIndex(particle)
    EmitSoundOnLocationWithCaster(point, "Hero_Techies.Suicide", caster)
end

modifier_worker_disarmed = class({})

function modifier_worker_disarmed:IsHidden() return true end
function modifier_worker_disarmed:IsPurgable() return false end

function modifier_worker_disarmed:CheckState()
    return {
        [MODIFIER_STATE_DISARMED] = true,
    }
end
