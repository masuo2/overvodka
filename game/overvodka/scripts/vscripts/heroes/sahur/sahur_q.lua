sahur_q = class({})

LinkLuaModifier( "modifier_sahur_q", "heroes/sahur/sahur_q", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier("modifier_sahur_facet_bonus", "heroes/sahur/sahur_q", LUA_MODIFIER_MOTION_NONE)

function sahur_q:Precache( context )
	PrecacheResource("soundfile", "soundevents/heroes/sahur_sounds.vsndevts", context)
end

function sahur_q:GetIntrinsicModifierName()
	if self:GetSpecialValueFor("has_facet") == 1 then
		return "modifier_sahur_facet_bonus"
	end
end

function sahur_q:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	EmitSoundOn( "prov", caster )
	local bonusDuration = 0
	local bonusMod = caster:FindModifierByName("modifier_sahur_facet_bonus")
	if bonusMod and not bonusMod:IsNull() then
		bonusDuration = bonusMod:GetStackCount() * self:GetSpecialValueFor("duration_increase")
	end
	local finalDuration = self:GetSpecialValueFor("duration") + bonusDuration
	if finalDuration > 0 then
		caster:AddNewModifier( caster, self, "modifier_sahur_q", { duration = finalDuration } )
	end
end

modifier_sahur_q = class({})

function modifier_sahur_q:IsPurgable()
	return false
end

function modifier_sahur_q:OnCreated( kv )
	local ability = self:GetAbility()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	self.move_speed = 0
	self.model_scale = 0
	self.bonus_agility = 0
	self.agility = 0
	self.scepter = false
	self.has_facet = false
	if not ability or ability:IsNull() then return end
	self.move_speed = ability:GetSpecialValueFor( "move_speed" )
	self.model_scale = ability:GetSpecialValueFor( "model_scale" )
	self.bonus_agility = ability:GetSpecialValueFor( "bonus_agility" )
	if parent and not parent:IsNull() and parent.GetAgility then
		self.agility = parent:GetAgility() * self.bonus_agility * 0.01
	end
	self.scepter = caster ~= nil and not caster:IsNull() and caster:HasScepter()
	if self.scepter then
		self.model_scale = self.model_scale - 10
	end
	self.has_facet = (ability:GetSpecialValueFor("has_facet") == 1)
end

function modifier_sahur_q:OnRefresh( kv )
	local ability = self:GetAbility()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not ability or ability:IsNull() then return end
	local prev_agility = self.agility or 0
	self.move_speed = ability:GetSpecialValueFor( "move_speed" )
	self.model_scale = ability:GetSpecialValueFor( "model_scale" )
	self.bonus_agility = ability:GetSpecialValueFor( "bonus_agility" )
	if parent and not parent:IsNull() and parent.GetAgility then
		local base_agility = math.max(0, parent:GetAgility() - prev_agility)
		self.agility = base_agility * self.bonus_agility * 0.01
	end
	self.scepter = caster ~= nil and not caster:IsNull() and caster:HasScepter()
	if self.scepter then
		self.model_scale = self.model_scale - 10
	end
	self.has_facet = (ability:GetSpecialValueFor("has_facet") == 1)
end

function modifier_sahur_q:DeclareFunctions()
	local funcs = 
	{
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
		MODIFIER_EVENT_ON_HERO_KILLED
	}
	return funcs
end

function modifier_sahur_q:CheckState()
	local state = {
		[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
		[MODIFIER_STATE_UNSELECTABLE] = self.scepter == true,
	}
	return state
end

function modifier_sahur_q:OnHeroKilled(params)
	if not IsServer() then return end
	if not self.has_facet then return end
	if not params then return end
	local parent = self:GetParent()
	local target = params.target
	if not parent or parent:IsNull() or not target or target:IsNull() then return end
	if params.attacker ~= parent then return end
	if not parent:IsRealHero() or parent:IsIllusion() then return end
	if target:GetTeamNumber() == parent:GetTeamNumber() then return end
	if not target:IsRealHero() or target:IsIllusion() then return end
	local bonusMod = parent:FindModifierByName("modifier_sahur_facet_bonus")
	if bonusMod and not bonusMod:IsNull() then
		bonusMod:IncrementStackCount()
	end
end

function modifier_sahur_q:GetModifierModelScale( params )
	return self.model_scale or 0
end

function modifier_sahur_q:GetModifierMoveSpeedBonus_Percentage( params )
	return self.move_speed or 0
end

function modifier_sahur_q:GetModifierBonusStats_Agility( params )
	return self.agility or 0
end

modifier_sahur_facet_bonus = class({})

function modifier_sahur_facet_bonus:IsHidden()
	if self:GetStackCount() > 0 then
    	return false
	else
		return true
	end
end

function modifier_sahur_facet_bonus:IsPurgable() return false end
function modifier_sahur_facet_bonus:RemoveOnDeath() return false end

function modifier_sahur_facet_bonus:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_TOOLTIP,
    }
end

function modifier_sahur_facet_bonus:OnTooltip()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
    return self:GetStackCount() * ability:GetSpecialValueFor("duration_increase")
end