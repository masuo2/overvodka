serega_radiance = class({})
LinkLuaModifier( "modifier_serega_radiance", "heroes/pirat/serega_radiance", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_serega_radiance_debuff", "heroes/pirat/serega_radiance", LUA_MODIFIER_MOTION_NONE )

function serega_radiance:Precache(context)
	PrecacheResource( "particle", "particles/econ/events/fall_2022/radiance_target_fall2022.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/pirat/serega_radiance_aura.vpcf", context )
end
function serega_radiance:GetIntrinsicModifierName()
	return "modifier_serega_radiance"
end

modifier_serega_radiance = class({})

function modifier_serega_radiance:IsHidden() return true end
function modifier_serega_radiance:IsDebuff() return false end
function modifier_serega_radiance:IsPurgable() return false end

function modifier_serega_radiance:OnCreated( kv )
	if not IsServer() then return end
	self:PlayEffects( self:GetParent() )
end

function modifier_serega_radiance:PlayEffects( target )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/heroes/pirat/serega_radiance_aura.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	self:AddParticle( effect_cast, false, false, -1, false, false )
end

function modifier_serega_radiance:IsAura() return true end
function modifier_serega_radiance:GetAuraRadius()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor("radius")
end
function modifier_serega_radiance:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_serega_radiance:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end
function modifier_serega_radiance:GetModifierAura() return "modifier_serega_radiance_debuff" end
function modifier_serega_radiance:GetAuraDuration() return 0.5 end

modifier_serega_radiance_debuff = class({})

function modifier_serega_radiance_debuff:IsHidden() return false end
function modifier_serega_radiance_debuff:IsDebuff() return true end
function modifier_serega_radiance_debuff:IsPurgable() return false end

function modifier_serega_radiance_debuff:OnCreated()
	local ability = self:GetAbility()
	self.base_miss = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("base_miss") or 0
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then
		return
	end
	local particle = ParticleManager:CreateParticle("particles/econ/events/fall_2022/radiance_target_fall2022.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent, caster)
	ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
	ParticleManager:SetParticleControlEnt(particle, 1, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", caster:GetAbsOrigin(), true)
	self:AddParticle(particle, false, false, -1, false, false)
	self.interval = math.max(ability:GetSpecialValueFor("interval"), 0.1)
	self:StartIntervalThink(self.interval)
end

function modifier_serega_radiance_debuff:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.base_miss = ability:GetSpecialValueFor("base_miss")
	end
end

function modifier_serega_radiance_debuff:OnIntervalThink()
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not ability or ability:IsNull() then return end
	if not caster or caster:IsNull() or not caster:IsAlive() then return end
	if not parent or parent:IsNull() or not parent:IsAlive() then return end
	local interval = self.interval or math.max(ability:GetSpecialValueFor("interval"), 0.1)
	local dmg = ability:GetSpecialValueFor("base_damage") * interval
	if caster:IsIllusion() then
		dmg = dmg / 2
	end
	ApplyDamage({
		victim = parent,
		attacker = caster,
		damage = dmg,
		damage_type = ability:GetAbilityDamageType(),
		ability = ability,
	})
end

function modifier_serega_radiance_debuff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MISS_PERCENTAGE,
	}
end

function modifier_serega_radiance_debuff:GetModifierMiss_Percentage()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		return ability:GetSpecialValueFor( "base_miss" )
	end
	return self.base_miss or 0
end