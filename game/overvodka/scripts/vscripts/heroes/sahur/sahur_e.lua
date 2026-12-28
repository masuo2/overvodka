LinkLuaModifier( "modifier_sahur_e_thinker", "heroes/sahur/sahur_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_sahur_e_jump", "heroes/sahur/sahur_e", LUA_MODIFIER_MOTION_BOTH )

sahur_e = class({})

function sahur_e:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/sahur_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_earthshaker.vsndevts", context)
	PrecacheResource("particle", "particles/units/heroes/hero_earthshaker/earthshaker_fissure.vpcf", context)
	PrecacheResource("particle", "particles/rubick_fissure.vpcf", context)
	PrecacheResource("particle", "particles/econ/items/earthshaker/deep_magma/deep_magma_default/deep_magma_default_fissure.vpcf", context)
end



function sahur_e:Spawn()
	if not CustomIndicator then return end
	CustomIndicator:RegisterLinear(self, { geometry = function(ability, origin, direction, position)
		local caster = ability:GetCaster()
		if not caster or caster:IsNull() then return end
		local start = origin + direction * (caster:GetHullRadius() + 8.25 + 24)
		return start, start + direction * ability:GetCastRange(position, caster), ability:GetSpecialValueFor("fissure_radius")
	end })
end

function sahur_e:OnAbilityPhaseStart()
	if not IsServer() then return true end
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		EmitSoundOn("sahur_e_start", caster)
	end
	return true
end

function sahur_e:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	local caster = self:GetCaster()
end

function sahur_e:GetBehavior()
	local additive = self:GetSpecialValueFor("jump_end") == 1 and 1099511627776 or 0
	local behavior = tonumber(tostring(self.BaseClass.GetBehavior(self))) or 0
	return behavior + additive
end

function sahur_e:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	local damage = self:GetSpecialValueFor("damage")
	local distance = self:GetCastRange( point, caster )
	if not distance or distance <= 0 then
		distance = self:GetSpecialValueFor("fissure_range")
	end
	local duration = self:GetSpecialValueFor("fissure_duration")
	local radius = self:GetSpecialValueFor("fissure_radius")
	local stun_duration = self:GetSpecialValueFor("stun_duration")
	local block_width = 24
	local block_delta = 8.25
	local origin = caster:GetOrigin()
	local direction = point - origin
	direction.z = 0
	if direction:Length2D() < 1e-3 then
		direction = caster:GetForwardVector()
		direction.z = 0
	end
	if direction:Length2D() < 1e-3 then
		direction = Vector(1, 0, 0)
	end
	direction = direction:Normalized()
	local wall_vector = direction * distance
	local block_spacing = block_delta + 2 * block_width
	local blocks = math.min(math.floor(distance / block_spacing), 60)
	local block_pos = caster:GetHullRadius() + block_delta + block_width
	local start_pos = origin + direction * block_pos

	if duration > 0 then
		for i = 1, blocks do
			local block_vec = origin + direction * block_pos
			local blocker = CreateModifierThinker(
				caster,
				self,
				"modifier_sahur_e_thinker",
				{ duration = duration, emit_sound = (i == 1) and 1 or 0 },
				block_vec,
				caster:GetTeamNumber(),
				true
			)
			if blocker and not blocker:IsNull() then
				blocker:SetHullRadius( block_width )
			end
			block_pos = block_pos + block_spacing
		end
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
	for _,unit in pairs(units) do
		if unit and not unit:IsNull() and unit:IsAlive() then
			if not unit:IsOutOfGame() then
				FindClearSpaceForUnit( unit, unit:GetOrigin(), true )
			end
			if unit:GetTeamNumber() ~= caster:GetTeamNumber() then
				damageTable.victim = unit
				ApplyDamage(damageTable)
				if unit and not unit:IsNull() and unit:IsAlive() and stun_duration > 0 then
					unit:AddNewModifier(
						caster,
						self,
						"modifier_generic_stunned_lua",
						{ duration = stun_duration }
					)
				end
			end
		end
	end
	if self:GetSpecialValueFor("jump_end") == 1 and self:GetAltCastState() and caster:IsAlive() then
		local jump_duration = 0.5
		local jump_height = 150
		local jump_start = caster:GetOrigin()
		local jump_end = end_pos
		caster:AddNewModifier(caster, self, "modifier_sahur_e_jump", {
			duration = jump_duration + 0.1,
			jump_duration = jump_duration,
			jump_height = jump_height,
			start_x = jump_start.x,
			start_y = jump_start.y,
			end_x = jump_end.x,
			end_y = jump_end.y
		})
	end
	self:PlayEffects( start_pos, end_pos, duration )
end

function sahur_e:PlayEffects( start_pos, end_pos, duration )
	local particle_cast = "particles/econ/items/earthshaker/deep_magma/deep_magma_default/deep_magma_default_fissure.vpcf"
	local sound_cast = "sahur_e"
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local effect_cast = ParticleManager:CreateParticle(particle_cast, PATTACH_WORLDORIGIN, caster)
	ParticleManager:SetParticleControl( effect_cast, 0, start_pos )
	ParticleManager:SetParticleControl( effect_cast, 1, end_pos )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( duration, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOnLocationWithCaster( start_pos, sound_cast, caster )
	EmitSoundOnLocationWithCaster( end_pos, sound_cast, caster )
end


modifier_sahur_e_jump = class({})

function modifier_sahur_e_jump:IsHidden() return true end
function modifier_sahur_e_jump:IsPurgable() return false end
function modifier_sahur_e_jump:GetMotionPriority() return DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST end

function modifier_sahur_e_jump:OnCreated(kv)
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then
		self:Destroy()
		return
	end
	local origin = parent:GetAbsOrigin()
	local start_x = tonumber(kv and kv.start_x) or origin.x
	local start_y = tonumber(kv and kv.start_y) or origin.y
	local end_x = tonumber(kv and kv.end_x) or origin.x
	local end_y = tonumber(kv and kv.end_y) or origin.y
	self.jump_duration = math.max(tonumber(kv and kv.jump_duration) or 0.5, 0.05)
	self.jump_height = tonumber(kv and kv.jump_height) or 150
	self.start_pos = GetGroundPosition(Vector(start_x, start_y, 0), parent)
	self.end_pos = GetGroundPosition(Vector(end_x, end_y, 0), parent)
	self.elapsed_time = 0
	self.horizontal_interrupted = false
	self.vertical_interrupted = false
	if self:ApplyHorizontalMotionController() == false then
		self:Destroy()
		return
	end
	if self:ApplyVerticalMotionController() == false then
		self:Destroy()
		return
	end
end

function modifier_sahur_e_jump:OnRefresh(kv)
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then
		self:Destroy()
		return
	end
	local origin = parent:GetAbsOrigin()
	local start_x = tonumber(kv and kv.start_x) or origin.x
	local start_y = tonumber(kv and kv.start_y) or origin.y
	local end_x = tonumber(kv and kv.end_x) or origin.x
	local end_y = tonumber(kv and kv.end_y) or origin.y
	self.jump_duration = math.max(tonumber(kv and kv.jump_duration) or 0.5, 0.05)
	self.jump_height = tonumber(kv and kv.jump_height) or 150
	self.start_pos = GetGroundPosition(Vector(start_x, start_y, 0), parent)
	self.end_pos = GetGroundPosition(Vector(end_x, end_y, 0), parent)
	self.elapsed_time = 0
	self.horizontal_interrupted = false
	self.vertical_interrupted = false
end

function modifier_sahur_e_jump:UpdateHorizontalMotion(me, dt)
	if not IsServer() then return end
	if not me or me:IsNull() or not me:IsAlive() then
		self:Destroy()
		return
	end
	self.elapsed_time = self.elapsed_time + dt
	local progress = math.min(self.elapsed_time / self.jump_duration, 1)
	local newPos = self.start_pos + (self.end_pos - self.start_pos) * progress
	local currentPos = me:GetAbsOrigin()
	me:SetAbsOrigin(Vector(newPos.x, newPos.y, currentPos.z))
end

function modifier_sahur_e_jump:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION
	}
end

function modifier_sahur_e_jump:GetOverrideAnimation()
	return ACT_DOTA_FLAIL
end

function modifier_sahur_e_jump:UpdateVerticalMotion(me, dt)
	if not IsServer() then return end
	if not me or me:IsNull() or not me:IsAlive() then
		self:Destroy()
		return
	end
	local progress = math.min(self.elapsed_time / self.jump_duration, 1)
	local zOffset = self.jump_height * math.sin(math.pi * progress)
	local pos = me:GetAbsOrigin()
	pos.z = GetGroundHeight(pos, me) + zOffset
	me:SetAbsOrigin(pos)
	if progress >= 1 then
		self:Destroy()
	end
end

function modifier_sahur_e_jump:OnHorizontalMotionInterrupted()
	if not IsServer() then return end
	self.horizontal_interrupted = true
	self:Destroy()
end

function modifier_sahur_e_jump:OnVerticalMotionInterrupted()
	if not IsServer() then return end
	self.vertical_interrupted = true
	self:Destroy()
end

function modifier_sahur_e_jump:OnDestroy()
	if not IsServer() then return end
	local me = self:GetParent()
	if not me or me:IsNull() then return end
	me:RemoveHorizontalMotionController(self)
	me:RemoveVerticalMotionController(self)
	if me:IsAlive() then
		local pos = me:GetAbsOrigin()
		if not self.vertical_interrupted then
			pos = GetGroundPosition(pos, me)
			me:SetAbsOrigin(pos)
		end
		if not self.horizontal_interrupted then
			FindClearSpaceForUnit(me, pos, true)
		end
	end
end

modifier_sahur_e_thinker = class({})

function modifier_sahur_e_thinker:IsHidden() return true end
function modifier_sahur_e_thinker:IsPurgable() return false end

function modifier_sahur_e_thinker:OnCreated(kv)
	if not IsServer() then return end
	self.emit_sound = kv and kv.emit_sound == 1
end

function modifier_sahur_e_thinker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if self.emit_sound then
		local caster = self:GetCaster()
		local sound_caster = (caster and not caster:IsNull()) and caster or parent
		EmitSoundOnLocationWithCaster(parent:GetOrigin(), "Hero_EarthShaker.FissureDestroy", sound_caster)
	end
	parent:SetHullRadius(0)
	parent:AddNoDraw()
	Timers:CreateTimer(FrameTime(), function()
		if parent and not parent:IsNull() then
			UTIL_Remove(parent)
		end
	end)
end
