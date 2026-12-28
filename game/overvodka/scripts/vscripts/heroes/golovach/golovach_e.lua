golovach_e = class({})
LinkLuaModifier( "modifier_golovach_e", "heroes/golovach/modifier_golovach_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_golovach_run", "heroes/golovach/modifier_golovach_run", LUA_MODIFIER_MOTION_NONE )

function golovach_e:Precache( context )
	PrecacheResource( "particle", "particles/units/heroes/hero_invoker/invoker_cold_snap.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_invoker/invoker_cold_snap_status.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/golovach/golovach_e_screen_overlay.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_spirit_breaker/spirit_breaker_greater_bash.vpcf", context )
	PrecacheResource( "particle", "particles/econ/items/antimage/antimage_weapon_basher_ti5_gold/am_basher_c_gold.vpcf", context )
	PrecacheResource("soundfile", "soundevents/heroes/golovach_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/status_fx/status_effect_marci_sidekick.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_marci/marci_sidekick_self_buff.vpcf", context)
end

function golovach_e:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	if target:TriggerSpellAbsorb(self) then return end
	local duration = self:GetSpecialValueFor("duration")
	EmitSoundOn( "golovach_e_start", caster )
	caster:AddNewModifier(caster, self, "modifier_golovach_run", {target = target:entindex(), duration = duration})
	caster:AddNewModifier(caster, self, "modifier_generic_lifesteal_lua", {duration = duration})
	target:AddNewModifier(caster, self, "modifier_golovach_e", { duration = duration })
	self:PlayEffects( target )
end

function golovach_e:PlayEffects( target )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_invoker/invoker_cold_snap.vpcf"
	local direction = target:GetOrigin() - caster:GetOrigin()
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_POINT_FOLLOW, target )
	ParticleManager:SetParticleControlEnt(effect_cast, 0, target, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true)
	ParticleManager:SetParticleControl( effect_cast, 1, caster:GetOrigin() + direction )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end