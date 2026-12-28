LinkLuaModifier( "modifier_chillzone_thinker", "heroes/chillguy/chillzone", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_chillzone_effect", "heroes/chillguy/chillzone", LUA_MODIFIER_MOTION_NONE )

chillzone = class({})

function chillzone:Precache(context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_faceless_void.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/heroes/chillguy_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/heroes/chillguy/chillzone_zone.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_faceless_void/faceless_void_chrono_speed.vpcf", context)
end



function chillzone:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function chillzone:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	if not point then return end
	local duration = self:GetSpecialValueFor( "duration" )
	local vision = self:GetSpecialValueFor( "vision_radius" )
	local thinker = CreateModifierThinker( caster, self, "modifier_chillzone_thinker", { duration = duration }, point, caster:GetTeamNumber(), false )
	if thinker and not thinker:IsNull() then
		self.thinker = thinker:FindModifierByName( "modifier_chillzone_thinker" )
	end
	AddFOWViewer( caster:GetTeamNumber(), point, vision, duration, false )
end


modifier_chillzone_thinker = class({})

function modifier_chillzone_thinker:OnCreated()
	local ability = self:GetAbility()
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "radius" ) or 700

	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local effect_cast = ParticleManager:CreateParticle( "particles/heroes/chillguy/chillzone_zone.vpcf", PATTACH_ABSORIGIN, parent )
	ParticleManager:SetParticleControl( effect_cast, 0, parent:GetAbsOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( self.radius, self.radius, self.radius ) )
	self:AddParticle( effect_cast, false, false, -1, false, false )
	EmitSoundOn( "Hero_FacelessVoid.Chronosphere", parent )
	EmitSoundOn( "chillzone", parent )
end

function modifier_chillzone_thinker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		if parent.AddNoDraw then
			parent:AddNoDraw()
		end
		Timers:CreateTimer(FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end)
	end
end

function modifier_chillzone_thinker:CheckState()
	return {
		[MODIFIER_STATE_FROZEN] = true,
	}
end

function modifier_chillzone_thinker:IsAura() return true end
function modifier_chillzone_thinker:GetModifierAura() return "modifier_chillzone_effect" end
function modifier_chillzone_thinker:GetAuraRadius() return self.radius or 0 end
function modifier_chillzone_thinker:GetAuraDuration() return 0.01 end
function modifier_chillzone_thinker:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_BOTH end
function modifier_chillzone_thinker:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end
function modifier_chillzone_thinker:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES end


modifier_chillzone_effect = class({})

function modifier_chillzone_effect:IsHidden() return false end
function modifier_chillzone_effect:IsDebuff() return not self:NotAffected() end
function modifier_chillzone_effect:IsStunDebuff() return not self:NotAffected() end
function modifier_chillzone_effect:IsPurgable() return false end
function modifier_chillzone_effect:GetPriority() return MODIFIER_PRIORITY_ULTRA end

function modifier_chillzone_effect:NotAffected()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then
		return false
	end
	if parent == caster then return true end
	if parent:GetTeamNumber() == caster:GetTeamNumber() then return true end
	if parent.GetPlayerOwnerID and caster.GetPlayerOwnerID then
		local casterID = caster:GetPlayerOwnerID()
		if casterID ~= -1 and parent:GetPlayerOwnerID() == casterID then
			return true
		end
	end
	return false
end

function modifier_chillzone_effect:OnCreated()
	self.speed = 550
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor("slow")
	else
		self.slow = self.slow or -60
	end
	if IsServer() then
		local parent = self:GetParent()
		if not parent or parent:IsNull() then return end
		if not self:NotAffected() then
			if not parent:IsBuilding() and parent.InterruptMotionControllers then
				parent:InterruptMotionControllers( false )
			end
		else
			self:PlayEffects()
		end
	end
end

function modifier_chillzone_effect:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor("slow")
	end
end

function modifier_chillzone_effect:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE_MIN,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_INCOMING_PHYSICAL_DAMAGE_PERCENTAGE,
	}
end

function modifier_chillzone_effect:GetModifierMoveSpeed_AbsoluteMin()
	if self:NotAffected() then return self.speed or 550 end
end

function modifier_chillzone_effect:GetModifierMoveSpeedBonus_Percentage()
	if not self:NotAffected() then return self.slow or 0 end
end

function modifier_chillzone_effect:GetModifierIncomingPhysicalDamage_Percentage()
	return -100
end

function modifier_chillzone_effect:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_SILENCED] = true,
		[MODIFIER_STATE_MUTED] = true,
		[MODIFIER_STATE_INVISIBLE] = false,
	}
end

function modifier_chillzone_effect:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_faceless_void/faceless_void_chrono_speed.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt( effect_cast, 0, parent, PATTACH_ABSORIGIN_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
	self:AddParticle( effect_cast, false, false, -1, false, false )
end