modifier_c4_bomb = class({})

function modifier_c4_bomb:IsHidden() return false end
function modifier_c4_bomb:IsPurgable() return false end

function modifier_c4_bomb:OnCreated(kv)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local caster = self:GetCaster()
    self.team = (caster and not caster:IsNull()) and caster:GetTeamNumber() or parent:GetTeamNumber()
    self.finished = false

    EmitGlobalSound("bomb_planted")
    EmitSoundOn( "c4", parent )
    self.radius = 300
    self.defuse_time = 6
    self.detonation_time = 41
    self.timer = 0
    self.detonation_timer = 0
    self.tick = 6
    self:StartIntervalThink(1)
end

function modifier_c4_bomb:OnIntervalThink()
    if not IsServer() then return end
    if self.finished then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:StartIntervalThink(-1)
        return
    end

    self.detonation_timer = self.detonation_timer + 1
    if self.detonation_timer >= self.detonation_time then
        self:ExplodeBomb()
        return
    end

    local enemies_in_range = FindUnitsInRadius(
        self.team,
        parent:GetAbsOrigin(),
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    if #enemies_in_range > 0 then
        if self.timer == 0 then
            EmitSoundOn( "bomb_defusing", parent )
        end
        self.timer = self.timer + 1
        self.tick = self.tick - 1.0
        if self.tick > 0 then
            self:PlayEffects()
        end
        if self.timer >= self.defuse_time then
            self:DefuseBomb()
            return
        end
    else
        self.timer = 0
        self.tick = 6
    end
end

function modifier_c4_bomb:CleanupBomb(bomb)
    if not bomb or bomb:IsNull() then return end
    bomb:RemoveModifierByName("modifier_c4_ring")
    bomb:AddNoDraw()
    Timers:CreateTimer(FrameTime(), function()
        if bomb and not bomb:IsNull() then
            if bomb:IsAlive() then
                bomb:ForceKill(false)
            end
        end
    end)
end

function modifier_c4_bomb:DefuseBomb()
    if not IsServer() then return end
    if self.finished then return end
    self.finished = true
    self:StartIntervalThink(-1)

    local bomb = self:GetParent()
    if not bomb or bomb:IsNull() then return end

    local caster = self:GetCaster()
    local sound_caster = (caster and not caster:IsNull()) and caster or bomb
    local bomb_origin = bomb:GetAbsOrigin()

    StopSoundOn( "c4", bomb )
    EmitSoundOnLocationWithCaster(bomb_origin, "c4_defused", sound_caster)

    local defuser = nil
    local enemies_in_range = FindUnitsInRadius(
        self.team,
        bomb_origin,
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_CLOSEST,
        false
    )
    if #enemies_in_range > 0 then
        defuser = enemies_in_range[1]
    end
    if defuser and not defuser:IsNull() and defuser:IsHero() then
        defuser:ModifyGold(500, true, DOTA_ModifyGold_Unspecified)
        SendOverheadEventMessage(defuser, OVERHEAD_ALERT_GOLD, defuser, 500, nil)
    end

    self:CleanupBomb(bomb)
    self:Destroy()
end

function modifier_c4_bomb:ExplodeBomb()
    if not IsServer() then return end
    if self.finished then return end
    self.finished = true
    self:StartIntervalThink(-1)

    local bomb = self:GetParent()
    if not bomb or bomb:IsNull() then return end

    local caster = self:GetCaster()
    local attacker = (caster and not caster:IsNull()) and caster or bomb
    local ability = self:GetAbility()
    local safe_ability = (ability and not ability:IsNull()) and ability or nil
    local bomb_origin = bomb:GetAbsOrigin()
    local caster_team = self.team
    local explosion_radius = 1200
    local half_radius = 1800
    local damage = 50000
    local damage_table = {
        attacker = attacker,
        damage_type = DAMAGE_TYPE_PURE,
        ability = safe_ability,
    }
    local enemies_in_explosion = FindUnitsInRadius(
        caster_team,
        bomb_origin,
        nil,
        explosion_radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )

    local explosion_set = {}
    for _, enemy in pairs(enemies_in_explosion) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            explosion_set[enemy] = true
            damage_table.victim = enemy
            damage_table.damage = damage
            ApplyDamage(damage_table)
        end
    end

    local enemies_in_heavy = FindUnitsInRadius(
        caster_team,
        bomb_origin,
        nil,
        half_radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    local heavy_set = {}
    for _, enemy in pairs(enemies_in_heavy) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            heavy_set[enemy] = true
            if not explosion_set[enemy] then
                damage_table.victim = enemy
                damage_table.damage = enemy:GetMaxHealth() * 0.5
                ApplyDamage(damage_table)
            end
        end
    end

    local global_enemies = FindUnitsInRadius(
        caster_team,
        bomb_origin,
        nil,
        FIND_UNITS_EVERYWHERE,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    for _, enemy in pairs(global_enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() and not explosion_set[enemy] and not heavy_set[enemy] then
            damage_table.victim = enemy
            damage_table.damage = enemy:GetMaxHealth() * 0.25
            ApplyDamage(damage_table)
        end
    end

    local particle_cast = "particles/heroes/cheater/c4_bomb_explosion.vpcf"
    local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
    ParticleManager:SetParticleControl( effect_cast, 0, bomb_origin )
    ParticleManager:ReleaseParticleIndex( effect_cast )

    self:CleanupBomb(bomb)
    self:Destroy()
end

function modifier_c4_bomb:OnDestroy()
    if not IsServer() then return end
    local bomb = self:GetParent()
    if bomb and not bomb:IsNull() then
        if not self.finished then
            self.finished = true
            self:CleanupBomb(bomb)
        end
    end
end

function modifier_c4_bomb:PlayEffects()
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local particle_cast = "particles/units/heroes/hero_alchemist/alchemist_unstable_concoction_timer.vpcf"
    local time = math.floor( self.tick )
    local mid = 1
    local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_OVERHEAD_FOLLOW, parent )
    ParticleManager:SetParticleControl( effect_cast, 1, Vector( 1, time, mid ) )
    ParticleManager:SetParticleControl( effect_cast, 2, Vector( 2, 0, 0 ) )

    if time < 1 then
        ParticleManager:SetParticleControl( effect_cast, 2, Vector( 1, 0, 0 ) )
    end

    ParticleManager:ReleaseParticleIndex( effect_cast )
end