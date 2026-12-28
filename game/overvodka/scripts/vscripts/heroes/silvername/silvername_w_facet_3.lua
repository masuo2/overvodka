LinkLuaModifier( "modifier_silvername_w_facet_3", "heroes/silvername/silvername_w_facet_3", LUA_MODIFIER_MOTION_HORIZONTAL )

silvername_w_facet_3 = class({})



function silvername_w_facet_3:GetCastRange( vLocation, hTarget )
	if IsClient() then
		return self:GetSpecialValueFor( "cast_range" )
	end
end

function silvername_w_facet_3:OnAbilityUpgrade( hAbility )
	if not IsServer() then return end
	self.BaseClass.OnAbilityUpgrade( self, hAbility )
	self:EnableAbilityChargesOnTalentUpgrade( hAbility, "special_bonus_unique_silvername_8" )
end

function silvername_w_facet_3:OnSpellStart()
    if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
    local origin = caster:GetAbsOrigin()
	local point = self:GetCursorPosition()
    local max_range = self:GetSpecialValueFor( "cast_range" )
	local direction = (point - origin)
	direction.z = 0
	local dist = direction:Length2D()
    if dist > max_range and dist > 0 then
		point = origin + direction:Normalized() * max_range
		dist = max_range
	end

	if caster:HasModifier( "modifier_silvername_w_facet_3" ) then
		self:RefundManaCost()
        if self:GetMaxAbilityCharges( self:GetLevel() ) > 0 then
            self:SetCurrentAbilityCharges( self:GetCurrentAbilityCharges() + 1 )
        else
            self:EndCooldown()
        end
		return
	end
	local speed = math.max( self:GetSpecialValueFor( "ball_lightning_move_speed" ) or 1, 1 )
	local safety_duration = (dist / speed) + 1.0
	caster:AddNewModifier( caster, self, "modifier_silvername_w_facet_3", { x = point.x, y = point.y, duration = safety_duration } )
end


modifier_silvername_w_facet_3 = class({})

function modifier_silvername_w_facet_3:IsHidden() return false end
function modifier_silvername_w_facet_3:IsDebuff() return false end
function modifier_silvername_w_facet_3:IsStunDebuff() return false end
function modifier_silvername_w_facet_3:IsPurgable() return false end

function modifier_silvername_w_facet_3:OnCreated( kv )
	kv = kv or {}
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
		if IsServer() then self:Destroy() end
		return
	end
	self.team = self.parent:GetTeamNumber()

	self.radius = self.ability:GetSpecialValueFor( "ball_lightning_aoe" )
	self.vision = self.ability:GetSpecialValueFor( "ball_lightning_vision_radius" )
	self.speed = math.max( self.ability:GetSpecialValueFor( "ball_lightning_move_speed" ) or 1, 1 )

	if not IsServer() then return end
	self.damage = self.ability:GetSpecialValueFor( "damage" )
	self.abilityDamageType = self.ability:GetAbilityDamageType()

	self.origin = self.parent:GetAbsOrigin()
	self.center = Vector( tonumber(kv.x) or self.origin.x, tonumber(kv.y) or self.origin.y, 0 )

	self.damageTable = { attacker = self.parent, damage = self.damage, damage_type = self.abilityDamageType, ability = self.ability }

	self.travel_total = 0
	self.tree = 100
	self.tick = 100
	self.enemies = {}

	if not self:ApplyHorizontalMotionController() then
		self:Destroy()
		return
	end

	self:PlayEffects()
end

function modifier_silvername_w_facet_3:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:RemoveHorizontalMotionController( self )
		FindClearSpaceForUnit( parent, parent:GetAbsOrigin(), true )
		StopSoundOn( "Hero_StormSpirit.BallLightning.Loop", parent )
	end
end

function modifier_silvername_w_facet_3:CheckState()
	return {
		[MODIFIER_STATE_INVULNERABLE] = true,
	}
end

function modifier_silvername_w_facet_3:UpdateHorizontalMotion( me, dt )
	if not me or me:IsNull() or not me:IsAlive() then
		self:Destroy()
		return
	end

	local origin = me:GetAbsOrigin()
	local direction = self.center - origin
	direction.z = 0
	local distance = direction:Length2D()
	local step = self.speed * dt

	if distance <= math.max( 100, step ) then
		local final_pos = GetGroundPosition( self.center, me )
		me:SetAbsOrigin( final_pos )
		if self.effect_cast then
			ParticleManager:SetParticleControl( self.effect_cast, 1, final_pos )
		end
		self:Destroy()
		return
	end

	direction = direction:Normalized()

	local target = GetGroundPosition( origin + direction * step, me )
	me:SetAbsOrigin( target )

	local enemies = FindUnitsInRadius( self.team, target, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )
	for _,enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:IsInvulnerable() and not self.enemies[enemy] then
			self.enemies[enemy] = true
			self.damageTable.victim = enemy
			ApplyDamage( self.damageTable )
		end
	end

	if self.effect_cast then
		ParticleManager:SetParticleControl( self.effect_cast, 1, target )
	end

	local travel = (self.origin - target):Length2D()
	if travel - self.travel_total < self.tick then return end
	self.travel_total = self.travel_total + self.tick
	GridNav:DestroyTreesAroundPoint( target, self.tree, false )
	AddFOWViewer( self.team, target, self.vision, 0.25, false )
end

function modifier_silvername_w_facet_3:OnHorizontalMotionInterrupted()
	self:Destroy()
end

function modifier_silvername_w_facet_3:PlayEffects()
	local effect_cast = ParticleManager:CreateParticle( "particles/econ/items/storm_spirit/storm_spirit_orchid_hat/stormspirit_orchid_ball_lightning.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent )
	ParticleManager:SetParticleControlEnt( effect_cast, 0, self.parent, PATTACH_POINT_FOLLOW, "attach_hitloc", self.parent:GetAbsOrigin(), true )
	ParticleManager:SetParticleControl( effect_cast, 1, self.parent:GetAbsOrigin() )
	self:AddParticle( effect_cast, false, false, -1, false, false )
	self.effect_cast = effect_cast

    EmitSoundOn( "silvername_w_facet_3", self.parent )
	EmitSoundOn( "Hero_StormSpirit.Orchid_BallLightning", self.parent )
	EmitSoundOn( "Hero_StormSpirit.BallLightning.Loop", self.parent )
end