LinkLuaModifier("modifier_custom_passive_disarm", "heroes/cheater/modifier_custom_passive_disarm.lua", LUA_MODIFIER_MOTION_NONE)

custom_passive_disarm = class({})

function custom_passive_disarm:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/cheater_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/econ/items/disruptor/disruptor_2022_immortal/disruptor_2022_immortal_static_storm_lightning_start.vpcf", context)
end

function custom_passive_disarm:GetIntrinsicModifierName()
    return "modifier_custom_passive_disarm"
end