local BEHAVIOR_EVENT_START = 0;
local BEHAVIOR_EVENT_UPDATE = 1;
local BEHAVIOR_EVENT_END = 2;

if not CustomIndicator then
	CustomIndicator = {}
end

function CustomIndicator:Init()
	self.cleanups = self.cleanups or {}
	self.linear = self.linear or {}
	if self.initialized then return end
	print('inited custom indicator')
	self.initialized = true
	self.listeners = {}
	ListenToGameEvent("custom_indicator", Dynamic_Wrap(CustomIndicator, 'PanoramaListener'), self)
end

function CustomIndicator:RegisterAbility( ability, cleanup )
	local ability_index = ability:entindex()
	if self.cleanups[ability_index] then self.cleanups[ability_index]() end
	self.linear[ability_index] = nil
	self.listeners[ ability_index ] = ability
	self.cleanups[ability_index] = cleanup
end

local function DestroyLinearParticle(particle)
	ParticleManager:DestroyParticle(particle.id, true)
	ParticleManager:ReleaseParticleIndex(particle.id)
end

local function ClearLinearIndicator(state)
	for i = #state.particles, 1, -1 do
		DestroyLinearParticle(state.particles[i])
		state.particles[i] = nil
	end
end

local function LinearValue(ability, value, position, target)
	if type(value) == "string" then return ability:GetSpecialValueFor(value) end
	if type(value) == "function" then return value(ability, position, target) end
	return value
end

function CustomIndicator:RegisterLinear(ability, options)
	if IsServer() then return end
	local state = { options = options, particles = {} }
	self:RegisterAbility(ability, function() ClearLinearIndicator(state) end)
	self.linear[ability:entindex()] = state
end

function CustomIndicator:UpdateLinear(ability, state, position, target)
	local caster = ability:GetCaster()
	if not position or not IsValid(caster) then return end
	local options = state.options
	if options.target and IsValid(target) and target.GetTeamNumber and target:GetTeamNumber() ~= caster:GetTeamNumber() then
		position = target:GetAbsOrigin()
	end
	local origin = caster:GetAbsOrigin()
	local direction = position - origin
	direction.z = 0
	local cursorDistance = direction:Length2D()
	if cursorDistance <= 0.1 then direction = caster:GetForwardVector(); direction.z = 0 end
	direction = direction:Normalized()
	local endpoint, radius, endRadius
	if options.geometry then
		origin, endpoint, radius, endRadius = options.geometry(ability, origin, direction, position, target)
	else
		local distance = LinearValue(ability, options.range, position, target)
		if options.clamp_to_cursor then distance = math.min(distance, cursorDistance == 0 and 1 or cursorDistance) end
		endpoint = origin + direction * distance
		radius = LinearValue(ability, options.radius, position, target)
		endRadius = LinearValue(ability, options.end_radius, position, target)
	end
	endRadius = endRadius or radius
	if not origin or not endpoint or not radius or radius <= 0 or endRadius < 0 then ClearLinearIndicator(state); return end
	local angles = LinearValue(ability, options.angles, position, target)
	local count = angles and #angles or 1
	local span = endpoint - origin
	for i = 1, count do
		local particle = state.particles[i]
		if particle and (particle.radius ~= radius or particle.endRadius ~= endRadius) then
			DestroyLinearParticle(particle)
			particle = nil
		end
		if not particle then
			particle = { id = ParticleManager:CreateParticle("particles/ui_mouseactions/range_finder_linear.vpcf", PATTACH_WORLDORIGIN, caster), radius = radius, endRadius = endRadius }
			state.particles[i] = particle
			ParticleManager:SetParticleControl(particle.id, 3, Vector(1, 0, 0))
			ParticleManager:SetParticleControl(particle.id, 15, Vector(0, 1, 0))
		end
		local angle = math.rad(angles and angles[i] or 0)
		local c, s = math.cos(angle), math.sin(angle)
		local finish = origin + Vector(span.x * c - span.y * s, span.x * s + span.y * c, span.z)
		ParticleManager:SetParticleControl(particle.id, 0, origin)
		ParticleManager:SetParticleControl(particle.id, 1, finish)
		ParticleManager:SetParticleControl(particle.id, 2, Vector(0, radius, endRadius))
	end
	for i = #state.particles, count + 1, -1 do
		DestroyLinearParticle(state.particles[i])
		state.particles[i] = nil
	end
end

function CustomIndicator:PanoramaListener( data )
	if data.ability == nil then return end
	local ability = self.listeners[ data.ability ]
	if not IsValid(ability) then
		if self.cleanups[data.ability] then self.cleanups[data.ability]() end
		self.cleanups[data.ability] = nil
		self.listeners[data.ability] = nil
		self.linear[data.ability] = nil
		return
	end
	if ability then
		local pos = Vector( data.worldX, data.worldY, data.worldZ )
		local unit = nil
		if data.unit and data.unit >= 0 then
			unit = EntIndexToHScript( data.unit )
			if not IsValid(unit) then unit = nil end
		end
		local linear = self.linear[data.ability]
		if linear then
			if data.event == BEHAVIOR_EVENT_END then
				ClearLinearIndicator(linear)
			elseif data.event == BEHAVIOR_EVENT_START or data.event == BEHAVIOR_EVENT_UPDATE then
				self:UpdateLinear(ability, linear, pos, unit)
			end
			return
		end

		if data.event==BEHAVIOR_EVENT_START then
			if ability.CreateCustomIndicator then
				ability:CreateCustomIndicator( pos, unit, data.behavior )
			end
		elseif data.event==BEHAVIOR_EVENT_UPDATE then
			if ability.UpdateCustomIndicator then
				ability:UpdateCustomIndicator( pos, unit, data.behavior )
			end
		elseif data.event==BEHAVIOR_EVENT_END then
			if ability.DestroyCustomIndicator then
				ability:DestroyCustomIndicator( pos, unit, data.behavior )
			end
			if self.cleanups[data.ability] then self.cleanups[data.ability]() end
		end
	end
end

CustomIndicator:Init()

return CustomIndicator