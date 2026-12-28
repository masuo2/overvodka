stariy_bred = class({})
LinkLuaModifier( "modifier_bred", "heroes/stariy/modifier_bred", LUA_MODIFIER_MOTION_NONE )

function stariy_bred:Precache(context)
	PrecacheResource( "soundfile", "soundevents/heroes/stariy_sounds.vsndevts", context )
	PrecacheResource( "particle", "particles/events/muerta_ofrenda/muerta_death_reckoning_flames_green.vpcf", context )
	PrecacheResource( "particle", "particles/items2_fx/vindicators_axe_armor.vpcf", context )
end

function stariy_bred:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	EmitSoundOn( "stariy_bred", caster )
	caster:AddNewModifier( caster, self, "modifier_bred", { duration = self:GetSpecialValueFor( "duration" ) } )
end