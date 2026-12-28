LinkLuaModifier("modifier_ashab_innate_handler", "heroes/ashab/ashab_innate_passive", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ashab_innate", "heroes/ashab/ashab_innate_passive", LUA_MODIFIER_MOTION_NONE)

ashab_innate						= class({})

function ashab_innate:Precache(context)
	PrecacheResource("particle", "particles/heroes/ashab/ashab_innate_impact.vpcf", context)
	PrecacheResource("particle", "particles/status_fx/status_effect_stickynapalm.vpcf", context)
	PrecacheResource("particle", "particles/heroes/ashab/ashab_innate_debuff.vpcf", context)
	PrecacheResource("particle", "particles/heroes/ashab/ashab_innate_stacks.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_batrider/batrider_napalm_damage_debuff.vpcf", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_batrider.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/heroes/ashab_sounds.vsndevts", context)
end


modifier_ashab_innate_handler		= class({})
modifier_ashab_innate				= class({})

function ashab_innate:IsStealable()
	return false
end
function ashab_innate:ProcsMagicStick() return false end

function ashab_innate:GetIntrinsicModifierName()
	return "modifier_ashab_innate_handler"
end

function ashab_innate:OnSpellStart(point_override)
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local cursor_position = point_override or self:GetCursorPosition()
	local radius = self:GetSpecialValueFor("radius")
	local duration = self:GetSpecialValueFor("duration")
	caster:EmitSound("Hero_Batrider.StickyNapalm.Cast")

	local napalm_impact_particle = ParticleManager:CreateParticle("particles/heroes/ashab/ashab_innate_impact.vpcf", PATTACH_WORLDORIGIN, caster)
	ParticleManager:SetParticleControl(napalm_impact_particle, 0, cursor_position)
	ParticleManager:SetParticleControl(napalm_impact_particle, 1, Vector(radius, 0, 0))
	ParticleManager:SetParticleControl(napalm_impact_particle, 2, caster:GetAbsOrigin())
	ParticleManager:ReleaseParticleIndex(napalm_impact_particle)

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), cursor_position, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)

	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() and duration > 0 then
			enemy:AddNewModifier(caster, self, "modifier_ashab_innate", {duration = duration})
		end
	end
	AddFOWViewer(caster:GetTeamNumber(), cursor_position, 400, 2, false)
end


function modifier_ashab_innate_handler:IsHidden()	return true end

function modifier_ashab_innate_handler:OnIntervalThink()
	if not IsServer() then return end

	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() then return end
	if not ability or ability:IsNull() then return end
	if caster:PassivesDisabled() then return end

	if not caster:IsAlive() or not ability:IsFullyCastable() or ability:IsInAbilityPhase() then return end
	if caster:IsHexed() or caster:IsIllusion() or caster:IsInvisible() or caster:IsNightmared() or caster:IsOutOfGame() or caster:IsSilenced() or caster:IsStunned() or caster:IsChanneling() then
		return
	end

	local targets = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetAbsOrigin(),
		nil,
		600,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
		FIND_CLOSEST,
		false
	)

	if not targets or #targets == 0 then return end

	local point = targets[1]:GetAbsOrigin()
	ability:OnSpellStart(point)
	ability:UseResources(false, false, false, true)

	if RandomInt(1, 2) == 1 then
		EmitSoundOn("mohito_1", caster)
	else
		EmitSoundOn("mohito_2", caster)
	end

	EmitSoundOnLocationWithCaster(point, "Hero_Batrider.StickyNapalm.Impact", caster)
end


function modifier_ashab_innate_handler:OnCreated()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or parent:IsIllusion() then return end
	self:StartIntervalThink(0.1)
end

function modifier_ashab_innate:IsDebuff()
	return true
end

function modifier_ashab_innate:GetEffectName()
	return "particles/units/heroes/hero_batrider/batrider_napalm_damage_debuff.vpcf"
end

function modifier_ashab_innate:GetStatusEffectName()
	return "particles/status_fx/status_effect_stickynapalm.vpcf"
end

function modifier_ashab_innate:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.max_stacks			= ability:GetSpecialValueFor("max_stacks")
		self.movement_speed_pct	= ability:GetSpecialValueFor("movement_speed_pct")
		self.turn_rate_pct		= ability:GetSpecialValueFor("turn_rate_pct")
	else
		self.max_stacks			= 0
		self.movement_speed_pct	= 0
		self.turn_rate_pct		= 0
	end

	if not IsServer() then return end

	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end

	local base_damage = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("damage") or 0
	local damage_per_level = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("damage_per_level") or 0
	local caster_level = caster.GetLevel and caster:GetLevel() or 0
	self.damage = base_damage + caster_level * damage_per_level

	self.damage_table = {
		victim 			= parent,
		damage 			= nil,
		damage_type		= DAMAGE_TYPE_MAGICAL,
		damage_flags 	= DOTA_DAMAGE_FLAG_NONE,
		attacker 		= caster,
		ability 		= ability
	}
	self.non_trigger_inflictors = {
		["ashab_innate"] = true,
		["item_imba_cloak_of_flames"]	= true,
		["item_imba_radiance"]			= true,
		["item_imba_urn_of_shadows"]	= true,
		["item_imba_spirit_vessel"]		= true,
	}

	self:SetStackCount(1)

	self.stack_particle = ParticleManager:CreateParticleForTeam("particles/heroes/ashab/ashab_innate_stacks.vpcf", PATTACH_OVERHEAD_FOLLOW, parent, caster:GetTeamNumber())
	ParticleManager:SetParticleControl(self.stack_particle, 1, Vector(math.floor(self:GetStackCount() / 10), self:GetStackCount() % 10, 0))
	self:AddParticle(self.stack_particle, false, false, -1, false, false)
end

function modifier_ashab_innate:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.max_stacks			= ability:GetSpecialValueFor("max_stacks")
		self.movement_speed_pct	= ability:GetSpecialValueFor("movement_speed_pct")
		self.turn_rate_pct		= ability:GetSpecialValueFor("turn_rate_pct")
	end

	if not IsServer() then return end

	local caster = self:GetCaster()
	if ability and not ability:IsNull() and caster and not caster:IsNull() then
		local caster_level = caster.GetLevel and caster:GetLevel() or 0
		self.damage = ability:GetSpecialValueFor("damage") + caster_level * ability:GetSpecialValueFor("damage_per_level")
	end

	if self:GetStackCount() < (self.max_stacks or 0) then
		self:IncrementStackCount()
	end

	if self.stack_particle then
		ParticleManager:SetParticleControl(self.stack_particle, 1, Vector(math.floor(self:GetStackCount() / 10), self:GetStackCount() % 10, 0))
	end
end

function modifier_ashab_innate:DeclareFunctions()
	return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE, MODIFIER_PROPERTY_TURN_RATE_PERCENTAGE, MODIFIER_EVENT_ON_TAKEDAMAGE}
end

function modifier_ashab_innate:GetModifierMoveSpeedBonus_Percentage()
	return math.min(self:GetStackCount(), self.max_stacks or 0) * (self.movement_speed_pct or 0)
end

function modifier_ashab_innate:GetModifierTurnRate_Percentage()
	return self.turn_rate_pct or 0
end

function modifier_ashab_innate:OnTakeDamage(keys)
	if not IsServer() then return end
	if self._in_damage then return end

	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not caster or caster:IsNull() then return end
	if keys.attacker ~= caster or keys.unit ~= parent then return end
	if keys.inflictor and (keys.inflictor:IsNull() or self.non_trigger_inflictors[keys.inflictor:GetName()]) then return end
	if bit.band(keys.damage_flags or 0, DOTA_DAMAGE_FLAG_REFLECTION) == DOTA_DAMAGE_FLAG_REFLECTION then return end

	local fx = ParticleManager:CreateParticle("particles/heroes/ashab/ashab_innate_debuff.vpcf", PATTACH_ABSORIGIN, parent)
	ParticleManager:ReleaseParticleIndex(fx)

	local stacks = self:GetStackCount()
	if stacks <= 0 then return end

	if parent:IsHero() then
		self.damage_table.damage = (self.damage or 0) * stacks
	else
		self.damage_table.damage = (self.damage or 0) * 0.5 * stacks
	end

	if self.damage_table.ability and self.damage_table.ability:IsNull() then
		self.damage_table.ability = nil
	end

	self._in_damage = true
	ApplyDamage(self.damage_table)
	self._in_damage = false
end