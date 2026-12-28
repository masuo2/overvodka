LinkLuaModifier( "modifier_golovach_q", "heroes/golovach/golovach_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_golovach_q_buff", "heroes/golovach/golovach_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_golovach_hidden", "heroes/golovach/golovach_q", LUA_MODIFIER_MOTION_HORIZONTAL )
LinkLuaModifier( "modifier_golovach_slow", "heroes/golovach/golovach_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_golovach_q_crit_next", "heroes/golovach/golovach_q", LUA_MODIFIER_MOTION_NONE )

golovach_q = class({})

function golovach_q:Precache(ctx)
	PrecacheResource( "particle", "particles/units/heroes/hero_bristleback/bristleback_back_dmg.vpcf", ctx )
	PrecacheResource( "particle", "particles/units/heroes/hero_bristleback/bristleback_side_dmg.vpcf", ctx )
	PrecacheResource( "particle", "particles/heroes/golovach/golovach_q_punch.vpcf", ctx )
	PrecacheResource( "particle", "particles/units/heroes/hero_earth_spirit/espirit_bouldersmash_target.vpcf", ctx )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_bristleback.vsndevts", ctx )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_earth_spirit.vsndevts", ctx )
	PrecacheResource( "soundfile", "soundevents/heroes/golovach_sounds.vsndevts", ctx )
end

function golovach_q:GetIntrinsicModifierName()
	return "modifier_golovach_q"
end

modifier_golovach_q = class({})

function modifier_golovach_q:IsHidden() return true end
function modifier_golovach_q:IsDebuff() return false end
function modifier_golovach_q:IsPurgable() return false end

function modifier_golovach_q:OnCreated()
	self:UpdateValues()
end

function modifier_golovach_q:OnRefresh()
	self:UpdateValues()
end

function modifier_golovach_q:UpdateValues()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end
	self.chance = ability:GetSpecialValueFor( "percent" )
	self.cast_range = ability:GetSpecialValueFor( "cast_range" )
	self.kick_distance = ability:GetSpecialValueFor( "unit_distance" )
	self.damage = ability:GetSpecialValueFor( "damage" )
	self.slow_duration = ability:GetSpecialValueFor( "slow_duration" )
	self.angle_back = ability:GetSpecialValueFor( "back_angle" )
end

function modifier_golovach_q:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_ATTACK_LANDED,
	}
end

function modifier_golovach_q:OnAttackLanded( params )
	if not IsServer() then return end
	if not params then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	local attacker = params.attacker
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if not attacker or attacker:IsNull() then return end
	if parent:PassivesDisabled() then return end
	if not ability:IsCooldownReady() then return end
	if attacker:IsBuilding() or attacker:IsOther() then return end
	if attacker == parent or attacker:GetTeamNumber() == parent:GetTeamNumber() then return end
	if params.target ~= parent then return end
	if parent:IsIllusion() or not parent:IsAlive() then return end
	if not attacker:IsAlive() then return end

	local vec = attacker:GetAbsOrigin() - parent:GetAbsOrigin()
	vec.z = 0
	local dist = vec:Length2D()
	if dist <= 0.001 or dist > (self.cast_range or 0) then return end

	local facing_direction = parent:GetAnglesAsVector().y
	local attacker_vector = vec:Normalized()
	local attacker_direction = VectorToAngles( attacker_vector ).y
	local angle_diff = math.abs( AngleDiff( facing_direction, attacker_direction ) )
	if angle_diff > (180 - (self.angle_back or 70)) then
		self:ThresholdLogic( params.damage, attacker )
		self:PlayEffects( true, attacker_vector )
	end
end

function modifier_golovach_q:ThresholdLogic( damage, target )
	local caster = self:GetCaster()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if not target or target:IsNull() or not target:IsAlive() then return end
	if not damage or damage <= 0 then return end

	local random_chance = RandomInt(1, 100)
	if random_chance <= (self.chance or 0) then
		ability:UseResources( false, false, false, true )
		EmitSoundOn( "golovach_q", caster )
		caster:AddNewModifier( caster, ability, "modifier_golovach_q_crit_next", { duration = 0.1, mult = self.damage } )
		caster:PerformAttack( target, true, true, true, true, false, false, true )
		if target and not target:IsNull() and target:IsAlive() and parent and not parent:IsNull() then
			local delta = target:GetAbsOrigin() - parent:GetAbsOrigin()
			self:Kick( target, delta.x, delta.y )
		end
		if parent and not parent:IsNull() and parent:IsAlive() and caster and not caster:IsNull() and ability and not ability:IsNull() then
			parent:AddNewModifier( caster, ability, "modifier_golovach_q_buff", { duration = self.slow_duration } )
		end
	end
end

function modifier_golovach_q:Kick( target, x, y )
	local caster = self:GetCaster()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not target or target:IsNull() or not target:IsAlive() then return end
	if not caster or caster:IsNull() or not parent or parent:IsNull() or not ability or ability:IsNull() then return end

	local dir = Vector(x or 0, y or 0, 0)
	if dir:Length2D() <= 0.001 then
		dir = -parent:GetForwardVector()
		dir.z = 0
	end
	if dir:Length2D() <= 0.001 then
		dir = Vector(1, 0, 0)
	else
		dir = dir:Normalized()
	end

	local speed = ability:GetSpecialValueFor("speed")
	if not speed or speed <= 0 then speed = 900 end
	local distance = self.kick_distance or 0
	local kick_duration = math.max(0.1, distance / speed)

	self:PlayEffects1( target )
	target:AddNewModifier( caster, ability, "modifier_golovach_hidden", {
		x = dir.x,
		y = dir.y,
		r = distance,
		duration = kick_duration + 0.25,
	} )
	target:AddNewModifier( caster, ability, "modifier_golovach_slow", { duration = self.slow_duration } )
	self:PlayEffects2( target, dir, kick_duration )
end

function modifier_golovach_q:PlayEffects( bBack, direction )
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local effect_cast = nil
	if bBack then
		effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_bristleback/bristleback_back_dmg.vpcf", PATTACH_ABSORIGIN, parent )
		ParticleManager:SetParticleControlEnt( effect_cast, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true )
		EmitSoundOn( "Hero_Bristleback.Bristleback", parent )
	else
		effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_bristleback/bristleback_side_dmg.vpcf", PATTACH_ABSORIGIN, parent )
		ParticleManager:SetParticleControlEnt( effect_cast, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true )
		ParticleManager:SetParticleControlForward( effect_cast, 3, -direction )
	end
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_golovach_q:PlayEffects1( target )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local effect_cast = ParticleManager:CreateParticle( "particles/heroes/golovach/golovach_q_punch.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( effect_cast, 0, caster:GetAbsOrigin())
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( "golovach_punch", caster )
end

function modifier_golovach_q:PlayEffects2( target, direction, duration )
	if not target or target:IsNull() then return end
	local effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_earth_spirit/espirit_bouldersmash_target.vpcf", PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControlForward( effect_cast, 1, direction )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( duration, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( "Hero_EarthSpirit.BoulderSmash.Target", target )
end


modifier_golovach_hidden = class({})

function modifier_golovach_hidden:IsHidden() return true end
function modifier_golovach_hidden:IsDebuff() return true end
function modifier_golovach_hidden:IsStunDebuff() return false end
function modifier_golovach_hidden:IsPurgable() return false end

function modifier_golovach_hidden:InitMotion( kv )
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:IsAlive() then
		self:Destroy()
		return false
	end
	self.distance = tonumber(kv and kv.r) or 0
	local dir = Vector(tonumber(kv and kv.x) or 0, tonumber(kv and kv.y) or 0, 0)
	if dir:Length2D() <= 0.001 then
		dir = parent:GetForwardVector()
		dir.z = 0
	end
	if dir:Length2D() <= 0.001 then
		dir = Vector(1, 0, 0)
	else
		dir = dir:Normalized()
	end
	self.direction = dir
	local ability = self:GetAbility()
	self.speed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "speed" ) or 900
	if not self.speed or self.speed <= 0 then self.speed = 900 end
	self.traveled = 0
	if self.distance <= 0 then
		self:Destroy()
		return false
	end
	return true
end

function modifier_golovach_hidden:OnCreated( kv )
	if not IsServer() then return end
	if not self:InitMotion( kv ) then return end
	if self:ApplyHorizontalMotionController() == false then
		self:Destroy()
	end
end

function modifier_golovach_hidden:OnRefresh( kv )
	if not IsServer() then return end
	self:InitMotion( kv )
end

function modifier_golovach_hidden:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	parent:RemoveHorizontalMotionController( self )
	if parent:IsAlive() and not parent:IsOutOfGame() then
		FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
	end
end

function modifier_golovach_hidden:UpdateHorizontalMotion( me, dt )
	if not IsServer() then return end
	if not me or me:IsNull() or not me:IsAlive() then
		self:Destroy()
		return
	end
	local remaining = (self.distance or 0) - (self.traveled or 0)
	if remaining <= 0 then
		self:Destroy()
		return
	end
	local step = (self.speed or 900) * dt
	if step > remaining then
		step = remaining
	end
	local next_pos = GetGroundPosition(me:GetAbsOrigin() + self.direction * step, me)
	me:SetAbsOrigin( next_pos )
	self.traveled = (self.traveled or 0) + step
	if self.traveled >= self.distance then
		self:Destroy()
	end
end

function modifier_golovach_hidden:OnHorizontalMotionInterrupted()
	if IsServer() then
		self:Destroy()
	end
end

function modifier_golovach_hidden:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

function modifier_golovach_hidden:GetOverrideAnimation()
	return ACT_DOTA_FLAIL
end


modifier_golovach_q_buff = class({})

function modifier_golovach_q_buff:OnCreated()
	local ability = self:GetAbility()
	self.reduction = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "damage_reduction_pct" ) or 0
end

function modifier_golovach_q_buff:OnRefresh()
	self:OnCreated()
end

function modifier_golovach_q_buff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
	}
end

function modifier_golovach_q_buff:GetModifierIncomingDamage_Percentage()
	return -(self.reduction or 0)
end


modifier_golovach_slow = class({})

function modifier_golovach_slow:IsHidden() return false end
function modifier_golovach_slow:IsDebuff() return true end
function modifier_golovach_slow:IsPurgable() return true end

function modifier_golovach_slow:OnCreated()
	local ability = self:GetAbility()
	self.slow = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "slow" ) or 0
end

function modifier_golovach_slow:OnRefresh()
	self:OnCreated()
end

function modifier_golovach_slow:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_golovach_slow:GetModifierMoveSpeedBonus_Percentage()
	return -(self.slow or 0)
end


modifier_golovach_q_crit_next = class({})

function modifier_golovach_q_crit_next:IsHidden() return true end
function modifier_golovach_q_crit_next:IsPurgable() return false end

function modifier_golovach_q_crit_next:OnCreated( kv )
	self.mult = tonumber(kv and kv.mult) or 100
end

function modifier_golovach_q_crit_next:OnRefresh( kv )
	self.mult = tonumber(kv and kv.mult) or 100
end

function modifier_golovach_q_crit_next:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
		MODIFIER_EVENT_ON_ATTACK_FAIL,
		MODIFIER_EVENT_ON_ATTACK_CANCELLED,
	}
end

function modifier_golovach_q_crit_next:GetModifierPreAttack_CriticalStrike(params)
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not params or params.attacker ~= parent then return end
	return self.mult
end

function modifier_golovach_q_crit_next:TryConsume(params)
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if params and params.attacker == parent then
		self:Destroy()
	end
end

function modifier_golovach_q_crit_next:OnAttackLanded(params)    self:TryConsume(params) end
function modifier_golovach_q_crit_next:OnAttackFail(params)      self:TryConsume(params) end
function modifier_golovach_q_crit_next:OnAttackCancelled(params) self:TryConsume(params) end