LinkLuaModifier("modifier_peterka_e_cast", "heroes/5opka/peterka_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_peterka_e_charge", "heroes/5opka/peterka_e", LUA_MODIFIER_MOTION_HORIZONTAL)
LinkLuaModifier("modifier_peterka_e_debuff", "heroes/5opka/peterka_e", LUA_MODIFIER_MOTION_HORIZONTAL)
LinkLuaModifier("modifier_peterka_e_cooldown", "heroes/5opka/peterka_e", LUA_MODIFIER_MOTION_NONE)

peterka_e = class({})
function peterka_e:Precache(context)
	PrecacheResource("particle", "particles/heroes/5opka/peterka_e_chargeup.vpcf", context)
	PrecacheResource("particle", "particles/heroes/5opka/peterka_e_charge.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_primal_beast/primal_beast_onslaught_range_finder.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_primal_beast/primal_beast_onslaught_impact.vpcf", context)
	PrecacheResource("model", "models/peterka/emelya.vmdl", context)
end
function peterka_e:OnSpellStart()
	if not IsServer() then return end
	local duration = self:GetSpecialValueFor( "chargeup_time" )
	local point = self:GetCursorPosition()
	
	self:GetCaster():AddNewModifier( self:GetCaster(), self, "modifier_peterka_e_cast", { duration = duration } )
	
	local release_ability = self:GetCaster():FindAbilityByName( "peterka_e_release" )
	
	if release_ability then
		release_ability:UseResources( false, false, false, true )
	end
	EmitSoundOn("5opka_e", self:GetCaster())
end

function peterka_e:OnChargeFinish( interrupt, target )
	if not IsServer() then return end

	local caster = self:GetCaster()
	if not IsValid(caster) then return end

	local max_duration = self:GetSpecialValueFor( "chargeup_time" )
	local max_distance = self:GetSpecialValueFor( "max_distance" )
	local speed = self:GetSpecialValueFor( "charge_speed" )

	local charge_duration = max_duration

	local mod = caster:FindModifierByName( "modifier_peterka_e_cast" )
	if mod then
		charge_duration = mod:GetElapsedTime()
		mod.charge_finish = true
		mod:Destroy()
	end
	if interrupt or not caster:IsAlive() or max_duration <= 0 or speed <= 0 then
		return
	end

	local distance = max_distance * charge_duration / max_duration
	local duration = distance / speed
	if duration <= 0 then
		return
	end

	if not global_sounds_muted then
		EmitSoundOn("5opka_e_cast", caster)
	end

	caster:AddNewModifier( caster, self, "modifier_peterka_e_charge", { duration = duration } )
end

peterka_e_release = class({})



function peterka_e_release:IsStealable()
	return false
end

function peterka_e_release:OnSpellStart()
	local ability = self:GetCaster():FindAbilityByName("peterka_e")
	if ability then
		ability:OnChargeFinish( false )
	end
end

modifier_peterka_e_cast = class({})

function modifier_peterka_e_cast:IsPurgable() return false end

function modifier_peterka_e_cast:OnCreated( kv )
	local ability = self:GetAbility()
	self.speed = IsValid(ability) and ability:GetSpecialValueFor( "charge_speed" ) or 1000
	self.turn_speed = IsValid(ability) and ability:GetSpecialValueFor( "turn_rate" ) or 85
	self.max_time = IsValid(ability) and math.max(ability:GetSpecialValueFor( "chargeup_time" ), 0.1) or 1.5

	if not IsServer() then return end
	local parent = self:GetParent()
	if not IsValid(parent, ability) or self.speed <= 0 then
		self:Destroy()
		return
	end
	self.anim_return = 0
	self.origin = parent:GetAbsOrigin()
	self.charge_finish = false
	self.target_angle = parent:GetAnglesAsVector().y
	self.current_angle = self.target_angle
	self.face_target = true

	self.time = ability:GetSpecialValueFor( "max_distance" ) / self.speed

	self:StartIntervalThink( FrameTime() )
	
	self:PlayEffects1()
	self:PlayEffects2()

	self:GetCaster():SwapAbilities( "peterka_e", "peterka_e_release", false, true )
end

function modifier_peterka_e_cast:OnRemoved()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	local ability = self:GetAbility()

	if IsValid(parent) then
		parent:RemoveGesture(ACT_DOTA_CAST_ABILITY_2)
	end
	if IsValid(caster) then
		caster:SwapAbilities( "peterka_e_release", "peterka_e", false, true )
	end

	if not self.charge_finish and IsValid(ability, parent) and parent:IsAlive() then
		ability:OnChargeFinish( false, self.target )
	end
end

function modifier_peterka_e_cast:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_LIMIT,
		MODIFIER_PROPERTY_MODEL_CHANGE,
	}
end

function modifier_peterka_e_cast:GetModifierModelChange()
	return "models/peterka/emelya.vmdl"
end

function modifier_peterka_e_cast:OnOrder(params)
    if params.unit ~= self:GetParent() then return end
    local order = params.order_type

    if order == DOTA_UNIT_ORDER_MOVE_TO_POSITION or order == DOTA_UNIT_ORDER_MOVE_TO_DIRECTION then
        if params.new_pos then
            self:SetDirection(params.new_pos)
        end
    elseif order == DOTA_UNIT_ORDER_MOVE_TO_TARGET or order == DOTA_UNIT_ORDER_ATTACK_TARGET then
        if params.target and not params.target:IsNull() then
            self:SetDirection(params.target:GetAbsOrigin())
        end
    elseif order == DOTA_UNIT_ORDER_STOP or order == DOTA_UNIT_ORDER_HOLD_POSITION then
        self:GetAbility():OnChargeFinish(false, self.target)
    end
end

function modifier_peterka_e_cast:SetDirection( location )
	local dir = location-self:GetParent():GetAbsOrigin()
	dir.z = 0
	if dir:Length2D() < 1e-3 then return end
	dir = dir:Normalized()
	self.target_angle = VectorToAngles( dir ).y
	self.face_target = false
end

function modifier_peterka_e_cast:GetModifierMoveSpeed_Limit()
	return 0.1
end

function modifier_peterka_e_cast:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
		[MODIFIER_STATE_DEBUFF_IMMUNE] = self:GetParent():HasTalent("special_bonus_unique_peterka_6")
	}
end

function modifier_peterka_e_cast:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not IsValid(parent, ability) or not parent:IsAlive() then
		self.charge_finish = true
		self:Destroy()
		return
	end

	self.anim_return = self.anim_return + FrameTime()
	if self.anim_return >= 1 then
		self.anim_return = 0
		parent:StartGesture(ACT_DOTA_CAST_ABILITY_2)
	end

	if IsValid(self.target) and self.target:IsAlive() then 
		self:SetDirection(self.target:GetAbsOrigin())
	end

	if parent:IsRooted() or parent:IsStunned() or parent:IsSilenced() or
		parent:IsCurrentlyHorizontalMotionControlled() or parent:IsCurrentlyVerticalMotionControlled()
	then
		ability:OnChargeFinish( true, self.target )
		return
	end

	self:TurnLogic( FrameTime() )
	self:SetEffects()
end

function modifier_peterka_e_cast:TurnLogic( dt )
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

	local angles = self:GetParent():GetAnglesAsVector()
	self:GetParent():SetLocalAngles( angles.x, self.current_angle, angles.z )
end

function modifier_peterka_e_cast:PlayEffects1()
	local parent = self:GetParent()
	local owner = parent:GetPlayerOwner()
	if not owner then return end
	self.effect_cast = ParticleManager:CreateParticleForPlayer( "particles/units/heroes/hero_primal_beast/primal_beast_onslaught_range_finder.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent, owner )
	ParticleManager:SetParticleControl( self.effect_cast, 0, parent:GetAbsOrigin() )
	self:AddParticle( self.effect_cast, false, false, -1, false, false )
	self:SetEffects()
end

function modifier_peterka_e_cast:SetEffects()
	if not self.effect_cast then return end
	local time = self:GetElapsedTime()
	local k = time / self.max_time
	local speed_time = k * self.time
	local target_pos = self.origin + self:GetParent():GetForwardVector() * self.speed * speed_time
	ParticleManager:SetParticleControl( self.effect_cast, 1, target_pos )
end

function modifier_peterka_e_cast:PlayEffects2()
	local effect_cast = ParticleManager:CreateParticle( "particles/heroes/5opka/peterka_e_chargeup.vpcf", PATTACH_POINT_FOLLOW, self:GetParent() )
	ParticleManager:SetParticleControl( effect_cast, 0, self:GetParent():GetAbsOrigin() )
	ParticleManager:SetParticleControlEnt( effect_cast, 1, self:GetCaster(), PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
	self:AddParticle( effect_cast, false, false, -1, false, false )
end

modifier_peterka_e_charge = class({})

function modifier_peterka_e_charge:IsPurgable() return false end

function modifier_peterka_e_charge:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_DEBUFF_IMMUNE] = self:GetParent():HasTalent("special_bonus_unique_peterka_6")
	}
end

function modifier_peterka_e_charge:OnCreated( kv )

	self.speed = self:GetAbility():GetSpecialValueFor( "charge_speed" )
	self.turn_speed = self:GetAbility():GetSpecialValueFor( "turn_rate" )
	self.radius = self:GetAbility():GetSpecialValueFor( "knockback_radius" )
	self.distance = self:GetAbility():GetSpecialValueFor( "knockback_distance" )
	self.duration = self:GetAbility():GetSpecialValueFor( "knockback_duration" )
	self.stun = self:GetAbility():GetSpecialValueFor( "stun_duration" )
	self.tree_radius = 100
	self.height = 50
	self.duration = 0.3

	if not IsServer() then return end

	self.target_angle = self:GetParent():GetAnglesAsVector().y
	self.current_angle = self.target_angle
	self.face_target = true
	self.knockback_units = {}
	self.knockback_units[self:GetParent()] = true

	if not self:ApplyHorizontalMotionController() then
		self:Destroy()
		return
	end

	self.distance_pass = 0
	self.hit_timer = 0
end

function modifier_peterka_e_charge:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_DISABLE_TURNING,
		MODIFIER_PROPERTY_MODEL_CHANGE,
	}
end

function modifier_peterka_e_charge:GetModifierModelChange()
	return "models/peterka/emelya.vmdl"
end

function modifier_peterka_e_charge:OnOrder(params)
    if params.unit ~= self:GetParent() then return end
    local order = params.order_type

    if order == DOTA_UNIT_ORDER_MOVE_TO_POSITION or order == DOTA_UNIT_ORDER_MOVE_TO_DIRECTION then
        if params.new_pos then self:SetDirection(params.new_pos) end
    elseif order == DOTA_UNIT_ORDER_MOVE_TO_TARGET or order == DOTA_UNIT_ORDER_ATTACK_TARGET then
        if params.target and not params.target:IsNull() then
            self:SetDirection(params.target:GetAbsOrigin())
        end
    elseif order == DOTA_UNIT_ORDER_STOP
        or order == DOTA_UNIT_ORDER_CAST_TARGET
        or order == DOTA_UNIT_ORDER_CAST_POSITION
        or order == DOTA_UNIT_ORDER_HOLD_POSITION
    then
        self:Destroy()
    end
end

function modifier_peterka_e_charge:GetModifierDisableTurning()
	return 1
end

function modifier_peterka_e_charge:SetDirection( location )
	local dir = location-self:GetParent():GetAbsOrigin()
	dir.z = 0
	if dir:Length2D() < 1e-3 then return end
	dir = dir:Normalized()
	self.target_angle = VectorToAngles( dir ).y
	self.face_target = false
end

function modifier_peterka_e_charge:TurnLogic( dt )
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

	local angles = self:GetParent():GetAnglesAsVector()
	self:GetParent():SetLocalAngles( angles.x, self.current_angle, angles.z )
end

function modifier_peterka_e_charge:HitLogic()
	local parent = self:GetParent()
	local pos = parent:GetAbsOrigin()
	if GridNav:IsNearbyTree( pos, self.tree_radius, false ) then
		GridNav:DestroyTreesAroundPoint( pos, self.tree_radius, false )
	end
	
	local units = FindUnitsInRadius( parent:GetTeamNumber(), pos, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, 0, 0, false )

	for _,unit in pairs(units) do
		if IsValid(unit) and not self.knockback_units[unit] then
			self.knockback_units[unit] = true
			self:PlayEffects( unit, self.radius )
		end
	end
end

function modifier_peterka_e_charge:UpdateHorizontalMotion( me, dt )
	if not IsServer() then return end
	if not IsValid(me) or not me:IsAlive() or me:IsRooted() or me:IsStunned() or me:IsHexed() or me:IsFeared() then
		self:Destroy()
		return
	end

	self.hit_timer = (self.hit_timer or 0) + dt
	if self.hit_timer >= 0.09 then
		self.hit_timer = 0
		self:HitLogic()
	end
	self:TurnLogic( dt )
	local fwd = me:GetForwardVector()
	fwd.z = 0
	local nextpos = me:GetAbsOrigin() + fwd * self.speed * dt
	nextpos.x = math.max(GetWorldMinX() + 64, math.min(GetWorldMaxX() - 64, nextpos.x))
	nextpos.y = math.max(GetWorldMinY() + 64, math.min(GetWorldMaxY() - 64, nextpos.y))
	nextpos = GetGroundPosition(nextpos, me)
	me:SetAbsOrigin(nextpos)
end

function modifier_peterka_e_charge:OnHorizontalMotionInterrupted()
	self:Destroy()
end

function modifier_peterka_e_charge:GetEffectName()
	return "particles/heroes/5opka/peterka_e_charge.vpcf"
end

function modifier_peterka_e_charge:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_peterka_e_charge:PlayEffects( target, radius )
	local effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_primal_beast/primal_beast_onslaught_impact.vpcf", PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( radius, radius, radius ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	target:EmitSound("Hero_PrimalBeast.Onslaught.Hit")
end

function modifier_peterka_e_charge:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if IsValid(parent) then
		parent:RemoveHorizontalMotionController(self)
		FindClearSpaceForUnit( parent, parent:GetAbsOrigin(), false )
	end
end

function modifier_peterka_e_charge:IsAura() return true end
function modifier_peterka_e_charge:GetModifierAura() return "modifier_peterka_e_debuff" end
function modifier_peterka_e_charge:GetAuraRadius()
	local ability = self:GetAbility()
	if IsValid(ability) then
		return ability:GetSpecialValueFor("knockback_radius")
	end
	return self.radius or 0
end
function modifier_peterka_e_charge:GetAuraDuration() return 0.1 end
function modifier_peterka_e_charge:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_peterka_e_charge:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end
function modifier_peterka_e_charge:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_NONE end
function modifier_peterka_e_charge:GetAuraEntityReject(target) return false end

modifier_peterka_e_debuff = class({})

function modifier_peterka_e_debuff:IsPurgable() return false end

function modifier_peterka_e_debuff:OnCreated( kv )
	if not IsServer() then return end
	self.motion_started = false
	if not self:ApplyHorizontalMotionController() then
		self:Destroy()
		return
	end
	self.motion_started = true
end

function modifier_peterka_e_debuff:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not IsValid(parent) then return end
	parent:RemoveHorizontalMotionController( self )
	if not self.motion_started then return end
	if parent:IsAlive() then
		FindClearSpaceForUnit( parent, parent:GetAbsOrigin(), true )
	end
	if not parent:IsAlive() or parent:IsDebuffImmune() or parent:IsMagicImmune() then return end
	if not IsValid(caster, ability) then return end
	local damage = ability:GetSpecialValueFor("knockback_damage")
	if not parent:HasModifier("modifier_peterka_e_cooldown") then
		ApplyDamage({ attacker = caster, victim = parent, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL, ability = ability })
	end
	if IsValid(parent) and parent:IsAlive() then
		local stun_duration = ability:GetSpecialValueFor("stun_duration")
		parent:AddNewModifier( caster, ability, "modifier_peterka_e_cooldown", { duration = stun_duration * (1 - parent:GetStatusResistance()) } )
		parent:AddNewModifier( caster, ability, "modifier_generic_stunned_lua", { duration = stun_duration } )
	end
end

function modifier_peterka_e_debuff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

function modifier_peterka_e_debuff:GetOverrideAnimation()
	return ACT_DOTA_FLAIL
end

function modifier_peterka_e_debuff:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
	}
end

function modifier_peterka_e_debuff:UpdateHorizontalMotion( me, dt )
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not IsValid(me, caster) or not me:IsAlive() or not caster:IsAlive() or not caster:HasModifier("modifier_peterka_e_charge") then
		self:Destroy()
		return
	end
	local fwd = caster:GetForwardVector()
	fwd.z = 0
	local target = GetGroundPosition(caster:GetAbsOrigin() + fwd * 190, me)
	me:SetAbsOrigin( target )
end

function modifier_peterka_e_debuff:OnHorizontalMotionInterrupted()
	self:Destroy()
end


modifier_peterka_e_cooldown = class({})
function modifier_peterka_e_cooldown:IsHidden() return true end
function modifier_peterka_e_cooldown:IsPurgable() return false end