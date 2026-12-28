macan_r = class({})
LinkLuaModifier( "modifier_macan_r_charge", "heroes/macan/macan_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_macan_r", "heroes/macan/macan_r", LUA_MODIFIER_MOTION_HORIZONTAL )

function macan_r:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/macan_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/common_sounds.vsndevts", context )
	PrecacheResource( "model", "models/bmw/bmwe90.vmdl", context )
	PrecacheResource( "particle", "particles/heroes/macan/macan_r_dash.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/macan/macan_r_impact.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_primal_beast/primal_beast_onslaught_chargeup.vpcf", context )
	PrecacheResource( "particle", "particles/common/indicators/charge_range_finder.vpcf", context )
end

function macan_r:Spawn()
	if not IsServer() then return end
end

function macan_r:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local duration = self:GetSpecialValueFor( "chargeup_time" )
	if duration <= 0 then
		duration = 0.1
	end
	caster:AddNewModifier(
		caster,
		self,
		"modifier_macan_r_charge",
		{ duration = duration }
	)
end

function macan_r:OnChargeFinish( interrupt, elapsed_override )
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local max_duration = self:GetSpecialValueFor( "chargeup_time" )
	if max_duration <= 0 then max_duration = 0.1 end
	local max_distance = self:GetSpecialValueFor( "max_distance" )
	local speed = self:GetSpecialValueFor( "charge_speed" )
	if speed <= 0 then speed = 850 end

	local charge_duration = elapsed_override or max_duration
	local mod = caster:FindModifierByName( "modifier_macan_r_charge" )
	if mod and not mod:IsNull() and not mod.charge_finish then
		charge_duration = mod:GetElapsedTime()
		mod.charge_finish = true
		if interrupt then
			mod.interrupted = true
		end
		mod:Destroy()
	end

	if interrupt or not caster:IsAlive() then return end

	charge_duration = math.min( charge_duration, max_duration )
	local distance = max_distance * charge_duration / max_duration
	local duration = distance / speed
	if duration <= 0 then return end

	caster:AddNewModifier(
		caster,
		self,
		"modifier_macan_r",
		{ duration = duration }
	)
end


modifier_macan_r = class({})

function modifier_macan_r:IsHidden() return false end
function modifier_macan_r:IsDebuff() return false end
function modifier_macan_r:IsPurgable() return false end

function modifier_macan_r:OnCreated( kv )
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	local ability = self.ability
	self.speed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "charge_speed" ) or 850
	self.turn_speed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "turn_rate" ) or 90
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "knockback_radius" ) or 250
	self.distance = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "knockback_distance" ) or 300
	self.stun = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "stun_duration" ) or 0.8
	local damage = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "knockback_damage" ) or 0

	self.tree_radius = 160
	self.height = 50
	self.duration = 0.3

	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	self.abilityDamageType = ability:GetAbilityDamageType()
	self.abilityTargetTeam = ability:GetAbilityTargetTeam()
	self.abilityTargetType = ability:GetAbilityTargetType()
	self.abilityTargetFlags = ability:GetAbilityTargetFlags()
	self.target_angle = self.parent:GetAnglesAsVector().y
	self.current_angle = self.target_angle
	self.face_target = true
	self.tree_timer = 0
	self.fx_times = {}
	self.started = false

	if not self:ApplyHorizontalMotionController() then
		self:Destroy()
		return
	end

	self.started = true
	EmitSoundOn( "ezda", self.parent )
	if not global_sounds_muted then
		EmitSoundOn( "macan_r_gay", self.parent )
	end
	self.damageTable = {
		attacker = self.parent,
		damage = damage,
		damage_type = self.abilityDamageType,
		ability = self.ability,
	}
end

function modifier_macan_r:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.ability = ability
		self.speed = ability:GetSpecialValueFor( "charge_speed" )
		self.turn_speed = ability:GetSpecialValueFor( "turn_rate" )
		self.radius = ability:GetSpecialValueFor( "knockback_radius" )
		self.distance = ability:GetSpecialValueFor( "knockback_distance" )
		self.stun = ability:GetSpecialValueFor( "stun_duration" )
		if IsServer() and self.damageTable then
			self.damageTable.damage = ability:GetSpecialValueFor( "knockback_damage" )
			self.damageTable.ability = ability
		end
	end
end

function modifier_macan_r:OnDestroy()
	if not IsServer() then return end
	if self.parent and not self.parent:IsNull() then
		if self.started then
			StopSoundOn( "ezda", self.parent )
			StopSoundOn( "macan_r_gay", self.parent )
			EmitSoundOn( "glox", self.parent )
		end
		self.parent:RemoveHorizontalMotionController( self )
		if self.parent:IsAlive() then
			FindClearSpaceForUnit( self.parent, self.parent:GetOrigin(), false )
		end
	end
end

function modifier_macan_r:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_DISABLE_TURNING,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
		MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS,
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_MODEL_SCALE,
	}
end

function modifier_macan_r:OnOrder( params )
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() then return end
	if params.unit ~= self.parent then return end

	if params.order_type == DOTA_UNIT_ORDER_MOVE_TO_POSITION or
		params.order_type == DOTA_UNIT_ORDER_MOVE_TO_DIRECTION
	then
		if params.new_pos then
			self:SetDirection( params.new_pos )
		end
	elseif params.order_type == DOTA_UNIT_ORDER_MOVE_TO_TARGET or
		params.order_type == DOTA_UNIT_ORDER_ATTACK_TARGET
	then
		if params.target and not params.target:IsNull() then
			self:SetDirection( params.target:GetOrigin() )
		end
	end
end

function modifier_macan_r:CheckState()
	return {
		[MODIFIER_STATE_DEBUFF_IMMUNE] = true,
		[MODIFIER_STATE_MAGIC_IMMUNE] = true,
	}
end

function modifier_macan_r:GetModifierDisableTurning()
	return 1
end

function modifier_macan_r:SetDirection( location )
	if not location or not self.parent or self.parent:IsNull() then return end
	local dir = (location - self.parent:GetOrigin()) * Vector( 1, 1, 0 )
	if dir:Length2D() < 0.01 then return end
	dir = dir:Normalized()
	self.target_angle = VectorToAngles( dir ).y
	self.face_target = false
end

function modifier_macan_r:GetOverrideAnimation()
	return ACT_DOTA_RUN
end

function modifier_macan_r:GetActivityTranslationModifiers()
	return "onslaught_movement"
end

function modifier_macan_r:GetModifierModelChange()
	return "models/bmw/bmwe90.vmdl"
end

function modifier_macan_r:GetModifierModelScale()
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster:GetUnitName() == "npc_dota_hero_axe" then
		local talent = caster:FindAbilityByName( "special_bonus_unique_macan_8" )
		if talent and not talent:IsNull() and talent:GetLevel() > 0 then
			return -25
		end
	end
	return -50
end

function modifier_macan_r:TurnLogic( dt )
	if self.face_target then return end
	local angle_diff = AngleDiff( self.current_angle, self.target_angle )
	local turn_speed = self.turn_speed * dt
	local sign = -1
	if angle_diff < 0 then sign = 1 end
	if math.abs( angle_diff ) < 1.1 * turn_speed then
		self.current_angle = self.target_angle
		self.face_target = true
	else
		self.current_angle = self.current_angle + sign * turn_speed
	end
	local angles = self.parent:GetAnglesAsVector()
	self.parent:SetLocalAngles( angles.x, self.current_angle, angles.z )
end

function modifier_macan_r:HitLogic( dt )
	local parent_origin = self.parent:GetOrigin()
	self.tree_timer = (self.tree_timer or 0) - dt
	if self.tree_timer <= 0 then
		self.tree_timer = 0.1
		GridNav:DestroyTreesAroundPoint( parent_origin, self.tree_radius, false )
	end

	local ability_ref = (self.ability and not self.ability:IsNull()) and self.ability or nil
	self.damageTable.ability = ability_ref

	local units = FindUnitsInRadius(
		self.parent:GetTeamNumber(),
		parent_origin,
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		self.abilityTargetType,
		self.abilityTargetFlags,
		0,
		false
	)

	local now = GameRules:GetGameTime()
	for _, unit in pairs( units ) do
		if unit and not unit:IsNull() and unit:IsAlive() then
			local is_enemy = unit:GetTeamNumber() ~= self.parent:GetTeamNumber()
			if is_enemy then
				self.damageTable.victim = unit
				ApplyDamage( self.damageTable )
				if unit and not unit:IsNull() and unit:IsAlive() then
					unit:AddNewModifier(
						self.parent,
						ability_ref,
						"modifier_generic_stunned_lua",
						{ duration = self.stun }
					)
				end
			end
			if unit and not unit:IsNull() and unit:IsAlive() then
				if is_enemy or not (unit:IsCurrentlyHorizontalMotionControlled() or unit:IsCurrentlyVerticalMotionControlled()) then
					local direction = unit:GetOrigin() - parent_origin
					direction.z = 0
					if direction:Length2D() < 0.01 then
						direction = self.parent:GetForwardVector()
						direction.z = 0
						if direction:Length2D() < 0.01 then
							direction = Vector( 1, 0, 0 )
						end
					end
					direction = direction:Normalized()
					unit:AddNewModifier(
						self.parent,
						ability_ref,
						"modifier_generic_arc_lua",
						{
							dir_x = direction.x,
							dir_y = direction.y,
							duration = self.duration,
							distance = self.distance,
							height = self.height,
							activity = ACT_DOTA_FLAIL,
						}
					)
				end
				local entidx = unit:entindex()
				if not self.fx_times[entidx] or (now - self.fx_times[entidx]) >= 0.15 then
					self.fx_times[entidx] = now
					self:PlayEffects( unit, self.radius )
				end
			end
		end
	end
end

function modifier_macan_r:UpdateHorizontalMotion( me, dt )
	if not me or me:IsNull() or not me:IsAlive() then
		self:Destroy()
		return
	end
	self:HitLogic( dt )
	if self:IsNull() or me:IsNull() or not me:IsAlive() then return end
	self:TurnLogic( dt )
	local nextpos = me:GetOrigin() + me:GetForwardVector() * self.speed * dt
	if GetWorldMinX and GetWorldMaxX and GetWorldMinY and GetWorldMaxY then
		local margin = 128
		nextpos.x = math.max( GetWorldMinX() + margin, math.min( GetWorldMaxX() - margin, nextpos.x ) )
		nextpos.y = math.max( GetWorldMinY() + margin, math.min( GetWorldMaxY() - margin, nextpos.y ) )
	end
	nextpos = GetGroundPosition( nextpos, me )
	me:SetOrigin( nextpos )
end

function modifier_macan_r:OnHorizontalMotionInterrupted()
	self:Destroy()
end

function modifier_macan_r:GetMotionPriority() return DOTA_MOTION_CONTROLLER_PRIORITY_ULTRA end

function modifier_macan_r:GetEffectName()
	return "particles/heroes/macan/macan_r_dash.vpcf"
end

function modifier_macan_r:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_macan_r:PlayEffects( target, radius )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/heroes/macan/macan_r_impact.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( radius, radius, radius ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end


modifier_macan_r_charge = class({})

function modifier_macan_r_charge:IsHidden() return false end
function modifier_macan_r_charge:IsDebuff() return false end
function modifier_macan_r_charge:IsPurgable() return false end

function modifier_macan_r_charge:OnCreated( kv )
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	local ability = self.ability
	self.speed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "charge_speed" ) or 850
	self.turn_speed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "turn_rate" ) or 90
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	EmitSoundOn( "zavod", self.parent )
	self.origin = self.parent:GetOrigin()
	self.charge_finish = false
	self.interrupted = false
	self.target_angle = self.parent:GetAnglesAsVector().y
	self.current_angle = self.target_angle
	self.face_target = true
	self:StartIntervalThink( FrameTime() )
	if FilterManager and FilterManager.AddExecuteOrderFilter then
		self.filter = FilterManager:AddExecuteOrderFilter( self.OrderFilter, self )
	end
	self:PlayEffects1()
	self:PlayEffects2()
end

function modifier_macan_r_charge:OnRemoved()
	if not IsServer() then return end
	if self.filter and FilterManager and FilterManager.RemoveExecuteOrderFilter then
		FilterManager:RemoveExecuteOrderFilter( self.filter )
		self.filter = nil
	end
	if self.interrupted or not self.parent or self.parent:IsNull() or not self.parent:IsAlive() then
		return
	end
	if not self.charge_finish and self.ability and not self.ability:IsNull() then
		self.charge_finish = true
		self.ability:OnChargeFinish( false, self:GetElapsedTime() )
	end
end

function modifier_macan_r_charge:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_LIMIT,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

function modifier_macan_r_charge:GetOverrideAnimation()
	return ACT_DOTA_CAST_ABILITY_5
end

function modifier_macan_r_charge:OnOrder( params )
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() then return end
	if params.unit ~= self.parent then return end

	if params.order_type == DOTA_UNIT_ORDER_MOVE_TO_POSITION or
		params.order_type == DOTA_UNIT_ORDER_MOVE_TO_DIRECTION
	then
		if params.new_pos then
			self:SetDirection( params.new_pos )
		end
	elseif params.order_type == DOTA_UNIT_ORDER_MOVE_TO_TARGET or
		params.order_type == DOTA_UNIT_ORDER_ATTACK_TARGET
	then
		if params.target and not params.target:IsNull() then
			self:SetDirection( params.target:GetOrigin() )
		end
	end
end

function modifier_macan_r_charge:SetDirection( location )
	if not location or not self.parent or self.parent:IsNull() then return end
	local dir = (location - self.parent:GetOrigin()) * Vector( 1, 1, 0 )
	if dir:Length2D() < 0.01 then return end
	dir = dir:Normalized()
	self.target_angle = VectorToAngles( dir ).y
	self.face_target = false
end

function modifier_macan_r_charge:GetModifierMoveSpeed_Limit()
	return 0.1
end

function modifier_macan_r_charge:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
	}
end

function modifier_macan_r_charge:OrderFilter( data )
	if not self.parent or self.parent:IsNull() then return true end
	if data.order_type ~= DOTA_UNIT_ORDER_MOVE_TO_POSITION and
		data.order_type ~= DOTA_UNIT_ORDER_MOVE_TO_TARGET and
		data.order_type ~= DOTA_UNIT_ORDER_ATTACK_TARGET
	then
		return true
	end
	if not data.units then return true end

	local found = false
	for _, entindex in pairs( data.units ) do
		local entunit = EntIndexToHScript( entindex )
		if entunit == self.parent then
			found = true
			break
		end
	end
	if not found then return true end

	data.order_type = DOTA_UNIT_ORDER_MOVE_TO_DIRECTION
	if data.entindex_target and data.entindex_target ~= 0 then
		local target = EntIndexToHScript( data.entindex_target )
		if target and not target:IsNull() then
			local pos = target:GetOrigin()
			data.position_x = pos.x
			data.position_y = pos.y
			data.position_z = pos.z
		end
	end

	return true
end

function modifier_macan_r_charge:OnIntervalThink()
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() then
		self.interrupted = true
		self.charge_finish = true
		self:Destroy()
		return
	end
	if not self.ability or self.ability:IsNull() then
		self.interrupted = true
		self.charge_finish = true
		self:Destroy()
		return
	end
	if self.parent:IsRooted() or self.parent:IsStunned() or self.parent:IsSilenced() or
		self.parent:IsCurrentlyHorizontalMotionControlled() or self.parent:IsCurrentlyVerticalMotionControlled()
	then
		self.interrupted = true
		self.ability:OnChargeFinish( true )
		return
	end
	self:TurnLogic( FrameTime() )
	self:SetEffects()
end

function modifier_macan_r_charge:TurnLogic( dt )
	if self.face_target then return end

	local angle_diff = AngleDiff( self.current_angle, self.target_angle )
	local turn_speed = self.turn_speed * dt

	local sign = -1
	if angle_diff < 0 then sign = 1 end

	if math.abs( angle_diff ) < 1.1 * turn_speed then
		self.current_angle = self.target_angle
		self.face_target = true
	else
		self.current_angle = self.current_angle + sign * turn_speed
	end

	local angles = self.parent:GetAnglesAsVector()
	self.parent:SetLocalAngles( angles.x, self.current_angle, angles.z )
end

function modifier_macan_r_charge:PlayEffects1()
	local player = self.parent:GetPlayerOwner()
	if not player or player:IsNull() then return end

	local particle_cast = "particles/common/indicators/charge_range_finder.vpcf"
	local effect_cast = ParticleManager:CreateParticleForPlayer( particle_cast, PATTACH_ABSORIGIN_FOLLOW, self.parent, player )
	ParticleManager:SetParticleControl( effect_cast, 0, self.parent:GetOrigin() )
	self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)

	self.effect_cast = effect_cast
	self:SetEffects()
end

function modifier_macan_r_charge:SetEffects()
	if not self.effect_cast or not self.parent or self.parent:IsNull() then return end
	local target_pos = self.origin + self.parent:GetForwardVector() * self.speed * self:GetElapsedTime()
	ParticleManager:SetParticleControl( self.effect_cast, 1, target_pos )
end

function modifier_macan_r_charge:PlayEffects2()
	local particle_cast = "particles/units/heroes/hero_primal_beast/primal_beast_onslaught_chargeup.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_POINT_FOLLOW, self.parent )
	ParticleManager:SetParticleControl( effect_cast, 0, self.parent:GetOrigin() )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		self.parent,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)
end