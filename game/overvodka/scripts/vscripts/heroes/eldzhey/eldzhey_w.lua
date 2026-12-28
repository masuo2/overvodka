LinkLuaModifier( "modifier_eldzhey_w_heal", "heroes/eldzhey/eldzhey_w", LUA_MODIFIER_MOTION_NONE )

eldzhey_w = class({})

function eldzhey_w:Precache( context )
	PrecacheResource( "particle", "particles/heroes/eldzhey/eldzhey_w_cast.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/eldzhey/eldzhey_w_heal.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/eldzhey/eldzhey_w_damage_beam.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/heroes/eldzhey_sounds.vsndevts", context )
end

local function PlayDamageBeam( origin, target )
	if not origin or origin:IsNull() or not target or target:IsNull() then return end
	local effect_target = ParticleManager:CreateParticle( "particles/heroes/eldzhey/eldzhey_w_damage_beam.vpcf", PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControlEnt(
		effect_target,
		0,
		origin,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		origin:GetAbsOrigin(),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_target,
		1,
		target,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		target:GetAbsOrigin(),
		true
	)
	ParticleManager:ReleaseParticleIndex( effect_target )
end

function eldzhey_w:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function eldzhey_w:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local target = caster
	if caster:HasModifier("modifier_eldzhey_e") then
		caster:RemoveModifierByName("modifier_eldzhey_e")
	end
	caster:Purge( false, true, false, false, false )
	caster:EmitSound( "nepar" )
	self:PlayEffects1( target, self:GetSpecialValueFor( "radius" ) )
	caster:AddNewModifier(caster, self, "modifier_eldzhey_w_heal", { duration = self:GetSpecialValueFor("heal_duration") } )
end

modifier_eldzhey_w_heal = class({})

function modifier_eldzhey_w_heal:IsHidden()         return true end
function modifier_eldzhey_w_heal:IsPurgable()       return false end

function modifier_eldzhey_w_heal:OnCreated()
	if not IsServer() then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	self.heal = ability:GetSpecialValueFor("heal")
	self.radius = ability:GetSpecialValueFor("radius")
	self.duration = ability:GetSpecialValueFor("heal_duration")
	self.damage_by_facet = ability:GetSpecialValueFor("damagebyfacet") == 1
	self.interval = 0.25
	self:StartIntervalThink( self.interval )
	self:OnIntervalThink()
end

function modifier_eldzhey_w_heal:OnRefresh()
	if not IsServer() then return end
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.heal = ability:GetSpecialValueFor("heal")
		self.radius = ability:GetSpecialValueFor("radius")
		self.duration = ability:GetSpecialValueFor("heal_duration")
		self.damage_by_facet = ability:GetSpecialValueFor("damagebyfacet") == 1
	end
	self:OnIntervalThink()
end

function modifier_eldzhey_w_heal:OnIntervalThink()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not caster:IsAlive() then
		self:Destroy()
		return
	end
	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	local denom = math.max( self.interval, (self.duration or 0) + self.interval )
	local heal_per_interval = (self.heal or 0) * self.interval / denom
	local friends = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetOrigin(),
		nil,
		self.radius or 0,
		DOTA_UNIT_TARGET_TEAM_FRIENDLY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0,
		0,
		false
	)
	local player_owner = caster:GetPlayerOwner()
	for _,friend in pairs(friends) do
		if friend and not friend:IsNull() and friend:IsAlive() then
			friend:HealWithParams( heal_per_interval, valid_ability, false, true, caster, false )
			SendOverheadEventMessage( nil, OVERHEAD_ALERT_HEAL, friend, heal_per_interval, player_owner )
		end
	end
	if self.damage_by_facet then
		if not caster or caster:IsNull() or not caster:IsAlive() then return end
		local enemies = FindUnitsInRadius(
			caster:GetTeamNumber(), caster:GetOrigin(), nil,
			self.radius or 0, DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			0, 0, false
		)
		local damage_per_interval = ((self.heal or 0)/2) * self.interval / denom
		local damageTable = {
			attacker = caster,
			damage = damage_per_interval,
			damage_type = DAMAGE_TYPE_PURE,
			ability = valid_ability,
		}
		for _,enemy in pairs(enemies) do
			if not caster or caster:IsNull() or not caster:IsAlive() then break end
			if enemy and not enemy:IsNull() and enemy:IsAlive() then
				damageTable.victim = enemy
				PlayDamageBeam( caster, enemy )
				ApplyDamage(damageTable)
			end
		end
	end
end


function eldzhey_w:PlayEffects1( target, radius )
	local caster = self:GetCaster()
	if not target or target:IsNull() or not caster or caster:IsNull() then return end
	local effect_target = ParticleManager:CreateParticle( "particles/heroes/eldzhey/eldzhey_w_heal.vpcf", PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_target, 0, target:GetAbsOrigin() )
	ParticleManager:SetParticleControl( effect_target, 1, Vector( radius, radius, radius ) )
	ParticleManager:ReleaseParticleIndex( effect_target )
	local effect_cast = ParticleManager:CreateParticle( "particles/heroes/eldzhey/eldzhey_w_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_attack2",
		caster:GetAbsOrigin(), 
		true
	)
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function eldzhey_w:PlayEffects2( origin, target )
	PlayDamageBeam( origin, target )
end