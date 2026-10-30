local VladmirAura = {}

function VladmirAura.ReadValues(modifier)
    local ability = modifier:GetAbility()
    if not ability or ability:IsNull() then return end

    modifier.aura_armor = ability:GetSpecialValueFor("aura_armor")
    modifier.aura_mana_regen = ability:GetSpecialValueFor("aura_mana_regen")
    modifier.aura_damage_pct = ability:GetSpecialValueFor("aura_damage_pct")
    modifier.aura_lifesteal_heroes = ability:GetSpecialValueFor("aura_lifesteal_heroes")
    modifier.aura_lifesteal_creeps = ability:GetSpecialValueFor("aura_lifesteal_creeps")
end

function VladmirAura.DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
        MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE,
        MODIFIER_EVENT_ON_TAKEDAMAGE,
    }
end

function VladmirAura.GetArmor(modifier, suppressed)
    if suppressed then return 0 end
    return modifier.aura_armor or 0
end

function VladmirAura.GetManaRegen(modifier, suppressed)
    if suppressed then return 0 end
    return modifier.aura_mana_regen or 0
end

function VladmirAura.GetDamage(modifier, suppressed)
    if suppressed then return 0 end
    return modifier.aura_damage_pct or 0
end

function VladmirAura.OnTakeDamage(modifier, params, suppressed)
    if not IsServer() or suppressed then return end

    local parent = modifier:GetParent()
    local victim = params.unit
    if params.attacker ~= parent or not victim or victim:IsNull() then return end
    if parent == victim or victim:GetTeamNumber() == parent:GetTeamNumber() then return end
    if params.damage_category ~= DOTA_DAMAGE_CATEGORY_ATTACK then return end
    if params.damage_type ~= DAMAGE_TYPE_PHYSICAL or params.inflictor ~= nil then return end
    if victim:IsBuilding() or victim:IsWard() or victim:IsCourier() or victim:IsOther() then return end

    local flags = params.damage_flags or 0
    if bit.band(flags, DOTA_DAMAGE_FLAG_REFLECTION) == DOTA_DAMAGE_FLAG_REFLECTION then return end

    local lifesteal = modifier.aura_lifesteal_heroes or 0
    if victim:IsCreep() and not victim:IsCreepHero() then
        lifesteal = modifier.aura_lifesteal_creeps or lifesteal
    end

    local heal = (params.damage or 0) * lifesteal * 0.01
    if heal <= 0 then return end

    local ability = modifier:GetAbility()
    parent:HealWithParams(heal, ability, true, true, parent, false)

    local particle = ParticleManager:CreateParticle(
        "particles/generic_gameplay/generic_lifesteal.vpcf",
        PATTACH_ABSORIGIN_FOLLOW,
        parent
    )
    ParticleManager:ReleaseParticleIndex(particle)
end

return VladmirAura
