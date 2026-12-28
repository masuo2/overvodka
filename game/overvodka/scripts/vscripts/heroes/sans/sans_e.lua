local Cosmetics = require("heroes/sans/sans_cosmetics")

local ERROR_SOUL_HEIGHT = Vector(0, 0, 255)
local ERROR_SOUL_THREAD_OFFSETS = {
	Vector(-21, 0, -13),
	Vector(21, 0, -13),
	Vector(0, 0, 14),
	Vector(0, 0, -24),
}

LinkLuaModifier("modifier_sans_e", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_BOTH)
LinkLuaModifier("modifier_sans_e_stun", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_root", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_caster", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_pathing", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_thinker_orange", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_thinker_blue", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)

sans_e = class({})

function sans_e:Precache(context)
    PrecacheResource("particle", "particles/error_sans/sans_e.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_e_land.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_e_marker.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_wall_e.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_wall_e_blue.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_wall_e_orange.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_e.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_e_blue.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_e_orange.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_e_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_e_blue_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_e_orange_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_e_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_e_land_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_e_marker_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_e.vpcf", context)
	PrecacheResource("particle", "particles/sans_e_land.vpcf", context)
	PrecacheResource("particle", "particles/sans_e_marker.vpcf", context)
	PrecacheResource("particle", "particles/error_sans/error_soul_thread.vpcf", context)
end

function sans_e:IsHiddenWhenStolen() return false end
function sans_e:IsRefreshable() return true end
function sans_e:IsStealable() return true end
function sans_e:IsNetherWardStealable() return true end

function sans_e:CastFilterResultTarget( target )
	if target == self:GetCaster() and self:GetCaster():IsRooted() then
		return UF_FAIL_CUSTOM
	else
		if self:GetSpecialValueFor( "both_teams" ) == 0 then
			return UnitFilter( target, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, self:GetCaster():GetTeamNumber() )
		else
			return UnitFilter( target, DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, self:GetCaster():GetTeamNumber() )
		end
	end
end

function sans_e:GetCustomCastErrorTarget( target )
	if target == self:GetCaster() and self:GetCaster():IsRooted() then
		return "dota_hud_error_ability_disabled_by_root"
	end
end

function sans_e:OnAbilityPhaseStart()
	local caster = self:GetCaster()
	if IsServer() and Cosmetics.IsError(caster) and not caster:HasModifier("modifier_sans_e_caster") then
		EmitSoundOn("sans_e_up_error", caster)
	end
	return true
end

function sans_e:OnUnStolen()
	if not IsServer() then return end
	if self.telekinesis_marker_pfx then
		ParticleManager:DestroyParticle(self.telekinesis_marker_pfx, false)
		ParticleManager:ReleaseParticleIndex(self.telekinesis_marker_pfx)
		self.telekinesis_marker_pfx = nil
	end
	local caster = self:GetCaster()
	if IsValid(caster) then
		caster:RemoveModifierByName("modifier_sans_e_caster")
	end
end

function sans_e:OnSpellStart( params )
	local caster = self:GetCaster()
	if not IsValid(caster) then return end
	if caster:HasModifier( "modifier_sans_e_caster" ) then
		if not IsValid(self.target_modifier) or not IsValid(self.target) then
			caster:RemoveModifierByName("modifier_sans_e_caster")
			return
		end

		if not Cosmetics.IsError(caster) then
			EmitSoundOn("sans_e_start", caster)
		elseif not self.target_modifier.has_destination then
			EmitSoundOn("sans_e_release_error", caster)
		end
		local target_loc = self:GetCursorPosition()
		local maximum_distance
		if self.target:GetTeam() == caster:GetTeam() then
			maximum_distance = self:GetSpecialValueFor( "ally_range" ) + caster:GetCastRangeBonus()
		else
			maximum_distance = self:GetSpecialValueFor( "enemy_range" ) + caster:GetCastRangeBonus()
		end
		if caster:HasArcana() then
			caster:StartGesture( ACT_DOTA_CAST_ABILITY_3_END )
		end
		if self.telekinesis_marker_pfx then
			ParticleManager:DestroyParticle( self.telekinesis_marker_pfx, false )
			ParticleManager:ReleaseParticleIndex( self.telekinesis_marker_pfx )
			self.telekinesis_marker_pfx = nil
		end

		local delta = target_loc - self.target_origin
		delta.z = 0
		local marked_distance = delta:Length2D()
		if marked_distance > maximum_distance and marked_distance > 0.001 then
			target_loc = self.target_origin + delta:Normalized() * maximum_distance
		end
		local marker_particle = Cosmetics.Select(caster, "particles/sans_e_marker.vpcf", "particles/sans_e_marker_arcana.vpcf", "particles/error_sans/sans_e_marker.vpcf")
		local marker_pfx = ParticleManager:CreateParticleForTeam( marker_particle, PATTACH_CUSTOMORIGIN, caster, caster:GetTeam() )
		ParticleManager:SetParticleControl( marker_pfx, 0, target_loc )
		ParticleManager:SetParticleControl( marker_pfx, 1, Vector(3, 0, 0) )
		ParticleManager:SetParticleControl( marker_pfx, 2, self.target_origin )
		self.telekinesis_marker_pfx = marker_pfx
		local caster_mod = caster:FindModifierByName("modifier_sans_e_caster")
		if caster_mod and not caster_mod:IsNull() then
			caster_mod.marker_pfx = marker_pfx
		end
		if self.target_modifier.tele_pfx then
			ParticleManager:SetParticleControl( self.target_modifier.tele_pfx, 1, target_loc )
		end

		self.target_modifier:SetLandingPosition(target_loc)
		self:EndCooldown()
	else
		self.target = self:GetCursorTarget()
		if not IsValid(self.target) then return end
		self.target_origin = self.target:GetAbsOrigin()
		local duration
		local is_error = Cosmetics.IsError(caster)
		local is_ally = true
		if self.target:GetTeam() ~= caster:GetTeam() then
			if self.target:TriggerSpellAbsorb( self ) then
				return nil
			end
			if not is_error then
				EmitSoundOn(caster:HasArcana() and "sans_e_up_arcana" or "sans_e_up", caster)
			end
			local effect_immune = (self.target.IsDebuffImmune and self.target:IsDebuffImmune()) or self.target:IsMagicImmune()
			if effect_immune then
				return nil
			end
			duration = self:GetSpecialValueFor("enemy_lift_duration") * (1 - self.target:GetStatusResistance())
			self.target:AddNewModifier(caster, self, "modifier_sans_e_stun", { duration = duration })
			is_ally = false
		else
			if not is_error then
				EmitSoundOn(caster:HasArcana() and "sans_e_up_arcana" or "sans_e_up", caster)
			end
			duration = self:GetSpecialValueFor( "ally_lift_duration" )
			self.target:AddNewModifier( caster, self, "modifier_sans_e_root", { duration = duration } )
		end
		
		self.target_modifier = self.target:AddNewModifier( caster, self, "modifier_sans_e", { duration = duration } )
		if not IsValid(self.target_modifier) then
			self.target_modifier = nil
			return
		end

		if is_ally then
			self.target_modifier.is_ally = true
		end
		local particle_name = Cosmetics.Select(caster, "particles/sans_e.vpcf", "particles/sans_e_arcana.vpcf", "particles/error_sans/sans_e.vpcf")
		self.target_modifier.tele_pfx = ParticleManager:CreateParticle( particle_name, PATTACH_CUSTOMORIGIN, caster )
		if is_error then
			self.target_modifier.error_soul_threads = {}
			if self.target ~= caster then
				self.target_modifier:CreateErrorSansThreads(is_ally and 2 or 4)
			end
			self.target_modifier:UpdateErrorSoulPosition(self.target:GetAbsOrigin())
		else
			ParticleManager:SetParticleControlEnt(self.target_modifier.tele_pfx, 0, self.target, PATTACH_POINT_FOLLOW, "attach_hitloc", self.target:GetAbsOrigin(), true)
			ParticleManager:SetParticleControlEnt(self.target_modifier.tele_pfx, 1, self.target, PATTACH_POINT_FOLLOW, "attach_hitloc", self.target:GetAbsOrigin(), true)
		end
		ParticleManager:SetParticleControl( self.target_modifier.tele_pfx, 2, Vector(duration,0,0) )
		self.target_modifier:AddParticle( self.target_modifier.tele_pfx, false, false, 1, false, false )
		caster:AddNewModifier( caster, self, "modifier_sans_e_caster", { duration = duration + FrameTime() } )
		self:EndCooldown()
	end
end

function sans_e:GetAbilityTextureName()
    local caster = self:GetCaster()
    local name = (caster and not caster:IsNull() and caster:HasModifier("modifier_sans_e_caster")) and "sans_e_2" or "sans_e"
    return Cosmetics.Texture(caster, name)
end

function sans_e:GetBehavior()
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster:HasModifier( "modifier_sans_e_caster" ) then
		return DOTA_ABILITY_BEHAVIOR_POINT
	end
	return DOTA_ABILITY_BEHAVIOR_UNIT_TARGET
end

function sans_e:GetManaCost( target )
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster:HasModifier( "modifier_sans_e_caster" ) then
		return 0
	else
		return self.BaseClass.GetManaCost(self, target)
	end
end

function sans_e:GetCastRange( location, target )
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster:HasModifier( "modifier_sans_e_caster" ) then
		return 25000
	end
	return self:GetSpecialValueFor( "cast_range" )
end

-------------------------------------------
modifier_sans_e_caster = class({})
function modifier_sans_e_caster:IsDebuff() return false end
function modifier_sans_e_caster:IsHidden() return true end
function modifier_sans_e_caster:IsPurgable() return false end
function modifier_sans_e_caster:IsPurgeException() return false end
function modifier_sans_e_caster:IsStunDebuff() return false end
-------------------------------------------

function modifier_sans_e_caster:OnDestroy()
	if not IsServer() then return end
	local ability = self:GetAbility()
	local pfx = self.marker_pfx or (IsValid(ability) and ability.telekinesis_marker_pfx or nil)
	if pfx then
		ParticleManager:DestroyParticle(pfx, false)
		ParticleManager:ReleaseParticleIndex(pfx)
		self.marker_pfx = nil
		if IsValid(ability) and ability.telekinesis_marker_pfx == pfx then
			ability.telekinesis_marker_pfx = nil
		end
	end
end

-------------------------------------------
modifier_sans_e = class({})
function modifier_sans_e:IsDebuff()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then return false end
	if parent:GetTeamNumber() ~= caster:GetTeamNumber() then return true end
	return false
end
function modifier_sans_e:IsHidden() return false end
function modifier_sans_e:IsPurgable() return false end
function modifier_sans_e:IsPurgeException() return false end
function modifier_sans_e:IsStunDebuff() return false end
function modifier_sans_e:IsMotionController() return true end
function modifier_sans_e:GetMotionControllerPriority() return DOTA_MOTION_CONTROLLER_PRIORITY_MEDIUM end

function modifier_sans_e:CheckState()
	return {
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

function modifier_sans_e:OnCreated()
	if not IsServer() then return end

	local caster = self:GetCaster()
	local ability = self:GetAbility()
	self.parent = self:GetParent()
	if not IsValid(caster, ability, self.parent) then
		self.motion_failed = true
		self:Destroy()
		return
	end
	self.duration = math.max(self:GetDuration(), 0.05)
	self.lift_animation = math.max(ability:GetSpecialValueFor("lift_animation"), 0.01)
	self.fall_animation = math.max(ability:GetSpecialValueFor("fall_animation"), 0.01)
	self.max_height = ability:GetSpecialValueFor("max_height")
	self.final_loc = self.parent:GetAbsOrigin()

	if self.parent ~= caster then
		local effect_immune = (self.parent.IsDebuffImmune and self.parent:IsDebuffImmune()) or self.parent:IsMagicImmune()
		if effect_immune then
			self.motion_failed = true
			self:Destroy()
			return
		end
	end

	if not self:ApplyHorizontalMotionController() or not self:ApplyVerticalMotionController() then
		self.motion_failed = true
		self:Destroy()
		return
	end

	if self.parent:GetTeamNumber() ~= caster:GetTeamNumber() then
		self.parent:AddNewModifier(caster, ability, "modifier_generic_stunned_lua", { duration = self.duration })
	end
end

function modifier_sans_e:SetLandingPosition(position)
	if not IsServer() then return end

	self.horizontal_start = self.parent:GetAbsOrigin()
	self.horizontal_start_time = math.max(self:GetElapsedTime(), self.duration - self.fall_animation)
	self.final_loc = position
	self.has_destination = true
end

function modifier_sans_e:CreateErrorSansThreads(count)
	local caster = self:GetCaster()

	local caster_attachments = {
		"attach_finger1",
		"attach_finger2",
		"attach_finger3",
		"attach_finger4",
	}

	for i = #caster_attachments, 2, -1 do
		local j = RandomInt(1, i)
		caster_attachments[i], caster_attachments[j] = caster_attachments[j], caster_attachments[i]
	end

	for i = 1, count do
		local attach_name = caster_attachments[i]
		local particle = ParticleManager:CreateParticle("particles/error_sans/error_soul_thread.vpcf", PATTACH_CUSTOMORIGIN, caster)
		ParticleManager:SetParticleControlEnt(particle, 0, caster, PATTACH_POINT_FOLLOW, attach_name, caster:GetAbsOrigin(), true)
		ParticleManager:SetParticleShouldCheckFoW(particle, true)
		self.error_soul_threads[i] = particle
		self:AddParticle(particle, true, false, -1, false, false)
	end
end

function modifier_sans_e:UpdateErrorSoulPosition(position)
	local soul = position + ERROR_SOUL_HEIGHT
	if self.tele_pfx then
		ParticleManager:SetParticleControl(self.tele_pfx, 0, soul)
	end
	if self.error_soul_threads then
		for i, particle in ipairs(self.error_soul_threads) do
			ParticleManager:SetParticleControl(particle, 1, soul + ERROR_SOUL_THREAD_OFFSETS[i])
		end
	end
end

function modifier_sans_e:EndTransition()
	if not IsServer() then return end
	if self.transition_end_commenced then
		return nil
	end

	self.transition_end_commenced = true

	local caster = self:GetCaster()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if IsValid(caster) then
		caster:RemoveModifierByName("modifier_sans_e_caster")
	end
	if IsValid(ability) and ability.target_modifier == self then
		ability.target_modifier = nil
	end
	if not IsValid(parent) then return end

	FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
	ResolveNPCPositions(parent:GetAbsOrigin(), 150)

	parent:RemoveModifierByName( "modifier_sans_e_stun" )
	parent:RemoveModifierByName( "modifier_sans_e_root" )

	if not IsValid(caster, ability) then return end

	local ally_cooldown_reduction = ability:GetSpecialValueFor( "ally_cooldown" )
	local parent_pos = parent:GetAbsOrigin()

	local impact_radius = ability:GetSpecialValueFor( "impact_radius" )
	GridNav:DestroyTreesAroundPoint( parent_pos, impact_radius, true )

	local damage = ability:GetSpecialValueFor( "damage" )
	local impact_stun_duration = ability:GetSpecialValueFor( "impact_stun_duration" )
	parent:EmitSound(Cosmetics.Select(caster, "sans_e_down", "sans_e_down_arcana", "sans_e_down_error"))
	local landing_particle = Cosmetics.Select(caster, "particles/sans_e_land.vpcf", "particles/sans_e_land_arcana.vpcf", "particles/error_sans/sans_e_land.vpcf")
	local landing_pfx = ParticleManager:CreateParticle(landing_particle, PATTACH_CUSTOMORIGIN, caster)
	ParticleManager:SetParticleControl(landing_pfx, 0, parent_pos)
	ParticleManager:SetParticleControl(landing_pfx, 1, parent_pos)
	ParticleManager:ReleaseParticleIndex(landing_pfx)
	parent:AddNewModifier(caster, ability, "modifier_sans_pathing", { duration = 0.2})
	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), parent_pos, nil, impact_radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
    local damage_table = {
        attacker = caster,
        ability = ability,
        damage = damage,
        damage_type = ability:GetAbilityDamageType(),
    }
	for _,enemy in ipairs(enemies) do
		if IsValid(enemy) and enemy:IsAlive() then
			enemy:AddNewModifier(caster, ability, "modifier_stunned", {duration = impact_stun_duration * (1 - enemy:GetStatusResistance())})
			enemy:AddNewModifier(caster, ability, "modifier_phased", { duration = 2})
			FindClearSpaceForUnit(enemy, enemy:GetAbsOrigin(), true)
			damage_table.victim = enemy
			ApplyDamage(damage_table)
		end
	end
	local ult_mod = caster:FindModifierByName("modifier_sans_r")
	local sans_r = caster:FindAbilityByName("sans_r") or (ult_mod and not ult_mod:IsNull() and ult_mod:GetAbility() or nil)
	if ult_mod and IsValid(sans_r) then
		local bones_duration = sans_r:GetSpecialValueFor("bones_dur")
		if ability:GetSpecialValueFor("facet_blue") == 1 then
			CreateModifierThinker(
				caster,
				ability,
				"modifier_sans_e_thinker_blue",
				{ duration = bones_duration },
				parent_pos,
				caster:GetTeamNumber(),
				false
			)
			self:PlayEffects2(parent_pos, bones_duration)
		else
			CreateModifierThinker(
				caster,
				ability,
				"modifier_sans_e_thinker_orange",
				{ duration = bones_duration },
				parent_pos,
				caster:GetTeamNumber(),
				false
			)
			self:PlayEffects1(parent_pos, bones_duration)
		end
	else
		self:PlayEffects(parent_pos)
	end
	if IsValid(parent) and parent:IsAlive() then
		FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
	end
	ability:UseResources(true, false, false, true)
	if self.is_ally then
		local current_cooldown = ability:GetCooldownTime()
		ability:EndCooldown()
		ability:StartCooldown(current_cooldown * ally_cooldown_reduction)
	end
end

function modifier_sans_e:PlayEffects(pos)
	local particle_cast = Cosmetics.Select(self:GetCaster(), "particles/sans_wall_e.vpcf", "particles/sans_wall_e_arcana.vpcf", "particles/error_sans/sans_wall_e.vpcf")
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, pos + Vector(20,20,0) )
	ParticleManager:SetParticleControl( effect_cast, 1, pos + Vector(-20,-20,0) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( 1, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_sans_e:PlayEffects1(pos, duration)
	local particle_cast = Cosmetics.Select(self:GetCaster(), "particles/sans_wall_e_orange.vpcf", "particles/sans_wall_e_orange_arcana.vpcf", "particles/error_sans/sans_wall_e_orange.vpcf")
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, pos + Vector(20,20,0) )
	ParticleManager:SetParticleControl( effect_cast, 1, pos + Vector(-20,-20,0) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( duration or 3, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_sans_e:PlayEffects2(pos, duration)
	local particle_cast = Cosmetics.Select(self:GetCaster(), "particles/sans_wall_e_blue.vpcf", "particles/sans_wall_e_blue_arcana.vpcf", "particles/error_sans/sans_wall_e_blue.vpcf")
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, pos + Vector(20,20,0) )
	ParticleManager:SetParticleControl( effect_cast, 1, pos + Vector(-20,-20,0) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( duration or 3, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_sans_e:UpdateHorizontalMotion(unit, dt)
	if not IsServer() or not self.has_destination then return end

	local elapsed = self:GetElapsedTime()
	if elapsed < self.horizontal_start_time then return end

	local travel_duration = math.max(self.duration - self.horizontal_start_time, FrameTime())
	local progress = math.min((elapsed - self.horizontal_start_time) / travel_duration, 1)
	local position = self.horizontal_start + (self.final_loc - self.horizontal_start) * progress
	position.z = unit:GetAbsOrigin().z
	unit:SetAbsOrigin(position)
end

function modifier_sans_e:UpdateVerticalMotion(unit, dt)
	if not IsServer() then return end

	local elapsed = math.min(self:GetElapsedTime(), self.duration)
	local height = self.max_height
	if elapsed <= self.lift_animation then
		height = self.max_height * elapsed / self.lift_animation
	elseif elapsed > self.duration - self.fall_animation then
		height = self.max_height * math.max(self.duration - elapsed, 0) / self.fall_animation
	end

	local position = unit:GetAbsOrigin()
	position.z = GetGroundHeight(position, unit) + height
	unit:SetAbsOrigin(position)
	if self.error_soul_threads then
		self:UpdateErrorSoulPosition(position)
	end
end

function modifier_sans_e:OnHorizontalMotionInterrupted()
	if not IsServer() or self.destroying then return end
	self.motion_interrupted = true
	self:Destroy()
end

function modifier_sans_e:OnVerticalMotionInterrupted()
	if not IsServer() or self.destroying then return end
	self.motion_interrupted = true
	self:Destroy()
end

function modifier_sans_e:GetTexture()
    return Cosmetics.Texture(self:GetCaster(), "sans_e")
end

function modifier_sans_e:OnDestroy()
	if not IsServer() then return end

	self.destroying = true
	if IsValid(self.parent) then
		self.parent:RemoveHorizontalMotionController(self)
		self.parent:RemoveVerticalMotionController(self)
	end

	if self.motion_failed then
		if IsValid(self.parent) then
			self.parent:RemoveModifierByName("modifier_sans_e_stun")
			self.parent:RemoveModifierByName("modifier_sans_e_root")
			FindClearSpaceForUnit(self.parent, self.parent:GetAbsOrigin(), true)
		end
		return
	end
	if not IsValid(self.parent) or not self.parent:IsAlive() then
		local caster = self:GetCaster()
		local ability = self:GetAbility()
		if IsValid(caster) then
			caster:RemoveModifierByName("modifier_sans_e_caster")
		end
		if IsValid(ability) then
			if ability.target_modifier == self then
				ability.target_modifier = nil
			end
			ability:UseResources(false, false, false, true)
			if self.is_ally then
				local ally_cd = ability:GetSpecialValueFor("ally_cooldown")
				local cur_cd = ability:GetCooldownTime()
				ability:EndCooldown()
				ability:StartCooldown(cur_cd * ally_cd)
			end
		end
		return
	end

	if self.has_destination and not self.motion_interrupted then
		local position = self.parent:GetAbsOrigin()
		position.x = self.final_loc.x
		position.y = self.final_loc.y
		self.parent:SetAbsOrigin(position)
	end

	local position = self.parent:GetAbsOrigin()
	position.z = GetGroundHeight(position, self.parent)
	self.parent:SetAbsOrigin(position)
	self:EndTransition()
end

modifier_sans_e_stun = class({})
function modifier_sans_e_stun:IsDebuff() return true end
function modifier_sans_e_stun:IsHidden() return true end
function modifier_sans_e_stun:IsPurgable() return false end
function modifier_sans_e_stun:IsPurgeException() return false end
function modifier_sans_e_stun:IsStunDebuff() return true end

function modifier_sans_e_stun:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

function modifier_sans_e_stun:GetOverrideAnimation()
	return ACT_DOTA_FLAIL
end

function modifier_sans_e_stun:OnCreated()
	if IsServer() then
		FindClearSpaceForUnit(self:GetParent(), self:GetParent():GetAbsOrigin(), true)
	end
end

function modifier_sans_e_stun:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		if IsValid(parent) and parent:IsAlive() then
			FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
		end
	end
end

function modifier_sans_e_stun:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
	}
end

modifier_sans_e_root = class({})
function modifier_sans_e_root:IsDebuff() return false end
function modifier_sans_e_root:IsHidden() return true end
function modifier_sans_e_root:IsPurgable() return false end
function modifier_sans_e_root:IsPurgeException() return false end

function modifier_sans_e_root:CheckState()
	return {
		[MODIFIER_STATE_ROOTED] = true,
	}
end

modifier_sans_pathing = class({})
function modifier_sans_pathing:IsDebuff() return false end
function modifier_sans_pathing:IsHidden() return true end
function modifier_sans_pathing:IsPurgable() return false end
function modifier_sans_pathing:IsPurgeException() return false end

function modifier_sans_pathing:CheckState()
	return {
		[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
	}
end

function modifier_sans_pathing:OnCreated()
	if not IsServer() then return end
	FindClearSpaceForUnit(self:GetParent(), self:GetParent():GetAbsOrigin(), true)
end

function modifier_sans_pathing:OnDestroy()
	if not IsServer() then return end
	FindClearSpaceForUnit(self:GetParent(), self:GetParent():GetAbsOrigin(), true)
end

modifier_sans_e_thinker_orange = class({})

function modifier_sans_e_thinker_orange:IsHidden() return true end
function modifier_sans_e_thinker_orange:IsPurgable() return false end

function modifier_sans_e_thinker_orange:OnCreated()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(caster, ability) then
        self:Destroy()
        return
    end
    self.team = caster:GetTeamNumber()
    self.damage_type = ability:GetAbilityDamageType()
    self.radius = ability:GetSpecialValueFor( "impact_radius" )
    self.dps_pct = ability:GetSpecialValueFor( "dps_pct" )
    self.interval = 0.25
    self:StartIntervalThink(self.interval)
    self.enemy_data = {}
end

function modifier_sans_e_thinker_orange:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent, caster) then
        self:Destroy()
        return
    end
    local ability = self:GetAbility()
    local damage_table = {
        attacker = caster,
        damage_type = self.damage_type,
        ability = IsValid(ability) and ability or nil
    }

    local enemies = FindUnitsInRadius( self.team, parent:GetAbsOrigin(), nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )
    for _, enemy in pairs( enemies ) do
        if IsValid(enemy) and enemy:IsAlive() then
            local current_pos = enemy:GetAbsOrigin()
            if not self.enemy_data[enemy] then
                self.enemy_data[enemy] = {
                    last_pos = current_pos,
                    stationary_time = 0
                }
            else
                local data = self.enemy_data[enemy]
                local distance = (current_pos - data.last_pos):Length2D()
                if distance < 50 then
                    data.stationary_time = data.stationary_time + self.interval
                    if data.stationary_time >= 0.5 then
                        Cosmetics.PlayBoneHit(caster, enemy)
                        damage_table.victim = enemy
                        damage_table.damage = enemy:GetMaxHealth() * self.dps_pct * 0.01
                        ApplyDamage(damage_table)
                        data.stationary_time = data.stationary_time - 0.5
                    end
                else
                    data.stationary_time = 0
                    data.last_pos = current_pos
                end
            end
        end
    end
    for enemy, _ in pairs( self.enemy_data ) do
        if not IsValid(enemy) or not enemy:IsAlive() or (enemy:GetAbsOrigin() - parent:GetAbsOrigin()):Length2D() > self.radius then
            self.enemy_data[enemy] = nil
        end
    end
end

modifier_sans_e_thinker_blue = class({})

function modifier_sans_e_thinker_blue:IsHidden() return true end
function modifier_sans_e_thinker_blue:IsPurgable() return false end

function modifier_sans_e_thinker_blue:OnCreated()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(caster, ability) then
        self:Destroy()
        return
    end
    self.team = caster:GetTeamNumber()
    self.damage_type = ability:GetAbilityDamageType()
    self.radius = ability:GetSpecialValueFor( "impact_radius" )
    self.dps_pct = ability:GetSpecialValueFor( "dps_pct" )
    self.interval = 0.5
    self:StartIntervalThink( self.interval )
end

function modifier_sans_e_thinker_blue:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent, caster) then
        self:Destroy()
        return
    end
    local ability = self:GetAbility()

    local enemies = FindUnitsInRadius( self.team, parent:GetAbsOrigin(), nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )

    local damage_table = {
        attacker = caster,
        damage_type = self.damage_type,
        ability = IsValid(ability) and ability or nil,
    }
    for _, enemy in pairs(enemies) do
        if IsValid(enemy) and enemy:IsAlive() and enemy:IsMoving() then
            Cosmetics.PlayBoneHit(caster, enemy)
            damage_table.victim = enemy
            damage_table.damage = enemy:GetMaxHealth() * self.dps_pct * 0.01
            ApplyDamage(damage_table)
        end
    end
end
