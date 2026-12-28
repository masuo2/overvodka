LinkLuaModifier("modifier_bratishkin_w_fear", "heroes/bratishkin/bratishkin_w", LUA_MODIFIER_MOTION_NONE)

bratishkin_w = class({})

function bratishkin_w:Precache(context)
    PrecacheResource( "particle", "particles/heroes/bratishkin/bratishkin_w_projectile.vpcf", context )
    PrecacheResource( "particle", "particles/econ/items/omniknight/omni_crimson_witness_2021/omniknight_crimson_witness_2021_degen_aura_debuff.vpcf", context )
    PrecacheResource( "particle", "particles/status_fx/status_effect_dark_willow_wisp_fear.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/heroes/bratishkin_sounds.vsndevts", context )
end

function bratishkin_w:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_POINT + DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING
end

function bratishkin_w:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function bratishkin_w:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function bratishkin_w:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function bratishkin_w:GetVectorTargetRange()
	return self:GetSpecialValueFor("distance")
end

function bratishkin_w:OnVectorCastStart(vStartLocation, vDirection)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local caster_origin = caster:GetAbsOrigin()
    vStartLocation = vStartLocation or self:GetCursorPosition() or caster_origin
    local direction = vDirection or self:GetVectorDirection()

    if (vStartLocation - caster_origin):Length2D() < 1 then
        vStartLocation = caster_origin + caster:GetForwardVector() * 50
        direction = caster:GetForwardVector()
    end

    if not direction or Vector(direction.x, direction.y, 0):Length2D() < 0.001 then
        local fallback = vStartLocation - caster_origin
        fallback.z = 0
        if fallback:Length2D() < 0.001 then
            direction = caster:GetForwardVector()
        else
            direction = fallback:Normalized()
        end
    else
        direction = Vector(direction.x, direction.y, 0):Normalized()
    end

    local distance = self:GetVectorTargetRange()
    local index = DoUniqueString("bratishkin_w")
    self[index] = {}

    local projectile =
    {
        Ability             = self,
        EffectName          = "particles/heroes/bratishkin/bratishkin_w_projectile.vpcf",
        vSpawnOrigin        = vStartLocation,
        fDistance           = distance,
        fStartRadius        = 175,
        fEndRadius          = 225,
        Source              = caster,
        bHasFrontalCone     = false,
        bReplaceExisting    = false,
        iUnitTargetTeam     = DOTA_UNIT_TARGET_TEAM_ENEMY,
        iUnitTargetType     = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        fExpireTime         = GameRules:GetGameTime() + math.max(2.0, (distance / 800) + 1.0),
        bDeleteOnHit        = false,
        vVelocity           = direction * 800,
        bProvidesVision     = false,
        ExtraData           = {index = index, dir_x = direction.x, dir_y = direction.y}
    }
    ProjectileManager:CreateLinearProjectile(projectile)

    caster:EmitSound("bratishkin_w")
    self.sound_index = self.sound_index or 0
    if self.sound_index == 0 then
        caster:EmitSound("bratishkin_w_1")
        self.sound_index = 1
    else
        caster:EmitSound("bratishkin_w_2")
        self.sound_index = 0
    end
end

function bratishkin_w:OnProjectileHit_ExtraData(target, location, ExtraData)
    if not IsServer() then return end
    if not ExtraData or not ExtraData.index then return false end

    if not target then
        self[ExtraData.index] = nil
        return false
    end

    local hit_list = self[ExtraData.index]
    if not hit_list then return false end
    if target:IsNull() or not target:IsAlive() then return false end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return false end

    for _, stored_target in ipairs(hit_list) do
        if target == stored_target then
            return false
        end
    end
    table.insert(hit_list, target)

    local distance_knock = self:GetSpecialValueFor("distance_knock")
    local damage = self:GetSpecialValueFor("damage")
    local fear_duration = self:GetSpecialValueFor("duration")

    local direction = target:GetAbsOrigin() - location
    direction.z = 0
    if direction:Length2D() < 0.001 then
        direction = Vector(ExtraData.dir_x or 0, ExtraData.dir_y or 0, 0)
        if direction:Length2D() < 0.001 then
            direction = caster:GetForwardVector()
        end
    end
    direction = direction:Normalized()

    local knockback = target:AddNewModifier(
        caster,
        self,
        "modifier_generic_knockback_lua",
        {
            duration = 0.75,
            distance = distance_knock,
            height = 0,
            direction_x = direction.x,
            direction_y = direction.y
        }
    )

    ApplyDamage({
        victim = target,
        attacker = caster,
        damage = damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self
    })

    if knockback and not knockback:IsNull() and target and not target:IsNull() and target:IsAlive() then
        local ability = self
        local callback = function()
            if target and not target:IsNull() and target:IsAlive() and caster and not caster:IsNull() then
                local src_ability = (ability and not ability:IsNull()) and ability or nil
                target:AddNewModifier(caster, src_ability, "modifier_bratishkin_w_fear", {
                    duration = fear_duration * (1 - target:GetStatusResistance()),
                    dir_x = direction.x,
                    dir_y = direction.y,
                })
            end
        end
        knockback:SetEndCallback(callback)
    end

    return false
end

modifier_bratishkin_w_fear = class({})

function modifier_bratishkin_w_fear:IsHidden() return false end
function modifier_bratishkin_w_fear:IsDebuff() return true end
function modifier_bratishkin_w_fear:IsPurgable() return true end
function modifier_bratishkin_w_fear:RemoveOnDeath() return true end

function modifier_bratishkin_w_fear:OnCreated(kv)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end

    self.duration = (kv and kv.duration) or 1.5
    local dir = Vector((kv and kv.dir_x) or 0, (kv and kv.dir_y) or 0, 0)
    if dir:Length2D() < 0.001 then
        dir = parent:GetForwardVector()
    end
    self.dir = dir:Normalized()
    parent:MoveToPosition(parent:GetAbsOrigin() + self.dir * 2000)
end

function modifier_bratishkin_w_fear:OnRefresh(kv)
    self:OnCreated(kv)
end

function modifier_bratishkin_w_fear:OnDestroy()
    if not IsServer() then return end
end

function modifier_bratishkin_w_fear:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PROVIDES_FOW_POSITION,
	}
end

function modifier_bratishkin_w_fear:GetModifierProvidesFOWVision()
	return 1
end

function modifier_bratishkin_w_fear:CheckState()
    return {
        [MODIFIER_STATE_SILENCED] = true,
        [MODIFIER_STATE_DISARMED] = true,
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_FEARED] = true,
    }
end

function modifier_bratishkin_w_fear:GetStatusEffectName()
	return "particles/status_fx/status_effect_dark_willow_wisp_fear.vpcf"
end

function modifier_bratishkin_w_fear:GetEffectName()
    return "particles/econ/items/omniknight/omni_crimson_witness_2021/omniknight_crimson_witness_2021_degen_aura_debuff.vpcf"
end

function modifier_bratishkin_w_fear:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end