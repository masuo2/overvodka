LinkLuaModifier("modifier_custom_critical_strike", "heroes/cheater/modifier_custom_critical_strike.lua", LUA_MODIFIER_MOTION_NONE)

custom_critical_strike = class({})

function custom_critical_strike:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/cheater_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/econ/items/shadow_fiend/sf_fire_arcana/sf_fire_arcana_trail.vpcf", context)
end

function custom_critical_strike:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor( "duration" )
    caster:AddNewModifier(caster, self, "modifier_custom_critical_strike", {duration = duration})
    EmitSoundOn("awp_draw", caster)
end