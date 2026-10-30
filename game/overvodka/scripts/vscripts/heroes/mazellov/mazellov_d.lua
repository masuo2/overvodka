require('heroes/mazellov/mazellov_w')

mazellov_d=class({})



function mazellov_d:Spawn()
    if IsServer() then self:SetActivated(false) end
end

function mazellov_d:IsStealable() return false end

function mazellov_d:OnSpellStart()
    if not IsServer() then return end
    local caster=self:GetCaster()
    local orb=Mazellov_GetActiveOrb(caster)
    if IsValid(orb) then
        orb:OnIntervalThink()
        if IsValid(orb) and not orb.finished then
            local p = ParticleManager:CreateParticle("particles/heroes/mazellov/mazellov_w_teleport.vpcf", PATTACH_WORLDORIGIN, nil)
            ParticleManager:SetParticleControl(p, 0, caster:GetAbsOrigin() + Vector(0, 0, 150))
            ParticleManager:ReleaseParticleIndex(p)
            local p = ParticleManager:CreateParticle("particles/heroes/mazellov/mazellov_w_teleport.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
            ParticleManager:ReleaseParticleIndex(p)
            FindClearSpaceForUnit(caster,orb:GetParent():GetAbsOrigin(),true)
            ProjectileManager:ProjectileDodge(caster)
            orb:Destroy()
        end
    end
    Mazellov_DisableReturnAbility(caster)
end
