modifier_stariy_bolt = class({})

function modifier_stariy_bolt:IsHidden()
	return true
end

function modifier_stariy_bolt:IsDebuff()
	return false
end

function modifier_stariy_bolt:IsPurgable()
	return false
end

function modifier_stariy_bolt:OnCreated( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if parent:IsIllusion() then return end
	self.peterka = 0
	self:UpdateValues( ability )
	self:StartIntervalThink( self.interval )
	self:OnIntervalThink()
end

function modifier_stariy_bolt:OnRefresh( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end
	self:UpdateValues( ability )
end

function modifier_stariy_bolt:UpdateValues( ability )
	self.duration = ability:GetSpecialValueFor( "duration" )
	self.interval = math.max( ability:GetSpecialValueFor( "interval" ), 0.1 )
	self.radius = ability:GetSpecialValueFor( "radius" )
	self.damage = ability:GetSpecialValueFor( "damage" )
	self.ms = ability:GetSpecialValueFor( "ms" )
	self.microstun = ability:GetSpecialValueFor( "microstun" )
	self.int_damage = ability:GetSpecialValueFor( "int_damage" )
	self.percent = ability:GetSpecialValueFor( "damage_percent" )
end

function modifier_stariy_bolt:OnDestroy( kv )
end

function modifier_stariy_bolt:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
	if parent:IsIllusion() then return end
	if not ability:IsCooldownReady() then return end
	if not parent:IsAlive() then return end
	if parent:PassivesDisabled() then return end

	local radius = ability:GetSpecialValueFor( "radius" )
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
	if #enemies == 0 then return end

	local has_scepter = parent:HasScepter()
	local linger_duration = has_scepter and ability:GetSpecialValueFor( "linger_time" ) or 0
	local creep_mult = ability:GetSpecialValueFor( "creep_mult" )
	local intellect = parent.GetIntellect and parent:GetIntellect( false ) or 0
	local intellect_damage = intellect * (self.int_damage or 0) * 0.01
	local damage_table = {
		attacker = parent,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = ability
	}

	self:PlayEffectsNew( parent )
	ability:UseResources( false, false, false, true )

	local creep_sound_played = false
	local creep_linger_sound_played = false
	for _, enemy in pairs( enemies ) do
		if not parent or parent:IsNull() or not ability or ability:IsNull() then break end
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			local is_creep = enemy:IsCreep()
			enemy:AddNewModifier(
				parent,
				ability,
				"modifier_stariy_bolt_debuff",
				{
					duration = self.duration,
				}
			)
			local play_bolt_sound = (not is_creep) or (not creep_sound_played)
			if is_creep then creep_sound_played = true end
			self:PlayEffects( enemy, play_bolt_sound )

			if has_scepter and linger_duration > 0 then
				local no_sound = 0
				if is_creep then
					if creep_linger_sound_played then
						no_sound = 1
					else
						creep_linger_sound_played = true
					end
				end
				CreateModifierThinker(
					parent,
					ability,
					"modifier_stariy_lasers_linger_thinker",
					{ duration = linger_duration, no_sound = no_sound },
					enemy:GetAbsOrigin(),
					parent:GetTeamNumber(),
					false
				)
			end

			local dmg = (self.damage or 0) + (self.percent or 0) * enemy:GetMaxHealth() * 0.01 + intellect_damage
			if enemy:GetUnitName() == "npc_dota_hero_necrolyte" then
				if self.peterka == 0 then
					EmitSoundOn( "stariy_peterka", parent )
				end
				self.peterka = (self.peterka + 1) % 10
			end
			if is_creep then
				dmg = dmg * creep_mult
			end
			damage_table.victim = enemy
			damage_table.damage = dmg
			ApplyDamage( damage_table )
		end
	end
end

function modifier_stariy_bolt:PlayEffects( target, bPlaySound )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/heroes/stariy/stariy_bolt_impact.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	if bPlaySound ~= false then
		EmitSoundOn( "Hero_Zuus.LightningBolt", target )
	end
	ParticleManager:SetParticleControl( effect_cast, 1, target:GetOrigin() + Vector( 0, 0, 64 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_stariy_bolt:PlayEffectsNew( target )
	if not target or target:IsNull() then return end
	local particle_cast = "particles/heroes/stariy/stariy_bolt_impact_clouds.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	EmitSoundOn( "yo", target )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end