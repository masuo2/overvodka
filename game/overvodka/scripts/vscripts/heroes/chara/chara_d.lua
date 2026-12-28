LinkLuaModifier("modifier_chara_d_exhaust", "heroes/chara/chara_d", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_chara_d_double",  "heroes/chara/chara_d", LUA_MODIFIER_MOTION_NONE)

chara_d = class({})

function chara_d:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/heroes/chara_sounds.vsndevts", ctx)
    PrecacheResource("particle", "particles/heroes/chara/chara_d_knife_projectile.vpcf", ctx)
    PrecacheResource("particle", "particles/heroes/chara/chara_d_knife_projectile_red.vpcf", ctx)
    PrecacheResource("particle", "particles/heroes/chara/chara_d_break_debuff.vpcf", ctx)
end

function chara_d:FireKnives(caster)
    if not IsServer() then return end
    if not caster or caster:IsNull() then return end

    local origin       = caster:GetAbsOrigin()
    local count        = self:GetSpecialValueFor("knife_count")
    if not count or count <= 0 then return end
    local distance     = self:GetSpecialValueFor("knife_distance")
    local width        = self:GetSpecialValueFor("knife_width")
    local speed        = self:GetSpecialValueFor("knife_speed")
    local shardChance  = self:GetSpecialValueFor("shard_chance")

    for i = 0, count - 1 do
        local angle = (2*math.pi) * i / count
        local dir   = Vector(math.cos(angle), math.sin(angle), 0):Normalized()

        local is_red = 0
        if caster:HasShard() and RollPercentage(shardChance) then
            is_red = 1
        end

        local info = {
            Source = caster,
            Ability = self,
            vSpawnOrigin = origin,

            iUnitTargetTeam  = DOTA_UNIT_TARGET_TEAM_ENEMY,
            iUnitTargetType  = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
            iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,

            EffectName  = (is_red == 1) and "particles/heroes/chara/chara_d_knife_projectile_red.vpcf" or "particles/heroes/chara/chara_d_knife_projectile.vpcf",
            fDistance   = distance,
            fStartRadius= width,
            fEndRadius  = width,
            vVelocity   = dir * speed,

            bProvidesVision = false,
            bDeleteOnHit    = true,
            iVisionRadius   = 0,
            iVisionTeamNumber = caster:GetTeamNumber(),

            ExtraData = { red = is_red }
        }
        ProjectileManager:CreateLinearProjectile(info)
    end
end

function chara_d:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    self:FireKnives(caster)
    EmitSoundOn("chara_d", caster)

    if self:GetSpecialValueFor("double") > 0 then
        local delay = math.max(0.1, self:GetSpecialValueFor("double_delay"))
        caster:AddNewModifier(caster, self, "modifier_chara_d_double", { duration = delay })
    end
end

function chara_d:OnProjectileHit_ExtraData(hTarget, vLocation, data)
    if not IsServer() then return true end
    if not hTarget or hTarget:IsNull() or not hTarget:IsAlive() then return true end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return true end

    local pct    = self:GetSpecialValueFor("damage")
    local base   = (hTarget:GetHealth() * pct) / 100 + self:GetSpecialValueFor("damage_base")
    local is_red = (data and tonumber(data.red) == 1)
    local mult   = self:GetSpecialValueFor("shard_bonus_damage") / 100 + 1

    local damage = is_red and (base * mult) or base

    ApplyDamage({
        victim      = hTarget,
        attacker    = caster,
        damage      = damage,
        damage_type = DAMAGE_TYPE_PHYSICAL,
        ability     = self,
    })

    if not hTarget:IsNull() and hTarget:IsAlive() and not caster:IsNull() and not self:IsNull() then
        local dur = self:GetSpecialValueFor("exhaust_duration")
        if dur and dur > 0 then
            hTarget:AddNewModifier(caster, self, "modifier_chara_d_exhaust", {
                duration = dur * (1 - hTarget:GetStatusResistance())
            })
        end
    end

    return true
end


modifier_chara_d_exhaust = class({})

function modifier_chara_d_exhaust:IsPurgable() return false end
function modifier_chara_d_exhaust:IsDebuff() return true end

function modifier_chara_d_exhaust:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local p = ParticleManager:CreateParticle("particles/heroes/chara/chara_d_break_debuff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    self:AddParticle(p, false, false, -1, false, false)
end

function modifier_chara_d_exhaust:CheckState()
	return {
		[MODIFIER_STATE_PASSIVES_DISABLED] = true,
	}
end


modifier_chara_d_double = class({})

function modifier_chara_d_double:IsHidden() return true end
function modifier_chara_d_double:IsPurgable() return false end
function modifier_chara_d_double:RemoveOnDeath() return true end

function modifier_chara_d_double:OnDestroy()
    if not IsServer() then return end
    local ability = self:GetAbility()
    local caster  = self:GetParent()
    if not ability or ability:IsNull() then return end
    if not caster or caster:IsNull() or not caster:IsAlive() then return end
    ability:FireKnives(caster)
    EmitSoundOn("chara_d", caster)
end