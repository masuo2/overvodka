batya_radiance = class({})

function batya_radiance:Precache(context)
	PrecacheResource("particle", "particles/econ/items/pudge/pudge_immortal_arm/pudge_immortal_arm_rot_gold.vpcf", context)
end

LinkLuaModifier( "modifier_batya_radiance", "heroes/zolo/batya_radiance", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_batya_radiance_debuff", "heroes/zolo/batya_radiance", LUA_MODIFIER_MOTION_NONE )

function batya_radiance:GetIntrinsicModifierName()
	return "modifier_batya_radiance"
end

modifier_batya_radiance = class({})

function modifier_batya_radiance:IsHidden()
	return true
end
function modifier_batya_radiance:IsDebuff()
	return false
end
function modifier_batya_radiance:IsPurgable()
	return false
end

function modifier_batya_radiance:OnCreated()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	self.base_damage = ability:GetSpecialValueFor( "base_damage" )
	self.interval = ability:GetSpecialValueFor( "interval" )
	if self.interval <= 0 then
		self.interval = 0.5
	end
	self.radius = ability:GetSpecialValueFor( "radius" )
	self.duration = 1
	local nFXIndex = ParticleManager:CreateParticle( "particles/econ/items/pudge/pudge_immortal_arm/pudge_immortal_arm_rot_gold.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt( nFXIndex, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,75), true )
	ParticleManager:SetParticleControl( nFXIndex, 1, Vector( self.radius, 1, self.radius ) )
	self:AddParticle( nFXIndex, false, false, -1, false, false )
	self:StartIntervalThink( self.interval )
	self:OnIntervalThink()
end

function modifier_batya_radiance:OnRefresh()
	if not IsServer() then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end
	self.base_damage = ability:GetSpecialValueFor( "base_damage" )
	self.radius = ability:GetSpecialValueFor( "radius" )
	local interval = ability:GetSpecialValueFor( "interval" )
	if interval > 0 and interval ~= self.interval then
		self.interval = interval
		self:StartIntervalThink( self.interval )
	end
end

function modifier_batya_radiance:OnDestroy()
end

function modifier_batya_radiance:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
	local dmg = self.base_damage * self.interval
	local enemies = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetOrigin(),
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0,
		0,
		false
	)
	local damageTable = {
		attacker = parent,
		damage = dmg,
		damage_type = ability:GetAbilityDamageType(),
		ability = ability,
	}
	for _,enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			damageTable.victim = enemy
			ApplyDamage( damageTable )
		end
	end
end

function modifier_batya_radiance:IsAura()
	if not IsServer() then return true end
	local parent = self:GetParent()
	return parent ~= nil and not parent:IsNull() and parent:IsAlive()
end

function modifier_batya_radiance:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_batya_radiance:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO
end

function modifier_batya_radiance:GetModifierAura()
    return "modifier_batya_radiance_debuff"
end

function modifier_batya_radiance:GetAuraDuration()
    return 0.5
end

function modifier_batya_radiance:GetAuraRadius()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return self.radius or ability:GetSpecialValueFor( "radius" )
    end
    return 0
end

modifier_batya_radiance_debuff = class({})

function modifier_batya_radiance_debuff:IsHidden()
	return false
end
function modifier_batya_radiance_debuff:IsDebuff()
	return true
end
function modifier_batya_radiance_debuff:IsPurgable()
	return false
end
function modifier_batya_radiance_debuff:OnCreated()
	local ability = self:GetAbility()
	self.slow = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "slow" ) or 0
end
function modifier_batya_radiance_debuff:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor( "slow" )
	end
end
function modifier_batya_radiance_debuff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
	return funcs
end
function modifier_batya_radiance_debuff:GetModifierMoveSpeedBonus_Percentage()
	return self.slow or 0
end
