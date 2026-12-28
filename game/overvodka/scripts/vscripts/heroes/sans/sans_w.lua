local Cosmetics = require("heroes/sans/sans_cosmetics")

sans_w = class({})

function sans_w:Precache(context)
    PrecacheResource("particle", "particles/error_sans/sans_wall.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_wall_w.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_arcana.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_w.vpcf", context)
	PrecacheResource("particle", "particles/sans_wall_w_arcana.vpcf", context)
	PrecacheResource("particle", "particles/ui_mouseactions/custom_range_finder_cone_dual.vpcf", context)
end

LinkLuaModifier( "modifier_sans_w_thinker", "heroes/sans/sans_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_sans_w_walk_thinker", "heroes/sans/sans_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_sans_w_bone_thinker", "heroes/sans/sans_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_sans_w_walk", "heroes/sans/sans_w", LUA_MODIFIER_MOTION_NONE )

local function GetWallBounceDirection(position, start_pos, end_pos, fallback_origin)
	local wall = end_pos - start_pos
	wall.z = 0
	local wall_length_squared = wall:Dot(wall)
	if wall_length_squared < 0.001 then
		local fb = position - fallback_origin
		fb.z = 0
		return fb:Length2D() > 0.001 and fb:Normalized() or Vector(1, 0, 0)
	end

	local to_position = position - start_pos
	to_position.z = 0
	local progress = math.max(0, math.min(1, to_position:Dot(wall) / wall_length_squared))
	local direction = position - (start_pos + wall * progress)
	direction.z = 0

	if direction:Length2D() < 0.001 then
		direction = Vector(-wall.y, wall.x, 0)
		local away_from_caster = position - fallback_origin
		away_from_caster.z = 0
		if direction:Dot(away_from_caster) < 0 then
			direction = -direction
		end
	end

	return direction:Normalized()
end

local function ApplyWallKnockback(caster, ability, unit, start_pos, end_pos, distance)
	local direction = GetWallBounceDirection(unit:GetAbsOrigin(), start_pos, end_pos, caster:GetAbsOrigin())
	FindClearSpaceForUnit(unit, unit:GetAbsOrigin(), true)
	local center = unit:GetAbsOrigin() - direction

	unit:AddNewModifier(caster, ability, "modifier_knockback", {
		center_x = center.x,
		center_y = center.y,
		center_z = center.z,
		duration = 0.3,
		knockback_duration = 0.3,
		knockback_distance = distance,
		knockback_height = 50,
	})
end

function sans_w:IsDualVectorDirection()
	local facet_square = self:GetSpecialValueFor("facet_square") or 0
	if facet_square > 0 then
		return false
	end
	return true
end

function sans_w:GetBehavior()
    if self:GetSpecialValueFor("facet_square") > 0 then
        return DOTA_ABILITY_BEHAVIOR_POINT
    end

    return DOTA_ABILITY_BEHAVIOR_POINT + DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING
end

function sans_w:GetAbilityTextureName()
    return Cosmetics.Texture(self:GetCaster(), "sans_w")
end

function sans_w:GetVectorTargetRange()
    return self:GetSpecialValueFor("fissure_range")
end

function sans_w:OnAbilityPhaseStart()
	if IsServer() then
		EmitSoundOn("sans_encount", self:GetCaster())
	end
	return true
end

function sans_w:CreateWallLine( start_pos, end_pos, damage, duration, radius, stun_duration, damagedUnits )
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local team = caster:GetTeamNumber()

    local block_width   = 24
    local block_delta   = 8.25
    local block_spacing = (block_delta + 2*block_width)
    local startingOffset = (block_delta + block_width) * 0.5

    local wall_vector = end_pos - start_pos
    wall_vector.z = 0
    local total_distance = wall_vector:Length2D()
    if total_distance <= 0 then return end

    local dir = wall_vector:Normalized()

    local blocks = math.floor( total_distance / block_spacing )
    local block_pos = startingOffset

    for i = 1, blocks do
        local block_vec = start_pos + dir * block_pos

        local blocker = CreateModifierThinker(
            caster,
            self,
            "modifier_sans_w_thinker",
            { duration = duration },
            block_vec,
            team,
            true
        )
        if blocker and not blocker:IsNull() then
            blocker:SetHullRadius( block_width )
        end

        block_pos = block_pos + block_spacing
    end

    local units = FindUnitsInLine(
        team,
        start_pos,
        end_pos,
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_BOTH,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        0
    )

    local damageTable = {
        attacker    = caster,
        damage      = damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability     = self,
    }

    for _, unit in pairs(units) do
        if unit and not unit:IsNull() then
            local entid = unit:entindex()
            if not damagedUnits[entid] then
                if unit:GetTeamNumber() ~= team then
                    damageTable.victim = unit

                    unit:AddNewModifier(
                        caster,
                        self,
                        "modifier_generic_stunned_lua",
                        { duration = stun_duration }
                    )

                    ApplyWallKnockback(caster, self, unit, start_pos, end_pos, 50)

                    Cosmetics.PlayBoneHit(caster, unit)
                    ApplyDamage(damageTable)
                else
                    FindClearSpaceForUnit(unit, unit:GetAbsOrigin(), true)
                end

                damagedUnits[entid] = true
            end
        end
    end

    self:PlayEffects( start_pos, end_pos, duration, true )
    if self:GetSpecialValueFor("facet_walk") == 1 then
        CreateModifierThinker(
            caster, self, "modifier_sans_w_walk_thinker",
            {
                duration = duration,
                start_x = start_pos.x, start_y = start_pos.y,
                end_x = end_pos.x, end_y = end_pos.y,
            },
            start_pos, team, false
        )
    end

    if caster:HasModifier("modifier_sans_r") then
        CreateModifierThinker(
            caster,
            self,
            "modifier_sans_w_bone_thinker",
            {
                duration    = duration,
                start_pos_x = start_pos.x,
                start_pos_y = start_pos.y,
                start_pos_z = start_pos.z,
                end_pos_x   = end_pos.x,
                end_pos_y   = end_pos.y,
                end_pos_z   = end_pos.z,
                direction_x = dir.x,
                direction_y = dir.y,
            },
            start_pos,
            team,
            false
        )
    end
end

function sans_w:CastFacetSquare( caster, center )
    if not IsServer() then return end
    if not caster or caster:IsNull() then return end

    local damage        = self:GetSpecialValueFor("damage")
    local duration      = self:GetSpecialValueFor("fissure_duration")
    local radius        = self:GetSpecialValueFor("fissure_radius")
    local stun_duration = self:GetSpecialValueFor("stun_duration")
    local square_size   = self:GetSpecialValueFor("square_size_facet")

    local damagedUnits = {}

    local caster_origin = caster:GetAbsOrigin()
    local main_dir = caster_origin - center
    main_dir.z = 0

    if main_dir:Length2D() < 1 then
        main_dir = caster:GetForwardVector()
        main_dir.z = 0
    end

    main_dir = main_dir:Normalized()
    local perp_dir = Vector(-main_dir.y, main_dir.x, 0):Normalized()

    local half_side = square_size * 0.5

    local extra_len = 64
    local half_len  = half_side + extra_len

    local side1_center = center + perp_dir * half_side
    local side2_center = center - perp_dir * half_side
    local side3_center = center + main_dir * half_side
    local side4_center = center - main_dir * half_side

    local s1_start = side1_center - main_dir * half_len
    local s1_end   = side1_center + main_dir * half_len
    self:CreateWallLine(s1_start, s1_end, damage, duration, radius, stun_duration, damagedUnits)

    local s2_start = side2_center - main_dir * half_len
    local s2_end   = side2_center + main_dir * half_len
    self:CreateWallLine(s2_start, s2_end, damage, duration, radius, stun_duration, damagedUnits)

    local s3_start = side3_center - perp_dir * half_len
    local s3_end   = side3_center + perp_dir * half_len
    self:CreateWallLine(s3_start, s3_end, damage, duration, radius, stun_duration, damagedUnits)

    local s4_start = side4_center - perp_dir * half_len
    local s4_end   = side4_center + perp_dir * half_len
    self:CreateWallLine(s4_start, s4_end, damage, duration, radius, stun_duration, damagedUnits)
end


function sans_w:OnSpellStart()
	if not IsServer() then return end

	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local facet_square = self:GetSpecialValueFor("facet_square") or 0
	if facet_square <= 0 then
		return
	end

	local center = self:GetCursorPosition()
	self:CastFacetSquare(caster, center)
	FindClearSpaceForUnit( caster, caster:GetAbsOrigin(), true )
end

function sans_w:OnVectorCastStart(vStartLocation, direction_new)
	local caster = self:GetCaster()
	local center = self:GetVectorPosition()
	if self:GetSpecialValueFor("facet_square") > 0 then
		return
	end
	local target_point = center + direction_new
	local direction = (target_point - center)
	direction.z = 0
	local caster_origin = caster:GetAbsOrigin()
    if (caster_origin.x == vStartLocation.x and caster_origin.y == vStartLocation.y) or direction:Length2D() < 0.001 then
        vStartLocation = caster_origin + caster:GetForwardVector() * 50
        direction = caster:GetForwardVector()
        direction.z = 0
    end
	direction = direction:Length2D() > 0.001 and direction:Normalized() or Vector(1, 0, 0)
	local damage = self:GetSpecialValueFor("damage")
	local total_distance = self:GetCastRange(center, caster)
	local half_distance = total_distance / 2
	local duration = self:GetSpecialValueFor("fissure_duration")
	local radius = self:GetSpecialValueFor("fissure_radius")
	local stun_duration = self:GetSpecialValueFor("stun_duration")
	local block_width = 24
	local block_delta = 8.25
	local block_spacing = (block_delta + 2*block_width)
	local startingOffset = (block_delta + block_width) * 0.5
	local wall_extent = half_distance + startingOffset
	local wall_start = center - direction * wall_extent
	local wall_end = center + direction * wall_extent
	local damagedUnits = {}
	local directions = { direction, -direction }
	for _, currDirection in ipairs(directions) do
		local block_pos = startingOffset
		local start_pos = center + currDirection * block_pos
		local wall_vector = currDirection * half_distance
		local blocks = math.floor( half_distance / block_spacing )
		for i = 1, blocks do
			local block_vec = center + currDirection * block_pos
			local blocker = CreateModifierThinker(
				caster, 
				self,
				"modifier_sans_w_thinker",
				{ duration = duration },
				block_vec,
				caster:GetTeamNumber(),
				true
			)
			if blocker and not blocker:IsNull() then
				blocker:SetHullRadius( block_width )
			end
			block_pos = block_pos + block_spacing
		end
		local end_pos = start_pos + wall_vector
		local units = FindUnitsInLine(
			caster:GetTeamNumber(),
			start_pos,
			end_pos,
			nil,
			radius,
			DOTA_UNIT_TARGET_TEAM_BOTH,
			DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			0
		)

		local damageTable = {
			attacker = caster,
			damage = damage,
			damage_type = DAMAGE_TYPE_MAGICAL,
			ability = self,
		}

		for _, unit in pairs(units) do
			if IsValid(unit) and unit:IsAlive() and not damagedUnits[unit:entindex()] then
				local entid = unit:entindex()
				if unit:GetTeamNumber() ~= caster:GetTeamNumber() then
					damageTable.victim = unit
					unit:AddNewModifier(
						caster, 
						self,
						"modifier_generic_stunned_lua",
						{ duration = stun_duration }
					)
					ApplyWallKnockback(caster, self, unit, wall_start, wall_end, 150)
					Cosmetics.PlayBoneHit(caster, unit)
					ApplyDamage(damageTable)
				else
					FindClearSpaceForUnit(unit, unit:GetAbsOrigin(), true)
				end
				damagedUnits[entid] = true
			end
		end
		self:PlayEffects( start_pos, end_pos, duration, currDirection == direction )
		if caster:HasModifier("modifier_sans_r") then
			CreateModifierThinker(
				caster,
				self,
				"modifier_sans_w_bone_thinker",
				{
					duration = duration,
					start_pos_x = start_pos.x,
					start_pos_y = start_pos.y,
					start_pos_z = start_pos.z,
					end_pos_x = end_pos.x,
					end_pos_y = end_pos.y,
					end_pos_z = end_pos.z,
					direction_x = currDirection.x,
					direction_y = currDirection.y,
				},
				start_pos,
				caster:GetTeamNumber(),
				false
			)
		end
	end
	if self:GetSpecialValueFor("facet_walk") == 1 then
		CreateModifierThinker(
			caster, self, "modifier_sans_w_walk_thinker",
			{
				duration = duration,
				start_x = wall_start.x, start_y = wall_start.y,
				end_x = wall_end.x, end_y = wall_end.y,
			},
			center, caster:GetTeamNumber(), false
		)
	end
end

function sans_w:PlayEffects( start_pos, end_pos, duration, play_sound )
	local caster = self:GetCaster()
	local particle_cast = Cosmetics.Select(caster, "particles/sans_wall.vpcf", "particles/sans_wall_arcana.vpcf", "particles/error_sans/sans_wall.vpcf")
	local effect_cast = ParticleManager:CreateParticle(particle_cast, PATTACH_WORLDORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast, 0, start_pos )
	ParticleManager:SetParticleControl( effect_cast, 1, end_pos )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( duration, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	if play_sound ~= false then
		local sound_cast_2 = Cosmetics.Select(caster, "sans_w_wall", "sans_w_wall_arcana", "sans_w_wall_error")
		EmitSoundOnLocationWithCaster( (start_pos + end_pos) * 0.5, sound_cast_2, caster )
	end
end

modifier_sans_w_thinker = class({})

function modifier_sans_w_thinker:IsHidden() return true end
function modifier_sans_w_thinker:IsPurgable() return false end

modifier_sans_w_walk_thinker = class({})
function modifier_sans_w_walk_thinker:IsHidden() return true end
function modifier_sans_w_walk_thinker:IsPurgable() return false end

function modifier_sans_w_walk_thinker:OnCreated(kv)
    if not IsServer() then return end
    self.ax = kv and kv.start_x or 0
    self.ay = kv and kv.start_y or 0
    self.bx = kv and kv.end_x or 0
    self.by = kv and kv.end_y or 0
    self.radius_sq = 150 * 150
    self:StartIntervalThink(0.1)
end

function modifier_sans_w_walk_thinker:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) or not caster:IsAlive() then
        self:Destroy()
        return
    end
    local pos = caster:GetAbsOrigin()
    local vx, vy = self.bx - self.ax, self.by - self.ay
    local wx, wy = pos.x - self.ax, pos.y - self.ay
    local len_sq = vx * vx + vy * vy
    local t = len_sq > 0.001 and math.max(0, math.min(1, (wx * vx + wy * vy) / len_sq)) or 0
    local dx = pos.x - (self.ax + vx * t)
    local dy = pos.y - (self.ay + vy * t)
    if (dx * dx + dy * dy) <= self.radius_sq then
        local ab = self:GetAbility()
        caster:AddNewModifier(caster, IsValid(ab) and ab or nil, "modifier_sans_w_walk", { duration = 0.15 })
    end
end

modifier_sans_w_bone_thinker = class({})

function modifier_sans_w_bone_thinker:IsHidden() return true end
function modifier_sans_w_bone_thinker:IsPurgable() return false end

function modifier_sans_w_bone_thinker:OnCreated(params)
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(caster, ability) then
        self:Destroy()
        return
    end
    local ult_mod = caster:FindModifierByName("modifier_sans_r")
    local sans_r = caster:FindAbilityByName("sans_r") or (ult_mod and not ult_mod:IsNull() and ult_mod:GetAbility() or nil)
    if not IsValid(sans_r) then
        self:Destroy()
        return
    end
    self.team = caster:GetTeamNumber()
    self.start_pos = Vector(params.start_pos_x, params.start_pos_y, params.start_pos_z)
    self.end_pos = Vector(params.end_pos_x, params.end_pos_y, params.end_pos_z)
    self.wall_direction = Vector(params.direction_x, params.direction_y, 0):Normalized()
    self.perpendicular = Vector(-self.wall_direction.y, self.wall_direction.x, 0):Normalized()
    self.damage_mini = sans_r:GetSpecialValueFor("damage_mini")
    self.duration = sans_r:GetSpecialValueFor("ministun")
    self.radius = 200
    self.interval = 0.2
    if ability:GetSpecialValueFor("facet_square") > 0 then
        self.interval = self.interval * 2
    end
    self:StartIntervalThink(self.interval)
end

function modifier_sans_w_bone_thinker:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then
        self:Destroy()
        return
    end
    local wall_length = (self.end_pos - self.start_pos):Length2D()
    local random_progress = RandomFloat(0, wall_length)
    local base_pos = self.start_pos + self.wall_direction * random_progress

    local offset_direction = self.perpendicular
    if RandomInt(0, 1) == 1 then
        offset_direction = -offset_direction
    end
    local offset_distance = RandomFloat(50, 250)
    local spawn_pos = base_pos + offset_direction * offset_distance
    spawn_pos = GetGroundPosition(spawn_pos, nil)

    local enemies = FindUnitsInRadius(
        self.team,
        spawn_pos,
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )

    local ability = self:GetAbility()
    local safe_ability = IsValid(ability) and ability or nil
    local damage_table = {
        attacker = caster,
        damage = self.damage_mini,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = safe_ability
    }
    local stun_kv = { duration = self.duration }
    for _, enemy in pairs(enemies) do
        if IsValid(enemy) and enemy:IsAlive() then
            Cosmetics.PlayBoneHit(caster, enemy)
            damage_table.victim = enemy
            ApplyDamage(damage_table)
            if IsValid(enemy) and enemy:IsAlive() then
                enemy:AddNewModifier(caster, safe_ability, "modifier_generic_stunned_lua", stun_kv)
            end
        end
    end

    local particle_cast = Cosmetics.Select(caster, "particles/sans_wall_w.vpcf", "particles/sans_wall_w_arcana.vpcf", "particles/error_sans/sans_wall_w.vpcf")
    local effect_cast = ParticleManager:CreateParticle(particle_cast, PATTACH_WORLDORIGIN, caster)
    ParticleManager:SetParticleControl( effect_cast, 0, spawn_pos + Vector(20,20,0) )
    ParticleManager:SetParticleControl( effect_cast, 1, spawn_pos + Vector(-20,-20,0) )
    ParticleManager:SetParticleControl( effect_cast, 2, Vector( 1, 0, 0 ) )
    ParticleManager:ReleaseParticleIndex( effect_cast )
end

modifier_sans_w_walk = class({})
function modifier_sans_w_walk:IsHidden() return true end
function modifier_sans_w_walk:IsPurgable() return false end
function modifier_sans_w_walk:CheckState()
	return {
		[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
	}
end
