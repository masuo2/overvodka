LinkLuaModifier( "modifier_papich_e_passive",   "heroes/papich/papich_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_custom_min_health",  "heroes/papich/papich_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_papich_e_charge",    "heroes/papich/papich_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_papich_e",           "heroes/papich/papich_e", LUA_MODIFIER_MOTION_HORIZONTAL )
LinkLuaModifier( "modifier_papich_e_command",   "heroes/papich/papich_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_papich_e_heal",      "heroes/papich/papich_e", LUA_MODIFIER_MOTION_NONE )

papich_e = class({})

function papich_e:IsRefreshable() return false end

function papich_e:Precache(context)
    PrecacheResource( "soundfile", "soundevents/heroes/papich_sounds.vsndevts", context )
    PrecacheResource( "particle", "particles/common/indicators/charge_range_finder.vpcf", context )
end

function papich_e:GetIntrinsicModifierName()
    return "modifier_papich_e_passive"
end

function papich_e:OnChargeFinish( interrupt )
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local mod = caster:FindModifierByName( "modifier_papich_e_charge" )
    if mod and not mod:IsNull() then
        mod.charge_finish = true
        mod:Destroy()
    end

    if interrupt or not caster:IsAlive() then return end
    caster:AddNewModifier( caster, self, "modifier_papich_e", {duration = 30})
end

modifier_papich_e_passive = class({})

function modifier_papich_e_passive:IsHidden() return true end
function modifier_papich_e_passive:IsPurgable() return false end
function modifier_papich_e_passive:RemoveOnDeath() return false end

function modifier_papich_e_passive:OnCreated()
    if not self:GetParent():IsRealHero() then return end
    self.parent = self:GetParent()
    self.ability = self:GetAbility()
    self.check_interval = 0.1

    if IsServer() then
        self:StartIntervalThink(self.check_interval)
    end
end

function modifier_papich_e_passive:OnIntervalThink()
    if not IsServer() then return end
    if self:GetParent():IsTempestDouble() then return end
    if self:GetParent():PassivesDisabled() or self:GetParent():HasModifier("modifier_mazellov_r") then
        if self:GetParent():HasModifier("modifier_custom_min_health") then
            self:GetParent():RemoveModifierByName("modifier_custom_min_health")
        end
        return
    end
    if not self:GetParent():IsAlive() then return end
    if not self.ability or (self.ability.IsNull and self.ability:IsNull()) or not self.parent or self.parent:IsNull() or self.parent:IsIllusion() then return end
    if self.ability:GetLevel() <= 0 or not self.ability:IsCooldownReady() then
        if self.parent:HasModifier("modifier_custom_min_health") then
            self.parent:RemoveModifierByName("modifier_custom_min_health")
        end
        return
    end

    local current_health = self.parent:GetHealth()
    local max_health = self.parent:GetMaxHealth()
    local health_threshold = max_health * 0.05

    if current_health > health_threshold then
        if not self.parent:HasModifier("modifier_custom_min_health") then
            self.parent:AddNewModifier(self.parent, self.ability, "modifier_custom_min_health", {})
        end
    else
        if self.parent:HasModifier("modifier_generic_stunned_lua") then
            self.parent:RemoveModifierByName("modifier_generic_stunned_lua")
        end
        if self.parent:HasModifier("modifier_golovach_e") then
            self.parent:RemoveModifierByName("modifier_golovach_e")
        end
        if self.parent:HasModifier("modifier_dark_willow_debuff_fear") then
            self.parent:RemoveModifierByName("modifier_dark_willow_debuff_fear")
        end
        if self.parent:HasModifier("modifier_generic_arc_lua") then
            self.parent:RemoveModifierByName("modifier_generic_arc_lua")
        end
        if self.parent:HasModifier("modifier_generic_knockback_lua") then
            self.parent:RemoveModifierByName("modifier_generic_knockback_lua")
        end
        if self.parent:HasModifier("modifier_serega_sven") then
            self.parent:RemoveModifierByName("modifier_serega_sven")
        end
        if self.parent:HasModifier("modifier_knockback") then
            self.parent:RemoveModifierByName("modifier_knockback")
        end
		if self.parent:HasModifier("modifier_epstein_r_imprisoned") then
			self.parent:RemoveModifierByName("modifier_epstein_r_imprisoned")
		end
		if self.parent:HasModifier("modifier_pantera_r_imprisoned") then
			self.parent:RemoveModifierByName("modifier_pantera_r_imprisoned")
		end
        if self.parent:HasModifier("modifier_peacemaker_r_debuff") then
            self.parent:RemoveModifierByName("modifier_peacemaker_r_debuff")
        end
        self.parent:Stop()
        local caster = self:GetParent()
        local point = nil
        local fountainEntities = Entities:FindAllByClassname( "ent_dota_fountain")
        for _,fountainEnt in pairs( fountainEntities ) do
            if fountainEnt:GetTeamNumber() == caster:GetTeamNumber() then
               point = fountainEnt:GetAbsOrigin()
               break
            end
        end
        if not point and caster.GetAbsOrigin then
            point = caster:GetAbsOrigin()
        end
        self.parent:StartGesture(ACT_DOTA_CAST_ABILITY_3)
        self.parent:Purge( true, true, false, true, true )
        if point then caster:FaceTowards(point) end
        local duration = self:GetAbility():GetSpecialValueFor( "chargeup_time" )
        caster:AddNewModifier(caster, self.ability, "modifier_papich_e_command", {duration = duration + 0.1})
        self.ability:StartCooldown(self.ability:GetCooldown(self.ability:GetLevel() - 1))
        caster:AddNewModifier(caster, self.ability, "modifier_papich_e_charge", {duration = duration})
        if self.parent:HasModifier("modifier_custom_min_health") then
            self.parent:RemoveModifierByName("modifier_custom_min_health")
        end
        if point then caster:FaceTowards(point) end
    end
end


modifier_custom_min_health = class({})

function modifier_custom_min_health:IsHidden() return true end
function modifier_custom_min_health:IsPurgable() return false end
function modifier_custom_min_health:RemoveOnDeath() return false end

function modifier_custom_min_health:DeclareFunctions()
    return { MODIFIER_PROPERTY_MIN_HEALTH }
end

function modifier_custom_min_health:GetMinHealth()
    return 1
end


modifier_papich_e_command = class({})

function modifier_papich_e_command:IsHidden() return true end
function modifier_papich_e_command:IsDebuff() return false end
function modifier_papich_e_command:IsPurgable() return false end

function modifier_papich_e_command:CheckState()
    return {
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_OUT_OF_GAME] = true,
        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
        [MODIFIER_STATE_SILENCED] = true,
        [MODIFIER_STATE_MUTED] = true,
        [MODIFIER_STATE_INVULNERABLE] = true,
    }
end


modifier_papich_e_heal = class({})

function modifier_papich_e_heal:IsHidden() return true end
function modifier_papich_e_heal:IsPurgable() return false end

function modifier_papich_e_heal:DeclareFunctions()
    return { MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE, MODIFIER_PROPERTY_MANA_REGEN_TOTAL_PERCENTAGE }
end

function modifier_papich_e_heal:GetModifierHealthRegenPercentage()
    return 25
end

function modifier_papich_e_heal:GetModifierTotalPercentageManaRegen()
    return 25
end


modifier_papich_e_charge = class({})

function modifier_papich_e_charge:IsHidden() return false end
function modifier_papich_e_charge:IsDebuff() return false end
function modifier_papich_e_charge:IsPurgable() return false end

function modifier_papich_e_charge:OnCreated( kv )
	if not IsServer() then return end
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	if not IsValid(self.parent, self.ability) then
		self:Destroy()
		return
	end
	EmitSoundOn( "papich_e_start", self.parent )
	local sound_cast = "papich_e_plane_start"
	EmitSoundOn( sound_cast, self.parent )
	self.speed = self.ability:GetSpecialValueFor( "charge_speed" )
	self.turn_speed = self.ability:GetSpecialValueFor( "turn_rate" )
	self.origin = self.parent:GetAbsOrigin()
	self.charge_finish = false
	self.target_angle = self.parent:GetAnglesAsVector().y
	self.current_angle = self.target_angle
	self.face_target = true
	local caster = self.parent
    self.point = caster:GetAbsOrigin()
    local fountainEntities = Entities:FindAllByClassname( "ent_dota_fountain")
    for _,fountainEnt in pairs( fountainEntities ) do
        if fountainEnt:GetTeamNumber() == caster:GetTeamNumber() then
            self.point = fountainEnt:GetAbsOrigin()
            break
        end
    end
    caster:FaceTowards(self.point)
	self:StartIntervalThink( FrameTime() )
	self:SetDirection( self.point )
	self:PlayEffects1()
	self:PlayEffects2()
end

function modifier_papich_e_charge:OnRemoved()
	if not IsServer() then return end
	if not self.charge_finish then
		self.charge_finish = true
		if IsValid(self.ability, self.parent) and self.parent:IsAlive() then
			self.ability:OnChargeFinish( false )
		end
	end
end

function modifier_papich_e_charge:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_LIMIT,
		MODIFIER_PROPERTY_MIN_HEALTH,
	}
end

function modifier_papich_e_charge:GetMinHealth()
    return 1
end


function modifier_papich_e_charge:SetDirection( location )
	local delta = location - self.parent:GetAbsOrigin()
	delta.z = 0
	if delta:Length2D() < 1 then return end
	local dir = delta:Normalized()
	self.target_angle = VectorToAngles( dir ).y
	self.face_target = false
end

function modifier_papich_e_charge:GetModifierMoveSpeed_Limit()
	return 0.1
end

function modifier_papich_e_charge:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_MAGIC_IMMUNE] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_UNTARGETABLE] = true,
	}
end

function modifier_papich_e_charge:OnIntervalThink()
	if not IsValid(self.parent) then return end
	self:TurnLogic( FrameTime() )
	self:SetEffects()
end

function modifier_papich_e_charge:TurnLogic( dt )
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
	local angles = self.parent:GetAnglesAsVector()
	self.parent:SetLocalAngles( angles.x, self.current_angle, angles.z )
end

function modifier_papich_e_charge:PlayEffects1()
	local owner = self.parent:GetPlayerOwner()
	if not owner then return end
	local particle_cast = "particles/common/indicators/charge_range_finder.vpcf"
	local effect_cast = ParticleManager:CreateParticleForPlayer( particle_cast, PATTACH_ABSORIGIN_FOLLOW, self.parent, owner )
	ParticleManager:SetParticleControl( effect_cast, 0, self.parent:GetAbsOrigin() )
	self:AddParticle(effect_cast, false, false, -1, false, false)
	self.effect_cast = effect_cast
	self:SetEffects()
end

function modifier_papich_e_charge:SetEffects()
	if not self.effect_cast then return end
	local target_pos = self.origin + self.parent:GetForwardVector() * self.speed * self:GetElapsedTime()
	ParticleManager:SetParticleControl( self.effect_cast, 1, target_pos )
end

function modifier_papich_e_charge:PlayEffects2()
	local particle_cast = "particles/units/heroes/hero_primal_beast/primal_beast_onslaught_chargeup.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_POINT_FOLLOW, self.parent )
	ParticleManager:SetParticleControl( effect_cast, 0, self.parent:GetAbsOrigin() )
	ParticleManager:SetParticleControlEnt(effect_cast, 1, self.parent, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true)
	self:AddParticle(effect_cast, false, false, -1, false, false)
end


modifier_papich_e = class({})

function modifier_papich_e:IsHidden() return false end
function modifier_papich_e:IsDebuff() return false end
function modifier_papich_e:IsPurgable() return false end

function modifier_papich_e:OnCreated()
	if not IsServer() then return end
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	if not IsValid(self.parent, self.ability) then
		self:Destroy()
		return
	end
	self.speed = self.ability:GetSpecialValueFor( "charge_speed" )
	self.turn_speed = self.ability:GetSpecialValueFor( "turn_rate" )
	self.return_turn_speed = self.ability:GetSpecialValueFor( "return_turn_rate" )
	self.gold = self.ability:GetSpecialValueFor( "gold" )
	self.flight_speed = 1600
	if GetMapName() == "overvodka_5x5" then
		self.flight_speed = 2000
	end
	self.poss = self.parent:GetAbsOrigin()
	self.point = self.poss
	local fountainEntities = Entities:FindAllByClassname( "ent_dota_fountain")
	for _,fountainEnt in pairs( fountainEntities ) do
		if fountainEnt:GetTeamNumber() == self.parent:GetTeamNumber() then
			self.point = fountainEnt:GetAbsOrigin()
			break
		end
    end
    self.k = 0
	self:SetStackCount(0)
	self.tree_radius = 240
	self.height = 50
	self.duration = 0.3
	self.target_angle = self.parent:GetAnglesAsVector().y
	self.current_angle = self.target_angle
	self.face_target = true
	self:SetDirection( self.point )
	self.reached_fountain = false
	self.return_turn_started = false
	self.rest_end_time = nil
	self.return_finish_time = nil
	self.next_tree_time = 0
	self.motion_applied = false

	if not self:ApplyHorizontalMotionController() then
		self:Destroy()
		return
	end
	self.motion_applied = true
	EmitSoundOn( "papich_e_plane", self.parent )
	if not global_sounds_muted then
		EmitSoundOn( "papich_e_fly", self.parent )
	end
end

function modifier_papich_e:OnDestroy()
	if not IsServer() then return end
	if IsValid(self.parent) then
		StopSoundOn( "papich_e_plane", self.parent )
		StopSoundOn( "papich_e_fly", self.parent )
		if self.motion_applied then
			self.parent:RemoveHorizontalMotionController(self)
		end
		if self.parent:IsAlive() then
			self.parent:StartGesture(ACT_DOTA_CAST_ABILITY_3_END)
			FindClearSpaceForUnit( self.parent, self.parent:GetAbsOrigin(), false )
		end
	end
end

function modifier_papich_e:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_DISABLE_TURNING,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
		MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS,
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_MIN_HEALTH,
	}
end

function modifier_papich_e:GetMinHealth()
    return 1
end

function modifier_papich_e:CheckState()
	local state = {
		[MODIFIER_STATE_MAGIC_IMMUNE] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_INVULNERABLE] = true,
	}

	local parent = self:GetParent()
	if not (parent and not parent:IsNull() and parent:HasTalent("special_bonus_unique_papich_8") and self:GetStackCount() >= 1) then
		state[MODIFIER_STATE_COMMAND_RESTRICTED] = true
	end

	return state
end

function modifier_papich_e:GetModifierDisableTurning()
	return 1
end

function modifier_papich_e:SetDirection( location )
	local delta = location - self.parent:GetAbsOrigin()
	delta.z = 0
	if delta:Length2D() < 1 then return end
	local dir = delta:Normalized()
	self.target_angle = VectorToAngles( dir ).y
	self.face_target = false
end

function modifier_papich_e:GetOverrideAnimation()
	return ACT_DOTA_RUN
end

function modifier_papich_e:GetActivityTranslationModifiers()
	return "onslaught_movement"
end

function modifier_papich_e:GetModifierModelChange()
	return "models/arthas/jet.vmdl"
end

function modifier_papich_e:GetModifierModelScale()
	return 0
end

function modifier_papich_e:OnOrder( params )
	if not IsServer() or not IsValid(self.parent) or params.unit ~= self.parent then return end
	if not self.parent:HasTalent("special_bonus_unique_papich_8") or self.k < 1 then return end

	if params.order_type == DOTA_UNIT_ORDER_MOVE_TO_POSITION or params.order_type == DOTA_UNIT_ORDER_MOVE_TO_DIRECTION then
		if params.new_pos then
			self:SetDirection( params.new_pos )
		end
	elseif params.order_type == DOTA_UNIT_ORDER_MOVE_TO_TARGET or
		params.order_type == DOTA_UNIT_ORDER_ATTACK_TARGET
	then
		if params.target and not params.target:IsNull() then
			self:SetDirection( params.target:GetAbsOrigin() )
		end
	end
end

function modifier_papich_e:TurnLogic( dt )
	if self.face_target then return end

	local angle_diff = AngleDiff( self.current_angle, self.target_angle )
	local turn_speed = self.turn_speed*dt
	if self.k >= 1 and self.parent:HasTalent("special_bonus_unique_papich_8") then
		turn_speed = self.return_turn_speed*dt
	end

	local sign = -1
	if angle_diff<0 then sign = 1 end

	if math.abs( angle_diff )<1.1*turn_speed then
		self.current_angle = self.target_angle
		self.face_target = true
	else
		self.current_angle = self.current_angle + sign*turn_speed
	end
	local angles = self.parent:GetAnglesAsVector()
	self.parent:SetLocalAngles( angles.x, self.current_angle, angles.z )
end

function modifier_papich_e:HitLogic(now)
	if now < (self.next_tree_time or 0) then return end
	self.next_tree_time = now + 0.15
	local pos = self.parent:GetAbsOrigin()
	if GridNav:IsNearbyTree(pos, self.tree_radius, false) then
		GridNav:DestroyTreesAroundPoint( pos, self.tree_radius, false )
	end
end

local function ClampToWorld(pos, me)
	local minX, maxX = GetWorldMinX() + 128, GetWorldMaxX() - 128
	local minY, maxY = GetWorldMinY() + 128, GetWorldMaxY() - 128
	local x = math.max(minX, math.min(maxX, pos.x))
	local y = math.max(minY, math.min(maxY, pos.y))
	return Vector(x, y, GetGroundHeight(Vector(x, y, pos.z), me))
end

function modifier_papich_e:UpdateHorizontalMotion( me, dt )
	if not IsServer() then return end
	if not IsValid(me) or not me:IsAlive() or me:IsRooted() then
		self:Destroy()
		return
	end
	local current_time = GameRules:GetGameTime()

	if self.k == 0 then
		if not self.reached_fountain then
			local distance = (self.point - me:GetAbsOrigin()):Length2D()
			if distance < 750 then
				self.speed = 100
			else
				self.speed = self.flight_speed
			end

			if distance < 500 or (GetMapName() ~= "overvodka_5x5" and distance > 11000) or (GetMapName() == "overvodka_5x5" and distance > 20000) then
				self.reached_fountain = true
				self.speed = 0
				self.rest_end_time = current_time + 4
				self.return_turn_started = true
				self:SetDirection( self.poss )
				me:ModifyGold(self.gold, false, 0)
				EmitSoundOn( "papich_e_plane_start", me )
				me:AddNewModifier(me, IsValid(self.ability) and self.ability or nil, "modifier_papich_e_heal", { duration = 4 })
				return
			end

			self:HitLogic(current_time)
			self:TurnLogic( dt )
			local nextpos = ClampToWorld(me:GetAbsOrigin() + me:GetForwardVector() * self.speed * dt, me)
			me:SetAbsOrigin(nextpos)
			return
		end

		if current_time < self.rest_end_time then
			self.speed = 70
			self:TurnLogic( dt )
			local nextpos = ClampToWorld(me:GetAbsOrigin() + me:GetForwardVector() * self.speed * dt, me)
			me:SetAbsOrigin(nextpos)
			return
		end

		self.speed = 0
		self:TurnLogic( dt )
		if not self.face_target then
			return
		end

		self.k = 1
		self:SetStackCount(1)
		self.return_finish_time = current_time + ((self.poss - me:GetAbsOrigin()):Length2D() / self.flight_speed)
	end

	if current_time >= self.return_finish_time then
		if not me:HasTalent("special_bonus_unique_papich_8") then
			me:SetAbsOrigin(GetGroundPosition(self.poss, me))
		end
		EmitSoundOn( "papich_e_end", me )
		self:Destroy()
		return
	end

	self.speed = self.flight_speed
	self:HitLogic(current_time)
	self:TurnLogic( dt )
	local nextpos = ClampToWorld(me:GetAbsOrigin() + me:GetForwardVector() * self.speed * dt, me)
	me:SetAbsOrigin(nextpos)
end

function modifier_papich_e:OnHorizontalMotionInterrupted()
	self:Destroy()
end
