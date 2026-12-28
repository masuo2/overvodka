ashab_dogon = class({})
LinkLuaModifier( "modifier_ashab_dogon", "heroes/ashab/ashab_dogon", LUA_MODIFIER_MOTION_HORIZONTAL )
LinkLuaModifier( "modifier_ashab_dogon_debuff", "heroes/ashab/ashab_dogon", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_magresist_ashab", "heroes/ashab/ashab_dogon", LUA_MODIFIER_MOTION_NONE )

function ashab_dogon:Precache( context )
	PrecacheResource( "particle", "particles/econ/items/primal_beast/primal_beast_2022_prestige/primal_beast_2022_prestige_onslaught_charge_mesh.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/ashab/ashab_dogon_target.vpcf", context )
	PrecacheResource( "particle", "particles/econ/items/gyrocopter/gyro_ti10_immortal_missile/gyro_ti10_immortal_crimson_missile_explosion.vpcf", context )
	PrecacheResource( "particle", "particles/econ/items/lifestealer/lifestealer_immortal_backbone/lifestealer_immortal_backbone_rage.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/heroes/ashab_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/common_sounds.vsndevts", context )
end

function ashab_dogon:Spawn()
	if not IsServer() then return end
end

function ashab_dogon:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	if target:TriggerSpellAbsorb(self) then return end
	caster:AddNewModifier(
		caster,
		self,
		"modifier_ashab_dogon",
		{ target = target:entindex() }
	)
end

modifier_ashab_dogon = class({})

function modifier_ashab_dogon:IsHidden()
	return false
end
function modifier_ashab_dogon:IsDebuff()
	return false
end
function modifier_ashab_dogon:IsPurgable()
	return false
end

function modifier_ashab_dogon:OnCreated( kv )
	self.parent = self:GetParent()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_ms = ability:GetSpecialValueFor( "movement_speed" )
		self.duration = ability:GetSpecialValueFor( "stun_duration" )
		self.damage = ability:GetSpecialValueFor( "damage" )
		self.magresist_duration = ability:GetSpecialValueFor( "magresist_duration" )
	else
		self.bonus_ms = 0
		self.duration = 0
		self.damage = 0
		self.magresist_duration = 0
	end
	if not IsServer() then return end
	self.interrupted = false
	self.reached_target = false
	self.targets = {}
	self.search_radius = 4000
	self.tree_radius = 150
	self.min_dist = 150
	self.offset = 20

	if not self.parent or self.parent:IsNull() or not kv or not kv.target then
		self.interrupted = true
		self:Destroy()
		return
	end
	self.target = EntIndexToHScript( kv.target )
	if not self.target or self.target:IsNull() or not self.target:IsAlive() then
		self.interrupted = true
		self:Destroy()
		return
	end
	self.direction = self.parent:GetForwardVector()
	self.last_target_pos = self.target:GetOrigin()

	if not self:ApplyHorizontalMotionController() then
		self.interrupted = true
		self:Destroy()
		return
	end
	self:SetTarget( self.target )
	if ability and not ability:IsNull() then
		ability:SetActivated( false )
	end
	EmitSoundOn( "dogon", self.parent )
end

function modifier_ashab_dogon:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus_ms = ability:GetSpecialValueFor( "movement_speed" )
		self.duration = ability:GetSpecialValueFor( "stun_duration" )
		self.damage = ability:GetSpecialValueFor( "damage" )
		self.magresist_duration = ability:GetSpecialValueFor( "magresist_duration" )
	end
	if not IsServer() then return end
	if kv and kv.target then
		local new_target = EntIndexToHScript( kv.target )
		if new_target and not new_target:IsNull() and new_target:IsAlive() then
			self:SetTarget( new_target )
			self.last_target_pos = new_target:GetOrigin()
		end
	end
end

function modifier_ashab_dogon:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if parent and not parent:IsNull() then
		GridNav:DestroyTreesAroundPoint( parent:GetOrigin(), self.tree_radius or 150, true )
		parent:RemoveHorizontalMotionController( self )
		if parent:IsAlive() then
			FindClearSpaceForUnit( parent, parent:GetOrigin(), true )
		end
	end
	if self.debuff and (not self.debuff:IsNull()) then
		self.debuff:Destroy()
	end
	if ability and not ability:IsNull() then
		ability:SetActivated( true )
		ability:UseResources( false, false, false, true )
	end
	if self.interrupted or not self.reached_target then return end
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if self.magresist_duration and self.magresist_duration > 0 then
		parent:AddNewModifier(
			parent,
			ability,
			"modifier_magresist_ashab",
			{ duration = self.magresist_duration }
		)
	end
	local target = self.target
	if not target or target:IsNull() or not target:IsAlive() then return end
	target:AddNewModifier(
		parent,
		ability,
		"modifier_generic_stunned_lua",
		{ duration = self.duration }
	)
	local particle_cast = "particles/econ/items/gyrocopter/gyro_ti10_immortal_missile/gyro_ti10_immortal_crimson_missile_explosion.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( "razgrom", target )
	ApplyDamage({
		attacker = parent,
		victim = target,
		ability = (ability and not ability:IsNull()) and ability or nil,
		damage = self.damage,
		damage_type = DAMAGE_TYPE_MAGICAL
	})
	if not target:IsNull() and target:IsAlive() and not parent:IsNull() and parent:IsAlive() then
		local order = {
			UnitIndex = parent:entindex(),
			OrderType = DOTA_UNIT_ORDER_ATTACK_TARGET,
			TargetIndex = target:entindex(),
		}
		ExecuteOrderFromTable( order )
	end
end

function modifier_ashab_dogon:DeclareFunctions()
	local funcs = {
		MODIFIER_EVENT_ON_ORDER,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
	return funcs
end

function modifier_ashab_dogon:GetOverrideAnimation()
	return ACT_DOTA_POOF_END
end 

function modifier_ashab_dogon:OnOrder( params )
	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() then return end
	if params.unit~=self.parent then return end
	if
		params.order_type==DOTA_UNIT_ORDER_STOP or
		params.order_type==DOTA_UNIT_ORDER_HOLD_POSITION or
		params.order_type==DOTA_UNIT_ORDER_CAST_POSITION or
		params.order_type==DOTA_UNIT_ORDER_CAST_TARGET or
		params.order_type==DOTA_UNIT_ORDER_CAST_TARGET_TREE or
		params.order_type==DOTA_UNIT_ORDER_CAST_RUNE or
		params.order_type==DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION
	then
		self.interrupted = true
		EmitSoundOn( "ashab_oi", self.parent)
		self:Destroy()
	end
end

function modifier_ashab_dogon:GetModifierMoveSpeedBonus_Constant()
	return self.bonus_ms or 0
end

function modifier_ashab_dogon:GetModifierIgnoreMovespeedLimit()
	return 1
end

function modifier_ashab_dogon:UpdateHorizontalMotion( me, dt )
	if not IsServer() then return end
	if not me or me:IsNull() or not me:IsAlive() then
		self.interrupted = true
		self:Destroy()
		return
	end
	if self:CancelLogic() then return end
	if not self.target or self.target:IsNull() then
		self.interrupted = true
		self:Destroy()
		return
	end
	local target_origin = self.target:GetOrigin()
	self.last_target_pos = target_origin
	local direction = target_origin - me:GetOrigin()
	direction.z = 0
	local dist = direction:Length2D()
	if dist < self.min_dist then
		self.reached_target = true
		self:Destroy()
		return
	end
	if dist > 0 then
		direction = direction / dist
	else
		direction = self.direction or me:GetForwardVector()
	end
	local pos = me:GetOrigin() + direction * me:GetIdealSpeed() * dt
	pos = GetGroundPosition( pos, me )
	me:SetOrigin( pos )
	self.direction = direction
	me:FaceTowards( target_origin )
end

function modifier_ashab_dogon:OnHorizontalMotionInterrupted()
	if not IsServer() then return end
	self.interrupted = true
	self:Destroy()
end

function modifier_ashab_dogon:CancelLogic()
	if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() then
		self.interrupted = true
		self:Destroy()
		return true
	end
	local check = self.parent:IsHexed() or self.parent:IsStunned() or self.parent:IsRooted()
	if check then
		EmitSoundOn( "ashab_oi", self.parent)
		self.interrupted = true
		self:Destroy()
		return true
	end
	if not self.target or self.target:IsNull() or not self.target:IsAlive() then
		local search_origin = (self.target and not self.target:IsNull()) and self.target:GetOrigin() or self.last_target_pos or self.parent:GetOrigin()
		local enemies = FindUnitsInRadius(
			self.parent:GetTeamNumber(),
			search_origin,
			nil,
			self.search_radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE + DOTA_UNIT_TARGET_FLAG_NO_INVIS,
			FIND_CLOSEST,
			false
		)
		if not enemies or #enemies < 1 then
			self.interrupted = true
			self:Destroy()
			return true
		else
			self:SetTarget( enemies[1] )
			self.last_target_pos = enemies[1]:GetOrigin()
		end
	end
	return false
end

function modifier_ashab_dogon:SetTarget( target )
	if self.debuff and (not self.debuff:IsNull()) then
		self.debuff:Destroy()
	end
	if not target or target:IsNull() then return end
	self.debuff = target:AddNewModifier(
		self.parent,
		self:GetAbility(),
		"modifier_ashab_dogon_debuff",
		{}
	)
	self.target = target
	self.targets[target] = true
end

function modifier_ashab_dogon:GetEffectName()
	return "particles/econ/items/primal_beast/primal_beast_2022_prestige/primal_beast_2022_prestige_onslaught_charge_mesh.vpcf"
end

function modifier_ashab_dogon:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

modifier_ashab_dogon_debuff = class({})

function modifier_ashab_dogon_debuff:IsDebuff()
	return true
end
function modifier_ashab_dogon_debuff:IsHidden()
	return true
end
function modifier_ashab_dogon_debuff:IsPurgable()
	return false
end

function modifier_ashab_dogon_debuff:OnCreated( kv )
	if not IsServer() then return end
	self:PlayEffects()
end

function modifier_ashab_dogon_debuff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PROVIDES_FOW_POSITION,
	}
	return funcs
end

function modifier_ashab_dogon_debuff:GetModifierProvidesFOWVision()
	return 1
end

function modifier_ashab_dogon_debuff:CheckState()
	local state = {
		[MODIFIER_STATE_PROVIDES_VISION] = true,
	}
	return state
end

function modifier_ashab_dogon_debuff:PlayEffects()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/ashab/ashab_dogon_target.vpcf"
	local effect_cast = ParticleManager:CreateParticleForTeam( particle_cast, PATTACH_OVERHEAD_FOLLOW, parent, caster:GetTeamNumber() )
	self:AddParticle(effect_cast, false, false, -1, false, false)
end

modifier_magresist_ashab = class({})

function modifier_magresist_ashab:IsPurgable()
	return false
end

function modifier_magresist_ashab:CheckState()
	return {
		[MODIFIER_STATE_DEBUFF_IMMUNE] = true,
	}
end
function modifier_magresist_ashab:GetEffectName()
	return "particles/econ/items/lifestealer/lifestealer_immortal_backbone/lifestealer_immortal_backbone_rage.vpcf"
end

function modifier_magresist_ashab:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end