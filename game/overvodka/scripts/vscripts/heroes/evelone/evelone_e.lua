evelone_e = class({})
LinkLuaModifier( "modifier_evelone_e", "heroes/evelone/evelone_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_evelone_e_illusions", "heroes/evelone/evelone_e", LUA_MODIFIER_MOTION_NONE )

function evelone_e:Precache(context)
    PrecacheResource("particle", "particles/econ/items/slark/slark_ti6_blade/slark_ti6_blade_essence_shift.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/jakiro/jakiro_ti10_immortal/jakiro_ti10_macropyre_projectile_flame_child_blue.vpcf", context)
    PrecacheResource("particle", "particles/heroes/evelone/evelone_e_ultimate_hit_flame.vpcf", context)
    PrecacheResource("particle", "particles/heroes/evelone/evelone_e_ultimate_steal.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/evelone_sounds.vsndevts", context)
end

function evelone_e:GetIntrinsicModifierName()
	return "modifier_evelone_e"
end

modifier_evelone_e = class({})

function modifier_evelone_e:IsHidden()
	return true
end
function modifier_evelone_e:IsDebuff()
	return false
end
function modifier_evelone_e:IsPurgable()
	return false
end

function modifier_evelone_e:OnCreated()
    if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or parent:IsIllusion() then return end
	if not ability or ability:IsNull() then return end
	self.k = 0
	self.interval = ability:GetSpecialValueFor( "interval" )
	if not self.interval or self.interval <= 0 then
		self.interval = 0.1
	end
	self:StartIntervalThink( self.interval )
	self:OnIntervalThink()
end

function modifier_evelone_e:OnRefresh()
    if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or parent:IsIllusion() then return end
	if not ability or ability:IsNull() then return end
	local interval = ability:GetSpecialValueFor( "interval" )
	if not interval or interval <= 0 then
		interval = 0.1
	end
	if self.interval ~= interval then
		self.interval = interval
		self:StartIntervalThink( self.interval )
	end
end

function modifier_evelone_e:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if parent:IsIllusion() then return end
	if ability:GetLevel() < 1 then return end
	if not ability:IsCooldownReady() then return end
	if not parent:IsAlive() then return end
	if parent:PassivesDisabled() then return end
	if parent:IsInvisible() then return end

	local radius = ability:GetSpecialValueFor( "radius" )
	if not radius or radius <= 0 then return end

	local enemies = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetOrigin(),
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
		FIND_CLOSEST,
		false
	)
	local duration = ability:GetSpecialValueFor( "duration" )
	local outgoing = ability:GetSpecialValueFor( "illusion_outgoing_damage" )
	local incoming = ability:GetSpecialValueFor( "illusion_incoming_damage" )

	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() and enemy:IsHero() then
			local illusions = OvervodkaCreateIllusions(
				parent,
				enemy,
				{
					outgoing_damage = outgoing,
					incoming_damage = incoming,
					duration = duration,
				},
				1,
				150,
				false,
				true
			)
			local illusion = illusions and illusions[1]
			if illusion and not illusion:IsNull() then
				illusion:AddNewModifier(parent, ability, "modifier_evelone_e_illusions", {duration = -1})
				FindClearSpaceForUnit(illusion, enemy:GetAbsOrigin(), true)
				illusion:MoveToTargetToAttack(enemy)
				self:PlayEffectsNew( illusion )
				self:PlayEffects( enemy )
				ability:UseResources(false, false, false, true)
				break
			end
		end
	end
end

function modifier_evelone_e:PlayEffects( target )
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/econ/items/slark/slark_ti6_blade/slark_ti6_blade_essence_shift.vpcf"
    if parent:HasModifier("modifier_evelone_r") then
        particle_cast = "particles/heroes/evelone/evelone_e_ultimate_steal.vpcf"
    end
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_cast, 1, parent:GetOrigin() + Vector( 0, 0, 64 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	if target:GetUnitName() == "npc_dota_hero_tidehunter" and RandomInt(1, 2) == 1 then
		EmitSoundOn( "evelone_e_tamaev", parent )
	else
		if self.k == 0 then
			EmitSoundOn( "evelone_e_1", parent )
			self.k = 1
		else
			EmitSoundOn( "evelone_e_2", parent )
			self.k = 0
		end
	end
end

function modifier_evelone_e:PlayEffectsNew( target )
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/econ/items/jakiro/jakiro_ti10_immortal/jakiro_ti10_macropyre_projectile_flame_child_blue.vpcf"
    if parent:HasModifier("modifier_evelone_r") then
        particle_cast = "particles/heroes/evelone/evelone_e_ultimate_hit_flame.vpcf"
    end
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
    ParticleManager:SetParticleControl( effect_cast, 3, parent:GetOrigin() )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

modifier_evelone_e_illusions = class({})

function modifier_evelone_e_illusions:IsHidden()
	return true
end
function modifier_evelone_e_illusions:IsDebuff()
	return false
end
function modifier_evelone_e_illusions:IsPurgable()
	return false
end

function modifier_evelone_e_illusions:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.ms_illusion = ability:GetSpecialValueFor("ms_illusion")
	else
		self.ms_illusion = 0
	end
end

function modifier_evelone_e_illusions:OnRefresh()
	self:OnCreated()
end

function modifier_evelone_e_illusions:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
    return funcs
end


function modifier_evelone_e_illusions:GetModifierMoveSpeedBonus_Percentage()
    return self.ms_illusion or 0
end