LinkLuaModifier("modifier_sans_e", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_BOTH)
LinkLuaModifier("modifier_sans_e_stun", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_root", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_caster", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_pathing", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_thinker_orange", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_e_thinker_blue", "heroes/sans/sans_e", LUA_MODIFIER_MOTION_NONE)

sans_e = class({})

function sans_e:Precache(context)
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
	PrecacheResource("particle", "particles/error_sans/error_sans_nets.vpcf", context)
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

function sans_e:OnSpellStart( params )
	local caster = self:GetCaster()
	if caster:HasModifier( "modifier_sans_e_caster" ) then
		if not IsValid(self.target_modifier) then
			caster:RemoveModifierByName("modifier_sans_e_caster")
			return
		end

		EmitSoundOn( "sans_e_start", caster )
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
		end

		local marked_distance = (target_loc - self.target_origin):Length2D()
		if marked_distance > maximum_distance then
			target_loc = self.target_origin + (target_loc - self.target_origin):Normalized() * maximum_distance
		end
		local marker_particle
		if caster:HasArcana() then
			marker_particle = "particles/sans_e_marker_arcana.vpcf"
		else
			marker_particle = "particles/sans_e_marker.vpcf"
		end
		self.telekinesis_marker_pfx = ParticleManager:CreateParticleForTeam( marker_particle, PATTACH_CUSTOMORIGIN, caster, caster:GetTeam() )
		ParticleManager:SetParticleControl( self.telekinesis_marker_pfx, 0, target_loc )
		ParticleManager:SetParticleControl( self.telekinesis_marker_pfx, 1, Vector(3, 0, 0) )
		ParticleManager:SetParticleControl( self.telekinesis_marker_pfx, 2, self.target_origin )
		ParticleManager:SetParticleControl( self.target_modifier.tele_pfx, 1, target_loc )

		self.target_modifier:SetLandingPosition(target_loc)
		self:EndCooldown()
	else
		self.target = self:GetCursorTarget()
		self.target_origin = self.target:GetAbsOrigin()
		local duration
		local is_ally = true
		if self.target:GetTeam() ~= caster:GetTeam() then
			if self.target:TriggerSpellAbsorb( self ) then
				return nil
			end
			if caster:HasArcana() then
				EmitSoundOn( "sans_e_up_arcana", caster )
			else
				EmitSoundOn( "sans_e_up", caster )
			end
			local effect_immune = (self.target.IsDebuffImmune and self.target:IsDebuffImmune()) or self.target:IsMagicImmune()
			if effect_immune then
				return nil
			end
			duration = self:GetSpecialValueFor("enemy_lift_duration") * (1 - self.target:GetStatusResistance())
			self.target:AddNewModifier(caster, self, "modifier_sans_e_stun", { duration = duration })
			is_ally = false
		else
			if caster:HasArcana() then
				EmitSoundOn( "sans_e_up_arcana", caster )
			else
				EmitSoundOn( "sans_e_up", caster )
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
		local particle_name
		if caster:HasArcana() then
			particle_name = "particles/sans_e_arcana.vpcf"
		else
			particle_name = "particles/sans_e.vpcf"
		end
		self.target_modifier.tele_pfx = ParticleManager:CreateParticle( particle_name, PATTACH_CUSTOMORIGIN, caster )
		ParticleManager:SetParticleControlEnt( self.target_modifier.tele_pfx, 0, self.target, PATTACH_POINT_FOLLOW, "attach_hitloc", self.target:GetAbsOrigin(), true )
		ParticleManager:SetParticleControlEnt( self.target_modifier.tele_pfx, 1, self.target, PATTACH_POINT_FOLLOW, "attach_hitloc", self.target:GetAbsOrigin(), true )
		ParticleManager:SetParticleControl( self.target_modifier.tele_pfx, 2, Vector(duration,0,0) )
		self.target_modifier:AddParticle( self.target_modifier.tele_pfx, false, false, 1, false, false )
		caster:AddNewModifier( caster, self, "modifier_sans_e_caster", { duration = duration + FrameTime() } )
		self:EndCooldown()
	end
end

function sans_e:GetAbilityTextureName()
	if self:GetCaster():HasModifier( "modifier_sans_e_caster" ) then
		if self:GetCaster():HasArcana() then
			return "sans_e_2_arcana"
		end
		return "sans_e_2"
	end
	if self:GetCaster():HasArcana() then
		return "sans_e_arcana"
	end
	return "sans_e"
end

function sans_e:GetBehavior()
	if self:GetCaster():HasModifier( "modifier_sans_e_caster" ) then
		return DOTA_ABILITY_BEHAVIOR_POINT
	end
	return DOTA_ABILITY_BEHAVIOR_UNIT_TARGET
end

function sans_e:GetManaCost( target )
	if self:GetCaster():HasModifier( "modifier_sans_e_caster" ) then
		return 0
	else
		return self.BaseClass.GetManaCost(self, target)
	end
end

function sans_e:GetCastRange( location, target )
	if self:GetCaster():HasModifier( "modifier_sans_e_caster" ) then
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
	if ability and ability.telekinesis_marker_pfx then
		ParticleManager:DestroyParticle(ability.telekinesis_marker_pfx, false)
		ParticleManager:ReleaseParticleIndex(ability.telekinesis_marker_pfx)
		ability.telekinesis_marker_pfx = nil
	end
end

-------------------------------------------
modifier_sans_e = class({})
function modifier_sans_e:IsDebuff()
	if self:GetParent():GetTeamNumber() ~= self:GetCaster():GetTeamNumber() then return true end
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
	self.duration = self:GetDuration()
	self.lift_animation = ability:GetSpecialValueFor("lift_animation")
	self.fall_animation = ability:GetSpecialValueFor("fall_animation")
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
		self:CreateErrorSansNets()
	end
end

function modifier_sans_e:SetLandingPosition(position)
	if not IsServer() then return end

	self.horizontal_start = self.parent:GetAbsOrigin()
	self.horizontal_start_time = math.max(self:GetElapsedTime(), self.duration - self.fall_animation)
	self.final_loc = position
	self.has_destination = true
end

function modifier_sans_e:CreateErrorSansNets()
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not caster:HasModifier("modifier_overvodka_store_skin_15") then return end

	local caster_attachments = {
		"attach_attack1",
		"attach_attack2",
		"attack_finger1",
		"attack_finger2",
		"attach_finger3",
		"attach_finger4",
	}

	for i = #caster_attachments, 2, -1 do
		local j = RandomInt(1, i)
		caster_attachments[i], caster_attachments[j] = caster_attachments[j], caster_attachments[i]
	end

	for i = 1, math.min(5, #caster_attachments) do
		local attach_name = caster_attachments[i]
		local particle = ParticleManager:CreateParticle("particles/error_sans/error_sans_nets.vpcf", PATTACH_CUSTOMORIGIN, caster)
		ParticleManager:SetParticleControlEnt(particle, 0, caster, PATTACH_POINT_FOLLOW, attach_name, caster:GetAbsOrigin(), true)
		ParticleManager:SetParticleControlEnt(particle, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin() + Vector(0, 0, RandomInt(-50, 150)), true)
		self:AddParticle(particle, false, false, -1, false, false)
	end
end

function modifier_sans_e:EndTransition()
	if IsServer() then
		if self.transition_end_commenced then
			return nil
		end

		self.transition_end_commenced = true

		local caster = self:GetCaster()
		local parent = self:GetParent()
		local ability = self:GetAbility()
		local ally_cooldown_reduction = ability:GetSpecialValueFor( "ally_cooldown" )
		caster:RemoveModifierByName("modifier_sans_e_caster")
		if ability.target_modifier == self then
			ability.target_modifier = nil
		end
		
		FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
		ResolveNPCPositions(parent:GetAbsOrigin(), 150)

		parent:RemoveModifierByName( "modifier_sans_e_stun" )
		parent:RemoveModifierByName( "modifier_sans_e_root" )

		local parent_pos = parent:GetAbsOrigin()

		local impact_radius = ability:GetSpecialValueFor( "impact_radius" )
		GridNav:DestroyTreesAroundPoint( parent_pos, impact_radius, true )

		local damage = ability:GetSpecialValueFor( "damage" )
		local impact_stun_duration = ability:GetSpecialValueFor( "impact_stun_duration" )
		if caster:HasArcana() then
			parent:EmitSound( "sans_e_down_arcana" )
		else
			parent:EmitSound( "sans_e_down" )
		end
		local landing_particle
		if caster:HasArcana() then
			landing_particle = "particles/sans_e_land_arcana.vpcf"
		else
			landing_particle = "particles/sans_e_land.vpcf"
		end
		local landing_pfx = ParticleManager:CreateParticle(landing_particle, PATTACH_CUSTOMORIGIN, self:GetCaster())
		ParticleManager:SetParticleControl(landing_pfx, 0, parent_pos)
		ParticleManager:SetParticleControl(landing_pfx, 1, parent_pos)
		ParticleManager:ReleaseParticleIndex(landing_pfx)
		self:GetParent():AddNewModifier(caster, self:GetAbility(), "modifier_sans_pathing", { duration = 0.2})
		local enemies = FindUnitsInRadius(caster:GetTeamNumber(), parent_pos, nil, impact_radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
        local damage_table = {
            attacker = caster,
            ability = ability,
            damage = damage,
            damage_type = ability:GetAbilityDamageType(),
        }
		for _,enemy in ipairs(enemies) do
			enemy:AddNewModifier(caster, ability, "modifier_stunned", {duration = impact_stun_duration * (1 - enemy:GetStatusResistance())})
			enemy:AddNewModifier(caster, ability, "modifier_phased", { duration = 2})
			FindClearSpaceForUnit(enemy, enemy:GetAbsOrigin(), true)
            damage_table.victim = enemy
			ApplyDamage(damage_table)
		end
		if caster:HasModifier("modifier_sans_r") then
			local bones_duration = caster:FindAbilityByName("sans_r"):GetSpecialValueFor("bones_dur")
			if self:GetAbility():GetSpecialValueFor("facet_blue") == 1 then
				CreateModifierThinker(
	    			caster,
	    			ability,
	    			"modifier_sans_e_thinker_blue",
	    			{ duration = bones_duration },
	    			parent_pos,
	    			caster:GetTeamNumber(),
	   				false
				)
				self:PlayEffects2(self:GetParent())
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
				self:PlayEffects1(self:GetParent())
			end
		else
			self:PlayEffects(self:GetParent())
		end
		FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
		ability:UseResources(true, false, false, true)
		if self.is_ally then
			local current_cooldown = ability:GetCooldownTime()
			ability:EndCooldown()
			ability:StartCooldown(current_cooldown * ally_cooldown_reduction)
		end
	end
end

function modifier_sans_e:PlayEffects(target)
	local particle_cast = "particles/sans_wall_e.vpcf"
	if self:GetCaster():HasArcana() then
		particle_cast = "particles/sans_wall_e_arcana.vpcf"
	end
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, target )
	ParticleManager:SetParticleControl( effect_cast, 0, target:GetAbsOrigin() + Vector(20,20,0) )
	ParticleManager:SetParticleControl( effect_cast, 1, target:GetAbsOrigin() + Vector(-20,-20,0) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( 1, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_sans_e:PlayEffects1(target)
	local particle_cast = "particles/sans_wall_e_orange.vpcf"
	if self:GetCaster():HasArcana() then
		particle_cast = "particles/sans_wall_e_orange_arcana.vpcf"
	end
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, target )
	ParticleManager:SetParticleControl( effect_cast, 0, target:GetAbsOrigin() + Vector(20,20,0) )
	ParticleManager:SetParticleControl( effect_cast, 1, target:GetAbsOrigin() + Vector(-20,-20,0) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( 3, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_sans_e:PlayEffects2(target)
	local particle_cast = "particles/sans_wall_e_blue.vpcf"
	if self:GetCaster():HasArcana() then
		particle_cast = "particles/sans_wall_e_blue_arcana.vpcf"
	end
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, target )
	ParticleManager:SetParticleControl( effect_cast, 0, target:GetAbsOrigin() + Vector(20,20,0) )
	ParticleManager:SetParticleControl( effect_cast, 1, target:GetAbsOrigin() + Vector(-20,-20,0) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( 3, 0, 0 ) )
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
	if self:GetCaster():HasArcana() then
		return "sans_e_arcana"
	end
	return "sans_e"
end

function modifier_sans_e:OnDestroy()
	if not IsServer() then return end

	self.destroying = true
	self.parent:RemoveHorizontalMotionController(self)
	self.parent:RemoveVerticalMotionController(self)

	if self.motion_failed then
		self.parent:RemoveModifierByName("modifier_sans_e_stun")
		self.parent:RemoveModifierByName("modifier_sans_e_root")
		FindClearSpaceForUnit(self.parent, self.parent:GetAbsOrigin(), true)
		return
	end
	if not self.parent:IsAlive() then return end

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

function modifier_sans_e_stun:onDestroy()
	if IsServer() then
		FindClearSpaceForUnit(self:GetParent(), self:GetParent():GetAbsOrigin(), true)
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
    if IsServer() then
        self.radius = self:GetAbility():GetSpecialValueFor( "impact_radius" )
        self.dps_pct = self:GetAbility():GetSpecialValueFor( "dps_pct" )
        self.interval = 0.25 
        self:StartIntervalThink(self.interval)
        self.enemy_data = {}
    end
end

function modifier_sans_e_thinker_orange:OnIntervalThink()
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    local damage_type = ability:GetAbilityDamageType()
    local damage_table = {
        attacker = caster,
        damage_type = damage_type,
        ability = ability
    }

    local enemies = FindUnitsInRadius( caster:GetTeamNumber(), parent:GetAbsOrigin(), nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )
    for _, enemy in pairs( enemies ) do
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
					EmitSoundOn( "sans_damage", enemy )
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
    for enemy, _ in pairs( self.enemy_data ) do
        if not enemy:IsAlive() or (enemy:GetAbsOrigin() - parent:GetAbsOrigin()):Length2D() > self.radius then
            self.enemy_data[enemy] = nil
        end
    end
end

modifier_sans_e_thinker_blue = class({})

function modifier_sans_e_thinker_blue:IsHidden() return true end
function modifier_sans_e_thinker_blue:IsPurgable() return false end

function modifier_sans_e_thinker_blue:OnCreated()
    if IsServer() then
        self.radius = self:GetAbility():GetSpecialValueFor( "impact_radius" )
        self.dps_pct = self:GetAbility():GetSpecialValueFor( "dps_pct" )
        self.interval = 0.5
        self:StartIntervalThink( self.interval )
    end
end

function modifier_sans_e_thinker_blue:OnIntervalThink()
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()

    local enemies = FindUnitsInRadius( caster:GetTeamNumber(), parent:GetAbsOrigin(), nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )

    local damage_type = ability:GetAbilityDamageType()
    local damage_table = {
        attacker = caster,
        damage_type = damage_type,
        ability = ability,
    }
    for _, enemy in pairs(enemies) do
		if enemy:IsMoving() then
			EmitSoundOn("sans_damage", enemy)
            damage_table.victim = enemy
            damage_table.damage = enemy:GetMaxHealth() * self.dps_pct * 0.01
        	ApplyDamage(damage_table)
		end
    end
end
