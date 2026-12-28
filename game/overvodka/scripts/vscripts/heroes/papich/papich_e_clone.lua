LinkLuaModifier("modifier_papich_e_clone_thinker", "heroes/papich/papich_e_clone", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_papich_e_clone_debuff", "heroes/papich/papich_e_clone", LUA_MODIFIER_MOTION_NONE)

papich_e_clone = class({})

function papich_e_clone:Precache(context)
    PrecacheResource( "soundfile", "soundevents/heroes/papich_sounds.vsndevts", context )
    PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_ancient_apparition.vsndevts", context )
    PrecacheResource( "particle", "particles/status_fx/status_effect_frost.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/papich/papich_e_clone_marker.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/papich/papich_e_clone_slam_impact.vpcf", context )
    PrecacheResource( "particle", "particles/econ/items/omniknight/omni_crimson_witness_2021/omniknight_crimson_witness_2021_degen_aura_debuff.vpcf", context )
end

function papich_e_clone:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function papich_e_clone:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function papich_e_clone:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function papich_e_clone:OnUpgrade()
    if not self.release_ability then
        self.release_ability = self:GetCaster():FindAbilityByName("papich_e_clone_slam")
    end
    
    if self.release_ability and not self.release_ability:IsTrained() then
        self.release_ability:SetLevel(1)
    end
end

function papich_e_clone:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local origin = caster:GetAbsOrigin()
    local target_pos = self:GetCursorPosition()
    local delta = target_pos - origin
    delta.z = 0
    local dir
    if delta:Length2D() > 1 then
        dir = delta:Normalized()
    else
        dir = caster:GetForwardVector()
        dir.z = 0
        dir = dir:Length2D() > 0.01 and dir:Normalized() or Vector(1, 0, 0)
    end
    EmitSoundOn("papich_e_clone_start", caster)
    local velocity = dir * 1500
    self.ice_blast_dummy = CreateModifierThinker(caster, self, "modifier_papich_e_clone_thinker", {x = velocity.x, y = velocity.y}, origin, caster:GetTeamNumber(), false)
    if not IsValid(self.ice_blast_dummy) then return end

    local linear_projectile = {
        Ability             = self,
        vSpawnOrigin        = origin,
        fDistance           = math.huge,
        fStartRadius        = 0,
        fEndRadius          = 0,
        Source              = caster,
        bDrawsOnMinimap     = true,
        bVisibleToEnemies   = false,
        bHasFrontalCone     = false,
        bReplaceExisting    = false,
        iUnitTargetTeam     = DOTA_UNIT_TARGET_TEAM_NONE,
        iUnitTargetFlags    = DOTA_UNIT_TARGET_FLAG_NONE,
        iUnitTargetType     = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        fExpireTime         = GameRules:GetGameTime() + 30.0,
        bDeleteOnHit        = false,
        vVelocity           = Vector(velocity.x, velocity.y, 0),
        bProvidesVision     = true,
        iVisionRadius       = 650,
        iVisionTeamNumber   = caster:GetTeamNumber(),
        
        ExtraData           =
        {
            direction_x     = dir.x,
            direction_y     = dir.y,
            direction_z     = 0,
            ice_blast_dummy = self.ice_blast_dummy:entindex(),
        }
    }

    self.initial_projectile = ProjectileManager:CreateLinearProjectile(linear_projectile)
    
    if not self.release_ability then
        self.release_ability = caster:FindAbilityByName("papich_e_clone_slam")
    end 
    
    if IsValid(self.release_ability) then
        caster:SwapAbilities(self:GetName(), self.release_ability:GetName(), false, true)
    end
end

function papich_e_clone:OnProjectileThink_ExtraData(location, data)
    if not IsServer() then return end
    local dummy = data and data.ice_blast_dummy and EntIndexToHScript(data.ice_blast_dummy) or nil
    if IsValid(dummy) then
        dummy:SetAbsOrigin(location)
    end
    
    local caster = self:GetCaster()
    if (not IsValid(caster) or not caster:IsAlive()) and IsValid(self.release_ability) and self.initial_projectile then
        self.release_ability:OnSpellStart()
    end
end

function papich_e_clone:OnProjectileHit_ExtraData(target, location, data)
    if not IsServer() then return end
    if not target and data and data.ice_blast_dummy then
        local dummy = EntIndexToHScript(data.ice_blast_dummy)
        local caster = self:GetCaster()
        if IsValid(dummy) then
            local mod = IsValid(caster) and dummy:FindModifierByNameAndCaster("modifier_papich_e_clone_thinker", caster) or dummy:FindModifierByName("modifier_papich_e_clone_thinker")
            if mod and not mod:IsNull() then
                mod:Destroy()
            end
        end
        self.ice_blast_dummy = nil
        self.initial_projectile = nil
    end
end

modifier_papich_e_clone_thinker = class({})

function modifier_papich_e_clone_thinker:IsPurgable()    return false end

function modifier_papich_e_clone_thinker:OnCreated(params)
    if not IsServer() then return end
    local ice_blast_particle = ParticleManager:CreateParticle("particles/heroes/papich/papich_e_clone_marker.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
    ParticleManager:SetParticleControl(ice_blast_particle, 1, Vector(params.x or 0, params.y or 0, 0))
    self:AddParticle(ice_blast_particle, false, false, -1, false, false)
end

function modifier_papich_e_clone_thinker:OnDestroy()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if IsValid(caster, ability) then
        local release_ability = caster:FindAbilityByName("papich_e_clone_slam")
        if ability:IsHidden() and IsValid(release_ability) then
            caster:SwapAbilities("papich_e_clone_slam", "papich_e_clone", false, true)
        end
    end
    local parent = self:GetParent()
    if IsValid(parent) then
        Timers:CreateTimer(FrameTime(), function()
            if IsValid(parent) then UTIL_Remove(parent) end
        end)
    end
end

papich_e_clone_slam = class({})

function papich_e_clone_slam:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    if not IsValid(self.ice_blast_ability) then
        self.ice_blast_ability = caster:FindAbilityByName("papich_e_clone")
    end
    
    local ab = self.ice_blast_ability
    if not IsValid(ab) then return end
    local dummy = ab.ice_blast_dummy
    local proj = ab.initial_projectile
    if not IsValid(dummy) or not proj then return end

    local dummy_pos = dummy:GetAbsOrigin()
    local caster_pos = caster:GetAbsOrigin()

    -- Clear references & stop initial marker projectile first so death/recast cannot re-enter
    ab.ice_blast_dummy = nil
    ab.initial_projectile = nil
    ProjectileManager:DestroyLinearProjectile(proj)
    local thinker_mod = dummy:FindModifierByName("modifier_papich_e_clone_thinker")
    if thinker_mod and not thinker_mod:IsNull() then
        thinker_mod:Destroy()
    else
        UTIL_Remove(dummy)
    end

    local vector = dummy_pos - caster_pos
    vector.z = 0
    local dist = vector:Length2D()
    local dir = dist > 1 and vector:Normalized() or caster:GetForwardVector()
    dir.z = 0
    dir = dir:Length2D() > 0.01 and dir:Normalized() or Vector(1, 0, 0)
    local velocity = dir * math.max(dist / 2, 25000)
    local final_radius = math.min(400 + ((dist / 1500) * 50), 1200)
    caster:EmitSound("Hero_Ancient_Apparition.IceBlastRelease.Cast")
    AddFOWViewer(caster:GetTeamNumber(), dummy_pos, 650, 4, false)
    local linear_projectile = {
        Ability             = self,
        vSpawnOrigin        = caster_pos,
        fDistance           = math.max(dist, 1),
        fStartRadius        = 300,
        fEndRadius          = 300,
        Source              = caster,
        bHasFrontalCone     = false,
        bReplaceExisting    = false,
        iUnitTargetTeam     = DOTA_UNIT_TARGET_TEAM_NONE,
        iUnitTargetFlags    = DOTA_UNIT_TARGET_FLAG_INVULNERABLE,
        iUnitTargetType     = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        fExpireTime         = GameRules:GetGameTime() + 10.0,
        bDeleteOnHit        = true,
        vVelocity           = Vector(velocity.x, velocity.y, 0),
        bProvidesVision     = true,
        iVisionRadius       = 500,
        iVisionTeamNumber   = caster:GetTeamNumber(),
        ExtraData           = { final_radius = final_radius }
    }

    self.initial_projectile = ProjectileManager:CreateLinearProjectile(linear_projectile)
end

function papich_e_clone_slam:OnProjectileThink_ExtraData(location, data)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster, self.ice_blast_ability) then return end
    AddFOWViewer(caster:GetTeamNumber(), location, 500, 3, false)
    local enemies = FindUnitsInRadius(caster:GetTeamNumber(), location, nil, 300, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_INVULNERABLE, FIND_ANY_ORDER, false)
    local duration = self.ice_blast_ability:GetSpecialValueFor("frostbite_duration")
    for _, enemy in pairs(enemies) do
        if IsValid(enemy) and enemy:IsAlive() then
            if enemy:IsInvulnerable() then
                enemy:AddNewModifier(enemy, self.ice_blast_ability, "modifier_papich_e_clone_debuff", {
                    duration = duration * (1 - enemy:GetStatusResistance()),
                    caster_entindex = caster:entindex()
                })
            else
                enemy:AddNewModifier(caster, self.ice_blast_ability, "modifier_papich_e_clone_debuff", {
                    duration = duration * (1 - enemy:GetStatusResistance()),
                })
            end
        end
    end
end

function papich_e_clone_slam:OnProjectileHit_ExtraData(target, location, data)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not target and IsValid(caster, self.ice_blast_ability) then
        local particle = ParticleManager:CreateParticle("particles/heroes/papich/papich_e_clone_slam_impact.vpcf", PATTACH_WORLDORIGIN, caster)
        ParticleManager:SetParticleControl(particle, 0, location)
        ParticleManager:ReleaseParticleIndex(particle)

        local enemies = FindUnitsInRadius(caster:GetTeamNumber(), location, nil, data and data.final_radius or 400, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_INVULNERABLE, FIND_ANY_ORDER, false)
    
        local damageTable = {
            victim          = nil,
            damage          = self.ice_blast_ability:GetSpecialValueFor("damage"),
            damage_type     = self.ice_blast_ability:GetAbilityDamageType(),
            damage_flags    = DOTA_DAMAGE_FLAG_NONE,
            attacker        = caster,
            ability         = self.ice_blast_ability
        }
        local duration = self.ice_blast_ability:GetSpecialValueFor("frostbite_duration")
        local stun_duration = self.ice_blast_ability:GetSpecialValueFor("duration")
        for _, enemy in pairs(enemies) do
            if IsValid(enemy) and enemy:IsAlive() then
                if enemy:IsInvulnerable() then
                    enemy:AddNewModifier(enemy, self.ice_blast_ability, "modifier_papich_e_clone_debuff", {
                        duration = duration * (1 - enemy:GetStatusResistance()),
                        caster_entindex = caster:entindex()
                    })
                else
                    enemy:AddNewModifier(caster, self.ice_blast_ability, "modifier_papich_e_clone_debuff", {
                        duration = duration * (1 - enemy:GetStatusResistance()),
                    })
                end
                if not enemy:IsInvulnerable() and not enemy:IsDebuffImmune() then
                    damageTable.victim = enemy
                    enemy:AddNewModifier( caster, self.ice_blast_ability, "modifier_generic_stunned_lua", { duration = stun_duration * (1-enemy:GetStatusResistance()) } )
                    ApplyDamage(damageTable)
                end
            end
        end
        EmitSoundOnLocationWithCaster(location, "papich_e_clone_exp", caster)
    end
end

modifier_papich_e_clone_debuff = class({})

function modifier_papich_e_clone_debuff:IsDebuff()      return true end
function modifier_papich_e_clone_debuff:IsPurgable()    return false end
function modifier_papich_e_clone_debuff:IsPurgeException()    return true end

function modifier_papich_e_clone_debuff:GetEffectName()
    return "particles/econ/items/omniknight/omni_crimson_witness_2021/omniknight_crimson_witness_2021_degen_aura_debuff.vpcf"
end

function modifier_papich_e_clone_debuff:GetStatusEffectName()
    return "particles/status_fx/status_effect_frost.vpcf"
end

function modifier_papich_e_clone_debuff:OnCreated(params)
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.dot_damage = ability:GetSpecialValueFor("dot_damage")
        self.kill_percent = ability:GetSpecialValueFor("kill_percent")
    else
        self.dot_damage = self.dot_damage or 0
        self.kill_percent = self.kill_percent or 0
    end
    if not IsServer() then return end
    if params and params.caster_entindex then
        self.caster = EntIndexToHScript(params.caster_entindex)
    else
        self.caster = self:GetCaster()
    end
    self:StartIntervalThink(1)
end

function modifier_papich_e_clone_debuff:OnRefresh(params)
    self:OnCreated(params)
end

function modifier_papich_e_clone_debuff:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) or not parent:IsAlive() then
        self:Destroy()
        return
    end
    if not IsValid(self.caster) then
        self:Destroy()
        return
    end
    local ability = self:GetAbility()
    local safe_ability = IsValid(ability) and ability or nil
    parent:EmitSound("Hero_Ancient_Apparition.IceBlastRelease.Tick")
    ApplyDamage({
        victim = parent,
        damage = self.dot_damage or 0,
        damage_type = DAMAGE_TYPE_MAGICAL,
        damage_flags = DOTA_DAMAGE_FLAG_NONE,
        attacker = self.caster,
        ability = safe_ability
    })
    if IsValid(parent) and parent:IsAlive() then
        SendOverheadEventMessage(nil, OVERHEAD_ALERT_BONUS_SPELL_DAMAGE, parent, self.dot_damage or 0, nil)
        if parent:GetHealthPercent() <= (self.kill_percent or 0) then
            parent:Kill(safe_ability, self.caster)
            if IsValid(self.caster) then
                EmitSoundOn("papich_e_clone_success", self.caster)
            end
            if self and not self:IsNull() then
                self:Destroy()
            end
        end
    end
end

function modifier_papich_e_clone_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_DISABLE_HEALING,
        MODIFIER_PROPERTY_TOOLTIP,
    }
end

function modifier_papich_e_clone_debuff:GetDisableHealing()
    return 1
end

function modifier_papich_e_clone_debuff:OnTooltip()
    return self.kill_percent
end