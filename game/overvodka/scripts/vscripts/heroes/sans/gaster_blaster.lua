LinkLuaModifier("modifier_gaster_blaster", "heroes/sans/gaster_blaster", LUA_MODIFIER_MOTION_NONE)

local ERROR_SANS_LASER_GLITCH_DISTANCE = 3000
local ERROR_SANS_LASER_GLITCH_DURATION = 0.8
local LASER_HEIGHT_OFFSET = Vector(0, 0, 75)
local error_sans_laser_glitch_shot_id = 0

local function HasSpecialBlasterSkin(caster)
    return caster:HasArcana() or caster:HasModifier("modifier_overvodka_store_skin_15")
end

local function RotateVector2D(vector, angle)
    local cos = math.cos(angle)
    local sin = math.sin(angle)
    return Vector(vector.x * cos - vector.y * sin, vector.x * sin + vector.y * cos, 0)
end

local function SendErrorSansLaserGlitch(caster, start_position, direction, laser_width)
    if not IsServer() or not IsValid(caster) or not caster:HasModifier("modifier_overvodka_store_skin_15") then
        return
    end

    error_sans_laser_glitch_shot_id = error_sans_laser_glitch_shot_id + 1
    direction = direction:Normalized()

    CustomGameEventManager:Send_ServerToAllClients("error_sans_laser_glitch", {
        shot_id = error_sans_laser_glitch_shot_id,
        start_x = start_position.x,
        start_y = start_position.y,
        start_z = start_position.z,
        dir_x = direction.x,
        dir_y = direction.y,
        dir_z = direction.z,
        width = laser_width,
        distance = ERROR_SANS_LASER_GLITCH_DISTANCE,
        duration = ERROR_SANS_LASER_GLITCH_DURATION,
    })
end

gaster_blaster = class({})

function gaster_blaster:Precache(context)
    PrecacheResource("particle", "particles/sans/sans_laser.vpcf", context)
    PrecacheResource("particle", "particles/sans/gaster_blaster_spawn.vpcf", context)
    PrecacheResource("particle", "particles/sans_laser_arcana.vpcf", context)
    PrecacheResource("particle", "particles/sams/gaster_blaster_shoot_endcap.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf", context)
    PrecacheResource("particle", "particles/gaster_blaster_spawn_arcana.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/sans_sounds.vsndevts", context)
end

function gaster_blaster:GetAbilityTextureName()
    return self:GetCaster():HasArcana() and "gaster_blaster_arcana" or "gaster_blaster"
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

function gaster_blaster:OnVectorCastStart(vector_start)
    local caster = self:GetCaster()
    local target_point = self:GetVectorPosition()
    local delay = self:GetSpecialValueFor("blast_delay")
    local laser_length = self:GetSpecialValueFor("laser_length")
    local laser_width = self:GetSpecialValueFor("laser_width")
    local damage = self:GetSpecialValueFor("damage")
        + self:GetSpecialValueFor("int_damage") * caster:GetIntellect(false) * 0.01
    local unit_name = HasSpecialBlasterSkin(caster) and "npc_gaster_blaster_arcana" or "npc_gaster_blaster"

    AddFOWViewer(caster:GetTeamNumber(), target_point, self:GetSpecialValueFor("blaster_vision"), 2, false)

    local function CreateBlaster(position, direction, shot_damage)
        local blaster = CreateUnitByName(unit_name, position, false, caster, caster, caster:GetTeamNumber())
        local particle_name = HasSpecialBlasterSkin(caster) and "particles/gaster_blaster_spawn_arcana.vpcf" or "particles/sans/gaster_blaster_spawn.vpcf"
        local spawn_particle = ParticleManager:CreateParticle(particle_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
        ParticleManager:SetParticleControl(spawn_particle, 0, blaster:GetAbsOrigin())
        ParticleManager:ReleaseParticleIndex(spawn_particle)

        blaster:AddNewModifier(caster, self, "modifier_gaster_blaster", {})
        blaster:SetForwardVector(direction)

        Timers:CreateTimer(delay, function()
            if not IsValid(blaster) or not blaster:IsAlive() then
                return
            end

            local laser_end = position + direction * laser_length
            local units = FindUnitsInLine(
                caster:GetTeamNumber(),
                position,
                laser_end,
                nil,
                laser_width,
                DOTA_UNIT_TARGET_TEAM_ENEMY,
                DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
                0
            )

            local particle_name = "particles/sans/sans_laser.vpcf"
            local laser_origin = blaster:GetAbsOrigin() + LASER_HEIGHT_OFFSET
            if caster:HasArcana() then
                particle_name = "particles/sans_laser_arcana.vpcf"
                blaster:EmitSound("gaster_blaster_shoot_arcana")
            elseif caster:HasModifier("modifier_overvodka_store_skin_15") then
                particle_name = "particles/sans_laser_arcana.vpcf"
                blaster:EmitSound("gaster_blaster_shoot_error")
                SendErrorSansLaserGlitch(caster, laser_origin, direction, laser_width)
            else
                blaster:EmitSound("gaster_blaster_shoot")
            end

            local particle = ParticleManager:CreateParticle(particle_name, PATTACH_CUSTOMORIGIN, nil)
            ParticleManager:SetParticleControl(particle, 0, laser_origin)
            ParticleManager:SetParticleControl(particle, 1, laser_end + LASER_HEIGHT_OFFSET)
            ParticleManager:SetParticleControl(particle, 9, laser_origin)
            ParticleManager:SetParticleAlwaysSimulate(particle)
            ParticleManager:SetParticleShouldCheckFoW(particle, false)
            ParticleManager:ReleaseParticleIndex(particle)

            local endcap_particle = ParticleManager:CreateParticle("particles/sams/gaster_blaster_shoot_endcap.vpcf", PATTACH_WORLDORIGIN, nil)
            ParticleManager:SetParticleControl(endcap_particle, 3, laser_origin)
            ParticleManager:ReleaseParticleIndex(endcap_particle)

            local damage_table = {
                attacker = caster,
                damage = shot_damage,
                damage_type = self:GetAbilityDamageType(),
                ability = self,
            }
            for _, unit in ipairs(units) do
                damage_table.victim = unit
                ApplyDamage(damage_table)
            end

            Timers:CreateTimer(0.75, function()
                if IsValid(blaster) then
                    blaster:AddNoDraw()
                    blaster:ForceKill(false)
                end
            end)
        end)
    end

    local direction = self:GetVectorDirection()
    local caster_origin = caster:GetAbsOrigin()
    if caster_origin.x == vector_start.x and caster_origin.y == vector_start.y then
        direction = caster:GetForwardVector()
    end

    CreateBlaster(target_point, direction, damage)

    if caster:HasModifier("modifier_sans_r") then
        local angle = math.rad(40)
        local ultimate = caster:FindAbilityByName("sans_r")
        local side_damage = damage * ultimate:GetSpecialValueFor("blasters_damage_pct") * 0.01
        CreateBlaster(target_point + RotateVector2D(direction, angle) * 200, RotateVector2D(direction, -angle / 2), side_damage)
        CreateBlaster(target_point + RotateVector2D(direction, -angle) * 200, RotateVector2D(direction, angle / 2), side_damage)
    end
end

modifier_gaster_blaster = class({})

function modifier_gaster_blaster:IsHidden() return true end
function modifier_gaster_blaster:IsPurgable() return false end

function modifier_gaster_blaster:OnCreated()
    if not IsServer() then return end

    local sound = HasSpecialBlasterSkin(self:GetCaster()) and "gaster_blaster_start_arcana" or "gaster_blaster_start"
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
    return "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf"
end

function modifier_gaster_blaster:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end