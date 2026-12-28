local Cosmetics = require("heroes/sans/sans_cosmetics")

LinkLuaModifier("modifier_gaster_blaster", "heroes/sans/gaster_blaster", LUA_MODIFIER_MOTION_NONE)

local LASER_HEIGHT_OFFSET = Vector(0, 0, 75)

local function RotateVector2D(vector, angle)
    local cos = math.cos(angle)
    local sin = math.sin(angle)
    return Vector(vector.x * cos - vector.y * sin, vector.x * sin + vector.y * cos, 0)
end

gaster_blaster = class({})

function gaster_blaster:Precache(context)
    PrecacheResource("model", "models/sans/error/error_sans.vmdl", context)
    PrecacheUnitByNameSync("npc_gaster_blaster_error", context)
    PrecacheResource("particle", "particles/error_sans/sans_laser_error.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/gaster_blaster_spawn.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_base_attack.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/error_idle.vpcf", context)
    PrecacheResource("particle", "particles/sans/sans_laser.vpcf", context)
    PrecacheResource("particle", "particles/sans/gaster_blaster_spawn.vpcf", context)
    PrecacheResource("particle", "particles/sans_laser_arcana.vpcf", context)
    Cosmetics.PrecacheBlasterMuzzleFlash(context)
    PrecacheResource("particle", "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf", context)
    PrecacheResource("particle", "particles/gaster_blaster_spawn_arcana.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/sans_sounds.vsndevts", context)
end

function gaster_blaster:GetAbilityTextureName()
    return Cosmetics.Texture(self:GetCaster(), "gaster_blaster")
end

function gaster_blaster:OnAbilityUpgrade(ability)
    if not IsServer() then return end
    self.BaseClass.OnAbilityUpgrade(self, ability)
    self:EnableAbilityChargesOnTalentUpgrade(ability, "special_bonus_unique_sans_8")
end

function gaster_blaster:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_POINT + DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING
end

function gaster_blaster:GetVectorTargetRange()
    return 10000
end

function gaster_blaster:OnAbilityPhaseStart()
    if IsServer() and Cosmetics.IsError(self:GetCaster()) then
        EmitSoundOn("sans_encount", self:GetCaster())
    end
    return true
end

function gaster_blaster:OnVectorCastStart(vector_start)
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local target_point = GetGroundPosition(self:GetVectorPosition(), caster)
    local delay = self:GetSpecialValueFor("blast_delay")
    local laser_length = self:GetSpecialValueFor("laser_length")
    local laser_width = self:GetSpecialValueFor("laser_width")
    local damage = self:GetSpecialValueFor("damage")
        + self:GetSpecialValueFor("int_damage") * caster:GetIntellect(false) * 0.01
    local is_error = Cosmetics.IsError(caster)
    local is_arcana = caster:HasArcana()
    local team = caster:GetTeamNumber()
    local damage_type = self:GetAbilityDamageType()
    local unit_name = Cosmetics.Select(caster, "npc_gaster_blaster", "npc_gaster_blaster_arcana", "npc_gaster_blaster_error")
    local spawn_particle_name = Cosmetics.Select(caster, "particles/sans/gaster_blaster_spawn.vpcf", "particles/gaster_blaster_spawn_arcana.vpcf", "particles/error_sans/gaster_blaster_spawn.vpcf")

    AddFOWViewer(team, target_point, self:GetSpecialValueFor("blaster_vision"), 2, false)

    local function CreateBlaster(position, direction, shot_damage, quiet)
        position = GetGroundPosition(position, caster)
        local blaster = CreateUnitByName(unit_name, position, false, caster, caster, team)
        if not IsValid(blaster) then return end
        local spawn_particle = ParticleManager:CreateParticle(spawn_particle_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
        ParticleManager:SetParticleControl(spawn_particle, 0, blaster:GetAbsOrigin())
        ParticleManager:ReleaseParticleIndex(spawn_particle)

        blaster:AddNewModifier(caster, self, "modifier_gaster_blaster", { quiet = is_error and quiet and 1 or 0 })
        blaster:AddNewModifier(caster, nil, "modifier_kill", { duration = delay + 1.5 })
        blaster:SetForwardVector(direction)

        Timers:CreateTimer(delay, function()
            if not IsValid(blaster) or not blaster:IsAlive() then
                return
            end
            if not IsValid(caster) then
                blaster:AddNoDraw()
                UTIL_Remove(blaster)
                return
            end

            local blaster_origin = blaster:GetAbsOrigin()
            local laser_end = blaster_origin + direction * laser_length
            local units = FindUnitsInLine(
                team,
                blaster_origin,
                laser_end,
                nil,
                laser_width,
                DOTA_UNIT_TARGET_TEAM_ENEMY,
                DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
                0
            )

            if is_error then
                Cosmetics.PlayErrorLaser(blaster, laser_end, laser_width, false)
                if not quiet then blaster:EmitSound("gaster_blaster_shoot_error") end
            else
                local particle_name = is_arcana and "particles/sans_laser_arcana.vpcf" or "particles/sans/sans_laser.vpcf"
                local laser_origin = blaster_origin + LASER_HEIGHT_OFFSET
                blaster:EmitSound(is_arcana and "gaster_blaster_shoot_arcana" or "gaster_blaster_shoot")

                local particle = ParticleManager:CreateParticle(particle_name, PATTACH_CUSTOMORIGIN, nil)
                ParticleManager:SetParticleControl(particle, 0, laser_origin)
                ParticleManager:SetParticleControl(particle, 1, laser_end + LASER_HEIGHT_OFFSET)
                ParticleManager:SetParticleControl(particle, 9, laser_origin)
                ParticleManager:SetParticleAlwaysSimulate(particle)
                ParticleManager:SetParticleShouldCheckFoW(particle, false)
                ParticleManager:ReleaseParticleIndex(particle)

                Cosmetics.PlayBlasterMuzzleFlash(caster, laser_origin)
            end

            local damage_table = {
                attacker = caster,
                damage = shot_damage,
                damage_type = damage_type,
                ability = IsValid(self) and self or nil,
            }
            for _, unit in ipairs(units) do
                if IsValid(unit) and unit:IsAlive() then
                    damage_table.victim = unit
                    ApplyDamage(damage_table)
                end
            end

            Timers:CreateTimer(0.75, function()
                if IsValid(blaster) then
                    blaster:AddNoDraw()
                    UTIL_Remove(blaster)
                end
            end)
        end)
    end

    local direction = self:GetVectorDirection()
    local caster_origin = caster:GetAbsOrigin()
    if (caster_origin.x == vector_start.x and caster_origin.y == vector_start.y) or not direction or direction:Length2D() < 0.001 then
        direction = caster:GetForwardVector()
    end
    direction.z = 0
    direction = direction:Length2D() > 0.001 and direction:Normalized() or Vector(1, 0, 0)

    CreateBlaster(target_point, direction, damage)

    if caster:HasModifier("modifier_sans_r") then
        local ult_mod = caster:FindModifierByName("modifier_sans_r")
        local ultimate = caster:FindAbilityByName("sans_r") or (ult_mod and not ult_mod:IsNull() and ult_mod:GetAbility() or nil)
        if IsValid(ultimate) then
            local angle = math.rad(40)
            local side_damage = damage * ultimate:GetSpecialValueFor("blasters_damage_pct") * 0.01
            CreateBlaster(target_point + RotateVector2D(direction, angle) * 200, RotateVector2D(direction, -angle / 2), side_damage, true)
            CreateBlaster(target_point + RotateVector2D(direction, -angle) * 200, RotateVector2D(direction, angle / 2), side_damage, true)
        end
    end
end

modifier_gaster_blaster = class({})

function modifier_gaster_blaster:IsHidden() return true end
function modifier_gaster_blaster:IsPurgable() return false end

function modifier_gaster_blaster:OnCreated(kv)
    if not IsServer() or (kv and kv.quiet == 1) then return end

    local sound = Cosmetics.Select(self:GetCaster(), "gaster_blaster_start", "gaster_blaster_start_arcana", "gaster_blaster_start_error")
    self:GetParent():EmitSound(sound)
end

function modifier_gaster_blaster:CheckState()
    return {
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_OUT_OF_GAME] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
    }
end

function modifier_gaster_blaster:GetEffectName()
    if Cosmetics.IsError(self:GetCaster()) then return end
    return "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf"
end

function modifier_gaster_blaster:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end
