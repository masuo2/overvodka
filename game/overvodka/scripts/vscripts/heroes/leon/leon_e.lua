LinkLuaModifier("modifier_leon_e_lollipop", "heroes/leon/leon_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_leon_e", "heroes/leon/leon_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_leon_e_buff", "heroes/leon/leon_e", LUA_MODIFIER_MOTION_NONE)

leon_e = class({})

function leon_e:Precache(context)
    PrecacheResource( "soundfile", "soundevents/heroes/leon_sounds.vsndevts", context )
    PrecacheResource( "particle", "particles/heroes/leon/leon_e_lollipop_ambient.vpcf", context )
    PrecacheResource( "particle", "particles/common/spawn/hero_spawn_core_glow.vpcf", context )
    PrecacheResource( "particle", "particles/common/spawn/hero_spawn_sparks_b.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/leon/leon_e_projectile.vpcf", context )
    PrecacheUnitByNameSync( "npc_lollipop", context )
end

function leon_e:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function leon_e:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    if not duration or duration <= 0 then duration = 6.0 end
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")
    local lollipop = CreateUnitByName("npc_lollipop", self:GetCursorPosition(), false, caster, caster, caster:GetTeamNumber())
    if not lollipop or lollipop:IsNull() then return end
    local playerID = caster.GetPlayerOwnerID and caster:GetPlayerOwnerID() or (caster.GetPlayerID and caster:GetPlayerID() or -1)
    if playerID and playerID >= 0 then
        lollipop:SetControllableByPlayer(playerID, true)
    end
    lollipop:SetOwner(caster)
    lollipop:AddNewModifier(caster, self, "modifier_leon_e_lollipop", {})
    lollipop:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    lollipop:SetMaximumGoldBounty(gold)
    lollipop:SetMinimumGoldBounty(gold)
    lollipop:SetDeathXP(xp)
    lollipop:AddNewModifier(caster, self, "modifier_leon_e", {})
    local lpos = lollipop:GetAbsOrigin()
    local p = ParticleManager:CreateParticle("particles/common/spawn/hero_spawn_core_glow.vpcf", PATTACH_ABSORIGIN_FOLLOW, lollipop)
    ParticleManager:SetParticleControl(p, 10, lpos)
    ParticleManager:ReleaseParticleIndex(p)
    local p2 = ParticleManager:CreateParticle("particles/common/spawn/hero_spawn_sparks_b.vpcf", PATTACH_ABSORIGIN_FOLLOW, lollipop)
    ParticleManager:SetParticleControl(p2, 0, lpos)
    ParticleManager:SetParticleControl(p2, 1, lpos)
    ParticleManager:SetParticleControl(p2, 10, lpos)
    ParticleManager:ReleaseParticleIndex(p2)
    EmitSoundOnLocationWithCaster(lpos, "Leon.Clones.Spawn", caster)
end

modifier_leon_e = class({})
function modifier_leon_e:IsHidden() return true end
function modifier_leon_e:IsPurgable() return false end
function modifier_leon_e:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end

    local pos = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle("particles/heroes/leon/leon_e_lollipop_ambient.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, pos)
    ParticleManager:SetParticleControl(effect_cast, 1, pos)
    ParticleManager:SetParticleControl(effect_cast, 2, pos)
    ParticleManager:SetParticleControl(effect_cast, 3, pos)
    self:AddParticle(effect_cast, false, false, -1, false, false)

    local ab = self:GetAbility()
    self._petal_interval = 1.0
    if ab and not ab:IsNull() then
        self._petal_interval = ab:GetSpecialValueFor("interval")
        if self._petal_interval <= 0 then self._petal_interval = 1.0 end
    end
    self.t = 0
    self:StartIntervalThink(self._petal_interval)
end

function modifier_leon_e:OnIntervalThink()
    if not IsServer() then return end

    local lollipop = self:GetParent()
    if not lollipop or lollipop:IsNull() or (not lollipop:IsAlive()) then return end

    local e = self:GetAbility()
    if not e or e:IsNull() then
        self:Destroy()
        return
    end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() or (not caster:IsAlive()) then return end

    local q = caster:FindAbilityByName("leon_q")
    if not q or q:IsNull() or q:GetLevel() <= 0 then return end

    local origin = lollipop:GetAbsOrigin()

    local range  = e:GetSpecialValueFor("proj_range")
    if range <= 0 then range = 1 end

    local speed  = q:GetSpecialValueFor("projectile_speed")
    local radius = q:GetSpecialValueFor("blade_radius")
    local pct    = q:GetSpecialValueFor("attack_damage_pct")
    local far    = q:GetSpecialValueFor("damage_far_pct")

    if radius <= 0 then radius = 28 end
    if speed <= 0 then speed = 1200 end
    local facet = (e:GetSpecialValueFor("facet_enabled") == 1)
    local team = caster:GetTeamNumber()
    local travel_time = range / speed
    local blades_count = math.max(1, math.floor(e:GetSpecialValueFor("blades_count") or 8))
    local period = 360 / blades_count
    local tick = self.t
    local sound = "Leon.Lollipop.Blades"
    if facet then
        sound = "Leon.Lollipop.Blades.Facet"
    end
    lollipop:EmitSound(sound)

    local return_blades = facet and {} or nil
    for k = 0, blades_count - 1 do
        local ang = (tick % 2 == 0 and k * period or k * period + period / 2)
        local dir = RotatePosition(Vector(0,0,0), QAngle(0, ang, 0), Vector(1,0,0))
        dir.z = 0
        if dir:Length2D() < 0.001 then
            dir = Vector(1, 0, 0)
        end
        dir = dir:Normalized()

        ProjectileManager:CreateLinearProjectile({
            Ability = q,
            EffectName = "particles/heroes/leon/leon_e_projectile.vpcf",
            vSpawnOrigin = origin,
            fDistance = range,
            fStartRadius = radius,
            fEndRadius   = radius,

            Source = caster,

            iUnitTargetTeam  = DOTA_UNIT_TARGET_TEAM_ENEMY,
            iUnitTargetType  = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_BUILDING + DOTA_UNIT_TARGET_COURIER + DOTA_UNIT_TARGET_OTHER,
            iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NOT_ATTACK_IMMUNE,

            bDeleteOnHit = true,
            bProvidesVision = true,
            iVisionRadius = 100,
            iVisionTeamNumber = team,

            vVelocity = dir * speed,

            ExtraData = {
                lolli = 1,
                src   = lollipop:entindex(),
                tick  = tick,
                phase = 0,

                ox = origin.x, oy = origin.y, oz = origin.z,
                range = range,
                pct   = pct,
                far   = far,
            }
        })
        if return_blades then
            local dir_copy = Vector(dir.x, dir.y, 0)
            local endpos = origin + dir_copy * range
            endpos.z = origin.z
            return_blades[#return_blades + 1] = { dir = dir_copy, endpos = endpos }
        end
    end

    if return_blades and #return_blades > 0 then
        Timers:CreateTimer(travel_time, function()
            if not self or self:IsNull() then return end
            if not lollipop or lollipop:IsNull() or (not lollipop:IsAlive()) then return end
            if not caster or caster:IsNull() or (not caster:IsAlive()) then return end
            if not q or q:IsNull() then return end

            local src = lollipop:entindex()
            for i = 1, #return_blades do
                local b = return_blades[i]
                ProjectileManager:CreateLinearProjectile({
                    Ability = q,
                    EffectName = "particles/heroes/leon/leon_e_projectile.vpcf",
                    vSpawnOrigin = b.endpos,
                    fDistance = range,
                    fStartRadius = radius,
                    fEndRadius   = radius,

                    Source = caster,

                    iUnitTargetTeam  = DOTA_UNIT_TARGET_TEAM_ENEMY,
                    iUnitTargetType  = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_BUILDING + DOTA_UNIT_TARGET_COURIER + DOTA_UNIT_TARGET_OTHER,
                    iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NOT_ATTACK_IMMUNE,

                    bDeleteOnHit = true,
                    bProvidesVision = true,
                    iVisionRadius = 100,
                    iVisionTeamNumber = team,

                    vVelocity = (-b.dir) * speed,

                    ExtraData = {
                        lolli = 1,
                        src   = src,
                        tick  = tick,
                        phase = 1,

                        ox = b.endpos.x, oy = b.endpos.y, oz = b.endpos.z,
                        range = range,
                        pct   = pct,
                        far   = far,
                    }
                })
            end
        end)
    end
    self.t = self.t + 1
end


function modifier_leon_e:IsAura() return true end

function modifier_leon_e:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_leon_e:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO
end

function modifier_leon_e:GetModifierAura()
    return "modifier_leon_e_buff"
end

function modifier_leon_e:GetAuraDuration()
    return 0.2
end

function modifier_leon_e:GetAuraRadius()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("radius")
    end
    return 450
end

function modifier_leon_e:GetAuraEntityReject( target )
    if target == self:GetParent() then
        return true
    end
    return false
end

modifier_leon_e_lollipop = class({})

function modifier_leon_e_lollipop:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local ab = self:GetAbility()
    self.hit_destroy = (ab and not ab:IsNull()) and ab:GetSpecialValueFor("hit_destroy") or 3
    if not self.hit_destroy or self.hit_destroy <= 0 then self.hit_destroy = 3 end
    self.pct_damage = 1
    parent:SetBaseMaxHealth(self.hit_destroy)
    parent:SetMaxHealth(self.hit_destroy)
    parent:SetHealth(self.hit_destroy)
    self:StartIntervalThink(0.25)
end

function modifier_leon_e_lollipop:OnIntervalThink()
    if not IsServer() then return end
    local ab = self:GetAbility()
    if not ab or ab:IsNull() then
        self:Destroy()
        return
    end
end

function modifier_leon_e_lollipop:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    parent:AddNoDraw()
    Timers:CreateTimer(FrameTime(), function()
        if parent and not parent:IsNull() then
            UTIL_Remove(parent)
        end
    end)
end

function modifier_leon_e_lollipop:IsHidden() return true end
function modifier_leon_e_lollipop:IsPurgable() return false end

function modifier_leon_e_lollipop:CheckState()
    return {
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true, 
    }
end

function modifier_leon_e_lollipop:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_ATTACK_LANDED,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
        MODIFIER_PROPERTY_HEALTHBAR_PIPS,
        MODIFIER_PROPERTY_DISABLE_HEALING
    }
end

function modifier_leon_e_lollipop:OnAttackLanded(params)
    if not IsServer() then return end
    if not params then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or (not parent:IsAlive()) then return end
    if params.target ~= parent then return end
    local attacker = params.attacker
    if not attacker or attacker:IsNull() then return end
    local new_health = parent:GetHealth() - 1
    if attacker == self:GetCaster() then
        if new_health <= 0 then
            parent:Kill(nil, attacker)
        end
    else
        if new_health <= 0 then
            parent:Kill(nil, attacker)
        else
            parent:SetHealth(new_health)
        end
    end
end

function modifier_leon_e_lollipop:GetDisableHealing()
    return 1
end

function modifier_leon_e_lollipop:GetModifierHealthBarPips()
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return 0 end
    return parent:GetMaxHealth()
end

function modifier_leon_e_lollipop:GetAbsoluteNoDamageMagical()
    return 1
end

function modifier_leon_e_lollipop:GetAbsoluteNoDamagePhysical()
    return 1
end

function modifier_leon_e_lollipop:GetAbsoluteNoDamagePure()
    return 1
end

modifier_leon_e_buff = class({})

function modifier_leon_e_buff:IsHidden() return false end
function modifier_leon_e_buff:IsPurgable() return false end

function modifier_leon_e_buff:DeclareFunctions()
    return { 
        MODIFIER_PROPERTY_INVISIBILITY_LEVEL, 
    }
end

function modifier_leon_e_buff:CheckState()
    return {
        [MODIFIER_STATE_INVISIBLE] = true,
    }
end

function modifier_leon_e_buff:GetModifierInvisibilityLevel()
    return 1
end