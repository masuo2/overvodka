ashab_train = class({})
LinkLuaModifier( "modifier_train", "heroes/ashab/ashab_train", LUA_MODIFIER_MOTION_NONE )

function ashab_train:Precache(context)
	PrecacheResource( "particle", "particles/heroes/ashab/ashab_train_buff.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/heroes/ashab_sounds.vsndevts", context )
end

function ashab_train:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if not global_sounds_muted then
		EmitSoundOn( "ashab_train", caster )
	end
	caster:AddNewModifier( caster, self, "modifier_train", { duration = self:GetSpecialValueFor( "duration" ) } )
end

modifier_train = class({})

function modifier_train:IsPurgable() return false end

function modifier_train:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.model_scale = ability:GetSpecialValueFor( "model_scale" )
		self.bonus_status = ability:GetSpecialValueFor( "bonus_status" )
	else
		self.model_scale = 0
		self.bonus_status = 0
	end
	self.bonus_strength = 0

	if not IsServer() then return end

	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local pct = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("bonus_strength") or 0
	if parent.GetStrength then
		self.bonus_strength = parent:GetStrength() * pct * 0.01
	end

	local particle = ParticleManager:CreateParticle("particles/heroes/ashab/ashab_train_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
	ParticleManager:SetParticleControl(particle, 1, parent:GetAbsOrigin())
	ParticleManager:SetParticleControlEnt(particle, 2, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
	ParticleManager:SetParticleControl(particle, 3, parent:GetAbsOrigin())
	self:AddParticle(particle, false, false, -1, false, false)

	self:SetHasCustomTransmitterData(true)
	self:SendBuffRefreshToClients()
end

function modifier_train:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.model_scale = ability:GetSpecialValueFor( "model_scale" )
		self.bonus_status = ability:GetSpecialValueFor( "bonus_status" )
	end
	if IsServer() then
		self:SendBuffRefreshToClients()
	end
end

function modifier_train:AddCustomTransmitterData()
	return {
		bonus_strength = self.bonus_strength or 0,
	}
end

function modifier_train:HandleCustomTransmitterData( data )
	if not data then return end
	self.bonus_strength = data.bonus_strength or 0
end

function modifier_train:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
		MODIFIER_PROPERTY_STATUS_RESISTANCE,
	}
end

function modifier_train:GetModifierModelScale()
	return self.model_scale or 0
end

function modifier_train:GetModifierBonusStats_Strength()
	return self.bonus_strength or 0
end

function modifier_train:GetModifierStatusResistance()
	return self.bonus_status or 0
end