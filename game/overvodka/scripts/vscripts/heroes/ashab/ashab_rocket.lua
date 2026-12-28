Ashab_rocket = class({})

function Ashab_rocket:Precache(context)
    PrecacheResource("particle", "particles/heroes/ashab/ashab_rocket_projectile.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/ashab_sounds.vsndevts", context)
end

function Ashab_rocket:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetAbsOrigin(),
        nil,
        self:GetSpecialValueFor("radius"),
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NO_INVIS + DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
        0,
        false
    )
    if not global_sounds_muted then
        EmitSoundOn("rocket", caster)
    end
    local info = {Source = caster, Ability = self, EffectName = "particles/heroes/ashab/ashab_rocket_projectile.vpcf", iMoveSpeed = 600, bDodgeable = true, bProvidesVision = false}
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            info.Target = enemy
            ProjectileManager:CreateTrackingProjectile(info)
        end
    end
end

function Ashab_rocket:OnProjectileHit(target, location)
    if not IsServer() then return end
    if not target or target:IsNull() or not target:IsAlive() then return true end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return true end
    local damage = self:GetSpecialValueFor("damage")
    local stun_duration = self:GetSpecialValueFor("stun_duration")
    local gold = self:GetSpecialValueFor("gold")
    local is_illusion = target:IsIllusion()
    EmitSoundOn("rocket_hit", target)
    target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {duration = stun_duration})
    local damageTable = {victim = target, attacker = caster, damage = damage, damage_type = self:GetAbilityDamageType(), ability = self}
    ApplyDamage(damageTable)
    if not is_illusion and gold > 0 and not caster:IsNull() and caster.ModifyGold then
        caster:ModifyGold(gold, false, 0)
        SendOverheadEventMessage(nil, OVERHEAD_ALERT_GOLD, caster, gold, nil)
    end
    return true
end