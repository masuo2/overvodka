modifier_arsen_tg_projectile_aura = class({})

--------------------------------------------------------------------------------
-- Classifications
function modifier_arsen_tg_projectile_aura:IsHidden()
	return false
end

function modifier_arsen_tg_projectile_aura:IsDebuff()
	return false
end

function modifier_arsen_tg_projectile_aura:IsStunDebuff()
	return false
end

function modifier_arsen_tg_projectile_aura:IsPurgable()
	return false
end

--------------------------------------------------------------------------------
-- Initializations
function modifier_arsen_tg_projectile_aura:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.width = ability:GetSpecialValueFor( "width" )
	else
		self.radius = 0
		self.width = 0
	end
	self.parent = self:GetParent()
	self.ability = ability

	if not IsServer() then return end

	self.owner = kv and kv.isProvidedByAura ~= 1
	if not self.owner then return end

	local caster = self:GetCaster()
	if not ability or ability:IsNull() or not caster or caster:IsNull() or not self.parent or self.parent:IsNull() then
		self:Destroy()
		return
	end

	self.caster = caster
	self.caster_team = caster:GetTeamNumber()
	self.origin = self.parent:GetOrigin()
	_G._arsen_tg_state = _G._arsen_tg_state or { projectiles = {}, filter_lock = false }
	_G._arsen_tg_state.projectiles = _G._arsen_tg_state.projectiles or {}

	-- create filter using library
	self.filter = FilterManager:AddTrackingProjectileFilter( self.ProjectileFilter, self )

	self:StartIntervalThink( 0.03 )
end

function modifier_arsen_tg_projectile_aura:OnRefresh( kv )
end

function modifier_arsen_tg_projectile_aura:OnRemoved()
end

function modifier_arsen_tg_projectile_aura:OnDestroy()
	if not IsServer() then return end

	if not self.owner then return end
	if self.filter then
		FilterManager:RemoveTrackingProjectileFilter( self.filter )
		self.filter = nil
	end
end

--------------------------------------------------------------------------------
-- Filter Effects
function modifier_arsen_tg_projectile_aura:ProjectileFilter( data )
	if self:IsNull() then
		if self.filter then
			FilterManager:RemoveTrackingProjectileFilter( self.filter )
			self.filter = nil
		end
		return true
	end

	-- only block things that aren't from this ability
	local state = _G._arsen_tg_state
	if state and state.filter_lock then return true end

	-- only block attacks
	if not data or not data.is_attack then return true end

	if not self.caster or self.caster:IsNull() or not self.ability or self.ability:IsNull() then
		return true
	end

	-- get data
	local attacker = EntIndexToHScript( data.entindex_source_const )
	local target = EntIndexToHScript( data.entindex_target_const )
	if not attacker or attacker:IsNull() or not target or target:IsNull() then
		return true
	end

	-- only block enemies
	if attacker:GetTeamNumber() == self.caster_team then return true end

	-- only block projectiles that either one of them is inside
	local mod1 = attacker:FindModifierByNameAndCaster( "modifier_arsen_tg_projectile_aura", self.caster )
	local mod2 = target:FindModifierByNameAndCaster( "modifier_arsen_tg_projectile_aura", self.caster )
	if (not mod1) and (not mod2) then return true end

	-- create projectile
	local info = {
		Target = target,
		Source = attacker,
		Ability = self.ability,

		EffectName = attacker.GetRangedProjectileName and attacker:GetRangedProjectileName() or "",
		iMoveSpeed = data.move_speed,
		bDodgeable = true,

		vSourceLoc = attacker:GetAbsOrigin(),
		bIsAttack = true,
	}

	_G._arsen_tg_state = _G._arsen_tg_state or { projectiles = {}, filter_lock = false }
	_G._arsen_tg_state.filter_lock = true
	local ok, id = pcall( ProjectileManager.CreateTrackingProjectile, ProjectileManager, info )
	_G._arsen_tg_state.filter_lock = false

	if not ok or not id or id == -1 then
		return true
	end

	_G._arsen_tg_state.projectiles[id] = {
		entindex_source_const = data.entindex_source_const,
		attacker_team = attacker:GetTeamNumber(),
		created_time = GameRules:GetGameTime(),
		destroyed = false,
	}

	return false
end

--------------------------------------------------------------------------------
-- Interval Effects
function modifier_arsen_tg_projectile_aura:OnIntervalThink()
	if not IsServer() then return end
	local projectiles = _G._arsen_tg_state and _G._arsen_tg_state.projectiles
	if not projectiles or not next( projectiles ) then return end

	if not self.parent or self.parent:IsNull() then
		self:StartIntervalThink( -1 )
		return
	end

	local origin = self.origin or self.parent:GetOrigin()
	local now = GameRules:GetGameTime()
	local to_remove = {}

	for id, proj in pairs( projectiles ) do
		local age = now - (proj.created_time or 0)
		if proj.destroyed or age > 15 then
			to_remove[#to_remove + 1] = id
		else
			local pos = ProjectileManager:GetTrackingProjectileLocation( id )
			if not pos or (age > 0.1 and pos.x == 0 and pos.y == 0 and pos.z == 0) then
				to_remove[#to_remove + 1] = id
			elseif proj.attacker_team ~= self.caster_team then
				local distance = (pos - origin):Length2D()
				if math.abs( distance - self.radius ) < self.width then
					proj.destroyed = true
					to_remove[#to_remove + 1] = id
					ProjectileManager:DestroyTrackingProjectile( id )
					self:PlayEffects( pos )
				end
			end
		end
	end

	for i = 1, #to_remove do
		projectiles[to_remove[i]] = nil
	end
end

--------------------------------------------------------------------------------
-- Aura Effects
function modifier_arsen_tg_projectile_aura:IsAura()
	return self.owner == true
end

function modifier_arsen_tg_projectile_aura:GetModifierAura()
	return "modifier_arsen_tg_projectile_aura"
end

function modifier_arsen_tg_projectile_aura:GetAuraRadius()
	return self.radius or 0
end

function modifier_arsen_tg_projectile_aura:GetAuraDuration()
	return 0.3
end

function modifier_arsen_tg_projectile_aura:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_BOTH
end

function modifier_arsen_tg_projectile_aura:GetAuraSearchType()
	return DOTA_UNIT_TARGET_ALL
end

function modifier_arsen_tg_projectile_aura:GetAuraSearchFlags()
	return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_INVULNERABLE
end

function modifier_arsen_tg_projectile_aura:GetAuraEntityReject( hEntity )
	if not IsServer() then return false end
	if not hEntity or hEntity:IsNull() then return true end
	return false
end

--------------------------------------------------------------------------------
-- Graphics & Animations
function modifier_arsen_tg_projectile_aura:PlayEffects( loc )
	-- Get Resources
	local particle_cast = "particles/units/heroes/hero_mars/mars_arena_of_blood_impact.vpcf"
	local sound_cast = "Hero_Mars.Block_Projectile"

	-- Create Particle
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, loc )
	ParticleManager:ReleaseParticleIndex( effect_cast )

	-- Create Sound
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		EmitSoundOnLocationWithCaster( loc, sound_cast, caster )
	end
end
