LinkLuaModifier("modifier_stray_r", "heroes/stray/stray_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stray_r_shard", "heroes/stray/stray_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stray_r_shard_cooldown", "heroes/stray/stray_r", LUA_MODIFIER_MOTION_NONE)

stray_r = class({})

function stray_r:Precache(context)
    PrecacheResource("model", "models/stray/tiger_h1.vmdl", context)
    PrecacheResource("particle", "particles/units/heroes/hero_techies/techies_base_attack.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_spirit_breaker/spirit_breaker_greater_bash.vpcf", context)
    PrecacheResource("particle", "particles/dire_fx/bad_ancient002_destroy_smoke_upper.vpcf", context)
end

function stray_r:GetCooldown(level)
    return self.BaseClass.GetCooldown(self, level)
end

function stray_r:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function stray_r:OnSpellStart()
    if not IsServer() then return end
    if not global_sounds_muted then
        self:GetCaster():EmitSound("stray_r")
    end
    StopGlobalSound("stray_scepter")
    local duration = self:GetSpecialValueFor('duration')
    self:GetCaster():AddNewModifier(self:GetCaster(), self, "modifier_stray_r", {duration = duration})
    if self:GetCaster():HasShard() then
        self:GetCaster():AddNewModifier(self:GetCaster(), self, "modifier_stray_r_shard", {duration = duration})
    end
end

modifier_stray_r = class({}) 

function modifier_stray_r:IsPurgable() return false end
function modifier_stray_r:OnCreated()
    local ability = self:GetAbility()
    self.free = (ability and not ability:IsNull() and ability:GetSpecialValueFor("free") == 1) or false
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local particle = ParticleManager:CreateParticle("particles/dire_fx/bad_ancient002_destroy_smoke_upper.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(particle)
    EmitSoundOn("stray_r_tank", parent)
    self.orig_attack_cap = parent:GetAttackCapability()
    self.orig_scale = parent:GetModelScale()
    parent:SetAttackCapability(DOTA_UNIT_CAP_RANGED_ATTACK)
    if parent:GetUnitName() == "npc_dota_hero_rubick" then
        parent:SetModelScale(1.8)
    end
end

function modifier_stray_r:OnRefresh()
    local ability = self:GetAbility()
    self.free = (ability and not ability:IsNull() and ability:GetSpecialValueFor("free") == 1) or false
end

function modifier_stray_r:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    StopSoundOn("stray_r_tank", parent)
    if self.orig_attack_cap then
        parent:SetAttackCapability(self.orig_attack_cap)
    elseif parent:GetUnitName() ~= "npc_dota_hero_rubick" then
        parent:SetAttackCapability(DOTA_UNIT_CAP_MELEE_ATTACK)
    end
    if parent:GetUnitName() == "npc_dota_hero_rubick" and self.orig_scale then
        parent:SetModelScale(self.orig_scale)
    end
    if self.free and parent:IsAlive() then
        FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
    end
end

function modifier_stray_r:DeclareFunctions()
    local decFuncs = 
    {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
        MODIFIER_PROPERTY_FIXED_ATTACK_RATE,
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_MODEL_CHANGE,
        MODIFIER_PROPERTY_PROJECTILE_NAME,
        MODIFIER_PROPERTY_PROJECTILE_SPEED,
        MODIFIER_PROPERTY_TRANSLATE_ATTACK_SOUND
    }
    return decFuncs
end

function modifier_stray_r:CheckState()
    return 
    {
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = self.free
    }
end

function modifier_stray_r:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor('mv')
end

function modifier_stray_r:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor('armor')
end

function modifier_stray_r:GetModifierMagicalResistanceBonus()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor('magic_resist')
end

function modifier_stray_r:GetModifierPreAttack_BonusDamage()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor('dmg')
end

function modifier_stray_r:GetModifierFixedAttackRate()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor('bat')
end

function modifier_stray_r:GetModifierAttackRangeBonus()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor('range')
end

function modifier_stray_r:GetModifierModelChange()
    return "models/stray/tiger_h1.vmdl"
end

function modifier_stray_r:GetModifierProjectileName()
    return "particles/units/heroes/hero_techies/techies_base_attack.vpcf"
end

function modifier_stray_r:GetAttackSound()
    return "stray_r_shoot"
end

function modifier_stray_r:GetModifierProjectileSpeed()
    return 1400
end

modifier_stray_r_shard = class({})
function modifier_stray_r_shard:IsPurgable() return false end
function modifier_stray_r_shard:IsHidden() return true end
function modifier_stray_r_shard:OnCreated(params)
    if not IsServer() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    self.radius = ability:GetSpecialValueFor("radius")
    self.damage = ability:GetSpecialValueFor("taran_damage")
    self:StartIntervalThink(0.15)
end

function modifier_stray_r_shard:OnRefresh(params)
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("radius")
        self.damage = ability:GetSpecialValueFor("taran_damage")
    end
end

function modifier_stray_r_shard:OnDestroy()
    if not IsServer() then return end
end

function modifier_stray_r_shard:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() or not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    local parent_origin = parent:GetAbsOrigin()
    if GridNav:IsNearbyTree(parent_origin, self.radius, true) then
        GridNav:DestroyTreesAroundPoint(parent_origin, self.radius, true)
    end
    local units = FindUnitsInRadius(caster:GetTeamNumber(), parent_origin, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
    local damage_table = {
        attacker = caster,
        damage = self.damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        damage_flags = DOTA_DAMAGE_FLAG_NONE,
        ability = ability,
    }
    local knockback_kv = {
        center_x = parent_origin.x,
        center_y = parent_origin.y,
        center_z = parent_origin.z,
        duration = 0.2,
        knockback_duration = 0.2,
        knockback_distance = 300,
        knockback_height = 50
    }
    local cooldown_kv = {duration = 0.5}
    for _, unit in pairs(units) do
        if unit and not unit:IsNull() and unit:IsAlive() and not unit:IsDebuffImmune() and not unit:IsMagicImmune() and not unit:HasModifier("modifier_stray_r_shard_cooldown") then
            local particle = ParticleManager:CreateParticle( "particles/units/heroes/hero_spirit_breaker/spirit_breaker_greater_bash.vpcf", PATTACH_POINT_FOLLOW, unit )
            ParticleManager:SetParticleControlEnt( particle, 0, unit, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
            ParticleManager:ReleaseParticleIndex( particle )
            damage_table.victim = unit
            ApplyDamage(damage_table)
            if unit and not unit:IsNull() and unit:IsAlive() then
                unit:AddNewModifier(caster, ability, "modifier_knockback", knockback_kv)
                unit:AddNewModifier(caster, ability, "modifier_stray_r_shard_cooldown", cooldown_kv)
            end
        end
    end
end

modifier_stray_r_shard_cooldown = class({})
function modifier_stray_r_shard_cooldown:IsPurgable() return false end
function modifier_stray_r_shard_cooldown:IsHidden() return true end