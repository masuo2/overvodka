macan_e = class({})

function macan_e:Precache( context )
	PrecacheResource( "particle", "particles/units/heroes/hero_slark/slark_essence_shift.vpcf", context )
end

LinkLuaModifier( "modifier_macan_e", "heroes/macan/macan_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_macan_e_debuff", "heroes/macan/macan_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_macan_e_stack", "heroes/macan/macan_e", LUA_MODIFIER_MOTION_NONE )

function macan_e:GetIntrinsicModifierName()
	return "modifier_macan_e"
end

modifier_macan_e = class({})

function modifier_macan_e:IsHidden() return (self:GetStackCount() == 0) end
function modifier_macan_e:IsDebuff() return false end
function modifier_macan_e:IsPurgable() return false end

function modifier_macan_e:UpdateValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.agi_gain = ability:GetSpecialValueFor( "agi_gain" )
		self.duration = ability:GetSpecialValueFor( "duration" )
		self.radius = ability:GetSpecialValueFor( "radius" )
		local interval = ability:GetSpecialValueFor( "interval" )
		if not interval or interval <= 0 then
			interval = 1.0
		end
		return interval
	end
	self.agi_gain = self.agi_gain or 1
	self.duration = self.duration or 10
	self.radius = self.radius or 450
	return self.interval or 1.0
end

function modifier_macan_e:OnCreated()
	local interval = self:UpdateValues()
	self.interval = math.max( 0.1, interval )
	if not IsServer() then return end

	local parent = self:GetParent()
	if not parent or parent:IsNull() or parent:IsIllusion() then return end

	self:StartIntervalThink( self.interval )
	self:OnIntervalThink()
end

function modifier_macan_e:OnRefresh()
	local interval = math.max( 0.1, self:UpdateValues() )
	if not IsServer() then return end

	local parent = self:GetParent()
	if not parent or parent:IsNull() or parent:IsIllusion() then return end

	if interval ~= self.interval then
		self.interval = interval
		self:StartIntervalThink( self.interval )
	end
end

function modifier_macan_e:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
		MODIFIER_EVENT_ON_ABILITY_FULLY_CAST,
	}
end

function modifier_macan_e:OnAbilityFullyCast( params )
	if not IsServer() then return end
	local caster = self:GetParent()
	if not caster or caster:IsNull() or caster:IsIllusion() then return end
	if params.unit ~= caster then return end

	local ability = params.ability
	local target = params.target
	if not ability or ability:IsNull() or not target or target:IsNull() then return end
	if ability:GetName() ~= "macan_w" then return end
	if not target:IsRealHero() or target:IsIllusion() or not target:IsAlive() then return end

	local self_ability = self:GetAbility()
	if not self_ability or self_ability:IsNull() or self_ability:GetLevel() <= 0 then return end
	if not target:HasModifier( "modifier_macan_e_debuff" ) then return end

	self:UpdateValues()
	local stacks_to_steal = ability:GetSpecialValueFor( "stack_steal" )
	if stacks_to_steal > 0 and self.duration > 0 then
		for _ = 1, stacks_to_steal do
			if target:IsNull() or not target:IsAlive() then break end
			self:AddStack( self.duration )
			target:AddNewModifier(
				caster,
				self_ability,
				"modifier_macan_e_debuff",
				{
					stack_duration = self.duration,
				}
			)
		end
	end
end

function modifier_macan_e:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if parent:IsIllusion() then
		self:StartIntervalThink( -1 )
		return
	end
	if ability:GetLevel() <= 0 then return end

	local new_interval = math.max( 0.1, self:UpdateValues() )
	if new_interval ~= self.interval then
		self.interval = new_interval
		self:StartIntervalThink( self.interval )
	end

	if not parent:IsAlive() then return end
	if parent:PassivesDisabled() then return end
	if self.duration <= 0 or self.radius <= 0 then return end

	local enemies = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetOrigin(),
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		0,
		0,
		false
	)
	for _, enemy in pairs( enemies ) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:IsIllusion() then
			local debuff = enemy:AddNewModifier(
				parent,
				ability,
				"modifier_macan_e_debuff",
				{
					stack_duration = self.duration,
				}
			)
			if debuff and not debuff:IsNull() then
				self:AddStack( self.duration )
				self:PlayEffects( enemy )
			end
		end
	end
end

function modifier_macan_e:GetModifierBonusStats_Strength()
	return self:GetStackCount() * (self.agi_gain or 0)
end

function modifier_macan_e:AddStack( duration )
	local parent = self:GetParent()
	local ability = self:GetAbility()
	local stack_dur = duration or self.duration or 0
	if not parent or parent:IsNull() or stack_dur <= 0 then return end

	local mod = parent:AddNewModifier(
		parent,
		(ability and not ability:IsNull()) and ability or nil,
		"modifier_macan_e_stack",
		{
			duration = stack_dur,
		}
	)
	if mod and not mod:IsNull() then
		mod.modifier = self
		self:IncrementStackCount()
	end
end

function modifier_macan_e:RemoveStack()
	if self:GetStackCount() > 0 then
		self:DecrementStackCount()
	end
end

function modifier_macan_e:PlayEffects( target )
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_slark/slark_essence_shift.vpcf"

	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_cast, 1, parent:GetOrigin() + Vector( 0, 0, 64 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

modifier_macan_e_debuff = class({})

function modifier_macan_e_debuff:IsHidden() return false end
function modifier_macan_e_debuff:IsDebuff() return true end
function modifier_macan_e_debuff:IsPurgable() return false end

function modifier_macan_e_debuff:OnCreated( kv )
	local ability = self:GetAbility()
	self.stat_loss = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "stat_loss" ) or 1
	if not IsServer() then return end

	self.duration = (kv and kv.stack_duration) or ((ability and not ability:IsNull()) and ability:GetSpecialValueFor( "duration" )) or 0
	if self.duration > 0 then
		self:AddStack( self.duration )
	end
end

function modifier_macan_e_debuff:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.stat_loss = ability:GetSpecialValueFor( "stat_loss" )
	end
	if not IsServer() then return end

	self.duration = (kv and kv.stack_duration) or self.duration or 0
	if self.duration > 0 then
		self:AddStack( self.duration )
	end
end

function modifier_macan_e_debuff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
	}
end

function modifier_macan_e_debuff:GetModifierBonusStats_Strength()
	return self:GetStackCount() * -(self.stat_loss or 0)
end

function modifier_macan_e_debuff:AddStack( duration )
	local parent = self:GetParent()
	local ability = self:GetAbility()
	local stack_dur = duration or self.duration or 0
	if not parent or parent:IsNull() or stack_dur <= 0 then return end

	local mod = parent:AddNewModifier(
		parent,
		(ability and not ability:IsNull()) and ability or nil,
		"modifier_macan_e_stack",
		{
			duration = stack_dur,
		}
	)
	if mod and not mod:IsNull() then
		mod.modifier = self
		self:IncrementStackCount()
	end
end

function modifier_macan_e_debuff:RemoveStack()
	if self:GetStackCount() > 0 then
		self:DecrementStackCount()
	end

	if self:GetStackCount() <= 0 then
		self:Destroy()
	end
end

modifier_macan_e_stack = class({})

function modifier_macan_e_stack:IsHidden() return true end
function modifier_macan_e_stack:IsPurgable() return false end

function modifier_macan_e_stack:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE
end

function modifier_macan_e_stack:OnRemoved()
	if IsServer() and self.modifier and not self.modifier:IsNull() then
		self.modifier:RemoveStack()
	end
end