LinkLuaModifier( "modifier_chara_w", "heroes/chara/chara_w", LUA_MODIFIER_MOTION_NONE )

chara_w = class({})

function chara_w:Spawn()
    if not CustomIndicator or not CustomIndicator.RegisterLinear then return end
    CustomIndicator:RegisterLinear(self, { range = "range", radius = "radius", angles = function(ability)
        if ability and not ability:IsNull() and ability:GetSpecialValueFor("more_waves") > 0 then return { 0, 45, -45 } end
        return { 0 }
    end })
end

function chara_w:Precache(ctx)
    PrecacheResource( "soundfile", "soundevents/heroes/chara_sounds.vsndevts", ctx )
    PrecacheResource( "particle", "particles/heroes/chara/chara_w_projectile.vpcf", ctx )
end

function chara_w:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local point  = self:GetCursorPosition()
    local dir = point - caster:GetAbsOrigin(); dir.z = 0
    if dir:Length2D() < 1 then
        dir = caster:GetForwardVector()
        dir.z = 0
    end
    if dir:Length2D() < 0.001 then
        dir = Vector(1, 0, 0)
    end
    dir = dir:Normalized()

    local width    = self:GetSpecialValueFor("radius")
    local distance = self:GetSpecialValueFor("range")
    local speed    = 999

    self._cur_cast_id = (self._cur_cast_id or 0) + 1
    self._cast_hits   = self._cast_hits or {}
    local cast = self._cur_cast_id
    self._cast_hits[cast] = {}
    self._cast_hits[cast - 4] = nil

    local function fire(vdir)
        ProjectileManager:CreateLinearProjectile({
            Source = caster,
            Ability = self,
            vSpawnOrigin = caster:GetAbsOrigin(),

            iUnitTargetTeam  = DOTA_UNIT_TARGET_TEAM_ENEMY,
            iUnitTargetType  = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
            iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,

            EffectName   = "particles/heroes/chara/chara_w_projectile.vpcf",
            fDistance    = distance,
            fStartRadius = width,
            fEndRadius   = width,
            vVelocity    = vdir * speed,
            bProvidesVision   = true,
            iVisionRadius     = width,
            iVisionTeamNumber = caster:GetTeamNumber(),
            bDeleteOnHit = false,

            ExtraData = { cast = cast }
        })
    end

    fire(dir)

    if self:GetSpecialValueFor("more_waves") > 0 then
        local left  = RotatePosition(Vector(0,0,0), QAngle(0,  45, 0), dir)
        local right = RotatePosition(Vector(0,0,0), QAngle(0, -45, 0), dir)
        fire(left); fire(right)
    end

    caster:EmitSound("chara_w")
end


function chara_w:OnProjectileHit_ExtraData(target, pos, data)
    if not IsServer() or not target or target:IsNull() or not target:IsAlive() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local cast = tonumber(data and data.cast or -1)
    if self._cast_hits and self._cast_hits[cast] then
        local eid = target:entindex()
        if self._cast_hits[cast][eid] then
            return
        end
        self._cast_hits[cast][eid] = true
    end

    local duration = self:GetSpecialValueFor("duration")
    if duration and duration > 0 then
        target:AddNewModifier(caster, self, "modifier_chara_w",
            { duration = duration * (1 - target:GetStatusResistance()) })
    end
    local damage = self:GetSpecialValueFor("damage") + self:GetSpecialValueFor("damage_pct") * target:GetMaxHealth() * 0.01
    ApplyDamage({
        victim = target,
        attacker = caster,
        damage = damage,
        damage_type = self:GetAbilityDamageType(),
        ability = self,
    })
end


modifier_chara_w = class({})

function modifier_chara_w:IsHidden() return false end
function modifier_chara_w:IsDebuff() return true end
function modifier_chara_w:IsPurgable() return true end

function modifier_chara_w:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.miss_chance = ability:GetSpecialValueFor("miss_chance")
    end
end

function modifier_chara_w:OnRefresh()
    self:OnCreated()
end

function modifier_chara_w:DeclareFunctions()
    return { MODIFIER_PROPERTY_MISS_PERCENTAGE }
end

function modifier_chara_w:GetModifierMiss_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("miss_chance")
    end
    return self.miss_chance or 0
end
