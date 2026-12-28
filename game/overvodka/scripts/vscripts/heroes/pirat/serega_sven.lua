serega_sven = class({})
LinkLuaModifier("modifier_serega_sven",        "heroes/pirat/serega_sven",     LUA_MODIFIER_MOTION_NONE)

local function Rotate2D(vec, degrees)
    local rad = math.rad(degrees)
    local c, s = math.cos(rad), math.sin(rad)
    return Vector(vec.x * c - vec.y * s, vec.x * s + vec.y * c, 0)
end

function serega_sven:GetProjectileAngles()
    return { 0, 30, -30 }
end

function serega_sven:Spawn()
    if not CustomIndicator or not CustomIndicator.RegisterLinear then return end
    CustomIndicator:RegisterLinear(self, { radius = "width", target = true,
        angles = function(ability) return ability:GetProjectileAngles() end,
        range = function(ability, position, target)
            local caster = ability:GetCaster()
            if not caster or caster:IsNull() then return 750 end
            local distance = ability:GetCastRange(caster:GetAbsOrigin(), target) + caster:GetCastRangeBonus()
            return distance > 0 and distance or 750
        end })
end

function serega_sven:Precache(ctx)
	PrecacheResource("particle", "particles/econ/items/nyx_assassin/nyx_assassin_ti6/nyx_assassin_impale_ti6.vpcf", ctx)
	PrecacheResource("particle", "particles/econ/items/nyx_assassin/nyx_assassin_ti6/nyx_assassin_impale_hit_ti6.vpcf", ctx)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_lion.vsndevts", ctx)
	PrecacheResource("soundfile", "soundevents/heroes/pirat_sounds.vsndevts", ctx)
	PrecacheResource("model", "models/litvin/sven_new.vmdl", ctx)
end

function serega_sven:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local target = self:GetCursorTarget()
    if target and not target:IsNull() and target:TriggerSpellAbsorb(self) then
        return
    end

    self._castSeq = (self._castSeq or 0) + 1
    local castId = self._castSeq
    self._hitCasts = self._hitCasts or {}
    self._castRemaining = self._castRemaining or {}

    local origin = caster:GetAbsOrigin()
    local aimPos = target and not target:IsNull() and target:GetAbsOrigin() or (origin + caster:GetForwardVector() * 100)
    local dir = aimPos - origin; dir.z = 0
    if dir:Length2D() < 1 then dir = caster:GetForwardVector(); dir.z = 0 end
    if dir:Length2D() < 0.01 then dir = Vector(1, 0, 0) end
    dir = dir:Normalized()

    local maxDistance = self:GetEffectiveCastRange(origin, target)
    if not maxDistance or maxDistance <= 0 then
        maxDistance = 750
    end

    local toTarget  = (aimPos - origin):Length2D()
    local radius    = self:GetSpecialValueFor("width")
    local speed     = self:GetSpecialValueFor("speed")
    local stun      = self:GetSpecialValueFor("duration")

    if target and not target:IsNull() and target:IsAlive() and target:IsRealHero() then
        local travel = toTarget / math.max(speed, 1)
        target:AddNewModifier(caster, self, "modifier_serega_sven", { duration = travel + stun })
    end

    local angles = self:GetProjectileAngles()
    self._hitCasts[castId] = {}
    self._castRemaining[castId] = #angles

    local function Fire(dir2d)
        ProjectileManager:CreateLinearProjectile({
            Source = caster,
            Ability = self,
            vSpawnOrigin = origin,

            bDeleteOnHit = false,
            iUnitTargetTeam  = DOTA_UNIT_TARGET_TEAM_ENEMY,
            iUnitTargetType  = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
            iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,

            EffectName   = "particles/econ/items/nyx_assassin/nyx_assassin_ti6/nyx_assassin_impale_ti6.vpcf",
            fDistance    = maxDistance,
            fStartRadius = radius,
            fEndRadius   = radius,
            vVelocity    = dir2d * speed,
            ExtraData    = { cast_id = castId },
        })
    end

    for _, angle in ipairs(angles) do Fire(Rotate2D(dir, angle)) end

    EmitSoundOn("serega_sven", caster)
end

function serega_sven:OnProjectileHit_ExtraData(target, location, extraData)
    if not IsServer() then return end
    local castId = extraData and extraData.cast_id
    if not target or target:IsNull() then
        if castId and self._castRemaining and self._castRemaining[castId] then
            self._castRemaining[castId] = self._castRemaining[castId] - 1
            if self._castRemaining[castId] <= 0 then
                self._castRemaining[castId] = nil
                if self._hitCasts then
                    self._hitCasts[castId] = nil
                end
            end
        end
        return
    end
    if not target:IsAlive() then return end

    local hitTable
    if castId then
        self._hitCasts = self._hitCasts or {}
        hitTable = self._hitCasts[castId]
        if not hitTable then
            hitTable = {}
            self._hitCasts[castId] = hitTable
        end
    else
        self._hitUnits = self._hitUnits or {}
        hitTable = self._hitUnits
    end

    local eid = target:entindex()
    if hitTable[eid] then
        return
    end
    hitTable[eid] = true

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local stun   = self:GetSpecialValueFor("duration")
    local damage = self:GetAbilityDamage()

    target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", { duration = stun })

    target:AddNewModifier(caster, self, "modifier_knockback", {
        center_x = 0, center_y = 0, center_z = 0,
        duration = 0.5,
        knockback_duration = 0.5,
        knockback_distance = 0,
        knockback_height   = 350,
    })

    if target:IsRealHero() and not target:HasModifier("modifier_serega_sven") then
        target:AddNewModifier(caster, self, "modifier_serega_sven", { duration = stun })
    end

    EmitSoundOn("Hero_Lion.ImpaleTargetLand", target)
    self:PlayEffects(target)
    ApplyDamage({victim = target, attacker = caster, damage = damage, damage_type = self:GetAbilityDamageType(), ability = self})
end

function serega_sven:PlayEffects(target)
    if not target or target:IsNull() then return end
    local fx = ParticleManager:CreateParticle("particles/econ/items/nyx_assassin/nyx_assassin_ti6/nyx_assassin_impale_hit_ti6.vpcf", PATTACH_ABSORIGIN_FOLLOW, target)
    ParticleManager:ReleaseParticleIndex(fx)
    EmitSoundOn("Hero_Lion.ImpaleHitTarget", target)
end

modifier_serega_sven = class({})

function modifier_serega_sven:IsPurgable() return false end
function modifier_serega_sven:IsHidden()   return true  end

function modifier_serega_sven:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:GetModelName() == "models/bratishkin/knight/base.vmdl" then
        self:Destroy()
    end
end

function modifier_serega_sven:DeclareFunctions()
    return { MODIFIER_PROPERTY_MODEL_CHANGE }
end

function modifier_serega_sven:GetModifierModelChange()
    return "models/litvin/sven_new.vmdl"
end
