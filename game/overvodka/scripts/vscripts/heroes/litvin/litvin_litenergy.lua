LinkLuaModifier( "modifier_litvin_litenergy", "heroes/litvin/modifier_litvin_litenergy", LUA_MODIFIER_MOTION_NONE )

litvin_litenergy = class({})

function litvin_litenergy:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/litvin_sounds.vsndevts", context )
end

function litvin_litenergy:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	EmitSoundOn( "litenergy", caster )
	caster:AddNewModifier( caster, self, "modifier_litvin_litenergy", { duration = self:GetSpecialValueFor( "duration" ) } )
end
