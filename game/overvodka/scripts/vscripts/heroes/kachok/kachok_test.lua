LinkLuaModifier( "modifier_kachok_test", "heroes/kachok/kachok_test", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_kachok_test_damage", "heroes/kachok/kachok_test", LUA_MODIFIER_MOTION_NONE )

kachok_test = class({})

function kachok_test:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/kachok_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/duel/legion_duel_ring_arcana.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_legion_commander/legion_commander_duel_victory.vpcf", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_legion_commander.vsndevts", context)
end

function kachok_test:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function kachok_test:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function kachok_test:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function kachok_test:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end
    if target:TriggerSpellAbsorb( self ) then return end
    if caster:IsNull() or not caster:IsAlive() or target:IsNull() or not target:IsAlive() then return end

    if target:IsIllusion() then
        target:Kill( self, caster )
        return
    end

    local target_origin = target:GetAbsOrigin()
    local caster_origin = caster:GetAbsOrigin()
    local duration = math.max(0.05, self:GetSpecialValueFor("duration") * (1 - target:GetStatusResistance()))

    caster:EmitSound("kachok_duel")
    if caster.particle_duel then
        ParticleManager:DestroyParticle(caster.particle_duel, false)
        ParticleManager:ReleaseParticleIndex(caster.particle_duel)
        caster.particle_duel = nil
    end
    caster.particle_duel = ParticleManager:CreateParticle("particles/duel/legion_duel_ring_arcana.vpcf", PATTACH_ABSORIGIN, caster)
    local center_point = (target_origin + caster_origin) * 0.5
    ParticleManager:SetParticleControl(caster.particle_duel, 0, center_point - Vector(75,0,0))
    ParticleManager:SetParticleControl(caster.particle_duel, 7, center_point - Vector(75,0,0))

    target:AddNewModifier( caster, self, "modifier_kachok_test", { duration = duration, target = caster:entindex() } )
    caster:AddNewModifier( caster, self, "modifier_kachok_test", { duration = duration, target = target:entindex() } )
end


modifier_kachok_test = class({})

function modifier_kachok_test:IsPurgable()
    return false
end

function modifier_kachok_test:OnCreated(params)
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    self.reward_damage = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("reward_damage") or 0
    self.target = params and params.target and EntIndexToHScript(params.target) or nil
    if not parent or parent:IsNull() or not self.target or self.target:IsNull() then
        self:Destroy()
        return
    end
    parent:SetForceAttackTarget(self.target)
    parent:MoveToTargetToAttack(self.target)
    self:StartIntervalThink(0.1)
end

function modifier_kachok_test:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() or not self.target or self.target:IsNull() or not self.target:IsAlive() then
        self:Destroy()
        return
    end
    parent:SetForceAttackTarget(self.target)
    parent:MoveToTargetToAttack(self.target)
end

function modifier_kachok_test:GetAttributes()
    return MODIFIER_ATTRIBUTE_MULTIPLE 
end

function modifier_kachok_test:OnDestroy()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local parent = self:GetParent()
    if caster and not caster:IsNull() then
        caster:StopSound("kachok_duel")
        if caster.particle_duel ~= nil then
            ParticleManager:DestroyParticle(caster.particle_duel, false)
            ParticleManager:ReleaseParticleIndex(caster.particle_duel)
            caster.particle_duel = nil
        end
    end
    if parent and not parent:IsNull() then
        parent:SetForceAttackTarget(nil)
    end
end

function modifier_kachok_test:CheckState()
local state =
    {
        [MODIFIER_STATE_SILENCED] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_MUTED] = true,
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_INVISIBLE] = false,
        [MODIFIER_STATE_TAUNTED] = true,
    }
    return state
end

function modifier_kachok_test:DeclareFunctions()
    local decFuncs =
    {
        MODIFIER_EVENT_ON_DEATH,
    }

    return decFuncs
end

function modifier_kachok_test:OnDeath( params )
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or params.unit ~= parent then return end
    if params.reincarnate then return end

    local ability = self:GetAbility()
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    local damage = valid_ability and valid_ability:GetSpecialValueFor("reward_damage") or (self.reward_damage or 0)
    local caster = self:GetCaster()
    local winner = self.target
    if not winner or winner:IsNull() or not winner:IsAlive() then return end

    local mod_caster = (caster and not caster:IsNull()) and caster or winner
    local mod = winner:FindModifierByName("modifier_kachok_test_damage")
    if not mod then
        mod = winner:AddNewModifier( mod_caster, valid_ability, "modifier_kachok_test_damage", {} )
    end
    if mod and not mod:IsNull() then
        mod:SetStackCount(mod:GetStackCount() + damage)
    end

    local removed = false
    for _, duel_mod in ipairs(winner:FindAllModifiersByName("modifier_kachok_test")) do
        if duel_mod and not duel_mod:IsNull() and duel_mod.target == parent then
            duel_mod:Destroy()
            removed = true
        end
    end
    if not removed then
        winner:RemoveModifierByName("modifier_kachok_test")
    end

    winner:EmitSound("Hero_LegionCommander.Duel.Victory")
    local duel_victory_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_legion_commander/legion_commander_duel_victory.vpcf", PATTACH_OVERHEAD_FOLLOW, winner)
    ParticleManager:ReleaseParticleIndex(duel_victory_particle)
end

modifier_kachok_test_damage = class({})

function modifier_kachok_test_damage:IsPurgable()
    return false
end

function modifier_kachok_test_damage:GetAttributes()
    return MODIFIER_ATTRIBUTE_PERMANENT 
end

function modifier_kachok_test_damage:IsDebuff()
    return false
end

function modifier_kachok_test_damage:DeclareFunctions()
    local decFuncs =
    {
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,

    }

    return decFuncs
end

function modifier_kachok_test_damage:GetModifierPreAttack_BonusDamage()
    return self:GetStackCount()
end