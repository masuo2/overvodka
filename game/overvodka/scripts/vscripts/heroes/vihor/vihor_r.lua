LinkLuaModifier("modifier_vihor_r", "heroes/vihor/vihor_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_vihor_r_debuff", "heroes/vihor/vihor_r", LUA_MODIFIER_MOTION_NONE)

vihor_ultimate = class({})

function vihor_ultimate:Precache(context)
    PrecacheResource("particle", "particles/units/heroes/hero_gyrocopter/gyro_death_explosion.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/techies/techies_arcana/techies_suicide_arcana.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_marci/marci_bodyguard_radius_glow.vpcf", context)
    PrecacheResource("particle", "particles/heroes/vihor/vihor_ultimate_buildup.vpcf", context)
    PrecacheResource("particle", "particles/heroes/vihor/vihor_ultimate_vortex.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/arc_warden/arc_warden_frostivus_2023/arc_warden_magnetic_frostivus_start.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/antimage/antimage_ti7/antimage_blink_start_ti7_flame.vpcf", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_shredder.vsndevts", context)
end

function vihor_ultimate:ClearPhaseEffects()
    for _, particle in ipairs(self.phase_particles or {}) do
        ParticleManager:DestroyParticle(particle, true)
        ParticleManager:ReleaseParticleIndex(particle)
    end
    self.phase_particles = nil
    StopSoundOn("vihor_r_start", self:GetCaster())
end

function vihor_ultimate:OnAbilityPhaseStart()
    if not IsServer() then return true end
    self:ClearPhaseEffects()
    self.phase_particles = {
        ParticleManager:CreateParticle("particles/econ/items/arc_warden/arc_warden_frostivus_2023/arc_warden_magnetic_frostivus_start.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetCaster()),
        ParticleManager:CreateParticle("particles/econ/items/antimage/antimage_ti7/antimage_blink_start_ti7_flame.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetCaster()),
    }
    EmitSoundOn("vihor_r_start", self:GetCaster())
    return true
end

function vihor_ultimate:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    self:ClearPhaseEffects()
end

function vihor_ultimate:OnSpellStart()
    if not IsServer() then return end
    self:ClearPhaseEffects()
    self:GetCaster():AddNewModifier(self:GetCaster(), self, "modifier_vihor_r", {duration = self:GetSpecialValueFor("duration_to_explosion")})
end

local function CanDance(unit)
    return IsValid(unit) and unit:IsAlive() and not unit:IsInvulnerable()
        and not unit:IsDebuffImmune() and not unit:HasModifier("modifier_macan_r")
        and not unit:HasModifier("modifier_black_king_bar_immune")
end

modifier_vihor_r = class({})

function modifier_vihor_r:IsPurgable() return false end
function modifier_vihor_r:IsPurgeException() return false end
function modifier_vihor_r:RemoveOnDeath() return false end

function modifier_vihor_r:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    self.radius = ability:GetSpecialValueFor("radius")
    self.stop_radius = ability:GetSpecialValueFor("stop_radius")
    self.attack_interval = ability:GetSpecialValueFor("attack_interval")
    self.tick_damage = ability:GetSpecialValueFor("tick_damage")
    self.flat_damage = GetMapName() == "overvodka_5x5" and ability:GetSpecialValueFor("dota_damage") or 0
    self.center = parent:GetAbsOrigin()
    self.debuffs = {}
    self.started = GameRules:GetGameTime()
    self.next_scan = self.started
    self.last_damage = self.started
    self.next_beat = self.started + ability:GetSpecialValueFor("beat_offset")
    AddFOWViewer(parent:GetTeamNumber(), self.center, self.radius, self:GetRemainingTime(), false)
    if not global_sounds_muted then EmitSoundOn("vihor_r", parent) end
    parent:StartGesture(ACT_DOTA_CAST_ABILITY_5)
    local buildup = ParticleManager:CreateParticle("particles/heroes/vihor/vihor_ultimate_buildup.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    self:AddParticle(buildup, false, false, -1, false, false)
    local circle = ParticleManager:CreateParticle("particles/units/heroes/hero_marci/marci_bodyguard_radius_glow.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(circle, 0, self.center)
    ParticleManager:SetParticleControl(circle, 1, Vector(self.radius + 50, self.radius + 50, self.radius + 50))
    self:AddParticle(circle, false, false, -1, false, false)
    self:StartIntervalThink(0)
end

function modifier_vihor_r:UpdateParticipants()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    local units = FindUnitsInRadius(
        parent:GetTeamNumber(),
        self.center,
        nil,
        self.radius + 50,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
        FIND_ANY_ORDER,
        false
    )
    local active, teams = {}, {}
    for _, unit in ipairs(units) do
        if CanDance(unit) then
            local debuff = unit:FindModifierByName("modifier_vihor_r_debuff")
            if not IsValid(debuff) and (unit:GetAbsOrigin() - self.center):Length2D() <= self.radius then
                debuff = unit:AddNewModifier(parent, ability, "modifier_vihor_r_debuff", {duration = self:GetRemainingTime()})
                if IsValid(debuff) then
                    debuff.controller = self
                    self.debuffs[debuff] = true
                    unit:Stop()
                    unit:Interrupt()
                    if not IsValid(self) or self.ending then return end
                end
            end
            if IsValid(debuff) and debuff.controller == self then
                active[debuff] = true
                teams[unit:GetTeamNumber()] = true
                debuff:UpdateMovement(self.center, self.stop_radius)
            end
        end
    end
    for debuff in pairs(self.debuffs) do
        if not active[debuff] and IsValid(debuff) then debuff:Destroy() end
    end
    self.debuffs = active
    for team in pairs(teams) do AddFOWViewer(team, self.center, self.radius, 0.2, false) end
end

function modifier_vihor_r:AttackBeat()
    local participants = {}
    for debuff in pairs(self.debuffs) do
        if IsValid(debuff) and CanDance(debuff:GetParent()) then
            participants[#participants + 1] = debuff:GetParent()
        end
    end
    for _, attacker in ipairs(participants) do
        if CanDance(attacker) and not attacker:IsStunned() and not attacker:IsDisarmed() then
            local target, nearest = nil, attacker:Script_GetAttackRange()
            local position = attacker:GetAbsOrigin()
            for _, enemy in ipairs(participants) do
                if enemy ~= attacker and CanDance(enemy) then
                    local distance = (enemy:GetAbsOrigin() - position):Length2D()
                    if distance <= nearest then target, nearest = enemy, distance end
                end
            end
            if target then
                attacker:RemoveGesture(ACT_DOTA_ATTACK)
                attacker:StartGestureWithPlaybackRate(ACT_DOTA_ATTACK, attacker:GetSecondsPerAttack(false) / 0.3)
                attacker:PerformAttack(target, true, true, true, true, true, false, false)
                if not IsValid(self) or self.ending then return end
            end
        end
    end
end

function modifier_vihor_r:OnIntervalThink()
    if not IsServer() then return end
    local parent, ability = self:GetParent(), self:GetAbility()
    if not IsValid(ability) or not parent:IsAlive() then
        self.cancelled = true
        self:Destroy()
        return
    end
    local now = GameRules:GetGameTime()
    if now >= self.next_scan then
        self.next_scan = now + 0.1
        self:UpdateParticipants()
        if not IsValid(self) or self.ending then return end
    end
    if now - self.last_damage >= 0.2 then
        local elapsed = now - self.last_damage
        self.last_damage = now
        for debuff in pairs(self.debuffs) do
            if IsValid(debuff) then
                local unit = debuff:GetParent()
                local damage = (unit:GetMaxHealth() * self.tick_damage / 100 + self.flat_damage) * elapsed
                if damage > 0 and CanDance(unit) then
                    ApplyDamage({victim = unit, attacker = parent, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL, damage_flags = DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION, ability = ability})
                    if not IsValid(self) or self.ending then return end
                end
            end
        end
    end
    if now >= self.next_beat then
        self.next_beat = self.next_beat + (math.floor((now - self.next_beat) / self.attack_interval) + 1) * self.attack_interval
        self:AttackBeat()
    end
end

function modifier_vihor_r:OnDestroy()
    if not IsServer() then return end
    self.ending = true
    local parent, ability = self:GetParent(), self:GetAbility()
    if self.cancelled then StopSoundOn("vihor_r", parent) end
    parent:RemoveGesture(ACT_DOTA_CAST_ABILITY_5)
    local debuffs = self.debuffs or {}
    self.debuffs = {}
    for debuff in pairs(debuffs) do
        if IsValid(debuff) then debuff:Destroy() end
    end
    if self.cancelled or not IsValid(ability) then return end
    parent:EmitSound("Hero_Shredder.Bomb")
    local units = FindUnitsInRadius(
        parent:GetTeamNumber(),
        self.center,
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
        FIND_ANY_ORDER,
        false
    )
    for _, unit in ipairs(units) do
        ApplyDamage({victim = unit, attacker = parent, damage = ability:GetSpecialValueFor("damage"), damage_type = DAMAGE_TYPE_MAGICAL, ability = ability})
        if IsValid(unit) and unit:IsAlive() and not unit:IsDebuffImmune() then
            unit:AddNewModifier(parent, ability, "modifier_generic_stunned_lua", {duration = ability:GetSpecialValueFor("stun_duration")})
        end
        if not IsValid(parent, ability) then return end
    end
    for _, path in ipairs({"particles/units/heroes/hero_gyrocopter/gyro_death_explosion.vpcf",
        "particles/econ/items/techies/techies_arcana/techies_suicide_arcana.vpcf"}) do
        local particle = ParticleManager:CreateParticle(path, PATTACH_WORLDORIGIN, nil)
        ParticleManager:SetParticleControl(particle, 0, self.center)
        ParticleManager:ReleaseParticleIndex(particle)
    end
end

function modifier_vihor_r:GetEffectName() return "particles/heroes/vihor/vihor_ultimate_vortex.vpcf" end
function modifier_vihor_r:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function modifier_vihor_r:CheckState()
    return {
        [MODIFIER_STATE_STUNNED] = true,
        [MODIFIER_STATE_INVULNERABLE] = true
    }
end

modifier_vihor_r_debuff = class({})

function modifier_vihor_r_debuff:IsPurgable() return false end
function modifier_vihor_r_debuff:IsDebuff() return true end

function modifier_vihor_r_debuff:OnCreated()
    self.slow = self:GetAbility():GetSpecialValueFor("slow")
    if not IsServer() then return end
    local parent = self:GetParent()
    self.acquire_range = parent:GetAcquisitionRange()
    self.idle_acquire = parent:ShouldIdleAcquire()
    parent:SetIdleAcquire(false)
    parent:SetAcquisitionRange(0)
    parent:SetForceAttackTarget(nil)
end

function modifier_vihor_r_debuff:UpdateMovement(center, radius)
    local parent = self:GetParent()
    local offset = parent:GetAbsOrigin() - center
    if offset:Length2D() > radius + 5 then
        if not self.moving or not parent:IsMoving() then
            parent:MoveToPosition(center + offset:Normalized() * radius)
            self.moving = true
        end
    elseif self.moving then
        parent:Stop()
        self.moving = false
    end
end

function modifier_vihor_r_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_MIN_HEALTH,
        MODIFIER_EVENT_ON_TAKEDAMAGE
    }
end

function modifier_vihor_r_debuff:GetMinHealth()
    if self.finishing then return 0 end
    if IsServer() and not CanDance(self:GetParent()) then return 0 end
    return 1
end
function modifier_vihor_r_debuff:GetModifierMoveSpeedBonus_Percentage() return self.slow end
function modifier_vihor_r_debuff:GetModifierAttackRangeBonus() return 1000 end

function modifier_vihor_r_debuff:OnTakeDamage(event)
    if not IsServer() or self.finishing then return end
    local parent = self:GetParent()
    if event.unit ~= parent or event.damage <= 0 or parent:GetHealth() > 1 then return end
    if bit.band(event.damage_flags, DOTA_DAMAGE_FLAG_NON_LETHAL) ~= 0 then return end
    local caster, ability = self:GetCaster(), self:GetAbility()
    if not IsValid(caster, ability) then return end
    self.finishing = true
    ApplyDamage({victim = parent, attacker = caster, damage = parent:GetHealth(), damage_type = DAMAGE_TYPE_PURE,
        damage_flags = DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS, ability = ability})
    if IsValid(self) then self.finishing = false end
end

function modifier_vihor_r_debuff:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    parent:SetForceAttackTarget(nil)
    parent:SetAcquisitionRange(self.acquire_range)
    parent:SetIdleAcquire(self.idle_acquire)
    parent:RemoveGesture(ACT_DOTA_ATTACK)
    parent:Stop()
    if IsValid(self.controller) then self.controller.debuffs[self] = nil end
end

function modifier_vihor_r_debuff:CheckState()
    return {
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
        [MODIFIER_STATE_TAUNTED] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true
    }
end