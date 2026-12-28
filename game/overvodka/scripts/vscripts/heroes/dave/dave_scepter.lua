dave_scepter = class({})

function dave_scepter:Spawn()
    if not IsServer() then return end
    if self:IsTrained() then return end
    self:SetLevel(1)
end

function dave_scepter:OnProjectileHit(target, location)
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if not IsValid(target, caster) then return true end
    if not target:IsAlive() or target:IsInvulnerable() then return true end

    local max_hp = target:GetMaxHealth()
    local damage = max_hp * self:GetSpecialValueFor("damage") / 100

    ApplyDamage({ victim = target, attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_PURE, damage_flags = DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS, ability = self })

    return true
end

function dave_scepter:OnManaDepleted(attacker)
    if not IsServer() then return end
    local parent = self:GetCaster()
    if parent:IsIllusion() then return end
    if parent:PassivesDisabled() then return end
    if not self:IsTrained() or not self:IsCooldownReady() then return end
    if not IsValid(attacker) or not attacker:IsAlive() then return end
    if attacker:GetTeamNumber() == parent:GetTeamNumber() then return end
    if not attacker:IsHero() then return end
    if attacker:IsIllusion() then return end

    self:UseResources(false, false, false, true)
    EmitSoundOn("dave_scepter", parent)

    ProjectileManager:CreateTrackingProjectile({
        Target = attacker,
        Source = parent,
        Ability = self,
        EffectName = "particles/heroes/dave/dave_scepter_projectile.vpcf",
        iMoveSpeed = 600,
        vSourceLoc = parent:GetAbsOrigin(),
        bDodgeable = true,
        bProvidesVision = false,
    })
end
