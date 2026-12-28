local Cosmetics = require("heroes/sans/sans_cosmetics")

sans_scepter = class({})
LinkLuaModifier("modifier_gaster_blaster_scepter", "heroes/sans/sans_scepter", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_scepter_thinker", "heroes/sans/sans_scepter", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_field", "heroes/sans/sans_scepter", LUA_MODIFIER_MOTION_NONE )

local LASER_HEIGHT_OFFSET = Vector(0, 0, 75)

function sans_scepter:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_POINT + DOTA_ABILITY_BEHAVIOR_AOE
end

function sans_scepter:GetAOERadius()
    return self:GetSpecialValueFor("radius") + 50
end

function sans_scepter:GetAbilityTextureName()
	return Cosmetics.Texture(self:GetCaster(), "sans_scepter")
end

function sans_scepter:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/sans_sounds.vsndevts", context)
    PrecacheUnitByNameSync("npc_gaster_blaster", context)
    PrecacheUnitByNameSync("npc_gaster_blaster_arcana", context)
    PrecacheUnitByNameSync("npc_gaster_blaster_error", context)
    Cosmetics.PrecacheBlasterMuzzleFlash(context)
    PrecacheResource("particle", "particles/error_sans/sans_laser_error.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/gaster_blaster_spawn.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_scepter_ground.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_field.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_field_formation.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_monkey_king/monkey_king_furarmy_ring.vpcf", context)
	PrecacheResource("particle", "particles/sans_scepter_ground_arcana.vpcf", context)
    PrecacheResource("particle", "particles/sans_laser_2.vpcf", context)
	PrecacheResource("particle", "particles/sans_laser_2_arcana.vpcf", context)
    PrecacheResource("particle", "particles/sans_field_formation.vpcf", context)
    PrecacheResource("particle", "particles/sans_field.vpcf", context)
	PrecacheResource("particle", "particles/sans_field_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_field_formation_arcana.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf", context)
	PrecacheResource("particle", "particles/gaster_blaster_spawn_arcana.vpcf", context)
end

function sans_scepter:OnAbilityPhaseStart()
	if IsServer() then
		EmitSoundOn("sans_encount", self:GetCaster())
	end
	return true
end

function sans_scepter:OnSpellStart()
	if not IsServer() then return end

	local caster = self:GetCaster()
	if not IsValid(caster) then return end
	local cursor_pos = self:GetCursorPosition()
	local count = self:GetSpecialValueFor("count")
	if count <= 0 then return end
	local radius = self:GetSpecialValueFor("radius")
	local duration = self:GetSpecialValueFor("duration")
	local delay = self:GetSpecialValueFor("blast_delay")
	local laser_length = self:GetSpecialValueFor("laser_length")
	local laser_width = self:GetSpecialValueFor("laser_width")
	local shot_damage = self:GetSpecialValueFor("damage")
	local damage_type = self:GetAbilityDamageType()
	local team = caster:GetTeamNumber()
	local is_arcana = caster:HasArcana()
	local is_error = Cosmetics.IsError(caster)
	local unit_name = Cosmetics.Select(caster, "npc_gaster_blaster", "npc_gaster_blaster_arcana", "npc_gaster_blaster_error")
	local laser_particle_name = is_arcana and "particles/sans_laser_2_arcana.vpcf" or "particles/sans_laser_2.vpcf"
	local shoot_sound = is_arcana and "gaster_blaster_shoot_arcana" or "gaster_blaster_shoot"
	local starting_offsets = {
		Vector(0, radius, 0),
		Vector(0, -radius, 0),
		Vector(radius, 0, 0),
		Vector(-radius, 0, 0),
	}
	local blaster_position = GetGroundPosition(cursor_pos + starting_offsets[RandomInt(1, #starting_offsets)], nil)

	GridNav:DestroyTreesAroundPoint(cursor_pos, radius, true)
	AddFOWViewer(team, cursor_pos, radius + 50, duration, false)
	caster:EmitSound(is_error and "sans_scepter_error" or "sans_scepter")
	if is_arcana then
		caster:EmitSound("sans_scepter_arcana")
	end
	CreateModifierThinker(
		caster,
		self,
		"modifier_sans_field",
		{ radius = radius + 50 },
		cursor_pos,
		team,
		false
	)

	local function CreateBlaster(position, play_shot, play_start)
		if not IsValid(caster) then return end
		local blaster = CreateUnitByName(unit_name, position, false, caster, caster, team)
		if not IsValid(blaster) then return end
		local delta = cursor_pos - position
		delta.z = 0
		local direction = delta:Length2D() > 0.001 and delta:Normalized() or Vector(1, 0, 0)
		blaster:SetForwardVector(direction)
		blaster:AddNewModifier(caster, IsValid(self) and self or nil, "modifier_gaster_blaster_scepter", { quiet = play_start and 0 or 1 })
		blaster:AddNewModifier(caster, nil, "modifier_kill", { duration = delay + 1.2 })

		if is_arcana or is_error then
			local spawn_name = is_error and "particles/error_sans/gaster_blaster_spawn.vpcf" or "particles/gaster_blaster_spawn_arcana.vpcf"
			local spawn_particle = ParticleManager:CreateParticle(spawn_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
			ParticleManager:SetParticleControl(spawn_particle, 0, position)
			ParticleManager:ReleaseParticleIndex(spawn_particle)
		end

		Timers:CreateTimer(delay, function()
			if not IsValid(blaster) or not blaster:IsAlive() then return end
			if not IsValid(caster) then
				blaster:AddNoDraw()
				UTIL_Remove(blaster)
				return
			end

			local laser_origin = blaster:GetAbsOrigin()
			local laser_end = laser_origin + direction * laser_length
			local units = FindUnitsInLine(
				team,
				laser_origin,
				laser_end,
				nil,
				laser_width,
				DOTA_UNIT_TARGET_TEAM_ENEMY,
				DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
				0
			)

			if is_error then
				Cosmetics.PlayErrorLaser(blaster, laser_end, laser_width)
			else
				local particle = ParticleManager:CreateParticle(laser_particle_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
				ParticleManager:SetParticleControl(particle, 9, laser_origin + LASER_HEIGHT_OFFSET)
				ParticleManager:SetParticleControl(particle, 1, laser_end + LASER_HEIGHT_OFFSET)
				ParticleManager:ReleaseParticleIndex(particle)
			end
			if play_shot then
				blaster:EmitSound(is_error and "gaster_blaster_shoot_error_short" or shoot_sound)
			end

			local damage_table = {
				attacker = caster,
				damage = shot_damage,
				damage_type = damage_type,
				ability = IsValid(self) and self or nil,
			}
			for _, unit in ipairs(units) do
				if IsValid(unit) and unit:IsAlive() then
					damage_table.victim = unit
					ApplyDamage(damage_table)
				end
			end

			Timers:CreateTimer(0.5, function()
				if not IsValid(blaster) then return end
				blaster:AddNoDraw()
				UTIL_Remove(blaster)
			end)
		end)
	end

	local total_blasters = count * 2
	local step_angle = 360 / count
	local index = 0
	Timers:CreateTimer(0.15, function()
		if not IsValid(caster) then return nil end
		index = index + 1
		local scheduled_position = blaster_position
		blaster_position = GetGroundPosition(RotatePosition(cursor_pos, QAngle(0, step_angle, 0), blaster_position), nil)
		local play_shot = is_error and ((index - 1) % 3 == 0) or ((index - 1) % 2 == 0)
		local play_start = (not is_error) and ((index - 1) % 2 == 0)
		CreateBlaster(scheduled_position, play_shot, play_start)
		if index >= total_blasters then
			return nil
		end
		return 0.15
	end)

	CreateModifierThinker(caster, self, "modifier_sans_scepter_thinker", { duration = duration, radius = radius }, cursor_pos, team, false)
end

modifier_sans_scepter_thinker = class({})

function modifier_sans_scepter_thinker:OnCreated(kv)
    if not IsServer() then return end
    local radius = kv.radius
	local particle_name = Cosmetics.Select(self:GetCaster(), "particles/units/heroes/hero_monkey_king/monkey_king_furarmy_ring.vpcf", "particles/sans_scepter_ground_arcana.vpcf", "particles/error_sans/sans_scepter_ground.vpcf")
    local attach = Cosmetics.IsError(self:GetCaster()) and PATTACH_WORLDORIGIN or PATTACH_POINT
    local particle = ParticleManager:CreateParticle(particle_name, attach, self:GetParent())
    ParticleManager:SetParticleControl(particle, 0, self:GetParent():GetAbsOrigin())
    ParticleManager:SetParticleControl(particle, 1, Vector(radius+50,1,1))
    self:AddParticle(particle, false, false, -1, false, false)
end

modifier_gaster_blaster_scepter = class({})

function modifier_gaster_blaster_scepter:IsHidden() return true end
function modifier_gaster_blaster_scepter:IsPurgable() return false end

function modifier_gaster_blaster_scepter:OnCreated(kv)
	if not IsServer() or (kv and kv.quiet == 1) or Cosmetics.IsError(self:GetCaster()) then return end
	local caster = self:GetCaster()
	self:GetParent():EmitSound((IsValid(caster) and caster:HasArcana()) and "gaster_blaster_start_arcana" or "gaster_blaster_start")
end

function modifier_gaster_blaster_scepter:CheckState()
	return {
		[MODIFIER_STATE_UNSELECTABLE] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
		[MODIFIER_STATE_NOT_ON_MINIMAP] = true,
	}
end

function modifier_gaster_blaster_scepter:GetEffectName()
    if Cosmetics.IsError(self:GetCaster()) then return end
    return "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf"
end

function modifier_gaster_blaster_scepter:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_sans_field = class({})

function modifier_sans_field:IsHidden()
	return true
end
function modifier_sans_field:IsDebuff()
	return true
end
function modifier_sans_field:IsPurgable()
	return false
end
function modifier_sans_field:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE
end

function modifier_sans_field:OnCreated( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	self.owner = kv.isProvidedByAura~=1

	if IsValid(ability) then
		self.radius = ability:GetSpecialValueFor( "radius" ) + 50
	else
		self.radius = (kv and tonumber(kv.radius)) or 650
	end

	if self.owner then
		if not IsValid(ability) then
			self:Destroy()
			return
		end
		self.delay = ability:GetSpecialValueFor( "formation_time" )
		self.duration = ability:GetSpecialValueFor( "duration" )
		self:SetDuration( self.delay + self.duration, false )
		self.formed = false
		self:StartIntervalThink( self.delay )
		self:PlayEffects1()
	else
		self.aura_origin = Vector( kv.aura_origin_x or 0, kv.aura_origin_y or 0, 0 )
		self.parent = self:GetParent()
		self.width = 100
		self.max_speed = 550
		self.min_speed = 0.1
		self.max_min = self.max_speed-self.min_speed
		self.inside = (self.parent:GetAbsOrigin()-self.aura_origin):Length2D() < self.radius
	end
end

function modifier_sans_field:OnDestroy()
	if not IsServer() then return end
	if self.owner then
		local parent = self:GetParent()
		if IsValid(parent) then
			Timers:CreateTimer(FrameTime(), function()
				if IsValid(parent) then UTIL_Remove(parent) end
			end)
		end
	end
end

function modifier_sans_field:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_LIMIT,
	}
end

function modifier_sans_field:GetModifierMoveSpeed_Limit( params )
	if not IsServer() then return end
	if self.owner then return 0 end
	if not IsValid(self.parent) then return 0 end
	local parent_vector = self.parent:GetAbsOrigin()-self.aura_origin
	parent_vector.z = 0
	local actual_distance = parent_vector:Length2D()
	local parent_direction = actual_distance > 0.001 and parent_vector:Normalized() or Vector(1, 0, 0)
	local wall_distance = actual_distance-self.radius
	local over_walls = false
	if self.inside ~= (wall_distance<0) then
		if math.abs( wall_distance )>self.width then
			self.inside = not self.inside
		else
			over_walls = true
		end
	end	

	wall_distance = math.abs(wall_distance)
	if wall_distance>self.width then return 0 end

	local parent_angle = 0
	if self.inside then
		parent_angle = VectorToAngles(parent_direction).y
	else
		parent_angle = VectorToAngles(-parent_direction).y
	end
	local unit_angle = self:GetParent():GetAnglesAsVector().y
	local wall_angle = math.abs( AngleDiff( parent_angle, unit_angle ) )

	local limit = 0
	if wall_angle<=90 then
		if over_walls then
			limit = self.min_speed
		else
			limit = (wall_distance/self.width)*self.max_min + self.min_speed
		end
	else
		limit = 0
	end

	return limit
end

function modifier_sans_field:OnIntervalThink()
	self:StartIntervalThink( -1 )
	self.formed = true

	self:PlayEffects2()
end

function modifier_sans_field:IsAura()
	return self.owner and self.formed
end

function modifier_sans_field:GetModifierAura()
	return "modifier_sans_field"
end

function modifier_sans_field:GetAuraRadius()
	return self.radius
end

function modifier_sans_field:GetAuraDuration()
	return 0.3
end

function modifier_sans_field:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_sans_field:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_sans_field:GetAuraSearchFlags()
	return 0
end

function modifier_sans_field:PlayEffects1()
	local particle_cast = Cosmetics.Select(self:GetCaster(), "particles/sans_field_formation.vpcf", "particles/sans_field_formation_arcana.vpcf", "particles/error_sans/sans_field_formation.vpcf")
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, self:GetParent() )
	ParticleManager:SetParticleControl( effect_cast, 0, self:GetParent():GetAbsOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( self.radius, 0, 0 ) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( self.delay, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_sans_field:PlayEffects2()
	local particle_cast = Cosmetics.Select(self:GetCaster(), "particles/sans_field.vpcf", "particles/sans_field_arcana.vpcf", "particles/error_sans/sans_field.vpcf")
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, self:GetParent() )
	ParticleManager:SetParticleControl( effect_cast, 0, self:GetParent():GetAbsOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( self.radius, 0, 0 ) )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( self.duration, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end
