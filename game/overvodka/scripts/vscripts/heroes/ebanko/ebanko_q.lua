LinkLuaModifier( "modifier_ebanko_q", "heroes/ebanko/ebanko_q.lua", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_ebanko_q_slow", "heroes/ebanko/ebanko_q.lua", LUA_MODIFIER_MOTION_NONE )

ebanko_q = class({})

function ebanko_q:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/ebanko_sounds.vsndevts", context)
	PrecacheResource( "particle", "particles/econ/items/crystal_maiden/ti7_immortal_shoulder/cm_ti7_immortal_frostbite.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/ebanko/ebanko_q_cast_aoe.vpcf", context )
	PrecacheResource( "particle", "particles/econ/items/crystal_maiden/cm_screeauk/cm_screeauk_arcana_body_ambient.vpcf", context )
end

function ebanko_q:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local duration = self:GetSpecialValueFor("duration")
	local radius = self:GetSpecialValueFor("radius")
	local targets = FindUnitsInRadius(caster:GetTeamNumber(), caster:GetAbsOrigin(), nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, 0, 0, false)
	local k = caster._ebanko_q_sound_index or 0
	if (k % 2 == 0) then
		EmitSoundOn("zima_holoda", caster)
	else
		EmitSoundOn("ebanul_moroz", caster)
	end
	caster._ebanko_q_sound_index = k + 1
	for _,unit in pairs(targets) do
		if unit and not unit:IsNull() and unit:IsAlive() then
			unit:AddNewModifier(caster, self, "modifier_ebanko_q", {duration = duration})
		end
	end
	local p = ParticleManager:CreateParticle("particles/heroes/ebanko/ebanko_q_cast_aoe.vpcf", PATTACH_WORLDORIGIN, nil)
	ParticleManager:SetParticleControl(p, 0, caster:GetAbsOrigin())
	ParticleManager:SetParticleControl(p, 3, Vector(radius + 45, 0, 0))
	ParticleManager:ReleaseParticleIndex(p)
end

modifier_ebanko_q = class({})
function modifier_ebanko_q:IsHidden() return false end
function modifier_ebanko_q:IsDebuff() return true end
function modifier_ebanko_q:IsPurgable() return true end
function modifier_ebanko_q:OnCreated()
	if not IsServer() then return end
	self.interval = 0.25
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.damage = ability:GetSpecialValueFor("damage")
		self.slow_dur = ability:GetSpecialValueFor("slow_dur")
	else
		self.damage = self.damage or 0
		self.slow_dur = self.slow_dur or 0
	end
	self:StartIntervalThink(self.interval)
	self:OnIntervalThink()
end

function modifier_ebanko_q:OnRefresh()
	if not IsServer() then return end
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.damage = ability:GetSpecialValueFor("damage")
		self.slow_dur = ability:GetSpecialValueFor("slow_dur")
	end
end

function modifier_ebanko_q:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not caster or caster:IsNull() then return end
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.damage = ability:GetSpecialValueFor("damage")
	else
		ability = nil
	end
	local damage = (self.damage or 0) * (self.interval or 0.25)
	ApplyDamage({
		victim = parent,
		attacker = caster,
		damage = damage,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = ability
	})
end

function modifier_ebanko_q:CheckState()
	return {
		[MODIFIER_STATE_ROOTED] = true,
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_INVISIBLE] = false,
	}
end

function modifier_ebanko_q:GetEffectName()
	return "particles/econ/items/crystal_maiden/ti7_immortal_shoulder/cm_ti7_immortal_frostbite.vpcf"
end

function modifier_ebanko_q:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_ebanko_q:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	if not caster or caster:IsNull() then return end
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow_dur = ability:GetSpecialValueFor("slow_dur")
	else
		ability = nil
	end
	local slow_dur = self.slow_dur or 0
	if slow_dur <= 0 then return end
	parent:AddNewModifier(caster, ability, "modifier_ebanko_q_slow", {duration = slow_dur})
end

modifier_ebanko_q_slow = class({})
function modifier_ebanko_q_slow:IsHidden() return false end
function modifier_ebanko_q_slow:IsDebuff() return true end
function modifier_ebanko_q_slow:IsPurgable() return true end
function modifier_ebanko_q_slow:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.ms_slow = ability:GetSpecialValueFor("ms_slow")
		self.as_slow = ability:GetSpecialValueFor("as_slow")
	else
		self.ms_slow = self.ms_slow or 0
		self.as_slow = self.as_slow or 0
	end
end

function modifier_ebanko_q_slow:OnRefresh()
	self:OnCreated()
end

function modifier_ebanko_q_slow:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}
end

function modifier_ebanko_q_slow:GetModifierMoveSpeedBonus_Percentage()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.ms_slow = ability:GetSpecialValueFor("ms_slow")
	end
	return self.ms_slow or 0
end

function modifier_ebanko_q_slow:GetModifierAttackSpeedBonus_Constant()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.as_slow = ability:GetSpecialValueFor("as_slow")
	end
	return self.as_slow or 0
end

function modifier_ebanko_q_slow:GetEffectName()
	return "particles/econ/items/crystal_maiden/cm_screeauk/cm_screeauk_arcana_body_ambient.vpcf"
end

function modifier_ebanko_q_slow:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end