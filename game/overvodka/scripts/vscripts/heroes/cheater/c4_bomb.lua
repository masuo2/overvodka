LinkLuaModifier("modifier_c4_bomb", "heroes/cheater/modifier_c4_bomb", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_c4_defuse_channel", "heroes/cheater/modifier_c4_defuse_channel", LUA_MODIFIER_MOTION_NONE)

c4_bomb = class({})

function c4_bomb:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/cheater_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/common/aoe/doom/doom_ring.vpcf", context)
    PrecacheResource( "particle", "particles/heroes/cheater/c4_bomb_explosion.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/cheater/c4_bomb_radius.vpcf", context )
    PrecacheResource( "particle", "particles/units/heroes/hero_alchemist/alchemist_unstable_concoction_timer.vpcf", context )
    PrecacheResource( "model", "models/cheater/c4_1.vmdl", context )
end

function c4_bomb:OnAbilityPhaseStart()
	if IsServer() then
		EmitGlobalSound("c4_activate")
	end
	return true
end

function c4_bomb:OnAbilityPhaseInterrupted()
end

function c4_bomb:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local target_point = self:GetCursorPosition()
    local bomb = CreateUnitByName("npc_dota_c4_bomb", target_point, true, caster, caster, caster:GetTeamNumber())
    if not bomb or bomb:IsNull() then return end
    bomb:AddNewModifier(caster, self, "modifier_c4_bomb", { duration = 42 })
end
