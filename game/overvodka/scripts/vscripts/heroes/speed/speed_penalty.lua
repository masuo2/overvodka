LinkLuaModifier("modifier_speed_penalty", "heroes/speed/speed_penalty", LUA_MODIFIER_MOTION_NONE)

speed_penalty = class({})

function speed_penalty:Spawn()
    CustomIndicator:RegisterLinear(self, { range = "projectile_distance", radius = "width_initial", end_radius = "width_end",
        angles = function(ability) return ability:GetProjectileAngles() end })
end

function speed_penalty:GetProjectileAngles()
    if self:GetCaster():HasTalent("special_bonus_unique_speed_7") then return { 0, 30, -30 } end
    return { 0 }
end

tartar = {}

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
    if self:GetCaster():HasModifier("modifier_overvodka_store_skin_5") then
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
    PrecacheResource("particle", "particles/units/heroes/hero_invoker/invoker_chaos_meteor_burn_debuff.vpcf", context)
end

function speed_penalty:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target_loc = self:GetCursorPosition()
    local caster_loc = caster:GetAbsOrigin()
    local direction = (target_loc - caster_loc):Normalized()
    local speed = 1000
    if target_loc == caster_loc then
        direction = caster:GetForwardVector()
    else
        direction = (target_loc - caster_loc):Normalized()
    end
    tartar = {}
    local baseInfo = {
        Ability             = self,
        EffectName          = "particles/heroes/speed/speed_penalty_projectile.vpcf",
        vSpawnOrigin        = caster:GetAbsOrigin(),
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
    for _, ang in ipairs(self:GetProjectileAngles()) do
        local dir = RotateVector2D(direction, ang)
        local info = shallowcopy(baseInfo)
        info.vVelocity = dir * speed
        ProjectileManager:CreateLinearProjectile(info)
    end
end

function speed_penalty:OnProjectileHit( target, location )
    if not IsServer() then return end
    if not target then return end
    local caster = self:GetCaster()
    local stun_time = self:GetSpecialValueFor("meteor_stun")
    local damage = self:GetSpecialValueFor("damage")
    local gold = self:GetSpecialValueFor("gold")
    for _,v in ipairs(tartar) do  
        if v == target then return end
    end
    target:EmitSound("Hero_WarlockGolem.Attack")
    if target:IsRealHero() then
        caster:ModifyGold(gold, false, 0)
        SendOverheadEventMessage(caster, OVERHEAD_ALERT_GOLD, caster, gold, nil)
    end
    target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {duration = stun_time})
    target:AddNewModifier(caster, self, "modifier_speed_penalty", {duration = self:GetSpecialValueFor("fire_duration") * (1 - target:GetStatusResistance())})
    table.insert(tartar, target)
    ApplyDamage({attacker = caster, victim = target, ability = self, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL})
end

modifier_speed_penalty = class({})
function modifier_speed_penalty:IsHidden() return false end
function modifier_speed_penalty:IsDebuff() return true end
function modifier_speed_penalty:IsPurgable() return true end
function modifier_speed_penalty:OnCreated()
    if not IsServer() then return end
    self:StartIntervalThink(1)
    self:OnIntervalThink()
end

function modifier_speed_penalty:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetParent()
    local ability = self:GetAbility()
    local damage = ability:GetSpecialValueFor("think_damage")
    ApplyDamage({victim = target, attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL, ability = ability})
end

function modifier_speed_penalty:GetEffectName()
    return "particles/units/heroes/hero_invoker/invoker_chaos_meteor_burn_debuff.vpcf"
end

function modifier_speed_penalty:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end