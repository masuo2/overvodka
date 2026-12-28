LinkLuaModifier("modifier_flash_q_facet_2", "heroes/flash/flash_q_facet_2", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_flash_q_facet_2_cooldown", "heroes/flash/flash_q_facet_2", LUA_MODIFIER_MOTION_NONE)

flash_q_facet_2 = class({})

function flash_q_facet_2:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasModifier("modifier_overvodka_store_skin_6") then
        return "flash_q_facet_2_immortal"
    end
    return "flash_q_facet_2"
end

function flash_q_facet_2:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/flash_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/econ/items/weaver/weaver_immortal_ti6/weaver_immortal_ti6_shukuchi_portal.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/weaver/weaver_immortal_ti6/weaver_immortal_ti6_shukuchi_damage.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/weaver/weaver_immortal_ti6/weaver_immortal_ti6_shukuchi.vpcf", context)
end

function flash_q_facet_2:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local mod = caster:FindModifierByName("modifier_flash_q_facet_2")
    if mod and not mod:IsNull() then mod:Destroy() end
    caster:AddNewModifier(caster, self, "modifier_flash_q_facet_2", {duration = self:GetSpecialValueFor("duration")})
    local particle = ParticleManager:CreateParticle("particles/econ/items/weaver/weaver_immortal_ti6/weaver_immortal_ti6_shukuchi_portal.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:SetParticleControl(particle, 0, caster:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(particle)
    caster:EmitSound("flash_q_facet2")
end

modifier_flash_q_facet_2 = class({})

function modifier_flash_q_facet_2:IsHidden() return false end
function modifier_flash_q_facet_2:IsPurgable() return true end

function modifier_flash_q_facet_2:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.damage = ability:GetSpecialValueFor("damage")
        self.bonus_speed = ability:GetSpecialValueFor("bonus_speed")
        self.radius = ability:GetSpecialValueFor("radius")
        self.interval = ability:GetSpecialValueFor("interval")
        self.damage_speed = ability:GetSpecialValueFor("damage_speed")
        if IsServer() then
            self.damage_type = ability:GetAbilityDamageType()
        end
    else
        self.damage = 0
        self.bonus_speed = 0
        self.radius = 200
        self.interval = 0.8
        self.damage_speed = 0
        self.damage_type = DAMAGE_TYPE_MAGICAL
    end
    if IsServer() then
        self:StartIntervalThink(0.1)
    end
end

function modifier_flash_q_facet_2:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.damage = ability:GetSpecialValueFor("damage")
        self.bonus_speed = ability:GetSpecialValueFor("bonus_speed")
        self.radius = ability:GetSpecialValueFor("radius")
        self.interval = ability:GetSpecialValueFor("interval")
        self.damage_speed = ability:GetSpecialValueFor("damage_speed")
        if IsServer() then
            self.damage_type = ability:GetAbilityDamageType()
        end
    end
end

function modifier_flash_q_facet_2:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
end

function modifier_flash_q_facet_2:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local parent = self:GetParent()
    if not caster or caster:IsNull() or not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local ability = self:GetAbility()
    local radius = self.radius or 200
    local interval = self.interval or 0.8
    local base_damage = self.damage or 0
    local damage_speed = self.damage_speed or 0
    local damage_type = self.damage_type or DAMAGE_TYPE_MAGICAL
    if ability and not ability:IsNull() then
        radius = ability:GetSpecialValueFor("radius")
        interval = ability:GetSpecialValueFor("interval")
        base_damage = ability:GetSpecialValueFor("damage")
        damage_speed = ability:GetSpecialValueFor("damage_speed")
        damage_type = ability:GetAbilityDamageType()
    end
    local caster_origin = parent:GetAbsOrigin()
    local damage = base_damage + (damage_speed * caster:GetMoveSpeedModifier(caster:GetBaseMoveSpeed(), true) * 0.01)
    local enemies = FindUnitsInRadius(caster:GetTeamNumber(), caster_origin, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)
    local damage_table = {
        attacker = caster,
        damage = damage,
        damage_type = damage_type,
    }
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:HasModifier("modifier_flash_q_facet_2_cooldown") then
            enemy:AddNewModifier(caster, valid_ability, "modifier_flash_q_facet_2_cooldown", {duration = interval})
            local particle = ParticleManager:CreateParticle("particles/econ/items/weaver/weaver_immortal_ti6/weaver_immortal_ti6_shukuchi_damage.vpcf", PATTACH_ABSORIGIN_FOLLOW, enemy)
            ParticleManager:SetParticleControl(particle, 0, enemy:GetAbsOrigin())
            ParticleManager:SetParticleControl(particle, 1, caster_origin)
            ParticleManager:ReleaseParticleIndex(particle)
            damage_table.victim = enemy
            ApplyDamage(damage_table)
        end
    end
end

function modifier_flash_q_facet_2:DeclareFunctions()
    return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE}
end

function modifier_flash_q_facet_2:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("bonus_speed")
    end
    return self.bonus_speed or 0
end

function modifier_flash_q_facet_2:CheckState()
    return {[MODIFIER_STATE_NO_UNIT_COLLISION] = true}
end

function modifier_flash_q_facet_2:GetEffectName()
    return "particles/econ/items/weaver/weaver_immortal_ti6/weaver_immortal_ti6_shukuchi.vpcf"
end

function modifier_flash_q_facet_2:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_flash_q_facet_2_cooldown = class({})
function modifier_flash_q_facet_2_cooldown:IsHidden() return true end
function modifier_flash_q_facet_2_cooldown:IsPurgable() return false end