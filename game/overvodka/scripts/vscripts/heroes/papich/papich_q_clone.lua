LinkLuaModifier( "modifier_papich_q_clone", 		"heroes/papich/papich_q_clone", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_papich_q_clone_debuff", 	"heroes/papich/papich_q_clone", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_papich_q_clone_blood", 	"heroes/papich/papich_q_clone", LUA_MODIFIER_MOTION_NONE )

papich_q_clone = class({})

function papich_q_clone:Precache(context)
	PrecacheResource( "soundfile", "soundevents/heroes/papich_sounds.vsndevts", context )
	PrecacheResource( "particle", "particles/econ/items/bloodseeker/bloodseeker_crownfall_immortal/bloodseeker_crownfall_immortal_rupture.vpcf", context )
	PrecacheResource( "particle", "particles/slark_ti6_pounce_trail_new.vpcf", context)
	PrecacheResource( "particle", "particles/slark_ti6_pounce_start_new.vpcf", context)
	PrecacheResource( "particle", "particles/slark_ti6_pounce_ground_new.vpcf", context)
	PrecacheResource( "particle", "particles/slark_ti6_pounce_leash_new.vpcf", context)
	PrecacheResource( "particle", "particles/common/impacts/fan_of_knives/fan_of_knives_blades.vpcf", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_slark.vsndevts", context)
	PrecacheResource("particle", "particles/status_fx/status_effect_frost.vpcf", context)
end

function papich_q_clone:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	caster:AddNewModifier(
		caster,
		self,
		"modifier_papich_q_clone",
		{}
	)
	local sound_cast = "papich_q_clone"
	EmitSoundOn( sound_cast, caster )
end

modifier_papich_q_clone_blood = class({})
function modifier_papich_q_clone_blood:IsDebuff() return true end
function modifier_papich_q_clone_blood:IsHidden() return false end
function modifier_papich_q_clone_blood:IsPurgable() return true end
function modifier_papich_q_clone_blood:IsPurgeException() return false end
function modifier_papich_q_clone_blood:IsStunDebuff() return false end
function modifier_papich_q_clone_blood:RemoveOnDeath() return true end

function modifier_papich_q_clone_blood:OnCreated(params)
	local ability = self:GetAbility()
	self.blood_damage = IsValid(ability) and ability:GetSpecialValueFor("blood_damage") or (self.blood_damage or 0)
	if not IsServer() then return end
	self:StartIntervalThink(1)
end
function modifier_papich_q_clone_blood:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not IsValid(parent, caster) or not parent:IsAlive() then
		self:Destroy()
		return
	end
	local ability = self:GetAbility()
	self.dmg = parent:GetHealth() * (self.blood_damage or 0) * 0.01
	ApplyDamage({ victim = parent, attacker = caster, ability = IsValid(ability) and ability or nil, damage = self.dmg, damage_type = DAMAGE_TYPE_PURE })
end

function modifier_papich_q_clone_blood:OnRefresh(params)
	self:OnCreated(params)
end

function modifier_papich_q_clone_blood:GetEffectName()
	return "particles/econ/items/bloodseeker/bloodseeker_crownfall_immortal/bloodseeker_crownfall_immortal_rupture.vpcf"
end

function modifier_papich_q_clone_blood:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end


modifier_papich_q_clone = class({})

function modifier_papich_q_clone:IsHidden()
	return true
end
function modifier_papich_q_clone:IsDebuff()
	return false
end
function modifier_papich_q_clone:IsStunDebuff()
	return false
end
function modifier_papich_q_clone:IsPurgable()
	return true
end

function modifier_papich_q_clone:OnCreated( kv )
	self.parent = self:GetParent()
	local ability = self:GetAbility()
	if not IsValid(self.parent, ability) then
		if IsServer() then self:Destroy() end
		return
	end
	local speed = math.max(ability:GetSpecialValueFor( "pounce_speed" ), 1)
	local distance = ability:GetSpecialValueFor( "pounce_distance" )
	self.radius = ability:GetSpecialValueFor( "pounce_radius" )
	self.leash_radius = ability:GetSpecialValueFor( "leash_radius" )
	self.leash_duration = ability:GetSpecialValueFor( "leash_duration" )
	self.blood_duration = ability:GetSpecialValueFor( "blood_duration" )
	self.damage = ability:GetSpecialValueFor( "end_damage" )
	self.end_damage_radius = ability:GetSpecialValueFor( "end_radius" )
	local duration = math.max(distance / speed, 0.05)
	local height = 160
	if not IsServer() then return end
	self.arc = self.parent:AddNewModifier(
		self.parent,
		ability,
		"modifier_generic_arc_lua",
		{
			speed = speed,
			duration = duration,
			distance = distance,
			height = height,
		}
	)
	if not self.arc or self.arc:IsNull() then
		self:Destroy()
		return
	end
	self.arc:SetEndCallback(function( interrupted )
		if self:IsNull() then return end
		self.arc = nil
		self:Destroy()
	end)
	self:SetDuration( duration, true )
	ability:SetActivated( false )
	self:PlayEffects()
	self:StartIntervalThink( 0.1 )
	self:OnIntervalThink()
end

function modifier_papich_q_clone:OnDestroy()
	if not IsServer() then return end
	local ability = self:GetAbility()
	if IsValid(ability) then
		ability:SetActivated( true )
	end
	if IsValid(self.parent) then
		GridNav:DestroyTreesAroundPoint( self.parent:GetAbsOrigin(), 100, false )
	end
	if self.arc and not self.arc:IsNull() then
		self.arc:Destroy()
	end
end

function modifier_papich_q_clone:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
	}
end

function modifier_papich_q_clone:OnIntervalThink()
	if not IsServer() then return end
	if not IsValid(self.parent) or not self.parent:IsAlive() then
		self:Destroy()
		return
	end
	local enemies = FindUnitsInRadius(
		self.parent:GetTeamNumber(),
		self.parent:GetAbsOrigin(),
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		0,
		FIND_CLOSEST,
		false
	)
	local target
	for _,enemy in pairs(enemies) do
		if IsValid(enemy) and enemy:IsAlive() and not enemy:IsIllusion() then
			target = enemy
			break
		end
	end
	if not target then return end
	local ability = self:GetAbility()
	local safe_ab = IsValid(ability) and ability or nil
	target:AddNewModifier(
		self.parent,
		safe_ab,
		"modifier_papich_q_clone_debuff",
		{
			duration = self.leash_duration,
			radius = self.leash_radius,
			purgable = false,
		}
	)
	self:PlayEffects1()
	local targets = FindUnitsInRadius(self.parent:GetTeamNumber(),
		self.parent:GetAbsOrigin(),
		nil,
		self.end_damage_radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_NONE,
		FIND_ANY_ORDER,
		false) 

	local damage_table = {attacker = self.parent, damage = self.damage, damage_type = DAMAGE_TYPE_PHYSICAL, ability = safe_ab}
	local blood_kv = {duration = self.blood_duration}
	for _,unit in pairs(targets) do
		if IsValid(unit) and unit:IsAlive() then
			damage_table.victim = unit
			ApplyDamage(damage_table)
			if IsValid(unit) and unit:IsAlive() then
				unit:AddNewModifier(self.parent, safe_ab, "modifier_papich_q_clone_blood", blood_kv)
			end
		end
	end
	if IsValid(target) then
		EmitSoundOn( "Hero_Slark.Pounce.Impact", target )
	end
	self:Destroy()
end

function modifier_papich_q_clone:GetEffectName()
	return "particles/slark_ti6_pounce_trail_new.vpcf"
end

function modifier_papich_q_clone:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_papich_q_clone:PlayEffects()
	local particle_cast = "particles/slark_ti6_pounce_start_new.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, self.parent )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_papich_q_clone:PlayEffects1()
	local particle_cast = "particles/common/impacts/fan_of_knives/fan_of_knives_blades.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, self.parent )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end


modifier_papich_q_clone_debuff = class({})

function modifier_papich_q_clone_debuff:IsHidden()
	return false
end
function modifier_papich_q_clone_debuff:IsDebuff()
	return true
end
function modifier_papich_q_clone_debuff:IsStunDebuff()
	return false
end
function modifier_papich_q_clone_debuff:IsPurgable()
	return false
end
function modifier_papich_q_clone_debuff:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE
end

function modifier_papich_q_clone_debuff:OnCreated( kv )
	if not IsServer() then return end
	self.radius = tonumber(kv and kv.radius) or 250
	local parent = self:GetParent()
	if not IsValid(parent) then
		self:Destroy()
		return
	end
	self.leash = parent:AddNewModifier(
		self:GetCaster(),
		self:GetAbility(),
		"modifier_generic_leashed_lua",
		kv
	)
	if not self.leash or self.leash:IsNull() then
		self:Destroy()
		return
	end
	self.leash:SetEndCallback(function()
		if self:IsNull() then return end
		self.leash = nil
		self:Destroy()
	end)
	self:PlayEffects1()
	self:PlayEffects2()
end

function modifier_papich_q_clone_debuff:OnDestroy()
	if not IsServer() then return end
	if self.leash and not self.leash:IsNull() then
		self.leash:Destroy()
	end
	local parent = self:GetParent()
	if IsValid(parent) then
		StopSoundOn( "papich_q_clone_success", parent )
	end
end

function modifier_papich_q_clone_debuff:GetStatusEffectName()
	return "particles/status_fx/status_effect_frost.vpcf"
end
function modifier_papich_q_clone_debuff:StatusEffectPriority()
	return MODIFIER_PRIORITY_NORMAL
end

function modifier_papich_q_clone_debuff:PlayEffects1()
	local particle_cast = "particles/slark_ti6_pounce_ground_new.vpcf"
	local sound_cast = "papich_q_clone_success"
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not IsValid(parent) then return end
	local pos = parent:GetAbsOrigin()
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, IsValid(caster) and caster or parent )
	ParticleManager:SetParticleControl( effect_cast, 0, pos )
	ParticleManager:SetParticleControl( effect_cast, 3, pos )
	ParticleManager:SetParticleControl( effect_cast, 4, Vector( self.radius, 0, 0 ) )
	self:AddParticle( effect_cast, false, false, -1, false, false )
	EmitSoundOn( sound_cast, parent )
end

function modifier_papich_q_clone_debuff:PlayEffects2()
	local particle_cast = "particles/slark_ti6_pounce_leash_new.vpcf"
	local parent = self:GetParent()
	if not IsValid(parent) then return end
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		parent,
		PATTACH_ABSORIGIN_FOLLOW,
		"attach_hitloc",
		Vector(0,0,0),
		true
	)
	ParticleManager:SetParticleControl( effect_cast, 3, parent:GetAbsOrigin() )
	self:AddParticle( effect_cast, false, false, -1, false, false )
end