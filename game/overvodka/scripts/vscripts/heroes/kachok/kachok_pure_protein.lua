kachok_pure_protein = class ({})

function kachok_pure_protein:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/kachok_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/kachok/kachok_pure_protein_impact.vpcf", context)
end

function kachok_pure_protein:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end

    local strength = caster.GetStrength and caster:GetStrength() or 0
    local strengthDamage = strength * self:GetSpecialValueFor("dmg_strength") / 100
    local randomDamage = RandomFloat(self:GetSpecialValueFor("damage_min"), self:GetSpecialValueFor("damage_max"))

    local totalDamage = strengthDamage + randomDamage
    ApplyDamage({
        victim = target,
        damage = totalDamage,
        damage_type = self:GetAbilityDamageType(),
        attacker = caster,
        ability = self
    })
    if self:GetSpecialValueFor("attack") == 1 and not caster:IsNull() and caster:IsAlive() and not target:IsNull() and target:IsAlive() then
        caster:PerformAttack(target, true, true, true, true, true, false, true)
    end
    if not target:IsNull() then
        EmitSoundOn("zizi", target)
        local particle = ParticleManager:CreateParticle("particles/heroes/kachok/kachok_pure_protein_impact.vpcf", PATTACH_ABSORIGIN, target)
        ParticleManager:ReleaseParticleIndex(particle)
    end
end