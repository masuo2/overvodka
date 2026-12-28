LinkLuaModifier("modifier_misolo_r_hidden", "heroes/misolo/misolo_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_misolo_r_warrior", "heroes/misolo/misolo_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_misolo_r_scepter_shield", "heroes/misolo/misolo_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_misolo_visage_silent_as_the_grave", "heroes/misolo/misolo_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_misolo_arc_flux", "heroes/misolo/misolo_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_misolo_arc_spark_wraith", "heroes/misolo/misolo_r", LUA_MODIFIER_MOTION_NONE)

misolo_r = class({})
misolo_r_return = class({})


misolo_visage_soul_assumption = class({})


misolo_visage_silent_as_the_grave = class({})


misolo_arc_flux = class({})


misolo_arc_spark_wraith = class({})



modifier_misolo_r_hidden = class({})
modifier_misolo_r_warrior = class({})
modifier_misolo_r_scepter_shield = class({})
modifier_misolo_visage_silent_as_the_grave = class({})
modifier_misolo_arc_flux = class({})
modifier_misolo_arc_spark_wraith = class({})

function misolo_r:Precache(context)
    PrecacheUnitByNameSync("npc_dota_misolo_beast_warrior", context)
    PrecacheUnitByNameSync("npc_dota_misolo_visage_warrior", context)
    PrecacheUnitByNameSync("npc_dota_misolo_arc_warrior", context)

    PrecacheResource("particle", "particles/units/heroes/hero_brewmaster/brewmaster_primal_split.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_visage/visage_soul_assumption_bolt.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_arc_warden/arc_warden_flux_tgt.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_arc_warden/arc_warden_wraith_prj.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_arc_warden/arc_warden_wraith.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_arc_warden/arc_warden_flux_cast.vpcf", context)
    PrecacheResource("particle", "particles/econ/events/ti6/mjollnir_shield_ti6.vpcf", context)
    PrecacheResource("particle", "particles/econ/events/ti6/maelstorm_ti6.vpcf", context)
    PrecacheResource("particle_folder", "particles/units/heroes/hero_beastmaster", context)
    PrecacheResource("particle", "particles/heroes/misolo/misolo_r_cast.vpcf", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_brewmaster.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_visage.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_arc_warden.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_beastmaster.vsndevts", context)
end

function misolo_r:HasScepterUpgradeActive()
    local caster = self:GetCaster()
    return IsValid(caster) and caster:HasScepter()
end

function misolo_r:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if IsValid(caster) then
		StopSoundOn( "misolo_r_start", caster )
	end
    if self.particle then
        ParticleManager:DestroyParticle(self.particle, false)
        ParticleManager:ReleaseParticleIndex(self.particle)
        self.particle = nil
    end
end

function misolo_r:OnAbilityPhaseStart()
	if not IsServer() then return true end
	local caster = self:GetCaster()
	if not IsValid(caster) then return false end
    if self.particle then
        ParticleManager:DestroyParticle(self.particle, false)
        ParticleManager:ReleaseParticleIndex(self.particle)
        self.particle = nil
    end
    self.particle = ParticleManager:CreateParticle("particles/units/heroes/hero_brewmaster/brewmaster_primal_split.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(self.particle, 0, caster:GetAbsOrigin())
	EmitSoundOn( "misolo_r_start", caster )
	return true
end

function misolo_r:OnUnStolen()
    if not IsServer() then return end
    if self._split_active and not self._split_finished then
        self:FinishSplit(true)
    end
end

function misolo_r:OnSpellStart()
    if not IsServer() then return end

    if self.particle then
        ParticleManager:DestroyParticle(self.particle, false)
        ParticleManager:ReleaseParticleIndex(self.particle)
        self.particle = nil
    end

    local caster = self:GetCaster()
    if not IsValid(caster) or self._split_active then return end

    local p = ParticleManager:CreateParticle("particles/heroes/misolo/misolo_r_cast.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(p, 0, caster:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(p)

    -- misolo_r follows the Primal Split flow: hide the real hero, spawn 3 controllable warriors, then either return the hero or kill him.
    self._split_id = (self._split_id or 0) + 1
    local split_id = self._split_id
    self._split_active = true
    self._split_finished = false
    self._hidden_position = caster:GetAbsOrigin()
    self._warriors = {}
    self._split_killer = nil

    caster:Interrupt()
    caster:Stop()
    caster:AddNewModifier(caster, self, "modifier_misolo_r_hidden", {})

    EmitSoundOn("Hero_Brewmaster.PrimalSplit.Cast", caster)

    self:SpawnWarriors()

    local duration = self:GetSpecialValueFor("split_duration")
    EmitSoundOn("misolo_r", caster)
    Timers:CreateTimer(duration, function()
        if not IsValid(self) or self._split_id ~= split_id or self._split_finished then
            return
        end

        self:FinishSplit(self:GetPriorityWarrior() ~= nil)
    end)
end

function misolo_r:GetPriorityWarrior()
    for _, role in ipairs({"beast", "visage", "arc"}) do
        local warrior = self._warriors and self._warriors[role] or nil
        if IsValid(warrior) and warrior:IsAlive() then
            return warrior
        end
    end
end

function misolo_r:SendSplitSelectionEvent()
    local caster = self:GetCaster()
    if not IsValid(caster) then return end

    local player = caster:GetPlayerOwner()
    if not IsValid(player) then return end

    local payload = {
        caster = caster:entindex(),
    }
    local primary = self:GetPriorityWarrior()
    if IsValid(primary) then
        payload.primary = primary:entindex()
    end

    for _, role in ipairs({"beast", "visage", "arc"}) do
        local warrior = self._warriors and self._warriors[role] or nil
        if IsValid(warrior) then
            payload[role] = warrior:entindex()
        end
    end

    CustomGameEventManager:Send_ServerToPlayer(player, "misolo_r_select_split_units", payload)
end

function misolo_r:SendReturnSelectionEvent()
    local caster = self:GetCaster()
    if not IsValid(caster) then return end

    local player = caster:GetPlayerOwner()
    if not IsValid(player) then return end

    CustomGameEventManager:Send_ServerToPlayer(player, "misolo_r_select_return_unit", {
        unit_entindex = caster:entindex(),
    })
end

function misolo_r:SpawnWarriors()
    local caster = self:GetCaster()
    if not IsValid(caster) then return end

    local origin = caster:GetAbsOrigin()
    local forward = caster:GetForwardVector()
    forward.z = 0
    if forward:Length2D() <= 0 then
        forward = Vector(1, 0, 0)
    else
        forward = forward:Normalized()
    end

    local right = Vector(-forward.y, forward.x, 0)
    local spawns = {
        {"beast", "npc_dota_misolo_beast_warrior", origin + forward * 100},
        {"visage", "npc_dota_misolo_visage_warrior", origin - forward * 50 - right * 86.6},
        {"arc", "npc_dota_misolo_arc_warrior", origin - forward * 50 + right * 86.6},
    }

    for _, data in ipairs(spawns) do
        local warrior = CreateUnitByName(data[2], data[3], true, caster, caster, caster:GetTeamNumber())
        if IsValid(warrior) then
            warrior:SetOwner(caster)
            warrior:SetControllableByPlayer(caster:GetPlayerOwnerID(), true)
            warrior:SetForwardVector(forward)
            warrior:SetDeathXP(0)
            warrior:SetMinimumGoldBounty(0)
            warrior:SetMaximumGoldBounty(0)
            warrior._misolo_split_role = data[1]

            warrior:AddNewModifier(caster, self, "modifier_phased", {})
            FindClearSpaceForUnit(warrior, data[3], true)
            self:SetupWarrior(warrior)
            self._warriors[data[1]] = warrior
        end
    end

    ResolveNPCPositions(origin, 128)
    self:SendSplitSelectionEvent()
end

function misolo_r:SetupWarrior(warrior)
    local health = self:GetSpecialValueFor("units_health")
    local damage = self:GetSpecialValueFor("units_damage")
    local mana = self:GetSpecialValueFor("units_mana")
    local level = self:GetLevel()

    warrior:AddNewModifier(self:GetCaster(), self, "modifier_misolo_r_warrior", {})
    warrior:SetBaseMaxHealth(health)
    warrior:SetMaxHealth(health)
    warrior:SetHealth(health)
    warrior:SetBaseDamageMin(damage)
    warrior:SetBaseDamageMax(damage)

    for i = 0, 5 do
        local ability = warrior:GetAbilityByIndex(i)
        if ability then
            local max_level = 1
            if ability.GetMaxLevel then
                max_level = math.max(ability:GetMaxLevel() or 1, 1)
            end

            local target_level = math.min(level, max_level)
            if target_level > 0 then
                ability:SetLevel(target_level)
            end

            ability:EndCooldown()
            if ability.RefreshCharges then
                ability:RefreshCharges()
            end
        end
    end

    self:UpdateWarriorScepterState(warrior)

    Timers:CreateTimer(FrameTime(), function()
        if not IsValid(warrior) then return end
        warrior:SetMana(mana)
    end)
end

function misolo_r:UpdateWarriorScepterState(warrior)
    if not IsValid(warrior) then return end

    local has_scepter = self:HasScepterUpgradeActive()
    local return_ability = warrior:FindAbilityByName("misolo_r_return")

    if IsValid(return_ability) then
        if return_ability:GetLevel() < 1 then
            return_ability:SetLevel(1)
        end

        return_ability:SetHidden(not has_scepter)
        return_ability:SetActivated(has_scepter)
    end

    if has_scepter then
        if not warrior:HasModifier("modifier_misolo_r_scepter_shield") then
            warrior:AddNewModifier(self:GetCaster(), self, "modifier_misolo_r_scepter_shield", {})
        end
    else
        warrior:RemoveModifierByName("modifier_misolo_r_scepter_shield")
    end
end

function misolo_r:RemoveWarriors()
    local to_remove = {}
    for _, role in ipairs({"beast", "visage", "arc"}) do
        local warrior = self._warriors and self._warriors[role] or nil
        if IsValid(warrior) then
            warrior._misolo_split_cleaning = true
            warrior:AddNoDraw()
            warrior:RemoveModifierByName("modifier_misolo_r_scepter_shield")
            if warrior:IsAlive() then
                warrior:ForceKill(false)
            end
            to_remove[#to_remove + 1] = warrior
        end
    end

    self._warriors = {}

    if #to_remove > 0 then
        -- Defer UTIL_Remove so in-flight vanilla Wild Axes / return spell / projectiles never dereference a deleted C++ entity.
        Timers:CreateTimer(2.0, function()
            for _, warrior in ipairs(to_remove) do
                if IsValid(warrior) then
                    UTIL_Remove(warrior)
                end
            end
        end)
    end
end

function misolo_r:FinishSplit(success, killer, forced_warrior)
    local caster = self:GetCaster()
    if not IsValid(caster) or self._split_finished then return end

    self._split_finished = true
    self._split_active = false

    StopSoundOn("misolo_r", caster)

    local is_forced_return = IsValid(forced_warrior)

    local warrior = nil
    if IsValid(forced_warrior) and forced_warrior:IsAlive() then
        warrior = forced_warrior
    else
        warrior = self:GetPriorityWarrior()
    end

    local return_position = self._hidden_position or caster:GetAbsOrigin()
    local return_forward = caster:GetForwardVector()

    if success and IsValid(warrior) and warrior:IsAlive() then
        return_position = warrior:GetAbsOrigin()
        return_forward = warrior:GetForwardVector()
    end

    if is_forced_return and IsValid(warrior) then
        EmitSoundOn("Hero_Brewmaster.PrimalSplit.Return", warrior)
    end

    self:RemoveWarriors()

    if caster:HasModifier("modifier_misolo_r_hidden") then
        caster:RemoveModifierByName("modifier_misolo_r_hidden")
    else
        caster:RemoveNoDraw()
    end

    FindClearSpaceForUnit(caster, return_position, true)
    ResolveNPCPositions(return_position, 128)
    caster:SetForwardVector(return_forward)
    self:SendReturnSelectionEvent()

    if success then
        caster:Stop()
    else
        if not IsValid(killer) then
            killer = self._split_killer
        end

        if not IsValid(killer) then
            killer = caster
        end

        caster:Kill(self, killer)
    end

    self._hidden_position = nil
    self._split_killer = nil
end

function misolo_r_return:Spawn()
    if not IsServer() then return end
    if self:IsTrained() then return end
    self:SetLevel(1)
end

function misolo_r_return:IsStealable() return false end
function misolo_r_return:ProcsMagicStick() return false end

function misolo_r_return:OnSpellStart()
    if not IsServer() then return end

    local warrior = self:GetCaster()
    if not IsValid(warrior) or not warrior:IsAlive() then return end

    local owner = warrior:GetOwner()
    if not IsValid(owner) or not owner:HasScepter() then return end

    local split = owner:FindAbilityByName("misolo_r")
    if not IsValid(split) or split._split_finished or not split._split_active then return end

    split:FinishSplit(true, nil, warrior)
end

function modifier_misolo_r_hidden:IsHidden() return true end
function modifier_misolo_r_hidden:IsPurgable() return false end
function modifier_misolo_r_hidden:RemoveOnDeath() return false end

function modifier_misolo_r_hidden:OnCreated()
    if not IsServer() then return end

    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(parent, ability) then
        self:Destroy()
        return
    end
    parent:AddNoDraw()
    local interval = math.max(ability:GetSpecialValueFor("hidden_position_update_interval"), 0.03)
    self:StartIntervalThink(interval)
end

function modifier_misolo_r_hidden:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(parent, ability) then
        self:Destroy()
        return
    end

    if ability._split_finished then
        self:Destroy()
        return
    end

    local warrior = ability:GetPriorityWarrior()
    if not IsValid(warrior) then
        ability:FinishSplit(false)
        return
    end

    ability._hidden_position = warrior:GetAbsOrigin()
    parent:SetAbsOrigin(ability._hidden_position)
    parent:SetForwardVector(warrior:GetForwardVector())
end

function modifier_misolo_r_hidden:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) then
        parent:RemoveNoDraw()
    end
    local ability = self:GetAbility()
    if IsValid(ability) and ability._split_active and not ability._split_finished then
        ability:FinishSplit(true)
    end
end

function modifier_misolo_r_hidden:CheckState()
    return {
        [MODIFIER_STATE_OUT_OF_GAME] = true,
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_UNTARGETABLE] = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP_FOR_ENEMIES] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_ATTACK_IMMUNE] = true,
        [MODIFIER_STATE_STUNNED] = true,
    }
end

function modifier_misolo_r_warrior:IsHidden() return true end
function modifier_misolo_r_warrior:IsPurgable() return false end
function modifier_misolo_r_warrior:RemoveOnDeath() return false end

function modifier_misolo_r_warrior:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_DEATH,
        MODIFIER_PROPERTY_EXTRA_MANA_BONUS,
    }
end

function modifier_misolo_r_warrior:GetModifierExtraManaBonus()
    local ability = self:GetAbility()
    if not IsValid(ability) then
        return 0
    end

    return math.max(0, ability:GetSpecialValueFor("units_mana") - 300)
end

function modifier_misolo_r_warrior:OnDeath(params)
    if not IsServer() then return end
    local parent = self:GetParent()
    if params.unit ~= parent or (IsValid(parent) and parent._misolo_split_cleaning) then return end

    local ability = self:GetAbility()
    if not IsValid(ability) or ability._split_finished then return end

    if IsValid(params.attacker) then
        ability._split_killer = params.attacker
    end

    local split_id = ability._split_id
    Timers:CreateTimer(FrameTime(), function()
        if not IsValid(ability) or ability._split_id ~= split_id or ability._split_finished then
            return
        end

        if ability:GetPriorityWarrior() then
            return
        end

        ability:FinishSplit(false, ability._split_killer)
    end)
end

function modifier_misolo_r_scepter_shield:IsHidden() return true end
function modifier_misolo_r_scepter_shield:IsPurgable() return false end
function modifier_misolo_r_scepter_shield:RemoveOnDeath() return false end

function modifier_misolo_r_scepter_shield:OnCreated()
    local ability = self:GetAbility()
    if not IsValid(ability) then return end
    self.chance = ability:GetSpecialValueFor("scepter_shield_chance")
    self.damage = ability:GetSpecialValueFor("scepter_shield_damage")
    self.health_pct = ability:GetSpecialValueFor("scepter_shield_health_pct")
    self.radius = ability:GetSpecialValueFor("scepter_shield_radius")
    self.additional_targets = ability:GetSpecialValueFor("scepter_shield_additional_targets")
    self.next_proc_time = 0
end

function modifier_misolo_r_scepter_shield:OnRefresh()
    self:OnCreated()
end

function modifier_misolo_r_scepter_shield:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_ATTACK_LANDED,
    }
end

function modifier_misolo_r_scepter_shield:GetEffectName()
    return "particles/econ/events/ti6/mjollnir_shield_ti6.vpcf"
end

function modifier_misolo_r_scepter_shield:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_misolo_r_scepter_shield:OnAttackLanded(params)
    if not IsServer() then return end

    local parent = self:GetParent()
    local owner = self:GetCaster()
    local ability = self:GetAbility()
    local attacker = params.attacker

    if params.target ~= parent or not IsValid(parent, owner, ability, attacker) then return end
    if attacker:GetTeamNumber() == parent:GetTeamNumber() then return end
    if attacker:IsBuilding() or attacker:IsOther() or attacker:IsInvulnerable() or attacker:IsOutOfGame() then return end
    local now = GameRules:GetGameTime()
    if now < (self.next_proc_time or 0) then return end
    if not owner:HasScepter() or not RollPercentage(self.chance or 0) then return end
    self.next_proc_time = now + 0.25

    local shield_damage = (self.damage or 0) + attacker:GetHealth() * (self.health_pct or 0) * 0.01
    local victims = {}
    local victim_count = 0
    local max_victims = (self.additional_targets or 0) + 1

    local function add_target(target)
        if victim_count >= max_victims then return end
        if not IsValid(target) or not target:IsAlive() then return end
        if target:IsBuilding() or target:IsOther() or target:IsInvulnerable() or target:IsOutOfGame() then return end
        if target:GetTeamNumber() == parent:GetTeamNumber() then return end

        local entindex = target:entindex()
        if victims[entindex] then return end
        victims[entindex] = target
        victim_count = victim_count + 1
    end

    add_target(attacker)

    local enemies = FindUnitsInRadius(
        parent:GetTeamNumber(),
        parent:GetAbsOrigin(),
        nil,
        self.radius or 0,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_CLOSEST,
        false
    )

    for _, enemy in ipairs(enemies) do
        add_target(enemy)
        if victim_count >= max_victims then
            break
        end
    end

    local damage_table = {
        attacker = parent,
        damage = shield_damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = ability,
    }
    for _, target in pairs(victims) do
        if not IsValid(parent) then break end
        if IsValid(target) and target:IsAlive() then
            local particle = ParticleManager:CreateParticle("particles/econ/events/ti6/maelstorm_ti6.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
            ParticleManager:SetParticleControlEnt(particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0, 0, 0), true)
            ParticleManager:SetParticleControlEnt(particle, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0, 0, 0), true)
            ParticleManager:ReleaseParticleIndex(particle)

            damage_table.victim = target
            ApplyDamage(damage_table)
        end
    end
end

function misolo_visage_soul_assumption:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not IsValid(caster, target) then return end
    if target:TriggerSpellAbsorb(self) then return end

    self._owner_hero = caster:GetOwner()
    ProjectileManager:CreateTrackingProjectile({
        Target = target,
        Source = caster,
        Ability = self,
        EffectName = "particles/units/heroes/hero_visage/visage_soul_assumption_bolt.vpcf",
        iMoveSpeed = self:GetSpecialValueFor("projectile_speed"),
        bDodgeable = true,
        bVisibleToEnemies = true,
        bProvidesVision = false,
    })

    EmitSoundOn("Hero_Visage.SoulAssumption.Cast", caster)
end

function misolo_visage_soul_assumption:OnProjectileHit(target, location)
    if not IsServer() then return end
    if not IsValid(target) or not target:IsAlive() then return end

    local caster = self:GetCaster()
    local attacker = IsValid(caster) and caster or (IsValid(self._owner_hero) and self._owner_hero or nil)
    if not attacker then return end

    ApplyDamage({
        victim = target,
        attacker = attacker,
        damage = self:GetSpecialValueFor("damage"),
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self,
    })

    if IsValid(target) then
        EmitSoundOn("Hero_Visage.SoulAssumption.Target", target)
    end
end

function misolo_visage_silent_as_the_grave:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not IsValid(caster) then return end

    caster:AddNewModifier(caster, self, "modifier_misolo_visage_silent_as_the_grave", {duration = self:GetSpecialValueFor("duration")})
    EmitSoundOn("Hero_Visage.BecomeInvis", caster)
end

function modifier_misolo_visage_silent_as_the_grave:IsHidden() return false end
function modifier_misolo_visage_silent_as_the_grave:IsPurgable() return true end

function modifier_misolo_visage_silent_as_the_grave:OnCreated()
    local ability = self:GetAbility()
    self.bonus_movespeed = IsValid(ability) and ability:GetSpecialValueFor("bonus_movespeed") or 300
    if self.bonus_movespeed <= 0 then
        self.bonus_movespeed = 300
    end
end

function modifier_misolo_visage_silent_as_the_grave:OnRefresh()
    self:OnCreated()
end

function modifier_misolo_visage_silent_as_the_grave:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
    }
end

function modifier_misolo_visage_silent_as_the_grave:GetModifierIgnoreMovespeedLimit()
	return 1
end

function modifier_misolo_visage_silent_as_the_grave:GetModifierMoveSpeedBonus_Constant()
    return self.bonus_movespeed or 300
end

function modifier_misolo_visage_silent_as_the_grave:GetTexture()
    return "visage_silent_as_the_grave"
end

function misolo_arc_flux:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not IsValid(caster, target) then return end
    if target:TriggerSpellAbsorb(self) then return end

    local cast_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_arc_warden/arc_warden_flux_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
	ParticleManager:SetParticleControlEnt(cast_particle, 0, caster, PATTACH_POINT_FOLLOW, "attach_attack1", caster:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(cast_particle, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(cast_particle, 2, caster, PATTACH_POINT_FOLLOW, "attach_attack2", caster:GetAbsOrigin(), true)
    ParticleManager:ReleaseParticleIndex(cast_particle)

    local owner = caster:GetOwner()
    target:AddNewModifier(caster, self, "modifier_misolo_arc_flux", {
        duration = self:GetSpecialValueFor("duration"),
        owner_entindex = IsValid(owner) and owner:entindex() or -1,
    })
    EmitSoundOn("Hero_ArcWarden.Flux.Cast", caster)
    EmitSoundOn("Hero_ArcWarden.Flux.Target", target)
end

function modifier_misolo_arc_flux:IsHidden() return false end
function modifier_misolo_arc_flux:IsDebuff() return true end
function modifier_misolo_arc_flux:IsPurgable() return true end

function modifier_misolo_arc_flux:OnCreated(kv)
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.damage_per_second = ability:GetSpecialValueFor("damage_per_second")
        self.slow_pct = ability:GetSpecialValueFor("slow_pct")
    else
        self.damage_per_second = self.damage_per_second or 0
        self.slow_pct = self.slow_pct or 0
    end

    if not IsServer() then return end
    kv = kv or {}
    local owner_idx = tonumber(kv.owner_entindex)
    if owner_idx and owner_idx >= 0 then
        self.owner_hero = EntIndexToHScript(owner_idx)
    elseif IsValid(self:GetCaster()) then
        self.owner_hero = self:GetCaster():GetOwner()
    end

    self.flux_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_arc_warden/arc_warden_flux_tgt.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
	ParticleManager:SetParticleControlEnt(self.flux_particle, 2, self:GetParent(), PATTACH_ABSORIGIN_FOLLOW, nil, self:GetParent():GetAbsOrigin(), true)
	self:AddParticle(self.flux_particle, false, false, -1, false, false)

    self:StartIntervalThink(1.0)
end

function modifier_misolo_arc_flux:OnRefresh(kv)
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.damage_per_second = ability:GetSpecialValueFor("damage_per_second")
        self.slow_pct = ability:GetSpecialValueFor("slow_pct")
    end
end

function modifier_misolo_arc_flux:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local caster = self:GetCaster()
    local attacker = IsValid(caster) and caster or (IsValid(self.owner_hero) and self.owner_hero or nil)
    if not attacker then
        self:Destroy()
        return
    end
    local ability = self:GetAbility()

    ApplyDamage({
        victim = parent,
        attacker = attacker,
        damage = self.damage_per_second or 0,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = IsValid(ability) and ability or nil,
    })
end

function modifier_misolo_arc_flux:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_misolo_arc_flux:GetModifierMoveSpeedBonus_Percentage()
    return -(self.slow_pct or 0)
end

function modifier_misolo_arc_flux:GetTexture()
    return "arc_warden_flux"
end

function misolo_arc_spark_wraith:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    self._owner_hero = caster:GetOwner()
    local point = self:GetCursorPosition()
    CreateModifierThinker(caster, self, "modifier_misolo_arc_spark_wraith", {duration = self:GetSpecialValueFor("activation_time") + self:GetSpecialValueFor("watch_duration")}, point, caster:GetTeamNumber(), false)
    EmitSoundOn("Hero_ArcWarden.SparkWraith.Cast", caster)
end

function misolo_arc_spark_wraith:OnProjectileHit(target, location)
    if not IsServer() then return end
    if not IsValid(target) or not target:IsAlive() then return end

    local caster = self:GetCaster()
    local attacker = IsValid(caster) and caster or (IsValid(self._owner_hero) and self._owner_hero or nil)
    if not attacker then return end

    ApplyDamage({
        victim = target,
        attacker = attacker,
        damage = self:GetSpecialValueFor("damage"),
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self,
    })

    if IsValid(target) then
        EmitSoundOn("Hero_ArcWarden.SparkWraith.Damage", target)
    end
end

function modifier_misolo_arc_spark_wraith:IsHidden() return true end
function modifier_misolo_arc_spark_wraith:IsPurgable() return false end

function modifier_misolo_arc_spark_wraith:OnCreated()
    local ability = self:GetAbility()
    self.radius = IsValid(ability) and ability:GetSpecialValueFor("radius") or 375
    self.activation_time = IsValid(ability) and ability:GetSpecialValueFor("activation_time") or 2.0

    if not IsServer() then return end
    if not IsValid(ability) then
        self:Destroy()
        return
    end

    self.armed = false
    self.particle = ParticleManager:CreateParticle("particles/units/heroes/hero_arc_warden/arc_warden_wraith.vpcf", PATTACH_ABSORIGIN, self:GetParent())
    ParticleManager:SetParticleControl(self.particle, 0, self:GetParent():GetAbsOrigin())
    ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, self.radius, self.radius))
    self:AddParticle(self.particle, false, false, -1, false, false)
    self:StartIntervalThink(math.max(self.activation_time, 0.1))
end

function modifier_misolo_arc_spark_wraith:OnIntervalThink()
    if not IsServer() then return end

    if not self.armed then
        self.armed = true
        self:StartIntervalThink(0.1)
        return
    end

    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(parent, caster, ability) then
        self:Destroy()
        return
    end

    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        parent:GetAbsOrigin(),
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_CLOSEST,
        false
    )

    local projectile_speed = ability:GetSpecialValueFor("projectile_speed")
    for _, enemy in ipairs(enemies) do
        if IsValid(enemy) and enemy:IsAlive() and not enemy:IsInvulnerable() and not enemy:IsOutOfGame() then
            ProjectileManager:CreateTrackingProjectile({
                Target = enemy,
                Source = parent,
                Ability = ability,
                EffectName = "particles/units/heroes/hero_arc_warden/arc_warden_wraith_prj.vpcf",
                iMoveSpeed = projectile_speed,
                bDodgeable = true,
                bVisibleToEnemies = true,
                bProvidesVision = false,
            })

            EmitSoundOn("Hero_ArcWarden.SparkWraith.Activate", enemy)
            self:Destroy()
            return
        end
    end
end

function modifier_misolo_arc_spark_wraith:OnDestroy()
    if not IsServer() then return end
    if IsValid(self:GetParent()) then
        UTIL_Remove(self:GetParent())
    end
end
