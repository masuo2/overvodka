modifier_arsen_tg_spear_aura = class({})

--------------------------------------------------------------------------------
-- Classifications
function modifier_arsen_tg_spear_aura:IsHidden()
	return true
end

function modifier_arsen_tg_spear_aura:IsDebuff()
	return true
end

function modifier_arsen_tg_spear_aura:IsPurgable()
	return true
end

--------------------------------------------------------------------------------
-- Initializations
function modifier_arsen_tg_spear_aura:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.width = ability:GetSpecialValueFor( "spear_distance_from_wall" )
		self.duration = ability:GetSpecialValueFor( "spear_attack_interval" )
		self.damage = ability:GetSpecialValueFor( "spear_damage" )
		self.immunity = ability:GetSpecialValueFor( "immunity" )
	else
		self.radius = 0
		self.width = 0
		self.duration = 0.6
		self.damage = 0
		self.immunity = 0
	end
	self.knockback_duration = 0.2

	self.parent = self:GetParent()
	self.spear_radius = self.radius - self.width

	if not IsServer() then return end
	self.damage_type = (ability and not ability:IsNull()) and ability:GetAbilityDamageType() or DAMAGE_TYPE_MAGICAL
	if not self.parent or self.parent:IsNull() then return end

	self.owner = kv and kv.isProvidedByAura ~= 1
	self.aura_origin = self.parent:GetOrigin()

	if not self.owner then
		if not kv or not kv.aura_origin_x or not kv.aura_origin_y then return end
		local caster = self:GetCaster()
		if not caster or caster:IsNull() then return end

		self.aura_origin = Vector( kv.aura_origin_x, kv.aura_origin_y, 0 )
		local direction = self.aura_origin - self.parent:GetOrigin()
		direction.z = 0
		if direction:Length2D() > 0.001 then
			direction = direction:Normalized()
		else
			direction = Vector( 1, 0, 0 )
		end

		-- damage
		local damageTable = {
			victim = self.parent,
			attacker = caster,
			damage = self.damage,
			damage_type = self.damage_type,
			ability = (ability and not ability:IsNull()) and ability or nil,
		}
		ApplyDamage( damageTable )

		if self.parent and not self.parent:IsNull() then
			local arena_walls = Entities:FindAllByClassnameWithin( "npc_dota_phantomassassin_gravestone", self.parent:GetAbsOrigin(), 160 )
			for _, arena_wall in pairs( arena_walls ) do
				if arena_wall and not arena_wall:IsNull() and arena_wall:HasModifier( "modifier_arsen_tg_blocker" ) and arena_wall.model then
					arena_wall:FadeGesture( ACT_DOTA_ATTACK )
					arena_wall:StartGesture( ACT_DOTA_ATTACK )
					break
				end
			end

			-- play effects
			self:PlayEffects( direction )

			-- knockback only if still alive and not debuff immune (unless talent) or having spear buff
			if not self.parent:IsAlive() then return end
			if self.parent:IsDebuffImmune() and (self.immunity or 0) == 0 then return end
			if self.parent:HasModifier( "modifier_mars_spear_of_mars_lua" ) then return end
			if self.parent:HasModifier( "modifier_mars_spear_of_mars_lua_debuff" ) then return end
			if caster and not caster:IsNull() then
				local knockback_ability = (ability and not ability:IsNull()) and ability or nil
				self.parent:AddNewModifier(
					caster,
					knockback_ability,
					"modifier_generic_knockback_lua",
					{
						duration = self.knockback_duration,
						distance = self.width,
						height = 30,
						direction_x = direction.x,
						direction_y = direction.y,
					}
				)
			end
		end
	end
end

function modifier_arsen_tg_spear_aura:OnRefresh( kv )
	
end

function modifier_arsen_tg_spear_aura:OnRemoved()
end

function modifier_arsen_tg_spear_aura:OnDestroy()
end

--------------------------------------------------------------------------------
-- Aura Effects
function modifier_arsen_tg_spear_aura:IsAura()
	return self.owner == true
end

function modifier_arsen_tg_spear_aura:GetModifierAura()
	return "modifier_arsen_tg_spear_aura"
end

function modifier_arsen_tg_spear_aura:GetAuraRadius()
	return self.radius or 0
end

function modifier_arsen_tg_spear_aura:GetAuraDuration()
	return self.duration or 0.6
end

function modifier_arsen_tg_spear_aura:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_arsen_tg_spear_aura:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_arsen_tg_spear_aura:GetAuraSearchFlags()
	return 0
end
function modifier_arsen_tg_spear_aura:GetAuraEntityReject( unit )
	if not IsServer() then return false end
	if not unit or unit:IsNull() then return true end
	if not self.aura_origin or not self.spear_radius then return true end

	-- check flying
	if unit:HasFlyMovementCapability() then return true end

	-- check vertical motion controlled
	if unit:IsCurrentlyVerticalMotionControlled() then return true end

	-- check if already own this aura
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return true end
	if unit:FindModifierByNameAndCaster( "modifier_arsen_tg_spear_aura", caster ) then
		return true
	end

	-- check distance
	local distance = (unit:GetOrigin() - self.aura_origin):Length2D()
	if (distance - self.spear_radius) < 0 then
		return true
	end

	return false
end

--------------------------------------------------------------------------------
-- Graphics & Animations
function modifier_arsen_tg_spear_aura:PlayEffects( direction )
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	-- Get Resources
	local particle_cast = "particles/units/heroes/hero_mars/mars_arena_of_blood_spear.vpcf"
	local sound_cast = "Hero_Mars.Phalanx.Attack"
	local sound_target = "Hero_Mars.Phalanx.Target"

	-- Create Particle
	local origin = parent:GetOrigin()
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, parent )
	ParticleManager:SetParticleControl( effect_cast, 0, origin )
	ParticleManager:SetParticleControlForward( effect_cast, 0, direction )
	ParticleManager:ReleaseParticleIndex( effect_cast )

	-- Create Sound
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		EmitSoundOnLocationWithCaster( origin, sound_cast, caster )
	end
	EmitSoundOn( sound_target, parent )
end