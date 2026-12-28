LinkLuaModifier("modifier_kachok_big_tasty_transformation", "heroes/kachok/modifier_kachok_big_tasty_transformation", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_kachok_big_tasty_buff", "heroes/kachok/modifier_kachok_big_tasty_buff", LUA_MODIFIER_MOTION_NONE)

kachok_big_tasty = class({})

function kachok_big_tasty:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/kachok_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/units/heroes/hero_lycan/lycan_shapeshift_buff.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_lycan/lycan_shapeshift_revert.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_lycan/lycan_shapeshift_cast.vpcf", context)
end

function kachok_big_tasty:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_lycan/lycan_shapeshift_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:ReleaseParticleIndex(particle)
    caster:StartGesture(ACT_DOTA_CAST_ABILITY_2)
    EmitSoundOn("vkusno", caster)

    caster:AddNewModifier(caster, self, "modifier_kachok_big_tasty_transformation", { duration = self:GetSpecialValueFor("transformation_time") })

    if not caster:HasShard() then return end

    local casterMaxHealth = caster:GetMaxHealth()
    local healing = casterMaxHealth * self:GetSpecialValueFor("shard_healing_percent") / 100
    caster:HealWithParams( healing, self, false, true, caster, false )
end