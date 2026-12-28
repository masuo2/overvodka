modifier_golovach_innate = class({})

function modifier_golovach_innate:IsHidden()
	return true
end

function modifier_golovach_innate:OnCreated( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if parent:IsIllusion() then return end
	if ability:GetSpecialValueFor("has_facet") == 1 then
		parent:AddNewModifier(parent, ability, "modifier_golovach_innate_facet_bonus", {})
	end
	self.reincarnate_time = ability:GetSpecialValueFor( "reincarnate_time" )
	self.pending_scepter_respawn = false
end

function modifier_golovach_innate:OnRefresh( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end
	self.reincarnate_time = ability:GetSpecialValueFor( "reincarnate_time" )
end

function modifier_golovach_innate:OnIntervalThink()
	if not IsServer() then return end
	if not self.pending_scepter_respawn then
		self:StartIntervalThink(-1)
		return
	end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then
		self.pending_scepter_respawn = false
		self:StartIntervalThink(-1)
		return
	end
	if not parent:IsAlive() then
		if GameRules:GetGameTime() < (self.pending_scepter_deadline or 0) then
			self:StartIntervalThink(0.05)
			return
		end
		self.pending_scepter_respawn = false
		self:StartIntervalThink(-1)
		return
	end

	self.pending_scepter_respawn = false
	self:StartIntervalThink(-1)

	if not parent:HasScepter() then return end
	local bkb_dur = ability:GetSpecialValueFor("magresist_dur")
	if not bkb_dur or bkb_dur <= 0 then bkb_dur = 4 end
	local silence_dur = ability:GetSpecialValueFor("silence_dur")
	if not silence_dur or silence_dur <= 0 then silence_dur = 3 end
	local radius = ability:GetSpecialValueFor("slow_radius")
	if not radius or radius <= 0 then radius = 900 end

	parent:AddNewModifier(parent, ability, "modifier_black_king_bar_immune", { duration = bkb_dur })
	local enemies = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetOrigin(),
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0,
		0,
		false
	)
	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			enemy:AddNewModifier(
				parent,
				ability,
				"modifier_generic_silenced_lua",
				{ duration = silence_dur }
			)
		end
	end
end

function modifier_golovach_innate:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_REINCARNATION,
	}
	return funcs
end

function modifier_golovach_innate:ReincarnateTime( params )
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or parent:IsIllusion() then return 0 end
	if not ability or ability:IsNull() then return 0 end
	if ability:IsFullyCastable() then
		local reincarnate_time = ability:GetSpecialValueFor("reincarnate_time")
		if not reincarnate_time or reincarnate_time <= 0 then
			reincarnate_time = self.reincarnate_time or 4.0
		end
		self.reincarnate_time = reincarnate_time
		self:Reincarnate()
		if ability:GetSpecialValueFor("has_facet") == 1 then
			local bonusMod = parent:FindModifierByName("modifier_golovach_innate_facet_bonus")
			if bonusMod and not bonusMod:IsNull() then
				bonusMod:IncrementStackCount()
				if parent:HasScepter() then
					bonusMod:IncrementStackCount()
				end
			end
		end
		return reincarnate_time
	end
	return 0
end

function modifier_golovach_innate:Reincarnate()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end

	local has_scepter = parent:HasScepter()
	local cooldown = ability:GetCooldown( ability:GetLevel() - 1 )
	if not cooldown or cooldown <= 0 then
		cooldown = has_scepter and 140 or 200
	end
	ability:StartCooldown(cooldown)

	local reincarnate_time = self.reincarnate_time or 4.0
	AddFOWViewer( parent:GetTeamNumber(), parent:GetAbsOrigin(), 900, reincarnate_time, false)
	if has_scepter then
		local slow_radius = ability:GetSpecialValueFor("slow_radius")
		if not slow_radius or slow_radius <= 0 then slow_radius = 900 end
		local slow_duration = ability:GetSpecialValueFor("slow_duration")
		if not slow_duration or slow_duration <= 0 then slow_duration = 4 end

		local enemies = FindUnitsInRadius(
			parent:GetTeamNumber(),
			parent:GetOrigin(),
			nil,
			slow_radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			0,
			0,
			false
		)
		local parent_origin = parent:GetOrigin()
		for _, enemy in pairs(enemies) do
			if enemy and not enemy:IsNull() and enemy:IsAlive() then
				local direction = enemy:GetOrigin() - parent_origin
				direction.z = 0
				local distance = direction:Length2D()
				if distance > 0.001 then
					direction = direction:Normalized()
				else
					direction = Vector(1, 0, 0)
				end
				enemy:AddNewModifier(
					parent,
					ability,
					"modifier_golovach_innate_debuff",
					{ duration = slow_duration }
				)
				if distance > 0.001 then
					enemy:AddNewModifier(
						parent,
						ability,
						"modifier_generic_arc_lua",
						{
							dir_x = -direction.x,
							dir_y = -direction.y,
							duration = 0.5,
							distance = distance,
							height = 75,
							activity = ACT_DOTA_FLAIL,
						}
					)
				end
			end
		end

		self.pending_scepter_respawn = true
		self.pending_scepter_deadline = GameRules:GetGameTime() + reincarnate_time + 1.0
		self:StartIntervalThink( reincarnate_time )
	end
	self:PlayEffects()
end

function modifier_golovach_innate:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local particle_cast = "particles/econ/items/wraith_king/wraith_king_arcana/wk_arc_reincarn.vpcf"
	local sound_cast = "golovach_innate"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN, parent )
	ParticleManager:SetParticleControl( effect_cast, 0, parent:GetOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( self.reincarnate_time or 4.0, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, parent )
end

modifier_golovach_innate_facet_bonus = class({})

function modifier_golovach_innate_facet_bonus:IsHidden()
	return self:GetStackCount() <= 0
end

function modifier_golovach_innate_facet_bonus:IsPurgable()
	return false
end

function modifier_golovach_innate_facet_bonus:RemoveOnDeath()
	return false
end

function modifier_golovach_innate_facet_bonus:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}
end

function modifier_golovach_innate_facet_bonus:GetModifierPreAttack_BonusDamage()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return self:GetStackCount() * ability:GetSpecialValueFor("facet_damage")
end

function modifier_golovach_innate_facet_bonus:GetModifierAttackSpeedBonus_Constant()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return self:GetStackCount() * ability:GetSpecialValueFor("facet_as")
end
