flash_q_facet_1 = class({})

function flash_q_facet_1:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasModifier("modifier_overvodka_store_skin_6") then
        return "flash_q_facet_1_immortal"
    end
    return "flash_q_facet_1"
end

function flash_q_facet_1:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/flash_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/econ/items/zeus/lightning_weapon_fx/zuus_lightning_bolt_immortal_lightning.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/sven/sven_warcry_ti5/sven_warcry_cast_arc_lightning.vpcf", context)
    PrecacheResource("particle", "particles/heroes/flash/skins/blackflash/flash_q_facet_1_lightning.vpcf", context)
    PrecacheResource("particle", "particles/heroes/flash/skins/blackflash/flash_q_facet_1_impact_arcs.vpcf", context)
end

function flash_q_facet_1:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end
    if target:TriggerSpellAbsorb(self) then return end

    local damage = self:GetSpecialValueFor("damage") + self:GetSpecialValueFor("damage_speed") * caster:GetMoveSpeedModifier(caster:GetBaseMoveSpeed(), true) * 0.01
    local has_skin = caster:HasModifier("modifier_overvodka_store_skin_6")
    local target_pos = target:GetAbsOrigin()

    local name = has_skin
        and "particles/heroes/flash/skins/blackflash/flash_q_facet_1_lightning.vpcf"
        or "particles/econ/items/zeus/lightning_weapon_fx/zuus_lightning_bolt_immortal_lightning.vpcf"
    local particle = ParticleManager:CreateParticle(name, PATTACH_ABSORIGIN_FOLLOW, target)
    ParticleManager:SetParticleControl(particle, 0, target_pos)
    ParticleManager:SetParticleControl(particle, 1, target_pos)
    ParticleManager:ReleaseParticleIndex(particle)

    local name2 = has_skin
        and "particles/heroes/flash/skins/blackflash/flash_q_facet_1_impact_arcs.vpcf"
        or "particles/econ/items/sven/sven_warcry_ti5/sven_warcry_cast_arc_lightning.vpcf"
    local particle2 = ParticleManager:CreateParticle(name2, PATTACH_ABSORIGIN_FOLLOW, target)
    ParticleManager:SetParticleControl(particle2, 0, target_pos)
    ParticleManager:ReleaseParticleIndex(particle2)

    target:EmitSound("flash_q_facet1")
    if not has_skin then
        caster:EmitSound("flash_q_facet1_voice")
    else
        caster:EmitSound("flash_q_facet_1_immortal")
    end

    ApplyDamage({victim = target, attacker = caster, damage = damage, damage_type = self:GetAbilityDamageType()})
end