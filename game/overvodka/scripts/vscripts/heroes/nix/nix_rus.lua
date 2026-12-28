nix_rus = class({})
LinkLuaModifier( "modifier_nix_rus", "heroes/nix/nix_rus", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_nix_rus_debuff", "heroes/nix/nix_rus", LUA_MODIFIER_MOTION_NONE )

function nix_rus:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/nix_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/heroes/nix/nix_rus_aura.vpcf", context)
	PrecacheResource("particle", "particles/heroes/nix/forms/pravin/nix_rus_aura.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_green.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_red.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_oracle/oracle_fatesedict_disarm_ovrhead.vpcf", context)
end

function nix_rus:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	if not global_sounds_muted then
		EmitSoundOn( "nix_rus", caster )
	end
	caster:AddNewModifier( caster, self, "modifier_nix_rus", { duration = self:GetSpecialValueFor( "duration" ) } )
end

modifier_nix_rus = class({})

function modifier_nix_rus:IsPurgable() return false end

function modifier_nix_rus:GetCurrentParticleName()
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster:HasModifier("modifier_nix_swap_pravin") then
		return "particles/heroes/nix/forms/pravin/nix_rus_aura.vpcf"
	end

	return "particles/heroes/nix/nix_rus_aura.vpcf"
end

function modifier_nix_rus:RefreshParticle()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local particle_name = self:GetCurrentParticleName()
	if self.current_particle_name == particle_name then return end

	if self.particle then
		ParticleManager:DestroyParticle(self.particle, false)
		ParticleManager:ReleaseParticleIndex(self.particle)
		self.particle = nil
	end

	local radius = self.radius or 0
	self.particle = ParticleManager:CreateParticle(particle_name, PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControl(self.particle, 1, Vector(radius + 25, radius + 25, radius + 25))
	self.current_particle_name = particle_name
end

function modifier_nix_rus:ApplyRusTick()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:IsAlive() then return end

	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	local dps = valid_ability and valid_ability:GetSpecialValueFor("dps") or (self.dps or 0)
	local radius = valid_ability and valid_ability:GetSpecialValueFor("radius") or (self.radius or 0)
	if valid_ability then
		self.dps = dps
		self.radius = radius
	end

	local damage = dps * (self.logic_interval or 0.5)
	if damage <= 0 or radius <= 0 then return end

	local enemies = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetAbsOrigin(),
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0,
		0,
		false
	)

	local damage_table = {
		attacker = parent,
		damage = damage,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = valid_ability,
	}
	for _, unit in pairs(enemies) do
		if self:IsNull() or parent:IsNull() or not parent:IsAlive() then break end
		if unit and not unit:IsNull() and unit:IsAlive() then
			damage_table.victim = unit
			damage_table.ability = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
			ApplyDamage(damage_table)
		end
	end
end

function modifier_nix_rus:OnCreated()
	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	self.model_scale = valid_ability and valid_ability:GetSpecialValueFor( "model_scale" ) or 0
	self.bonus_strength = valid_ability and valid_ability:GetSpecialValueFor( "bonus_strength" ) or 0
	self.radius = valid_ability and valid_ability:GetSpecialValueFor( "radius" ) or 0
	self.dps = valid_ability and valid_ability:GetSpecialValueFor( "dps" ) or 0
	self.logic_interval = 0.5
	if not IsServer() then return end
	self.next_logic_time = GameRules:GetGameTime() + self.logic_interval
	self:ApplyRusTick()
	if self:IsNull() then return end
	self:RefreshParticle()
	self:StartIntervalThink(0.1)
end

function modifier_nix_rus:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.model_scale = ability:GetSpecialValueFor( "model_scale" )
		self.bonus_strength = ability:GetSpecialValueFor( "bonus_strength" )
		local new_radius = ability:GetSpecialValueFor( "radius" )
		self.dps = ability:GetSpecialValueFor( "dps" )
		if new_radius ~= self.radius then
			self.radius = new_radius
			if IsServer() and self.particle then
				ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius + 25, self.radius + 25, self.radius + 25))
			end
		end
	end
end

function modifier_nix_rus:OnDestroy()
	if not IsServer() then return end
	if self.particle then
		ParticleManager:DestroyParticle(self.particle, false)
		ParticleManager:ReleaseParticleIndex(self.particle)
		self.particle = nil
	end
	local parent = self:GetParent()
end

function modifier_nix_rus:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:IsAlive() then
		self:Destroy()
		return
	end

	self:RefreshParticle()

	local game_time = GameRules:GetGameTime()
	local interval = self.logic_interval or 0.5
	local ticks = 0
	while game_time >= (self.next_logic_time or game_time) and ticks < 4 do
		self.next_logic_time = (self.next_logic_time or game_time) + interval
		ticks = ticks + 1
		self:ApplyRusTick()
		if self:IsNull() then return end
	end
	if (self.next_logic_time or game_time) < game_time then
		self.next_logic_time = game_time + interval
	end
end

function modifier_nix_rus:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
	}
end

function modifier_nix_rus:GetModifierModelScale()
	return self.model_scale or 0
end

function modifier_nix_rus:GetModifierBonusStats_Strength()
	return self.bonus_strength or 0
end

function modifier_nix_rus:IsAura() return true end
function modifier_nix_rus:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_nix_rus:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO end
function modifier_nix_rus:GetModifierAura() return "modifier_nix_rus_debuff" end
function modifier_nix_rus:GetAuraDuration() return 0.5 end

function modifier_nix_rus:GetAuraRadius()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		return ability:GetSpecialValueFor("radius")
	end
	return self.radius or 0
end

modifier_nix_rus_debuff = class({})

function modifier_nix_rus_debuff:IsHidden() return false end
function modifier_nix_rus_debuff:IsDebuff() return true end
function modifier_nix_rus_debuff:IsStunDebuff() return false end
function modifier_nix_rus_debuff:IsPurgable() return false end

function modifier_nix_rus_debuff:UpdateDebuffState()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() then return end

	if parent.GetStrength and ability and not ability:IsNull() then
		self.lose_strength = parent:GetStrength() * ability:GetSpecialValueFor("str_loss") * 0.01
	elseif not self.lose_strength then
		self.lose_strength = 0
	end

	self.scepter = (caster and not caster:IsNull() and caster:HasScepter()) and true or false
	if self.scepter and not self._has_disarm_fx then
		local effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_oracle/oracle_fatesedict_disarm_ovrhead.vpcf", PATTACH_OVERHEAD_FOLLOW, parent )
		self:AddParticle( effect_cast, false, false, -1, false, false )
		self._has_disarm_fx = true
	end
	self:SendBuffRefreshToClients()
end

function modifier_nix_rus_debuff:OnCreated()
	self.lose_strength = 0
	self.scepter = false
	self._txData = self._txData or {}
	if not IsServer() then return end
	self:SetHasCustomTransmitterData(true)
	self:UpdateDebuffState()
end

function modifier_nix_rus_debuff:OnRefresh()
	if not IsServer() then return end
	self:UpdateDebuffState()
end

function modifier_nix_rus_debuff:AddCustomTransmitterData()
	self._txData = self._txData or {}
	self._txData.lose_strength = self.lose_strength or 0
	self._txData.scepter = self.scepter and 1 or 0
	return self._txData
end

function modifier_nix_rus_debuff:HandleCustomTransmitterData(data)
	if not data then return end
	self.lose_strength = tonumber(data.lose_strength) or 0
	self.scepter = (tonumber(data.scepter) or 0) == 1
end

function modifier_nix_rus_debuff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}
end

function modifier_nix_rus_debuff:CheckState()
	return {
		[MODIFIER_STATE_DISARMED] = self.scepter == true,
	}
end

function modifier_nix_rus_debuff:GetModifierBonusStats_Strength()
	return self.lose_strength or 0
end

function modifier_nix_rus_debuff:GetModifierAttackSpeedBonus_Constant()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor("as_loss")
end

function modifier_nix_rus_debuff:GetModifierModelScale()
	return -30
end

function modifier_nix_rus_debuff:GetEffectName()
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster:HasModifier("modifier_nix_swap_pravin") then
		return "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_red.vpcf"
	end

	return "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_green.vpcf"
end

function modifier_nix_rus_debuff:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end