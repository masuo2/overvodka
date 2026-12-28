LinkLuaModifier( "modifier_prince_r", "heroes/prince/prince_r", LUA_MODIFIER_MOTION_NONE  )
LinkLuaModifier( "modifier_prince_r_thinker", "heroes/prince/prince_r", LUA_MODIFIER_MOTION_HORIZONTAL  )
LinkLuaModifier( "modifier_prince_r_slow", "heroes/prince/prince_r", LUA_MODIFIER_MOTION_NONE  )

prince_r = class({})

local function clamp01(x) return math.max(0, math.min(1, x or 0)) end

local function hex_to_rgb(hex)
    hex = hex:gsub("#","")
    return tonumber(hex:sub(1,2),16),
           tonumber(hex:sub(3,4),16),
           tonumber(hex:sub(5,6),16)
end

local function lerp(a,b,t) return a + (b - a) * t end

local function gradient_rgb(t)
    t = clamp01(t)
    local stops = {
        {0.00, "b91f74"},
        {0.25, "932F73"},
        {0.45, "E44757"},
        {0.70, "FF8B5A"},
        {0.90, "FFD196"},
        {1.00, "FFF2DE"},
    }

    if t <= stops[1][1] then
        local r, g, b = hex_to_rgb(stops[1][2])
        return Vector(r, g, b)
    end
    if t >= stops[#stops][1] then
        local r, g, b = hex_to_rgb(stops[#stops][2])
        return Vector(r, g, b)
    end

    for i = 1, #stops-1 do
        local p0, c0 = stops[i][1], stops[i][2]
        local p1, c1 = stops[i+1][1], stops[i+1][2]
        if t >= p0 and t <= p1 then
            local local_t = (t - p0) / (p1 - p0)
            local r0,g0,b0 = hex_to_rgb(c0)
            local r1,g1,b1 = hex_to_rgb(c1)
            local r = math.floor(lerp(r0, r1, local_t) + 0.5)
            local g = math.floor(lerp(g0, g1, local_t) + 0.5)
            local b = math.floor(lerp(b0, b1, local_t) + 0.5)
            return Vector(r,g,b)
        end
    end

    local r, g, b = hex_to_rgb(stops[#stops][2])
    return Vector(r, g, b)
end

function prince_r:IsStealable()
    return false
end

function prince_r:Precache( context )
	PrecacheResource( "particle", "particles/heroes/queen_of_pain/amir4an_queen_of_pain_god/amir4an_queen_of_pain_god_ultimate_precast_ambient.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/queen_of_pain/amir4an_queen_of_pain_god/amir4an_queen_of_pain_god_scream_v2_ambient.vpcf", context )
end

function prince_r:OnAbilityPhaseStart()
	if not IsServer() then return true end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return false end
	if self.pcf then
		ParticleManager:DestroyParticle(self.pcf, false)
		ParticleManager:ReleaseParticleIndex(self.pcf)
		self.pcf = nil
	end
	EmitSoundOn("prince_r_cast", caster)
	self.pcf = ParticleManager:CreateParticle("particles/heroes/queen_of_pain/amir4an_queen_of_pain_god/amir4an_queen_of_pain_god_ultimate_precast_ambient.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
	ParticleManager:SetParticleControl(self.pcf, 0, caster:GetAbsOrigin())
	ParticleManager:SetParticleControl(self.pcf, 1, caster:GetAbsOrigin())
	ParticleManager:SetParticleControl(self.pcf, 26, Vector(250,0,0))
	ParticleManager:SetParticleControl(self.pcf, 27, Vector(255,63,0))
	return true
end

function prince_r:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		StopSoundOn("prince_r_cast", caster)
	end
	if self.pcf then
		ParticleManager:DestroyParticle(self.pcf, false)
		ParticleManager:ReleaseParticleIndex(self.pcf)
		self.pcf = nil
	end
end

function prince_r:Spawn()
	if not IsServer() then return end
	if IsInToolsMode() then
		self:SetLevel(1)
	end
end

function prince_r:OnSpellStart()
	if not IsServer() then return end
	if self.pcf then
		ParticleManager:DestroyParticle(self.pcf, false)
		ParticleManager:ReleaseParticleIndex(self.pcf)
		self.pcf = nil
	end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	caster:AddNewModifier(caster, self, "modifier_prince_r", {duration = self:GetSpecialValueFor("duration")})
end

modifier_prince_r = class({})
function modifier_prince_r:IsHidden() return false end
function modifier_prince_r:IsDebuff() return false end
function modifier_prince_r:IsPurgable() return false end
function modifier_prince_r:IsPurgeException() return false end
function modifier_prince_r:IsStunDebuff() return false end
function modifier_prince_r:RemoveOnDeath() return true end
function modifier_prince_r:DestroyOnExpire() return true end

function modifier_prince_r:OnCreated()
	self.parent = self:GetParent()
	local ability = self:GetAbility()
	self.interval = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "interval" ) or 0.2
	self.turn_speed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "turn_rate" ) or 70
	self.starting_aoe = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "starting_aoe" ) or 100
	self.final_aoe = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "final_aoe" ) or 250
	self.distance = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "distance" ) or 1500
	self.speed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "speed" ) or 1200
	self.incoming_damage_reduction = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "incoming_damage_reduction" ) or 0

	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	EmitSoundOn("prince_r_loop", self.parent)
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		local prince_q = caster:FindAbilityByName("prince_q")
		if prince_q then
			prince_q:SetActivated(false)
		end
	end
	self.target_angle = self.parent:GetAnglesAsVector().y
	self.current_angle = self.target_angle
	self.face_target = true
	self.ability_name = ability:GetAbilityName()

	OvervodkaGameMode:UpdateMute("npc_dota_hero_abaddon", _, _, false, self.ability_name)

	self.start_delay = 0.2
	self.timer = 0
	self.origin = self.parent:GetAbsOrigin()
	self.charge_finish = false
	self:StartIntervalThink( FrameTime() )
end

function modifier_prince_r:OnDestroy()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		local prince_q = caster:FindAbilityByName("prince_q")
		if prince_q then
			prince_q:SetActivated(true)
		end
	end
	if self.parent and not self.parent:IsNull() then
		StopSoundOn("prince_r_loop", self.parent)
		self.parent:Stop()
	end
	if self.ability_name then
		OvervodkaGameMode:UpdateMute("npc_dota_hero_abaddon", _, _, true, self.ability_name)
	end
end

function modifier_prince_r:OnIntervalThink()
	if not IsServer() then return end
	local parent = self.parent
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	if self.start_delay > 0 then
		self.start_delay = self.start_delay - FrameTime()
		return
	end

	self.timer = self.timer + FrameTime()
	local voice_level = tonumber(parent.voice_level) or 0
	if self.timer >= self.interval and voice_level > 0.08 then
		self.timer = 0

		local unit = CreateUnitByName("npc_dota_companion", parent:GetAbsOrigin(), false, nil, nil, caster:GetTeamNumber())
		if unit and not unit:IsNull() then
			local max_life = (self.speed > 0 and (self.distance / self.speed) + 0.5) or 3.0
			local fwd = parent:GetForwardVector()
			unit:AddNewModifier(parent, ability, "modifier_prince_r_thinker", {
				duration = max_life,
				direction_x = fwd.x,
				direction_y = fwd.y,
				direction_z = fwd.z
			})
		end
	end
	self:TurnLogic( FrameTime() )
end

function modifier_prince_r:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_DEBUFF_IMMUNE] = true,
	}
end

function modifier_prince_r:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_DISABLE_TURNING,
		MODIFIER_PROPERTY_MOVESPEED_LIMIT,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
		MODIFIER_PROPERTY_IGNORE_CAST_ANGLE,
	}
end

function modifier_prince_r:GetOverrideAnimation()
	return ACT_DOTA_CAST_GHOST_SHIP
end

function modifier_prince_r:GetOverrideAnimationRate()
	return 0.2
end

function modifier_prince_r:GetModifierMoveSpeed_Limit()
	return 0.1
end

function modifier_prince_r:GetModifierIgnoreCastAngle()
	return 1
end

function modifier_prince_r:GetModifierIncomingDamage_Percentage()
	return self.incoming_damage_reduction or 0
end

function modifier_prince_r:OnOrder( params )
	if not IsServer() then return end
	if params.unit~=self:GetParent() then return end

	if 	params.order_type==DOTA_UNIT_ORDER_MOVE_TO_POSITION then
		if params.new_pos then
			self:SetDirection( params.new_pos )
		end
	elseif
		params.order_type==DOTA_UNIT_ORDER_MOVE_TO_DIRECTION
	then
		if params.new_pos then
			self:SetDirection( params.new_pos )
		end

	elseif 
		params.order_type==DOTA_UNIT_ORDER_MOVE_TO_TARGET or
		params.order_type==DOTA_UNIT_ORDER_ATTACK_TARGET
	then
		if params.target and not params.target:IsNull() then
			self:SetDirection( params.target:GetAbsOrigin() )
		end
	
	elseif
		params.order_type==DOTA_UNIT_ORDER_STOP or 
		params.order_type==DOTA_UNIT_ORDER_HOLD_POSITION
	then
		self:Destroy()
	end	
end

function modifier_prince_r:GetModifierDisableTurning()
	return 1
end

function modifier_prince_r:SetDirection( location )
	if not location or not self.parent or self.parent:IsNull() then return end
	local dir = (location - self.parent:GetAbsOrigin()) * Vector(1,1,0)
	if dir:Length2D() < 1e-3 then return end
	dir = dir:Normalized()
	self.target_angle = VectorToAngles( dir ).y
	self.face_target = false
end

function modifier_prince_r:TurnLogic( dt )
	if self.face_target then return end

	local angle_diff = AngleDiff( self.current_angle, self.target_angle )
	local turn_speed = self.turn_speed*dt

	local sign = -1
	if angle_diff<0 then sign = 1 end

	if math.abs( angle_diff )<1.1*turn_speed then
		self.current_angle = self.target_angle
		self.face_target = true
	else
		self.current_angle = self.current_angle + sign*turn_speed
	end

	local angles = self.parent:GetAnglesAsVector()
	self.parent:SetLocalAngles( angles.x, self.current_angle, angles.z )
end

modifier_prince_r_thinker = class({})
function modifier_prince_r_thinker:IsHidden() return true end
function modifier_prince_r_thinker:IsDebuff() return false end
function modifier_prince_r_thinker:IsPurgable() return false end
function modifier_prince_r_thinker:IsPurgeException() return false end
function modifier_prince_r_thinker:IsStunDebuff() return false end
function modifier_prince_r_thinker:RemoveOnDeath() return true end
function modifier_prince_r_thinker:DestroyOnExpire() return true end

function modifier_prince_r_thinker:OnCreated(data)
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    self.voice_level_raw = clamp01(tonumber(caster.voice_level) or 0)
    local min_v, max_v = 1, 30
    self.voice_exp = min_v * math.pow(max_v / min_v, self.voice_level_raw)
    self.voice_level = self.voice_exp / 50

    self.color = gradient_rgb(self.voice_level_raw)
    self.direction = caster:GetForwardVector()
    self.direction.z = 0
    if self.direction:Length2D() < 1e-3 then
        self.direction = Vector(1, 0, 0)
    else
        self.direction = self.direction:Normalized()
    end

    local mouth = caster:ScriptLookupAttachment("mouth")
    local spawn_origin = mouth > 0 and caster:GetAttachmentOrigin(mouth) or (caster:GetAbsOrigin() + Vector(0, 0, 128))
    parent:SetAbsOrigin(spawn_origin)
    self.start_pos = parent:GetAbsOrigin()
    self.z = self.start_pos.z
    self.direction_left = caster:GetRightVector()
    self.direction_right = self.direction_left * -1
    self.speed = ability:GetSpecialValueFor("speed")
    self.aoe_max = ability:GetSpecialValueFor("final_aoe")
    self.max_range = ability:GetSpecialValueFor("distance")
    self.hit_units = {}

    self.pcf = ParticleManager:CreateParticle("particles/heroes/queen_of_pain/amir4an_queen_of_pain_god/amir4an_queen_of_pain_god_scream_v2_ambient.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(self.pcf, 0, self.start_pos)
    ParticleManager:SetParticleControlForward(self.pcf, 0, self.direction)
    ParticleManager:SetParticleControl(self.pcf, 26, Vector(300, 0, self.voice_exp))
    ParticleManager:SetParticleControl(self.pcf, 27, self.color)
    ParticleManager:SetParticleShouldCheckFoW(self.pcf, false)

    if not self:ApplyHorizontalMotionController() then
        self:Destroy()
        return
    end
end

function modifier_prince_r_thinker:UpdateHorizontalMotion( me, dt )
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    local caster = self:GetCaster()
    if not parent or parent:IsNull() or not ability or ability:IsNull() or not caster or caster:IsNull() then
        self:Destroy()
        return
    end

    local parent_origin = parent:GetAbsOrigin()
    local frame_movement = self.direction * self.speed * dt
    local new_pos = parent_origin + frame_movement
    if (self.start_pos - new_pos):Length2D() > self.max_range then
        self:Destroy()
        return
    end

    local aoe1 = math.sin(math.min(self:GetElapsedTime() / 2, math.pi/2)) * self.aoe_max + 50
    local aoe2 = self:GetElapsedTime() / FrameTime()
    local aoe = aoe1 + aoe2
    local pont_left = self.direction_left * aoe / 2 + parent_origin
    local direction_right = self.direction_right * aoe / 2 + parent_origin
    local duration = math.max(ability:GetSpecialValueFor("wave_knockback_duration"), 0.1)
    local enemies = FindUnitsInLine(parent:GetTeamNumber(), pont_left, direction_right, nil, 50, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, DOTA_UNIT_TARGET_FLAG_NONE)
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            local entindex = enemy:entindex()
            local is_first_hit = not self.hit_units[entindex]
            self.hit_units[entindex] = true
            enemy:AddNewModifier(caster, ability, "modifier_prince_r_slow", {
                duration = duration,
                direction_x = self.direction.x,
                direction_y = self.direction.y,
                apply_instant = is_first_hit and 1 or 0,
            })
        end
    end

    local next_pos = Vector(new_pos.x, new_pos.y, self.z)
    parent:SetAbsOrigin(next_pos)
    if self.pcf then
        ParticleManager:SetParticleControl(self.pcf, 0, next_pos)
        ParticleManager:SetParticleControlForward(self.pcf, 0, self.direction)
        ParticleManager:SetParticleControl(self.pcf, 26, Vector(aoe / 2, 0, self.voice_level * 50))
    end
end

function modifier_prince_r_thinker:OnHorizontalMotionInterrupted()
    self:Destroy()
end

function modifier_prince_r_thinker:CheckState()
    return {
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_UNTARGETABLE] = true,
    }
end

function modifier_prince_r_thinker:OnDestroy()
    if not IsServer() then return end
    if self.pcf then
        ParticleManager:DestroyParticle(self.pcf, false)
        ParticleManager:ReleaseParticleIndex(self.pcf)
        self.pcf = nil
    end
    local parent = self:GetParent()
    if parent and not parent:IsNull() then
        parent:RemoveHorizontalMotionController(self)
        Timers:CreateTimer(0, function()
            if parent and not parent:IsNull() then
                UTIL_Remove(parent)
            end
        end)
    end
end

modifier_prince_r_slow = class({})
function modifier_prince_r_slow:IsHidden() return true end
function modifier_prince_r_slow:IsDebuff() return true end
function modifier_prince_r_slow:IsPurgable() return false end
function modifier_prince_r_slow:IsPurgeException() return false end
function modifier_prince_r_slow:IsStunDebuff() return false end
function modifier_prince_r_slow:RemoveOnDeath() return true end
function modifier_prince_r_slow:DestroyOnExpire() return true end

function modifier_prince_r_slow:OnCreated(data)
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    data = data or {}
    self.direction = Vector(tonumber(data.direction_x) or 0, tonumber(data.direction_y) or 0, 0)
    self.tick_interval = 0.06
    self.damage_instant = ability:GetSpecialValueFor("damage_instant")
    self.damage_multiplier = ability:GetSpecialValueFor("damage_multiplier")
    self.damage = ability:GetSpecialValueFor("damage") * self.tick_interval
    self.knockback_speed = ability:GetSpecialValueFor("knockback_speed")

    if data.apply_instant == nil or tonumber(data.apply_instant) == 1 then
        local voice_level = clamp01(tonumber(caster.voice_level) or 0)
        ApplyDamage({
            victim = parent,
            attacker = caster,
            damage = self.damage_instant * self.damage_multiplier * voice_level,
            damage_type = DAMAGE_TYPE_PURE,
            ability = ability
        })
    end

    if self:IsNull() or not parent or parent:IsNull() or not parent:IsAlive() then
        return
    end
    self:StartIntervalThink(self.tick_interval)
end

function modifier_prince_r_slow:OnRefresh(data)
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    data = data or {}
    if data.direction_x and data.direction_y then
        self.direction = Vector(tonumber(data.direction_x) or 0, tonumber(data.direction_y) or 0, 0)
    end
    if tonumber(data.apply_instant) == 1 then
        local voice_level = clamp01(tonumber(caster.voice_level) or 0)
        ApplyDamage({
            victim = parent,
            attacker = caster,
            damage = self.damage_instant * self.damage_multiplier * voice_level,
            damage_type = DAMAGE_TYPE_PURE,
            ability = ability
        })
    end
end

function modifier_prince_r_slow:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    if not self.direction or self.direction:Length2D() < 1e-3 then return end
    if math.abs(AngleDiff(VectorAngles(self.direction).y, parent:GetAngles().y)) < 70 then return end

    local frame_movement = self.direction * self.knockback_speed * self.tick_interval

    FindClearSpaceForUnit(parent, parent:GetAbsOrigin() + frame_movement, false)
    ApplyDamage({
        victim = parent,
        attacker = caster,
        damage = self.damage,
        damage_type = DAMAGE_TYPE_PURE,
        ability = ability
    })
end