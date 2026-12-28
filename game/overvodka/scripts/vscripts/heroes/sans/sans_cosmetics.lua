local Cosmetics = {}

local BLASTER_MUZZLE_FLASH = "particles/sams/gaster_blaster_shoot_endcap.vpcf"
local UNDERFELL_BLASTER_MUZZLE_FLASH = "particles/sams/gaster_blaster_shoot_endcap_arcana.vpcf"

function Cosmetics.IsError(caster)
    return caster and not caster:IsNull() and caster:HasModifier("modifier_overvodka_store_skin_15")
end

function Cosmetics.Select(caster, base, arcana, errorValue)
    if Cosmetics.IsError(caster) then return errorValue end
    if caster and not caster:IsNull() and caster:HasArcana() then return arcana end
    return base
end

function Cosmetics.Texture(caster, name)
    return Cosmetics.Select(caster, name, name .. "_arcana", name .. "_error")
end

function Cosmetics.PrecacheBlasterMuzzleFlash(context)
    PrecacheResource("particle", BLASTER_MUZZLE_FLASH, context)
    PrecacheResource("particle", UNDERFELL_BLASTER_MUZZLE_FLASH, context)
end

local function PlayMuzzleFlash(path, origin)
    local particle = ParticleManager:CreateParticle(path, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 3, origin)
    ParticleManager:ReleaseParticleIndex(particle)
end

function Cosmetics.PlayBlasterMuzzleFlash(caster, origin)
    PlayMuzzleFlash((caster and not caster:IsNull() and caster:HasArcana()) and UNDERFELL_BLASTER_MUZZLE_FLASH or BLASTER_MUZZLE_FLASH, origin)
end

function Cosmetics.PlayErrorLaser(blaster, endpoint, width, checkFog)
    local mouth = blaster:ScriptLookupAttachment("attach_mouth")
    local start = mouth > 0 and blaster:GetAttachmentOrigin(mouth) or (blaster:GetAbsOrigin() + Vector(0, 0, 75))
    local particle = ParticleManager:CreateParticle("particles/error_sans/sans_laser_error.vpcf", PATTACH_CUSTOMORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 0, start)
    ParticleManager:SetParticleControl(particle, 9, start)
    ParticleManager:SetParticleControl(particle, 1, Vector(endpoint.x, endpoint.y, start.z))
    ParticleManager:SetParticleShouldCheckFoW(particle, checkFog ~= false)
    if checkFog == false then
        ParticleManager:SetParticleAlwaysSimulate(particle)
    else
        ParticleManager:SetParticleFoWProperties(particle, 9, 1, width)
    end
    ParticleManager:ReleaseParticleIndex(particle)
    PlayMuzzleFlash(BLASTER_MUZZLE_FLASH, start)
end

function Cosmetics.PlayBoneHit(caster, target)
    if not target or target:IsNull() then return end
    if not Cosmetics.IsError(caster) then
        target:EmitSound("sans_damage")
        return
    end

    local now = GameRules:GetGameTime()
    if now >= (caster.next_error_bone_hit_sound or 0) then
        caster.next_error_bone_hit_sound = now + 0.28
        target:EmitSound("sans_bones_hit_error")
    end
end

return Cosmetics
