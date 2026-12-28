modifier_arsen_tg_thinker = class({})

--------------------------------------------------------------------------------
-- Classifications
function modifier_arsen_tg_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------
-- Initializations
function modifier_arsen_tg_thinker:OnCreated( kv )
	if not IsServer() then return end

	local ability = self:GetAbility()
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not ability or ability:IsNull() or not caster or caster:IsNull() or not parent or parent:IsNull() then
		self:Destroy()
		return
	end

	-- references
	self.delay = ability:GetSpecialValueFor( "formation_time" )
	self.duration = ability:GetSpecialValueFor( "duration" )
	self.radius = ability:GetSpecialValueFor( "radius" )
	self.fade_min = ability:GetSpecialValueFor( "warrior_fade_min_dist" )
	self.fade_max = ability:GetSpecialValueFor( "warrior_fade_max_dist" )
	self.gold = ability:GetSpecialValueFor( "golt" )

	if self.duration <= 0 then self.duration = 0.1 end
	self.fade_range = self.fade_max - self.fade_min
	if self.fade_range <= 0 then self.fade_range = 1 end

	self.caster = caster
	self.caster_team = caster:GetTeamNumber()
	self.parent = parent
	self.origin = parent:GetOrigin()
	self.soldiers = {}
	self.modeled_soldiers = {}
	self.destroyed = false

	-- Start interval
	self.phase_delay = true
	self:StartIntervalThink( math.max( self.delay, FrameTime() ) )

	-- play effects
	self:PlayEffects()
end

function modifier_arsen_tg_thinker:OnRefresh( kv )
	
end

function modifier_arsen_tg_thinker:OnRemoved()
	if not IsServer() then return end
	-- stop effects
end

function modifier_arsen_tg_thinker:OnDestroy()
	if not IsServer() then return end
	self.destroyed = true

	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		-- destroy child modifiers explicitly so FilterManager cleanup runs before thinker removal
		local modifiers = parent:FindAllModifiers()
		for _, mod in pairs( modifiers ) do
			if mod and not mod:IsNull() and mod ~= self then
				mod:Destroy()
			end
		end
	end

	if self.soldiers then
		for _, unit in ipairs( self.soldiers ) do
			if unit and not unit:IsNull() then
				local blocker = unit:FindModifierByName( "modifier_arsen_tg_blocker" )
				if blocker and not blocker:IsNull() then
					blocker:Destroy()
				else
					unit:AddNoDraw()
					Timers:CreateTimer( FrameTime(), function()
						if unit and not unit:IsNull() then
							UTIL_Remove( unit )
						end
					end )
				end
			end
		end
		self.soldiers = nil
		self.modeled_soldiers = nil
	end

	if parent and not parent:IsNull() then
		parent:AddNoDraw()
		Timers:CreateTimer( FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end )
	end
end

--------------------------------------------------------------------------------
-- Interval Effects
function modifier_arsen_tg_thinker:OnIntervalThink()
	if not IsServer() then return end

	if self.phase_delay then
		self.phase_delay = false

		local ability = self:GetAbility()
		if not self.parent or self.parent:IsNull() or not self.caster or self.caster:IsNull() or not ability or ability:IsNull() then
			self:Destroy()
			return
		end

		-- create vision
		AddFOWViewer( self.caster_team, self.origin, self.radius, self.duration, false )
		
		-- create wall aura
		self.parent:AddNewModifier(
			self.caster,
			ability,
			"modifier_arsen_tg_wall_aura",
			{}
		)

		-- create spear aura
		self.parent:AddNewModifier(
			self.caster,
			ability,
			"modifier_arsen_tg_spear_aura",
			{}
		)

		-- create projectile aura
		self.parent:AddNewModifier(
			self.caster,
			ability,
			"modifier_arsen_tg_projectile_aura",
			{}
		)

		-- set end time before spawning async blockers so callbacks align cleanly
		self.end_time = GameRules:GetGameTime() + self.duration

		-- create phantom blockers
		self:SummonBlockers( ability )

		-- update alpha periodically until duration expires
		self.phase_duration = true
		self:StartIntervalThink( math.min( 0.1, self.duration ) )
		return
	end

	if self.phase_duration then
		local remaining = (self.end_time or 0) - GameRules:GetGameTime()
		if remaining <= 0.01 then
			self:Destroy()
			return
		end
		self:UpdateSoldierAlpha()
		if remaining < 0.1 then
			self:StartIntervalThink( remaining )
		end
		return
	end
end

function modifier_arsen_tg_thinker:UpdateSoldierAlpha()
	if not self.modeled_soldiers or #self.modeled_soldiers == 0 then return end
	if not self.caster or self.caster:IsNull() then return end

	local enemies = FindUnitsInRadius(
		self.caster_team,
		self.origin,
		nil,
		self.radius + self.fade_max,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_INVULNERABLE + DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_ANY_ORDER,
		false
	)

	local award_gold = (self.gold or 0) > 0
	for _, soldier in ipairs( self.modeled_soldiers ) do
		if soldier and not soldier:IsNull() then
			local min_dist = self.fade_max + 1
			for _, enemy in ipairs( enemies ) do
				if enemy and not enemy:IsNull() then
					local dist = soldier:GetRangeToUnit( enemy )
					if dist < min_dist then
						min_dist = dist
					end
					if award_gold and dist <= self.fade_max and enemy:IsHero() and not enemy:IsIllusion() then
						self.caster:ModifyGold( self.gold, false, 0 )
					end
				end
			end

			local alpha = 0
			if min_dist <= self.fade_max then
				local clamped = math.max( min_dist, self.fade_min ) - self.fade_min
				alpha = math.floor( 255 * (1 - clamped / self.fade_range) + 0.5 )
			end

			if soldier._last_alpha ~= alpha then
				soldier._last_alpha = alpha
				soldier:SetRenderAlpha( alpha )
			end
		end
	end
end

function modifier_arsen_tg_thinker:SummonBlockers( ability )
	-- init data
	local caster = self.caster
	local teamnumber = self.caster_team
	local origin = self.origin
	local vector = origin + Vector( self.radius, 0, 0 )
	local zero = Vector( 0, 0, 0 )
	local one = Vector( 1, 0, 0 )
	local count = 28
	local has_skin = caster:HasModifier( "modifier_overvodka_store_skin_9" ) and 1 or 0
	local angle_diff = 360 / count

	for i = 0, count - 1 do
		local location = RotatePosition( origin, QAngle( 0, angle_diff * i, 0 ), vector )
		local facing = RotatePosition( zero, QAngle( 0, 200 + angle_diff * i, 0 ), one )
		local is_model = (i % 2 == 0) and 1 or 0

		-- callback after creation
		local callback = function( unit )
			if not unit or unit:IsNull() then return end

			if self.destroyed or self:IsNull() or not caster or caster:IsNull() then
				unit:AddNoDraw()
				Timers:CreateTimer( FrameTime(), function()
					if unit and not unit:IsNull() then
						UTIL_Remove( unit )
					end
				end )
				return
			end

			local remaining = math.max( 0.05, (self.end_time or GameRules:GetGameTime()) - GameRules:GetGameTime() )
			local mod_ability = (ability and not ability:IsNull()) and ability or nil

			unit:SetForwardVector( facing )
			unit:SetNeverMoveToClearSpace( true )

			-- add modifier
			unit:AddNewModifier(
				caster,
				mod_ability,
				"modifier_arsen_tg_blocker",
				{
					duration = remaining,
					model = is_model,
					has_skin = has_skin,
				}
			)

			if self.soldiers then
				table.insert( self.soldiers, unit )
			end
			if is_model == 1 and self.modeled_soldiers then
				unit._last_alpha = 0
				table.insert( self.modeled_soldiers, unit )
			end
		end

		-- create unit async (to avoid high think time)
		CreateUnitByNameAsync(
			"npc_dota_arsen_tg_soldier",
			location,
			false,
			caster,
			nil,
			teamnumber,
			callback
		)
	end
end

function modifier_arsen_tg_thinker:PlayEffects()
	if not self.parent or self.parent:IsNull() then return end
	local particle_cast = "particles/heroes/arsen/arsen_tg_arena.vpcf"
	local sound_cast = "tgk"
	local radius = self.radius + 50
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, self.parent )
	ParticleManager:SetParticleControl( effect_cast, 0, self.origin )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( radius, 0, 0 ) )
	ParticleManager:SetParticleControl( effect_cast, 2, self.origin )
	ParticleManager:SetParticleControl( effect_cast, 3, self.origin )
	self:AddParticle(
		effect_cast,
		false, -- bDestroyImmediately
		false, -- bStatusEffect
		-1, -- iPriority
		false, -- bHeroEffect
		false -- bOverheadEffect
	)
	EmitSoundOn( sound_cast, self.parent )
end