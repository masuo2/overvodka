lev_suiii = class({})

function lev_suiii:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/lev_sounds.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_lina.vsndevts", context)
    PrecacheResource("particle", "particles/econ/items/lina/lina_ti6/lina_ti6_laguna_blade.vpcf", context)
end

function lev_suiii:GetAOERadius()
    return self:GetSpecialValueFor( "radius" )
end

function lev_suiii:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() or not target:IsAlive() then
        return
    end

    if target:TriggerSpellAbsorb( self ) then return end
    if caster:IsNull() or target:IsNull() or not target:IsAlive() then return end

    self:PlayEffects( target )
    local damage = self:GetSpecialValueFor( "damage" )
    local maxmana = caster:GetMaxMana()
    local nowmana = caster:GetMana() + self:GetManaCost(math.max(self:GetLevel() - 1, 0))
    local pctmana = self:GetSpecialValueFor( "pctmana" )
    local dmgfinal = damage + maxmana * pctmana / 100
    if self:GetSpecialValueFor( "facet_dmg" ) > 0 then
        if nowmana >= self:GetSpecialValueFor( "facet_pct" ) * maxmana / 100 then
            dmgfinal = dmgfinal * (1 + self:GetSpecialValueFor( "facet_dmg" ) / 100)
        end
    end

    local damage_table = {
        damage = dmgfinal,
        attacker = caster,
        damage_type = caster:HasScepter() and DAMAGE_TYPE_PURE or self:GetAbilityDamageType(),
        ability = self,
    }

    if caster:HasModifier("modifier_otec_start") then
        EmitGlobalSound("Ability.LagunaBlade")
    else
        EmitSoundOn("Ability.LagunaBlade", caster)
    end
    EmitSoundOn("suii", target)

    local use_aoe = false
    if caster:GetUnitName() == "npc_dota_hero_puck" then
        local talent = caster:FindAbilityByName("special_bonus_unique_lev_8")
        if talent and not talent:IsNull() and talent:GetLevel() > 0 then
            use_aoe = true
        end
    end

    if use_aoe then
        local radius = self:GetSpecialValueFor( "radius" )
        local target_location = target:GetAbsOrigin()
        local target_teams = self:GetAbilityTargetTeam()
        local target_types = self:GetAbilityTargetType()
        local units = FindUnitsInRadius(caster:GetTeamNumber(), target_location, nil, radius, target_teams, target_types, 0, 0, false)
        for _, unit in ipairs(units) do
            if unit and not unit:IsNull() and unit:IsAlive() then
                damage_table.victim = unit
                ApplyDamage(damage_table)
            end
        end
    else
        damage_table.victim = target
        ApplyDamage(damage_table)
    end
end

function lev_suiii:PlayEffects( target )
    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end

    local particle_cast = "particles/econ/items/lina/lina_ti6/lina_ti6_laguna_blade.vpcf"
    local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_CUSTOMORIGIN, nil )
    ParticleManager:SetParticleControlEnt(
        effect_cast,
        0,
        caster,
        PATTACH_POINT_FOLLOW,
        "attach_attack1",
        Vector(0,0,0),
        true
    )
    ParticleManager:SetParticleControlEnt(
        effect_cast,
        1,
        target,
        PATTACH_POINT_FOLLOW,
        "attach_hitloc",
        Vector(0,0,0),
        true
    )
    ParticleManager:ReleaseParticleIndex( effect_cast )
end