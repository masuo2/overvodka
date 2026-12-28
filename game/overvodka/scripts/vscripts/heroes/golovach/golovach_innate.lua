golovach_innate = class({})

function golovach_innate:Precache(context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_skeletonking.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/heroes/golovach_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/econ/items/wraith_king/wraith_king_arcana/wk_arc_reincarn.vpcf", context)
	PrecacheResource("particle", "particles/econ/items/wraith_king/wraith_king_arcana/wk_arc_slow_debuff.vpcf", context)
end


LinkLuaModifier( "modifier_golovach_innate", "heroes/golovach/modifier_golovach_innate", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_golovach_innate_facet_bonus", "heroes/golovach/modifier_golovach_innate", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_golovach_innate_debuff", "heroes/golovach/modifier_golovach_innate_debuff", LUA_MODIFIER_MOTION_NONE )

function golovach_innate:GetIntrinsicModifierName()
	return "modifier_golovach_innate"
end

function golovach_innate:IsRefreshable()
	return false 
end