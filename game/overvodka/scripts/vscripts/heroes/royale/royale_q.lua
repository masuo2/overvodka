LinkLuaModifier("modifier_royale_q", "heroes/royale/royale_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_royale_q_stun", "heroes/royale/royale_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_royale_q_snowball_slow", "heroes/royale/royale_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_royale_q_snowball_roll", "heroes/royale/royale_q", LUA_MODIFIER_MOTION_HORIZONTAL)

royale_q = class({})

function royale_q:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/royale_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/royale_zap.vpcf", context)
    PrecacheResource("particle", "particles/royale_zap_evo.vpcf", context)
    PrecacheResource("particle", "particles/royale_snowball.vpcf", context)
    PrecacheResource("particle", "particles/econ/events/snowball/snowball_projectile_ability_endcap.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_ancient_apparition/ancient_apparition_freeze_stacks.vpcf", context)
end

function royale_q:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

function royale_q:OnAbilityPhaseStart()
    self:GetCaster():EmitSound("Royale.Cast")
    return true
end

function royale_q:OnAbilityPhaseInterrupted()
    self:GetCaster():StopSound("Royale.Cast")
end

function royale_q:GetAbilityTextureName()
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster:HasModifier("modifier_royale_q") then
		return "royale_q_2"
	end
	return "royale_q"
end

function royale_q:OnUnStolen()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if IsValid(caster) then
        caster:RemoveModifierByName("modifier_royale_q")
    end
end

function royale_q:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local point = self:GetCursorPosition()
    local delta = point - caster:GetAbsOrigin()
    delta.z = 0
    local cast_dir
    if delta:Length2D() > 1 then
        cast_dir = delta:Normalized()
    else
        cast_dir = caster:GetForwardVector()
        cast_dir.z = 0
        cast_dir = cast_dir:Length2D() > 0.01 and cast_dir:Normalized() or Vector(1, 0, 0)
    end
    local radius = self:GetSpecialValueFor("radius")
    if caster:HasModifier("modifier_royale_q") then
        local travel_distance = math.max(delta:Length2D(), 1)
        local info = {
            Source              = caster,
            Ability             = self,
            bVisibleToEnemies   = true,
            bProvidesVision     = true,
            iVisionRadius       = 300,
            iVisionTeamNumber   = caster:GetTeamNumber(),
            vVelocity           = cast_dir * 1200,
            fDistance           = travel_distance,
            vSpawnOrigin        = caster:GetAbsOrigin(),
            EffectName          = "particles/royale_snowball.vpcf",
            ExtraData           = { dir_x = cast_dir.x, dir_y = cast_dir.y, is_roll = 0 },
        }
        ProjectileManager:CreateLinearProjectile(info)
        EmitSoundOn("Royale.Snowball.Throw", caster)
        caster:RemoveModifierByName("modifier_royale_q")
    else
        self:ZapEnemies(point, radius)
        if caster:HasTalent("special_bonus_unique_royale_6") then
            Timers:CreateTimer(1, function()
                if not self or self:IsNull() then return end
                local c = self:GetCaster()
                if not IsValid(c) then return end
                self:ZapEnemies(point, radius)
            end)
        end
        caster:AddNewModifier(caster, self, "modifier_royale_q", {})
    end
end

function royale_q:ZapEnemies(point, radius)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local damage = self:GetSpecialValueFor("damage")
    local stun_duration = self:GetSpecialValueFor("stun_duration")
    local damageTable = { attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL, ability = self}
    local units = FindUnitsInRadius(caster:GetTeamNumber(), point, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)
    for _,unit in pairs(units) do
        if IsValid(unit) and unit:IsAlive() then
            damageTable.victim = unit
            unit:AddNewModifier(caster, self, "modifier_royale_q_stun", {duration = stun_duration * (1 - unit:GetStatusResistance())})
            ApplyDamage(damageTable)
        end
    end
    local sound = "Royale.Zap"
    local particle = "particles/royale_zap.vpcf"
    if caster:HasTalent("special_bonus_unique_royale_6") then
        sound = "Royale.Zap.Evo"
        particle = "particles/royale_zap_evo.vpcf"
    end
    EmitSoundOnLocationWithCaster(point, sound, caster)
    local p = ParticleManager:CreateParticle(particle, PATTACH_WORLDORIGIN, caster)
    ParticleManager:SetParticleControl(p, 0, point)
    ParticleManager:SetParticleControl(p, 1, Vector(radius + 50, radius + 50, radius + 50))
    ParticleManager:ReleaseParticleIndex(p)
end

function royale_q:OnProjectileHit_ExtraData(target, location, extraData)
    if not IsServer() then return end
    if extraData and extraData.is_roll == 1 then return end
    if not location then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local cast_dir = Vector(extraData and extraData.dir_x or 1, extraData and extraData.dir_y or 0, 0)
    if cast_dir:Length2D() < 0.01 then
        cast_dir = caster:GetForwardVector()
        cast_dir.z = 0
        cast_dir = cast_dir:Length2D() > 0.01 and cast_dir:Normalized() or Vector(1, 0, 0)
    else
        cast_dir = cast_dir:Normalized()
    end
    local radius = self:GetSpecialValueFor("radius")
    local dmg    = self:GetSpecialValueFor("damage")
    local knock  = self:GetSpecialValueFor("knockback_distance")
    local slowD  = self:GetSpecialValueFor("slow_duration")
    local damage_table = {
        attacker = caster,
        damage = dmg,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self,
    }

    local enemies = FindUnitsInRadius(caster:GetTeamNumber(), location, nil, radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
        0, FIND_ANY_ORDER, false)

    if not caster:HasTalent("special_bonus_unique_royale_6") then
        for _,unit in pairs(enemies) do
            if IsValid(unit) and unit:IsAlive() then
                damage_table.victim = unit
                ApplyDamage(damage_table)
                if IsValid(unit) and unit:IsAlive() then
                    unit:AddNewModifier(caster, self, "modifier_royale_q_snowball_slow", {
                        duration = slowD * (1 - unit:GetStatusResistance())
                    })
                    local delta = unit:GetAbsOrigin() - location
                    delta.z = 0
                    local dir = delta:Length2D() > 1 and delta:Normalized() or cast_dir
                    unit:AddNewModifier(caster, self, "modifier_generic_knockback_lua", {
                        duration = 0.4, distance=knock, height=0,
                        direction_x=dir.x, direction_y=dir.y
                    })
                end
            end
        end
    elseif #enemies > 0 then
        local roll_distance = math.max(self:GetSpecialValueFor("evo_roll_distance"), 1)
        local roll_duration = math.max(self:GetSpecialValueFor("evo_roll_duration"), 0.05)
        ProjectileManager:CreateLinearProjectile({
            Ability         = self,
            EffectName      = "particles/royale_snowball.vpcf",
            vSpawnOrigin    = location,
            fDistance       = roll_distance,
            fStartRadius    = radius,
            fEndRadius      = radius,
            Source          = caster,
            vVelocity       = cast_dir * 600,
            bProvidesVision = false,
            ExtraData       = { is_roll = 1 },
        })
        for _,unit in pairs(enemies) do
            if IsValid(unit) and unit:IsAlive() then
                unit:AddNewModifier(caster, self, "modifier_royale_q_snowball_roll", {
                    dir_x = cast_dir.x,
                    dir_y = cast_dir.y,
                    dist  = roll_distance,
                    dur   = roll_duration,
                    duration = roll_duration
                })
            end
        end
    end

    local p = ParticleManager:CreateParticle("particles/econ/events/snowball/snowball_projectile_ability_endcap.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(p, 0, location)
    ParticleManager:SetParticleControl(p, 1, Vector(radius - 25, 0, 0))
    ParticleManager:ReleaseParticleIndex(p)

    EmitSoundOnLocationWithCaster(location, "Royale.Snowball.Impact", caster)
end

modifier_royale_q_snowball_roll = class({})

function modifier_royale_q_snowball_roll:IsHidden()    return true end
function modifier_royale_q_snowball_roll:IsPurgable()  return false end

function modifier_royale_q_snowball_roll:GetMotionControllerPriority()
    return DOTA_MOTION_CONTROLLER_PRIORITY_MEDIUM
end
function modifier_royale_q_snowball_roll:CheckState()
    return {
        [MODIFIER_STATE_STUNNED] = true,
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
    }
end

function modifier_royale_q_snowball_roll:OnCreated(kv)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) then
        self:Destroy()
        return
    end
    self.dir = Vector(kv.dir_x or 1, kv.dir_y or 0, 0)
    if self.dir:Length2D() < 0.01 then
        self.dir = Vector(1, 0, 0)
    else
        self.dir = self.dir:Normalized()
    end
    self.dist = math.max(kv.dist or 0, 0)
    self.dur = math.max(kv.dur or 0, 0.05)
    self.location = parent:GetAbsOrigin()
    self.elapsed = 0
    self.motion_applied = false
    if not self:ApplyHorizontalMotionController() then
        self:Destroy()
        return
    end
    self.motion_applied = true
    parent:AddEffects( EF_NODRAW )
    parent:AddNoDraw()
end

function modifier_royale_q_snowball_roll:UpdateHorizontalMotion(parent, dt)
    if not IsServer() then return end
    if not IsValid(parent) or not parent:IsAlive() then
        self:Destroy()
        return
    end
    self.elapsed = self.elapsed + dt
    local prog = math.min(self.elapsed / self.dur, 1)
    local nextPos = parent:GetAbsOrigin() + self.dir * (self.dist * dt / self.dur)
    parent:SetAbsOrigin(GetGroundPosition(nextPos, parent))
    if prog >= 1 then
        self:Destroy()
    end
end

function modifier_royale_q_snowball_roll:OnHorizontalMotionInterrupted()
    if IsServer() then
        self:Destroy()
    end
end

function modifier_royale_q_snowball_roll:OnDestroy()
    if not IsServer() then return end
    if self._destroyed then return end
    self._destroyed = true
    local parent = self:GetParent()
    if not IsValid(parent) then return end
    if self.motion_applied then
        parent:RemoveEffects( EF_NODRAW )
        parent:RemoveNoDraw()
        parent:RemoveHorizontalMotionController(self)
        if parent:IsAlive() then
            FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
        end
    else
        return
    end

    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent:IsAlive() or not IsValid(caster, ability) then return end
    ApplyDamage({victim=parent, attacker=caster, damage=ability:GetSpecialValueFor("damage"), damage_type=DAMAGE_TYPE_MAGICAL, ability=ability})
    if IsValid(parent) and parent:IsAlive() then
        parent:AddNewModifier(caster, ability, "modifier_royale_q_snowball_slow", {duration = ability:GetSpecialValueFor("slow_duration") * (1 - parent:GetStatusResistance())})
        local delta = parent:GetAbsOrigin() - self.location
        delta.z = 0
        local dir = delta:Length2D() > 1 and delta:Normalized() or self.dir
        parent:AddNewModifier(caster, ability, "modifier_generic_knockback_lua", {duration = 0.4, distance=175, height=0, direction_x=dir.x, direction_y=dir.y})
    end
end

modifier_royale_q_stun = class({})
function modifier_royale_q_stun:IsHidden() return false end
function modifier_royale_q_stun:IsPurgable() return true end
function modifier_royale_q_stun:IsDebuff() return true end
function modifier_royale_q_stun:IsStunDebuff() return true end

function modifier_royale_q_stun:CheckState()
	return { [MODIFIER_STATE_STUNNED] = true }
end

function modifier_royale_q_stun:GetEffectName()
	return "particles/generic_gameplay/generic_stunned.vpcf"
end

function modifier_royale_q_stun:GetEffectAttachType()
	return PATTACH_OVERHEAD_FOLLOW
end

function modifier_royale_q_stun:GetTexture()
    return "royale_q"
end

modifier_royale_q_snowball_slow = class({})

function modifier_royale_q_snowball_slow:IsHidden() return false end
function modifier_royale_q_snowball_slow:IsDebuff() return true end
function modifier_royale_q_snowball_slow:IsPurgable() return true end

function modifier_royale_q_snowball_slow:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow = ability:GetSpecialValueFor("slow")
        self.slow_as = ability:GetSpecialValueFor("slow_as")
    end
end

function modifier_royale_q_snowball_slow:OnRefresh()
    self:OnCreated()
end

function modifier_royale_q_snowball_slow:DeclareFunctions()
    return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE, MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT }
end

function modifier_royale_q_snowball_slow:GetModifierMoveSpeedBonus_Percentage()
    return self.slow or 0
end

function modifier_royale_q_snowball_slow:GetModifierAttackSpeedBonus_Constant()
    return self.slow_as or 0
end

function modifier_royale_q_snowball_slow:GetEffectName()
    return "particles/units/heroes/hero_ancient_apparition/ancient_apparition_freeze_stacks.vpcf"
end

function modifier_royale_q_snowball_slow:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_royale_q_snowball_slow:GetTexture()
    return "royale_q_2"
end

modifier_royale_q = class({})
function modifier_royale_q:IsHidden() return true end
function modifier_royale_q:IsPurgable() return false end
function modifier_royale_q:RemoveOnDeath() return false end