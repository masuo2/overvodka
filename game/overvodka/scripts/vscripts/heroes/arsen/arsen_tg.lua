arsen_tg = class({})

LinkLuaModifier( "modifier_arsen_tg", "heroes/arsen/modifier_arsen_tg", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_tg_blocker", "heroes/arsen/modifier_arsen_tg_blocker", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_tg_thinker", "heroes/arsen/modifier_arsen_tg_thinker", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_tg_wall_aura", "heroes/arsen/modifier_arsen_tg_wall_aura", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_tg_spear_aura", "heroes/arsen/modifier_arsen_tg_spear_aura", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_tg_projectile_aura", "heroes/arsen/modifier_arsen_tg_projectile_aura", LUA_MODIFIER_MOTION_NONE )

function arsen_tg:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function arsen_tg:Precache( context )
	PrecacheResource("soundfile", "soundevents/heroes/arsen_sounds.vsndevts", context)
	PrecacheResource( "particle", "particles/heroes/arsen/arsen_tg_arena.vpcf", context )
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_mars.vsndevts", context)
	PrecacheResource("particle", "particles/units/heroes/hero_mars/mars_arena_of_blood.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_mars/mars_arena_of_blood_spear.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_mars/mars_arena_of_blood_impact.vpcf", context)
	PrecacheResource("model", "models/arsen/arsen_arena.vmdl", context)
	PrecacheResource("model", "models/arsen/arsen_skin/arsen_skin_arena.vmdl", context)
	PrecacheUnitByNameSync("npc_dota_arsen_tg_soldier", context)
end

function arsen_tg:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	if not point then return end

	GridNav:DestroyTreesAroundPoint( point, self:GetSpecialValueFor("radius"), false )
	CreateModifierThinker(
		caster,
		self,
		"modifier_arsen_tg_thinker",
		{  },
		point,
		caster:GetTeamNumber(),
		false
	)
end

_G._arsen_tg_state = _G._arsen_tg_state or { projectiles = {}, filter_lock = false }
function arsen_tg:OnProjectileHitHandle( target, location, id )
	if not IsServer() then return end
	local state = _G._arsen_tg_state
	local data = state and state.projectiles and state.projectiles[id]
	if state and state.projectiles then
		state.projectiles[id] = nil
	end

	if not data or data.destroyed then return end
	if not target or target:IsNull() or not target:IsAlive() or target:IsInvulnerable() or target:IsOutOfGame() then
		return
	end

	local attacker = EntIndexToHScript( data.entindex_source_const )
	if not attacker or attacker:IsNull() then return end

	attacker:PerformAttack( target, true, true, true, true, false, false, true )
end