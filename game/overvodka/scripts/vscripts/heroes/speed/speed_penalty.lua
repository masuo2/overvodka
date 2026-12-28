LinkLuaModifier("modifier_speed_penalty", "heroes/speed/speed_penalty", LUA_MODIFIER_MOTION_NONE)

speed_penalty = class({})

function speed_penalty:Spawn()
    if CustomIndicator then
        CustomIndicator:RegisterLinear(self, { range = "projectile_distance", radius = "width_initial", end_radius = "width_end",
            angles = function(ability) return ability:GetProjectileAngles() end })
    end
end

function speed_penalty:GetProjectileAngles()
    local caster = self:GetCaster()
    if IsValid(caster) and caster.HasTalent and caster:HasTalent("special_bonus_unique_speed_7") then
        return { 0, 30, -30 }
    end
    return { 0 }
end

local function RotateVector2D(vec, degrees)
    local rad = math.rad(degrees)
    local c = math.cos(rad)
    local s = math.sin(rad)
    return Vector(
        vec.x * c - vec.y * s,
        vec.x * s + vec.y * c,
        0
    )
end

function speed_penalty:GetAbilityTextureName()
    local caster = self:GetCaster()
    if IsValid(caster) and caster:HasModifier("modifier_overvodka_store_skin_5") then
        return "futbik_skin"
    end
    return "futbik"
end

function speed_penalty:GetCooldown(level)
    return self.BaseClass.GetCooldown(self, level)
end

function speed_penalty:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function speed_penalty:Precache( context )
    PrecacheResource("particle", "particles/heroes/speed/speed_penalty_projectile.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/speed_sounds.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_warlock.vsndevts", context)
    PrecacheResource("particle", "particles/units/heroes/hero_invoker/invoker_chaos_meteor_burn_debuff.vpcf", context)
end

function speed_penalty:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local target_loc = self:GetCursorPosition()
    local caster_loc = caster:GetAbsOrigin()
    local speed = 1000
    local direction = target_loc - caster_loc
    direction.z = 0
    if direction:Length2D() <= 0.1 then
        direction = caster:GetForwardVector()
        direction.z = 0
    end
    if direction:Length2D() <= 0.1 then
        direction = Vector(1, 0, 0)
    else
        direction = direction:Normalized()
    end

    local now = GameRules:GetGameTime()
    self._projectiles = self._projectiles or {}
    for proj_id, state in pairs(self._projectiles) do
        if not state or (now - (state.created_at or 0)) > 10 then
            self._projectiles[proj_id] = nil
        end
    end

    local angles = self:GetProjectileAngles()
    local cast_state = {
        hits = {},
        remaining = #angles,
        created_at = now,
    }
    local baseInfo = {
        Ability             = self,
        EffectName          = "particles/heroes/speed/speed_penalty_projectile.vpcf",
        vSpawnOrigin        = caster_loc,
        fDistance           = self:GetSpecialValueFor("projectile_distance"),
        fStartRadius        = self:GetSpecialValueFor("width_initial"),
        fEndRadius          = self:GetSpecialValueFor("width_end"),
        Source              = caster,
        bHasFrontalCone     = false,
        bReplaceExisting    = false,
        iUnitTargetTeam     = DOTA_UNIT_TARGET_TEAM_ENEMY,
        iUnitTargetType     = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        bDeleteOnHit        = false,
        bProvidesVision     = true,
        iVisionRadius       = 200,
        iVisionTeamNumber   = caster:GetTeamNumber(),
    }
    EmitSoundOn("penal", caster)
    for _, ang in ipairs(angles) do
        local dir = RotateVector2D(direction, ang)
        local info = shallowcopy(baseInfo)
        info.vVelocity = dir * speed
        local proj_id = ProjectileManager:CreateLinearProjectile(info)
        if proj_id then
            self._projectiles[proj_id] = cast_state
        end
    end
end

function speed_penalty:OnProjectileHitHandle( target, location, projectileHandle )
    if not IsServer() then return false end
    local state = self._projectiles and self._projectiles[projectileHandle]
    if not target then
        if state then
            self._projectiles[projectileHandle] = nil
            state.remaining = (state.remaining or 1) - 1
            if state.remaining <= 0 then
                state.hits = nil
            end
        end
        return false
    end
    if not IsValid(target) then return false end
    local caster = self:GetCaster()
    if not IsValid(caster) then return false end

    if state and state.hits then
        if state.hits[target] then return false end
        state.hits[target] = true
    end

    local stun_time = self:GetSpecialValueFor("meteor_stun")
    local damage = self:GetSpecialValueFor("damage")
    local gold = self:GetSpecialValueFor("gold")
    target:EmitSound("Hero_WarlockGolem.Attack")
    if gold > 0 and target:IsRealHero() then
        caster:ModifyGold(gold, false, 0)
        SendOverheadEventMessage(caster, OVERHEAD_ALERT_GOLD, caster, gold, nil)
    end
    target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {duration = stun_time})
    local fire_duration = self:GetSpecialValueFor("fire_duration") * (1 - target:GetStatusResistance())
    if fire_duration > 0 then
        target:AddNewModifier(caster, self, "modifier_speed_penalty", {duration = fire_duration})
    end
    ApplyDamage({attacker = caster, victim = target, ability = self, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL})
    return false
end

modifier_speed_penalty = class({})
function modifier_speed_penalty:IsHidden() return false end
function modifier_speed_penalty:IsDebuff() return true end
function modifier_speed_penalty:IsPurgable() return true end

function modifier_speed_penalty:_UpdateValues()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.think_damage = ability:GetSpecialValueFor("think_damage")
    else
        self.think_damage = self.think_damage or 0
    end
end

function modifier_speed_penalty:OnCreated()
    if not IsServer() then return end
    self:_UpdateValues()
    self:StartIntervalThink(1)
    self:OnIntervalThink()
end

function modifier_speed_penalty:OnRefresh()
    if not IsServer() then return end
    self:_UpdateValues()
end

function modifier_speed_penalty:OnIntervalThink()
    if not IsServer() then return end
    local target = self:GetParent()
    if not IsValid(target) or not target:IsAlive() then
        self:StartIntervalThink(-1)
        return
    end
    local caster = self:GetCaster()
    if not IsValid(caster) then
        self:StartIntervalThink(-1)
        return
    end
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.think_damage = ability:GetSpecialValueFor("think_damage")
    end
    ApplyDamage({
        victim = target,
        attacker = caster,
        damage = self.think_damage or 0,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = IsValid(ability) and ability or nil,
    })
end

function modifier_speed_penalty:GetEffectName()
    return "particles/units/heroes/hero_invoker/invoker_chaos_meteor_burn_debuff.vpcf"
end

function modifier_speed_penalty:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end