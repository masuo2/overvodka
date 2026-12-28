LinkLuaModifier( "modifier_litvin_conditions", "heroes/litvin/litvin_conditions", LUA_MODIFIER_MOTION_HORIZONTAL )

litvin_conditions = class({})

function litvin_conditions:Precache( context )
	PrecacheResource( "particle", "particles/units/heroes/hero_tiny/tiny_toss_blur.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_tiny.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/heroes/litvin_sounds.vsndevts", context )
end

function litvin_conditions:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function litvin_conditions:CastFilterResultTarget( hTarget )
	if not hTarget or hTarget:IsNull() or self:GetCaster() == hTarget or hTarget:IsBuilding() then
		return UF_FAIL_CUSTOM
	end

	return UF_SUCCESS
end

function litvin_conditions:GetCustomCastErrorTarget( hTarget )
	if not hTarget or hTarget:IsNull() or self:GetCaster() == hTarget or hTarget:IsBuilding() then
		return "#dota_hud_error_cant_cast_on_self"
	end
	return "#dota_hud_error_nothing_to_toss"
end

function litvin_conditions:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() or not target:IsAlive() then return end
    if target:TriggerSpellAbsorb( self ) then return end

    if target:HasModifier( "modifier_generic_arc_lua" ) and target:HasModifier( "modifier_litvin_conditions" ) then
        target:RemoveModifierByName( "modifier_generic_arc_lua" )
    end
    if target:IsNull() or not target:IsAlive() then return end
    target:AddNewModifier( caster, self, "modifier_litvin_conditions", { target = target:entindex() } )

    if caster:HasScepter() then
		local bledina_ability = caster:FindAbilityByName("litvin_bledina")
		if bledina_ability and not bledina_ability:IsNull() then
			local max_attacks = bledina_ability:GetSpecialValueFor("max_attacks") or 0
			local add = math.floor(max_attacks * 0.5)
			local dur = bledina_ability:GetSpecialValueFor("duration") or 0
			if add > 0 and dur > 0 then
				caster:AddNewModifier(caster, bledina_ability, "modifier_litvin_bledina", {})
				caster:AddNewModifier(caster, bledina_ability, "modifier_litvin_bledina_stack", { duration = dur, stacks = add })
			end
		end
	end
end

modifier_litvin_conditions = class({})

function modifier_litvin_conditions:IsHidden() return true end
function modifier_litvin_conditions:IsDebuff()
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not caster or caster:IsNull() or not parent or parent:IsNull() then return true end
	return caster:GetTeamNumber() ~= parent:GetTeamNumber()
end
function modifier_litvin_conditions:IsStunDebuff() return true end
function modifier_litvin_conditions:IsPurgable() return true end

function modifier_litvin_conditions:OnCreated( kv )
	self.caster = self:GetCaster()
	self.parent = self:GetParent()
	local ability = self:GetAbility()

	if ability and not ability:IsNull() then
		self.damage = ability:GetSpecialValueFor( "toss_damage" )
		self.mnozh = ability:GetSpecialValueFor( "mnozh" )
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.stun_duration = ability:GetSpecialValueFor( "stun_duration" )
	else
		self.damage = 0
		self.mnozh = 1
		self.radius = 275
		self.stun_duration = 0
	end

	if not IsServer() then return end
	if not self.caster or self.caster:IsNull() or not self.parent or self.parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	if not kv or kv.target == nil then
		self:Destroy()
		return
	end
	self.target = EntIndexToHScript( kv.target )
	if not self.target or self.target:IsNull() then
		self:Destroy()
		return
	end

	local duration = math.max( 0.05, ability:GetSpecialValueFor( "duration" ) )
	self.damage_type = ability:GetAbilityDamageType()
	self:SetDuration( duration + 1.0, true )

	local height = 400
	self.parent:AddNewModifier( self.caster, ability, "modifier_generic_stunned_lua", { duration = duration + 0.1 } )
	self.arc = self.parent:AddNewModifier( self.caster, ability, "modifier_generic_arc_lua",
		{
			duration = duration, distance = 0, height = height,
			fix_duration = false, isStun = true, activity = ACT_DOTA_FLAIL,
		}
	)
	if not self.arc or self.arc:IsNull() then
		self:Destroy()
		return
	end

	local caster = self.caster
	local parent = self.parent
	local radius = self.radius
	local damage = self.damage
	local mnozh = self.mnozh
	local stun_duration = self.stun_duration
	local damage_type = self.damage_type

	self.arc:SetEndCallback(function( interrupted )
		if self and not self:IsNull() then
			self:Destroy()
		end
		if interrupted then return end
		if not caster or caster:IsNull() or not parent or parent:IsNull() then return end

		local origin = parent:GetOrigin()
		local enemies = FindUnitsInRadius(
			caster:GetTeamNumber(),
			origin,
			nil,
			radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
			0,
			false
		)
        local valid_ability = (ability and not ability:IsNull()) and ability or nil
		local damageTable = { attacker = caster, damage = damage, damage_type = damage_type, ability = valid_ability }
        local stun_kv = { duration = stun_duration }
		for _,enemy in pairs(enemies) do
			if enemy and not enemy:IsNull() and enemy:IsAlive() then
				damageTable.victim = enemy
				if enemy == parent then
					damageTable.damage = mnozh * damage
				else
					damageTable.damage = damage
				end
				enemy:AddNewModifier( caster, valid_ability, "modifier_generic_stunned_lua", stun_kv )
				ApplyDamage(damageTable)
			end
		end
		GridNav:DestroyTreesAroundPoint( origin, radius, false )
		local sound_cast = "Ability.TossImpact"
		if not parent:IsNull() then
			EmitSoundOn( sound_cast, parent )
		end
	end)
	local origin = self.target:GetOrigin()
	local direction = origin - self.parent:GetOrigin()
	local distance = direction:Length2D()
	direction.z = 0
	if distance > 0.01 then
		direction = direction:Normalized()
	else
		direction = Vector( 0, 0, 0 )
	end
	self.distance = distance
	if self.distance == 0 then self.distance = 1 end
	self.duration = duration
	self.speed = distance / duration
	self.accel = 100
	self.max_speed = 3000
	if not self.motion_applied then
		if not self:ApplyHorizontalMotionController() then
			self:Destroy()
			return
		end
		self.motion_applied = true
	end
	EmitSoundOn( "cond", self.caster )
end

function modifier_litvin_conditions:OnRefresh( kv )
	if not IsServer() then return end
	if self.arc and not self.arc:IsNull() then
		self.arc:SetEndCallback( nil )
		self.arc:Destroy()
		self.arc = nil
	end
	self:OnCreated( kv )
end

function modifier_litvin_conditions:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:RemoveHorizontalMotionController( self )
	end
	self.motion_applied = false
end

function modifier_litvin_conditions:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
	}
end

function modifier_litvin_conditions:UpdateHorizontalMotion( me, dt )
	if not me or me:IsNull() or not self.target or self.target:IsNull() or not self.parent or self.parent:IsNull() then
		self:Destroy()
		return
	end
	local target = self.target:GetOrigin()
	local parent = self.parent:GetOrigin()
	local elapsed = self:GetElapsedTime()
	local direction = target - parent
	local distance = direction:Length2D()
	direction.z = 0
	if distance > 0.01 then
		direction = direction:Normalized()
	else
		direction = Vector( 0, 0, 0 )
	end
	local expected_speed
	local remaining = self.duration - elapsed
	if remaining <= 0.001 then
		expected_speed = self.speed
	else
		expected_speed = distance / remaining
	end
	if self.speed < expected_speed then
		self.speed = math.min( self.speed + self.accel, self.max_speed )
	elseif self.speed > expected_speed then
		self.speed = math.max( self.speed - self.accel, 0 )
	end
	local pos = parent + direction * self.speed * dt
	me:SetOrigin( pos )
end

function modifier_litvin_conditions:OnHorizontalMotionInterrupted()
	self:Destroy()
end

function modifier_litvin_conditions:GetEffectName()
	return "particles/units/heroes/hero_tiny/tiny_toss_blur.vpcf"
end

function modifier_litvin_conditions:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

require("util/ability_charge_upgrades").Register(litvin_conditions)
