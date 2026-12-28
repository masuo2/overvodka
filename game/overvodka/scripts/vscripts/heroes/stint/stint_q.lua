LinkLuaModifier("modifier_stint_q_barrier", "heroes/stint/stint_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stint_q_trigger", "heroes/stint/stint_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stint_q_nelya",   "heroes/stint/stint_q", LUA_MODIFIER_MOTION_NONE)

stint_q = class({})

function stint_q:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/stint_sounds.vsndevts", context)
    PrecacheResource("model", "models/heroes/marci/marci_base.vmdl", context)
    PrecacheResource("particle", "particles/econ/events/ti10/mjollnir_shield_ti10.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/crystal_maiden/ti9_immortal_staff/cm_ti9_golden_staff_lvlup_globe_spawn.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_game_spawn_v2.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/drow/drow_arcana/drow_arcana_shard_hypothermia_death_v2.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/marci/marci_lotus_keeper/marci_lotus_back_ambient_flower.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_marci/marci_unleash_cast.vpcf", context)
end

function stint_q:OnSpellStart()
    if not IsServer() then return end
    local caster   = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")

    local shieldMod = caster:FindModifierByName("modifier_stint_q_barrier")
    if shieldMod and not shieldMod:IsNull() then shieldMod:Destroy() end
    caster:AddNewModifier(caster, self, "modifier_stint_q_barrier", {duration = duration})
    local fv = RandomVector(150)
    local nelya = CreateUnitByName(
        "npc_nelya",
        caster:GetAbsOrigin() + fv,
        true,
        caster,
        caster:GetOwner(),
        caster:GetTeamNumber()
    )
    if not nelya or nelya:IsNull() then
        EmitSoundOn("stint_q", caster)
        return
    end
    local playerID = caster:GetPlayerOwnerID()
    if playerID and playerID >= 0 then
        nelya:SetControllableByPlayer(playerID, false)
    end
    nelya:SetOwner(caster)
    nelya:AddNewModifier(caster, self, "modifier_stint_q_trigger", {duration = duration})
    nelya:AddNewModifier(caster, self, "modifier_kill", {duration = duration + 0.5})
    local p = ParticleManager:CreateParticle("particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_game_spawn_v2.vpcf", PATTACH_ABSORIGIN_FOLLOW, nelya)
    ParticleManager:SetParticleControl(p, 0, nelya:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(p)
    EmitSoundOn("stint_q", caster)
end

modifier_stint_q_barrier = class({})

function modifier_stint_q_barrier:IsPurgable() return true end

function modifier_stint_q_barrier:OnCreated()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    self.barrier_max = ab:GetSpecialValueFor("shield") * parent:GetMaxHealth() / 100
    self.barrier_block = self.barrier_max
    self:SetHasCustomTransmitterData( true )
    self:SendBuffRefreshToClients()
    local effect = ParticleManager:CreateParticle("particles/econ/items/crystal_maiden/ti9_immortal_staff/cm_ti9_golden_staff_lvlup_globe_spawn.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControlEnt(effect, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true)
    ParticleManager:SetParticleControl(effect, 5, Vector(1, 1, 1))
    ParticleManager:ReleaseParticleIndex(effect)
    self.dispel = ab:GetSpecialValueFor("dispel")
    if self.dispel > 0 then
        self:StartIntervalThink(self.dispel)
        self:OnIntervalThink()
    end
end

function modifier_stint_q_barrier:AddCustomTransmitterData()
    self._txData = self._txData or {}
    self._txData.barrier_max   = self.barrier_max or 0
    self._txData.barrier_block = self.barrier_block or 0
    return self._txData
end

function modifier_stint_q_barrier:HandleCustomTransmitterData( data )
    self.barrier_max = data.barrier_max
    self.barrier_block = data.barrier_block
end

function modifier_stint_q_barrier:GetAttributes()
    return MODIFIER_ATTRIBUTE_MULTIPLE
end

function modifier_stint_q_barrier:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    parent:Purge(false, true, false, true, false)
end


function modifier_stint_q_barrier:DeclareFunctions()
    return { MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT }
end

function modifier_stint_q_barrier:GetModifierIncomingDamageConstant(params)
    if IsClient() then
		if params and params.report_max then
			return self.barrier_max or 0
		else
			return self.barrier_block or 0
		end
	end
    if not params or not params.damage or params.damage <= 0 then
        return 0
    end
    if not self.barrier_block or self.barrier_block <= 0 then
        return 0
    end
    if params.damage >= self.barrier_block then
        local block = self.barrier_block
        self.barrier_block = 0
		self:Destroy()
        return -block
	else
		self.barrier_block = self.barrier_block - params.damage
        self:SendBuffRefreshToClients()
		return -params.damage
	end
end

function modifier_stint_q_barrier:GetEffectName()
    return "particles/econ/events/ti10/mjollnir_shield_ti10.vpcf"
end

function modifier_stint_q_barrier:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_stint_q_trigger = class({})

function modifier_stint_q_trigger:IsHidden()    return false end
function modifier_stint_q_trigger:IsPurgable()  return false end

function modifier_stint_q_trigger:OnCreated()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local caster = self:GetCaster()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not caster or caster:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    self.radius    = ab:GetSpecialValueFor("radius")
    self.cd_single = ab:GetSpecialValueFor("cooldown_single")
    self.hits      = math.max(1, ab:GetSpecialValueFor("hits"))
    self.speed     = 1000
    self.busy      = false
    self.hitCount  = 0
    self.nextScan  = 0
    self.currentTarget = nil
    self.base_damage = ab:GetSpecialValueFor("base_damage")
    self.level_damage = ab:GetSpecialValueFor("level_damage")
    self.damage = self.base_damage + self.level_damage * caster:GetLevel()
    self.attack_rate = 0.9 / self.hits
    self:StartIntervalThink(0.1)
end

function modifier_stint_q_trigger:GetModifierPreAttack_BonusDamage()
    return self.damage or 0
end

function modifier_stint_q_trigger:GetModifierFixedAttackRate()
    if not IsServer() then return end
    return self.attack_rate
end

function modifier_stint_q_trigger:DeclareFunctions()
    return { 
        MODIFIER_EVENT_ON_ATTACK_LANDED,  
        MODIFIER_PROPERTY_FIXED_ATTACK_RATE,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
    }
end

function modifier_stint_q_trigger:OnIntervalThink()
    if not IsServer() then return end
    local ab     = self:GetAbility()
    local nelya  = self:GetParent()
    local caster = self:GetCaster()
    if not ab or ab:IsNull() or not nelya or nelya:IsNull() or not nelya:IsAlive() or not caster or caster:IsNull() then
        self:Destroy()
        return
    end
    local now = GameRules:GetGameTime()
    local casterPos = caster:GetAbsOrigin()
    local dist = (nelya:GetAbsOrigin() - casterPos):Length2D()
    if not self.busy and dist >= 2000 then
        FindClearSpaceForUnit( nelya, casterPos + RandomVector(150), false )
    elseif not self.busy and dist >= 200 then
        nelya:MoveToPosition(casterPos + RandomVector(150))
    end
    if self.busy then
        if not self.currentTarget or self.currentTarget:IsNull()
        or (not self.currentTarget:IsAlive())
        or not caster:CanEntityBeSeenByMyTeam( self.currentTarget ) or self.currentTarget:IsAttackImmune()
        or not self.currentTarget:IsPositionInRange(casterPos, self.radius + 500) then
            self.hitCount = 0
            self:FinishRun()
            return
        end
    end
    if self.busy or now < self.nextScan then
        return
    end
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(), casterPos, nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE + DOTA_UNIT_TARGET_FLAG_NOT_ATTACK_IMMUNE,
        FIND_CLOSEST,
        false
    )
    local target = enemies[1]
    if not target then
        local creeps = FindUnitsInRadius(
            caster:GetTeamNumber(), casterPos, nil,
            self.radius,
            DOTA_UNIT_TARGET_TEAM_ENEMY,
            DOTA_UNIT_TARGET_BASIC,
            DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE + DOTA_UNIT_TARGET_FLAG_NOT_ATTACK_IMMUNE,
            FIND_CLOSEST,
            false
        )
        target = creeps[1]
        if not target then
            return
        end
    end
    self.busy = true
    self.hitCount = self.hits
    self.currentTarget = target
    nelya:AddNewModifier(caster, ab, "modifier_stint_q_nelya", {duration = 1.0})
    nelya:MoveToTargetToAttack(target)
    local effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_marci/marci_unleash_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, nelya)
    ParticleManager:ReleaseParticleIndex( effect_cast )
    EmitSoundOn("stint_q_appear", nelya)
end

function modifier_stint_q_trigger:FinishRun()
    if not IsServer() then return end
    local nelya  = self:GetParent()
    local caster = self:GetCaster()
    local ab     = self:GetAbility()
    self.busy        = false
    self.currentTarget = nil
    self.nextScan    = GameRules:GetGameTime() + (self.cd_single or 1)
    if not nelya or nelya:IsNull() or not nelya:IsAlive() then return end
    nelya:Stop()
    if caster and not caster:IsNull() then
        nelya:MoveToPosition(caster:GetAbsOrigin())
        if ab and not ab:IsNull() then
            nelya:AddNewModifier(caster, ab, "modifier_stint_q_nelya", {duration = 0.5})
        end
    end
end

function modifier_stint_q_trigger:OnAttackLanded(params)
    if not IsServer() then return end
    if params.attacker ~= self:GetParent() then return end
    if not self.busy then return end
    self.hitCount = self.hitCount - 1
    if self.hitCount <= 0 then
        self:FinishRun()
    end
end

function modifier_stint_q_trigger:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local pos = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle(
        "particles/econ/items/drow/drow_arcana/drow_arcana_shard_hypothermia_death_v2.vpcf",
        PATTACH_WORLDORIGIN,
        nil
    )
    ParticleManager:SetParticleControl(effect_cast, 0, pos)
    ParticleManager:SetParticleControl(effect_cast, 3, pos)
    ParticleManager:ReleaseParticleIndex(effect_cast)
    parent:AddNoDraw()
    Timers:CreateTimer(FrameTime(), function()
        if parent and not parent:IsNull() then
            UTIL_Remove(parent)
        end
    end)
end

function modifier_stint_q_trigger:CheckState()
    return {
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_UNSELECTABLE]      = true,
        [MODIFIER_STATE_INVULNERABLE]      = true,
        [MODIFIER_STATE_NO_HEALTH_BAR]     = true,
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
    }
end

modifier_stint_q_nelya = class({})

function modifier_stint_q_nelya:IsHidden()   return true end
function modifier_stint_q_nelya:IsPurgable() return false end

function modifier_stint_q_nelya:OnCreated(kv)
    if not IsServer() then return end
end

function modifier_stint_q_nelya:DeclareFunctions()
    return {
      MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE_MIN,
    }
end

function modifier_stint_q_nelya:GetModifierMoveSpeed_AbsoluteMin()
    return 1000
end