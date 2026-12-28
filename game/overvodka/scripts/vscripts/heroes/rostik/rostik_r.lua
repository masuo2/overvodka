rostik_r = class({})

function rostik_r:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/rostik_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_earth_spirit.vsndevts", context)
	PrecacheResource("particle", "particles/rostik_r_fire.vpcf", context)
	PrecacheResource("particle", "particles/rostik_r.vpcf", context)
	PrecacheResource("particle", "particles/rostik_r_fire_debuff.vpcf", context)
end


LinkLuaModifier( "modifier_rostik_r", "heroes/rostik/rostik_r", LUA_MODIFIER_MOTION_HORIZONTAL )
LinkLuaModifier( "modifier_rostik_r_slow", "heroes/rostik/rostik_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_rostik_r_thinker", "heroes/rostik/rostik_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_rostik_r_fire", "heroes/rostik/rostik_r", LUA_MODIFIER_MOTION_NONE )

function rostik_r:Spawn()
	CustomIndicator:RegisterLinear(self, { range = "distance", radius = "collision_radius" })
end

function rostik_r:GetRollDirection(point)
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return Vector(1, 0, 0) end
	local direction = (point or caster:GetAbsOrigin()) - caster:GetAbsOrigin()
	direction.z = 0
	if direction:Length2D() <= 0.1 then
		direction = caster:GetForwardVector()
		direction.z = 0
		if direction:Length2D() <= 0.01 then
			return Vector(1, 0, 0)
		end
	end
	return direction:Normalized()
end

function rostik_r:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	local direction = self:GetRollDirection(point)
	if self.modifier and not self.modifier:IsNull() then
		self.modifier:Destroy()
		self.modifier = nil
	end
	self.direction = direction
	self.hit_targets = {}
	local delay = self:GetSpecialValueFor("delay")
	local speed = self:GetSpecialValueFor("speed")
	local distance = self:GetSpecialValueFor("distance")
	local max_duration = delay + (distance / math.max(1, speed)) + 0.5
	self.modifier = caster:AddNewModifier(
		caster, self, "modifier_rostik_r",
		{
			duration = max_duration,
			x = direction.x,
			y = direction.y,
		}
	)
	EmitSoundOn( "rostik_r", caster )
end

function rostik_r:OnProjectileHitHandle(target, location, iHandle)
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return true end
	if not self.modifier or self.modifier:IsNull() or self.modifier.projectile_id ~= iHandle then
		return true
	end
	if not target or target:IsNull() then return false end

	self.hit_targets = self.hit_targets or {}
	if self.hit_targets[target:entindex()] then
		return false
	end

	local damage = self:GetSpecialValueFor("damage")
	local slow_duration = self:GetSpecialValueFor("slow_duration")
	local filter = UnitFilter(
		target, DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE,
		caster:GetTeamNumber()
	)
	if filter ~= UF_SUCCESS then
		return false
	end

	local stun_dur = self:GetSpecialValueFor("stun_duration")
	if stun_dur > 0 then
		target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {duration = stun_dur})
	end

	self.hit_targets[target:entindex()] = true
	ApplyDamage({ victim = target, attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL, ability = self })
	if not target or target:IsNull() or caster:IsNull() then return false end
	if target:IsHero() then
		if self.modifier and (not self.modifier:IsNull()) then
			self.modifier.projectile_id = nil
			self.modifier:End(caster:GetAbsOrigin())
			self.modifier = nil
			if not caster:IsNull() and caster:IsAlive() then
				local dest = GetGroundPosition(target:GetAbsOrigin() + self.direction * 80, caster)
				caster:SetOrigin(dest)
				FindClearSpaceForUnit(caster, dest, false)
			end
			if not target:IsNull() and target:IsAlive() and not caster:IsNull() and not self:IsNull() and slow_duration > 0 then
				target:AddNewModifier(caster, self, "modifier_rostik_r_slow", { duration = slow_duration })
			end
			return true
		end
	end

	return false
end

modifier_rostik_r_slow = class({})

function modifier_rostik_r_slow:IsHidden() return false end
function modifier_rostik_r_slow:IsDebuff() return true end
function modifier_rostik_r_slow:IsStunDebuff() return false end
function modifier_rostik_r_slow:IsPurgable() return true end

function modifier_rostik_r_slow:OnCreated()
	local ability = self:GetAbility()
	self.slow = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "move_slow" ) or 0
end

function modifier_rostik_r_slow:OnRefresh()
	self:OnCreated()
end

function modifier_rostik_r_slow:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_rostik_r_slow:GetModifierMoveSpeedBonus_Percentage()
	return -(self.slow or 0)
end

modifier_rostik_r = class({})

function modifier_rostik_r:IsHidden() return false end
function modifier_rostik_r:IsDebuff() return false end
function modifier_rostik_r:IsPurgable() return false end

function modifier_rostik_r:OnCreated( kv )
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		self.hasfacet = false
		if IsServer() then self:Destroy() end
		return
	end
	self.delay = ability:GetSpecialValueFor( "delay" )
	self.speed = ability:GetSpecialValueFor( "speed" )
	self.distance = ability:GetSpecialValueFor( "distance" )
	self.collision_radius = ability:GetSpecialValueFor( "collision_radius" )
	self.fire_duration = ability:GetSpecialValueFor( "fire_duration" )
	self.facet = ability:GetSpecialValueFor( "hasfacet" )
	if self.facet == 1 then
		self.hasfacet = true
	else
		self.hasfacet = false
	end
	if IsServer() then
		local parent = self:GetParent()
		if not parent or parent:IsNull() then
			self:Destroy()
			return
		end
		local dir = Vector( (kv and kv.x) or 1, (kv and kv.y) or 0, 0 )
		if dir:Length2D() <= 0.01 then
			dir = Vector(1, 0, 0)
		end
		self.direction = dir:Normalized()
		self.start_point = parent:GetAbsOrigin()
		self.origin = parent:GetAbsOrigin()
		self:StartIntervalThink( self.delay )
		self:PlayEffects()
	end
end

function modifier_rostik_r:OnDestroy( kv )
	if not IsServer() then return end
	if self.projectile_id then
		ProjectileManager:DestroyLinearProjectile( self.projectile_id )
		self.projectile_id = nil
	end
	local ability = self:GetAbility()
	if ability and not ability:IsNull() and ability.modifier == self then
		ability.modifier = nil
	end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	parent:RemoveHorizontalMotionController( self )
	if not self._interrupted and not self.pre_collide and parent:IsAlive() then
		FindClearSpaceForUnit( parent, parent:GetAbsOrigin(), true )
	end
	if parent:HasShard() and self.start_point then
		local cur_pos = parent:GetAbsOrigin()
		local delta = self.start_point - cur_pos
		delta.z = 0
		local range = delta:Length2D()
		local valid_ability = (ability and not ability:IsNull()) and ability or nil
		local duration = (valid_ability and valid_ability:GetSpecialValueFor( "fire_duration" )) or self.fire_duration or 0
		if range > 1 and duration > 0 and valid_ability then
			local dir = delta:Normalized()
			CreateModifierThinker(
				parent,
				valid_ability,
				"modifier_rostik_r_thinker",
				{
					duration = duration,
					x = dir.x, y = dir.y,
					range = range,
				},
				cur_pos,
				parent:GetTeamNumber(),
				false
			)
		end
	end
end

function modifier_rostik_r:OnRemoved( kv )
	if IsServer() then
		local parent = self:GetParent()
		if self.effect_cast then
			if self.pre_collide then
				ParticleManager:SetParticleControl( self.effect_cast, 3, self.pre_collide )
			elseif parent and not parent:IsNull() then
				ParticleManager:SetParticleControl( self.effect_cast, 3, parent:GetAbsOrigin() )
			end
		end
		if parent and not parent:IsNull() then
			StopSoundOn( "Hero_EarthSpirit.RollingBoulder.Loop", parent )
			EmitSoundOn( "Hero_EarthSpirit.RollingBoulder.Destroy", parent )
		end
	end
end

function modifier_rostik_r:CheckState()
	return {
		[MODIFIER_STATE_ROOTED] = true,
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_DEBUFF_IMMUNE] = self.hasfacet,
		[MODIFIER_STATE_UNSELECTABLE] = self.hasfacet,
	}
end

function modifier_rostik_r:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION
	}
end

function modifier_rostik_r:GetOverrideAnimation()
	return ACT_DOTA_CAST_ABILITY_6
end

function modifier_rostik_r:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	if not self.speed or self.speed <= 0 or not self.distance or self.distance <= 0 then
		self:Destroy()
		return
	end
	if self:ApplyHorizontalMotionController() == false then
		self:Destroy()
		return
	end
	self:StartIntervalThink( -1 )

	local radius = ability:GetSpecialValueFor("collision_radius")
	if radius <= 0 then radius = self.collision_radius or 150 end

	local info = {
		Source = caster,
		Ability = ability,
		vSpawnOrigin = parent:GetAbsOrigin(),
		
	    bDeleteOnHit = true,
	    
	    iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_BOTH,
	    iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_INVULNERABLE,
	    iUnitTargetType = DOTA_UNIT_TARGET_ALL,
	    
	    EffectName = "",
	    fDistance = self.distance,
	    fStartRadius = radius,
	    fEndRadius = radius,
		vVelocity = self.direction * self.speed,
	
		bHasFrontalCone = false,
		bReplaceExisting = false,
	}
	self.projectile_id = ProjectileManager:CreateLinearProjectile(info)
end

function modifier_rostik_r:UpdateHorizontalMotion( me, dt )
	if not IsServer() then return end
	if not me or me:IsNull() or not me:IsAlive() then
		self:Destroy()
		return
	end
	local pos = me:GetAbsOrigin()
	if (pos - self.origin):Length2D() >= self.distance then
		self:Destroy()
		return
	end
	local target = GetGroundPosition( pos + self.direction * (self.speed * dt), me )
	me:SetOrigin( target )
end

function modifier_rostik_r:OnHorizontalMotionInterrupted()
	if IsServer() then
		self._interrupted = true
		self:Destroy()
	end
end

function modifier_rostik_r:End( vector )
	self.pre_collide = vector
	self:Destroy()
end

function modifier_rostik_r:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	self.effect_cast = ParticleManager:CreateParticle( "particles/rostik_r.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
	self:AddParticle( self.effect_cast, false, false, -1, false, false )
	EmitSoundOn( "Hero_EarthSpirit.RollingBoulder.Loop", parent )
end

modifier_rostik_r_thinker = class({})

function modifier_rostik_r_thinker:IsHidden() return false end
function modifier_rostik_r_thinker:IsDebuff() return false end
function modifier_rostik_r_thinker:IsStunDebuff() return false end
function modifier_rostik_r_thinker:IsPurgable() return false end

function modifier_rostik_r_thinker:OnCreated( kv )
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		if IsServer() then self:Destroy() end
		return
	end
	self.caster = self:GetCaster()
	self.parent = self:GetParent()
	self.radius = ability:GetSpecialValueFor( "radius" ) + 30
	self.duration = ability:GetSpecialValueFor( "fire_effect_duration" )
	self.fire_duration = ability:GetSpecialValueFor( "fire_duration" )
	self.fire_slow = ability:GetSpecialValueFor( "fire_slow" )
	self.interval = 0.4
	self.range = (kv and kv.range) or 0
	self.damage = ability:GetSpecialValueFor( "fire_damage" )

	if not IsServer() then return end
	if not self.caster or self.caster:IsNull() or not self.parent or self.parent:IsNull() then
		self:Destroy()
		return
	end
	self.abilityDamageType = ability:GetAbilityDamageType()
	self.abilityTargetTeam = ability:GetAbilityTargetTeam()
	self.abilityTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
	self.abilityTargetFlags = ability:GetAbilityTargetFlags()
	local start_range = -50
	local dir = Vector( (kv and kv.x) or 1, (kv and kv.y) or 0, 0 )
	if dir:Length2D() <= 0.01 then dir = Vector(1, 0, 0) end
	self.direction = dir:Normalized()
	self.startpoint = self.parent:GetAbsOrigin() + self.direction * start_range
	self.endpoint = self.startpoint + self.direction * self.range
	local step = 0
	local tree_step = math.max(50, self.radius)
	while step < self.range do
		local loc = self.startpoint + self.direction * step
		GridNav:DestroyTreesAroundPoint( loc, self.radius, true )

		step = step + tree_step
	end
	self:StartIntervalThink( self.interval )
	self:PlayEffects()
end

function modifier_rostik_r_thinker:OnRefresh( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.radius = ability:GetSpecialValueFor( "radius" ) + 30
		self.duration = ability:GetSpecialValueFor( "fire_effect_duration" )
		self.fire_slow = ability:GetSpecialValueFor( "fire_slow" )
		self.damage = ability:GetSpecialValueFor( "fire_damage" )
	end
end

function modifier_rostik_r_thinker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:AddNoDraw()
		Timers:CreateTimer(FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end)
	end
end

function modifier_rostik_r_thinker:OnIntervalThink()
	if not IsServer() then return end
	if not self.caster or self.caster:IsNull() then
		self:Destroy()
		return
	end
	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil

	local enemies = FindUnitsInLine(
		self.caster:GetTeamNumber(),
		self.startpoint,
		self.endpoint,
		nil,
		self.radius,
		self.abilityTargetTeam,
		self.abilityTargetType,
		self.abilityTargetFlags
	)

	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			enemy:AddNewModifier(
				self.caster,
				valid_ability,
				"modifier_rostik_r_fire",
				{
					duration = self.duration,
					interval = self.interval,
					damage = self.damage * self.interval,
					damage_type = self.abilityDamageType,
					slow = self.fire_slow,
				}
			)
		end
	end

end

function modifier_rostik_r_thinker:PlayEffects()
	local effect_cast = ParticleManager:CreateParticle( "particles/rostik_r_fire.vpcf", PATTACH_WORLDORIGIN, self.parent )
	ParticleManager:SetParticleControl( effect_cast, 0, self.startpoint )
	ParticleManager:SetParticleControl( effect_cast, 1, self.endpoint )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( self.fire_duration or 4, 0, 0 ) )
	self:AddParticle( effect_cast, false, false, -1, false, false )
end

modifier_rostik_r_fire = class({})

function modifier_rostik_r_fire:IsHidden() return false end
function modifier_rostik_r_fire:IsDebuff() return true end
function modifier_rostik_r_fire:IsStunDebuff() return false end
function modifier_rostik_r_fire:IsPurgable() return false end

function modifier_rostik_r_fire:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor("fire_slow")
	else
		self.slow = (kv and kv.slow) or self.slow or 0
	end
	if not IsServer() then return end
	local interval = (kv and kv.interval) or 0.4
	if interval <= 0 then interval = 0.4 end
	local damage = (kv and kv.damage) or 0
	local damage_type = (kv and kv.damage_type) or DAMAGE_TYPE_MAGICAL

	self.damageTable = {
		victim = self:GetParent(),
		attacker = self:GetCaster(),
		damage = damage,
		damage_type = damage_type,
		ability = (ability and not ability:IsNull()) and ability or nil,
	}
	self:StartIntervalThink( interval )
end

function modifier_rostik_r_fire:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor("fire_slow")
	elseif kv and kv.slow then
		self.slow = kv.slow
	end
	if not IsServer() then return end
	local damage = (kv and kv.damage) or (self.damageTable and self.damageTable.damage) or 0
	local damage_type = (kv and kv.damage_type) or (self.damageTable and self.damageTable.damage_type) or DAMAGE_TYPE_MAGICAL

	if self.damageTable then
		self.damageTable.damage = damage
		self.damageTable.damage_type = damage_type
		self.damageTable.ability = (ability and not ability:IsNull()) and ability or nil
	else
		self.damageTable = {
			victim = self:GetParent(),
			attacker = self:GetCaster(),
			damage = damage,
			damage_type = damage_type,
			ability = (ability and not ability:IsNull()) and ability or nil,
		}
	end
end

function modifier_rostik_r_fire:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end
	local ability = self:GetAbility()
	self.damageTable.victim = parent
	self.damageTable.attacker = caster
	self.damageTable.ability = (ability and not ability:IsNull()) and ability or nil
	ApplyDamage( self.damageTable )
end

function modifier_rostik_r_fire:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_rostik_r_fire:GetModifierMoveSpeedBonus_Percentage()
	return -(self.slow or 0)
end

function modifier_rostik_r_fire:GetEffectName()
	return "particles/rostik_r_fire_debuff.vpcf"
end

function modifier_rostik_r_fire:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

require("util/ability_charge_upgrades").Register(rostik_r)
