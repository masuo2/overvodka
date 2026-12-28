LinkLuaModifier("modifier_royale_shard_ai", "heroes/royale/royale_shard", LUA_MODIFIER_MOTION_NONE)

royale_shard = class({})

function royale_shard:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/royale_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/sparky_proj.vpcf", context)
    PrecacheResource( "particle", "particles/royale_die.vpcf", context )
    PrecacheResource("particle", "particles/sparky_charge_1.vpcf", context)
    PrecacheResource("particle", "particles/sparky_charge_2.vpcf", context)
    PrecacheResource("particle", "particles/sparky_charge_3.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/phantom_lancer/phantom_lancer_fall20_immortal/phantom_lancer_fall20_immortal_doppelganger_aoe_gold_bits.vpcf", context)
    PrecacheUnitByNameSync("npc_sparky", context)
end

function royale_shard:OnAbilityPhaseStart()
    self:GetCaster():EmitSound("Royale.Cast")
    return true
end

function royale_shard:OnAbilityPhaseInterrupted()
    self:GetCaster():StopSound("Royale.Cast")
end

function royale_shard:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local point = self:GetCursorPosition()
    local duration = self:GetSpecialValueFor("duration")
    local base_hp = self:GetSpecialValueFor("base_hp")
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")

    local sparky = CreateUnitByName("npc_sparky", point, true, caster, nil, caster:GetTeamNumber())
    if not sparky or sparky:IsNull() then return end
    sparky:SetOwner(caster)
    sparky:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    sparky:SetBaseMaxHealth(base_hp)
    sparky:SetMaxHealth(base_hp)
    sparky:SetHealth(base_hp)
    sparky:SetMinimumGoldBounty(gold)
    sparky:SetMaximumGoldBounty(gold)
    sparky:SetDeathXP(xp)
    local p = ParticleManager:CreateParticle( "particles/econ/items/phantom_lancer/phantom_lancer_fall20_immortal/phantom_lancer_fall20_immortal_doppelganger_aoe_gold_bits.vpcf", PATTACH_ABSORIGIN_FOLLOW, sparky )
	ParticleManager:SetParticleControl( p, 0, sparky:GetAbsOrigin() )
	ParticleManager:ReleaseParticleIndex( p )
    Timers:CreateTimer(0.4, function()
        if not IsValid(sparky, caster, self) or not sparky:IsAlive() then return end
        sparky:AddNewModifier(caster, self, "modifier_royale_shard_ai", {duration = duration})
    end)
    EmitSoundOnLocationWithCaster(point, "Sparky.Deploy", caster)
end

function royale_shard:OnProjectileHit(target, location)
    if not IsServer() then return end
    if not IsValid(target) then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local base_dmg = self:GetSpecialValueFor("base_dmg")
    local pct_dmg = self:GetSpecialValueFor("pct_dmg")
    local splash_radius = self:GetSpecialValueFor("splash_radius")
    for _,unit in pairs(FindUnitsInRadius(caster:GetTeamNumber(), target:GetAbsOrigin(), nil,
                       splash_radius, DOTA_UNIT_TARGET_TEAM_ENEMY,
                       DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
                       DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)) do
        if IsValid(unit) and unit:IsAlive() then
            local dmg = base_dmg + unit:GetMaxHealth() * pct_dmg * 0.01
            ApplyDamage({victim=unit, attacker=caster, damage=dmg, damage_type=DAMAGE_TYPE_MAGICAL, ability=self})
        end
    end
    EmitSoundOn("Sparky.Hit", target)
end

modifier_royale_shard_ai = class({})

function modifier_royale_shard_ai:IsHidden() return true end
function modifier_royale_shard_ai:IsPurgable() return false end

function modifier_royale_shard_ai:OnCreated()
    if not IsServer() then return end
    self.ability      = self:GetAbility()
    self.parent       = self:GetParent()
    if not IsValid(self.parent, self.ability) then
        self:Destroy()
        return
    end
    self.charge_time  = self.ability:GetSpecialValueFor("charge_time")
    self.attack_range = self.ability:GetSpecialValueFor("attack_range")
    self.knockback    = self.ability:GetSpecialValueFor("knockback")
    self.elapsed      = 0
    self.time_to_wait = 0
    self.next_order_time = 0
    self.particle_once_1 = false
    self.particle_once_2 = false
    self.particle_once_3 = false
    self:StartIntervalThink(0.1)
end

function modifier_royale_shard_ai:OnIntervalThink()
    if not IsServer() then return end
    local parent = self.parent
    local ability = self:GetAbility()
    if not IsValid(parent, ability) then
        self:Destroy()
        return
    end
    if not parent:IsAlive() then return end
    if self.time_to_wait > 0 then
        self.time_to_wait = self.time_to_wait - 0.1
        if self.time_to_wait <= 0 then
            self.elapsed = 0
            self.particle_once_1 = false
            self.particle_once_2 = false
            self.particle_once_3 = false
        end
        return
    end
    if parent:IsStunned() or parent:IsHexed() or parent:IsDisarmed() then
        self:SparkyStop()
        return
    end
    if self.elapsed == 0 then
        EmitSoundOn("Sparky.Charge", parent)
    end
    local now = GameRules:GetGameTime()
    local needTarget = not IsValid(self.currentTarget) or not self.currentTarget:IsAlive() or self.currentTarget:IsInvulnerable() or (self.currentTarget:GetAbsOrigin() - parent:GetAbsOrigin()):Length2D() > self.attack_range
    if needTarget and now >= self.next_order_time then
        self.next_order_time = now + 0.3
        local enemies = FindUnitsInRadius(
            parent:GetTeamNumber(), parent:GetAbsOrigin(), nil,
            1200,
            DOTA_UNIT_TARGET_TEAM_ENEMY,
            DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
            DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
            FIND_CLOSEST,
            false)
        self.currentTarget = nil
        if #enemies > 0 then
            local sortedEnemies = SortUnits_HeroesFirst(enemies)
            for _, enemy in ipairs(sortedEnemies) do
                if IsValid(enemy) and enemy:IsAlive() and not enemy:IsInvulnerable() then
                    self.currentTarget = enemy
                    break
                end
            end
        end
        if not self.currentTarget then
            local owner = self:GetCaster()
            if IsValid(owner) and owner:IsAlive() then
                local owner_pos = owner:GetAbsOrigin()
                local sparky_pos = parent:GetAbsOrigin()
                local distance = ( owner_pos - sparky_pos ):Length2D()
                local owner_dir = owner:GetForwardVector()
                local dir = owner_dir * RandomInt( 110, 140 )
                if distance > 350 then
                    local right = RotatePosition( Vector( 0, 0, 0 ), QAngle( 0, RandomInt( 150, 300 ) * -1, 0 ), dir ) + owner_pos
                    local left = RotatePosition( Vector( 0, 0, 0 ), QAngle( 0, RandomInt( 150, 300 ), 0 ), dir ) + owner_pos
                    if ( sparky_pos - right ):Length2D() > ( sparky_pos - left ):Length2D() then
                        parent:MoveToPosition( left )
                    else
                        parent:MoveToPosition( right )
                    end
                elseif distance < 100 then
                    local away = sparky_pos - owner_pos
                    away.z = 0
                    local away_dir = away:Length2D() > 1 and away:Normalized() or owner_dir
                    parent:MoveToPosition( owner_pos + away_dir * RandomInt( 110, 230 ) )
                end
            end
        end
    end

    if IsValid(self.currentTarget) and self.currentTarget:IsAlive() then
        parent:FaceTowards(self.currentTarget:GetAbsOrigin())
        if now >= self.next_order_time and (self.currentTarget:GetAbsOrigin() - parent:GetAbsOrigin()):Length2D() > self.attack_range * 0.8 then
            self.next_order_time = now + 0.3
            parent:MoveToTargetToAttack(self.currentTarget)
        end
    end

    self.elapsed = self.elapsed + 0.1
    if parent:HasModifier("modifier_royale_e_rage") then
        self.elapsed = self.elapsed + 0.1
    end
    if self.elapsed > 0.1 and not self.particle_once_1 then
        self.particle_once_1 = true
        self.p1 = ParticleManager:CreateParticle("particles/sparky_charge_1.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
        ParticleManager:SetParticleControlEnt(self.p1, 3, parent, PATTACH_POINT_FOLLOW, "attach_circle1", parent:GetAbsOrigin(), true)
    end
    if self.elapsed > 1.1 and not self.particle_once_2 then
        self.particle_once_2 = true
        self.p2 = ParticleManager:CreateParticle("particles/sparky_charge_2.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
        ParticleManager:SetParticleControlEnt(self.p2, 3, parent, PATTACH_POINT_FOLLOW, "attach_circle2", parent:GetAbsOrigin(), true)
    end
    if self.elapsed > 2.1 and not self.particle_once_3 then
        self.particle_once_3 = true
        self.p3 = ParticleManager:CreateParticle("particles/sparky_charge_3.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
        ParticleManager:SetParticleControlEnt(self.p3, 3, parent, PATTACH_POINT_FOLLOW, "attach_circle3", parent:GetAbsOrigin(), true)
    end
    if self.elapsed < self.charge_time then return end

    if IsValid(self.currentTarget) and self.currentTarget:IsAlive() and not self.currentTarget:IsInvulnerable() and (self.currentTarget:GetAbsOrigin() - parent:GetAbsOrigin()):Length2D() <= self.attack_range * 1.1 then
        local shotTarget = self.currentTarget
        local delta = parent:GetAbsOrigin() - shotTarget:GetAbsOrigin()
        delta.z = 0
        local dir = delta:Length2D() > 1 and delta:Normalized() or (-parent:GetForwardVector())
        self._shot_timer = Timers:CreateTimer(0.2, function()
            self._shot_timer = nil
            if not self or self:IsNull() then return end
            local ab = self:GetAbility()
            if not IsValid(parent, ab, shotTarget) or not parent:IsAlive() or not shotTarget:IsAlive() then return end
            if parent:IsStunned() or parent:IsHexed() or parent:IsDisarmed() then return end
            ProjectileManager:CreateTrackingProjectile({
                Target = shotTarget,
                Source = parent,
                Ability = ab,
                EffectName = "particles/sparky_proj.vpcf",
                iMoveSpeed = 1200,
                bDodgeable = true,
                bProvidesVision = false,
            })
            EmitSoundOn("Sparky.Shot", parent)
            parent:AddNewModifier(parent, ab, "modifier_generic_knockback_lua", {
                duration = 0.3,
                distance = self.knockback,
                height   = 0,
                direction_x = dir.x,
                direction_y = dir.y,
            })
        end)
        self:SparkyStop()
        self.time_to_wait = 0.5
    end
end

function modifier_royale_shard_ai:OnDestroy()
    if not IsServer() then return end
    if self._shot_timer then
        Timers:RemoveTimer(self._shot_timer)
        self._shot_timer = nil
    end
    self:SparkyStop()
    if not IsValid(self.parent) then return end
    self.parent:EmitSound("Royale.Death")
    local p = ParticleManager:CreateParticle("particles/royale_die.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(p, 1, self.parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(p)
    self.parent:AddNoDraw()
end

function modifier_royale_shard_ai:SparkyStop()
    if not IsServer() then return end
    if IsValid(self.parent) then
        StopSoundOn("Sparky.Charge", self.parent)
    end
    if self.p1 then
        ParticleManager:DestroyParticle(self.p1, false)
        ParticleManager:ReleaseParticleIndex(self.p1)
        self.p1 = nil
    end
    self.particle_once_1 = false
    if self.p2 then
        ParticleManager:DestroyParticle(self.p2, false)
        ParticleManager:ReleaseParticleIndex(self.p2)
        self.p2 = nil
    end
    self.particle_once_2 = false
    if self.p3 then
        ParticleManager:DestroyParticle(self.p3, false)
        ParticleManager:ReleaseParticleIndex(self.p3)
        self.p3 = nil
    end
    self.particle_once_3 = false
    self.elapsed = 0
end