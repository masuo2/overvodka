macan_w = class({})

function macan_w:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/macan_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_marci.vsndevts", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_marci/marci_dispose_aoe_damage.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_marci/marci_dispose_debuff.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_marci/marci_dispose_land_aoe.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_marci/marci_grapple.vpcf", context )
end

function macan_w:Spawn()
	if not IsServer() then return end
end

function macan_w:GetAOERadius()
	return self:GetSpecialValueFor( "enemies_radius" )
end

function macan_w:CastFilterResultTarget( hTarget )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not hTarget or hTarget:IsNull() then
		return UF_FAIL_OTHER
	end
	if caster == hTarget then
		return UF_FAIL_CUSTOM
	end

	local nResult = UnitFilter(
		hTarget,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_CREEP,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		caster:GetTeamNumber()
	)
	if nResult ~= UF_SUCCESS then
		return nResult
	end

	return UF_SUCCESS
end

function macan_w:GetCustomCastErrorTarget( hTarget )
	if self:GetCaster() == hTarget then
		return "#dota_hud_error_cant_cast_on_self"
	end

	return ""
end

function macan_w:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	if target:TriggerSpellAbsorb( self ) then return end

	local duration = self:GetSpecialValueFor( "air_duration" )
	if duration <= 0 then duration = 0.3 end
	local height = self:GetSpecialValueFor( "air_height" )
	local distance = self:GetSpecialValueFor( "throw_distance_behind" )
	local enemies_radius = self:GetSpecialValueFor( "enemies_radius" )
	local radius = self:GetSpecialValueFor( "landing_radius" )
	local stun = self:GetSpecialValueFor( "stun_duration" )
	local damage = self:GetSpecialValueFor( "impact_damage" )
	local targetpos = caster:GetOrigin() - caster:GetForwardVector() * distance

	local targets = FindUnitsInRadius(
		caster:GetTeamNumber(),
		target:GetOrigin(),
		nil,
		enemies_radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
		0,
		false
	)

	if #targets > 0 then
		self:PlayEffects4( caster )
	end

	local damagedEnemies = {}
	local landedPoints = {}

	for _, enemy in pairs( targets ) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			local totaldist = (enemy:GetOrigin() - targetpos):Length2D()
			local arc = enemy:AddNewModifier(
				caster,
				self,
				"modifier_generic_arc_lua",
				{
					target_x = targetpos.x,
					target_y = targetpos.y,
					duration = duration,
					distance = totaldist,
					height = height,
					fix_end = false,
					fix_duration = false,
					isStun = true,
					isForward = true,
					activity = ACT_DOTA_FLAIL,
				}
			)
			if arc and not arc:IsNull() then
				arc:SetEndCallback( function()
					if not caster or caster:IsNull() or not enemy or enemy:IsNull() then return end
					local land_pos = enemy:GetOrigin()
					local ability_ref = (self and not self:IsNull()) and self or nil

					local enemies = FindUnitsInRadius(
						caster:GetTeamNumber(),
						land_pos,
						nil,
						radius,
						DOTA_UNIT_TARGET_TEAM_ENEMY,
						DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
						0,
						0,
						false
					)
					local damageTable = {
						attacker = caster,
						damage = damage,
						damage_type = DAMAGE_TYPE_MAGICAL,
						ability = ability_ref,
					}

					for _, enemy1 in pairs( enemies ) do
						if enemy1 and not enemy1:IsNull() and enemy1:IsAlive() then
							local entidx = enemy1:entindex()
							if not damagedEnemies[entidx] then
								damagedEnemies[entidx] = true
								local enemy1_pos = enemy1:GetOrigin()
								enemy1:AddNewModifier(
									caster,
									ability_ref,
									"modifier_generic_stunned_lua",
									{ duration = stun }
								)
								damageTable.victim = enemy1
								ApplyDamage( damageTable )
								macan_w:PlayEffects2( enemy1_pos, caster )
							end
						end
					end

					local near_existing = false
					for _, prev_pos in ipairs( landedPoints ) do
						if (prev_pos - land_pos):Length2D() < 64 then
							near_existing = true
							break
						end
					end
					if not near_existing then
						table.insert( landedPoints, land_pos )
						GridNav:DestroyTreesAroundPoint( land_pos, radius, false )
						ResolveNPCPositions( land_pos, 128 )
						macan_w:PlayEffects1( land_pos, radius, caster )
					end
				end )
				self:PlayEffects3( caster, enemy, duration )
			end
		end
	end
end

function macan_w:PlayEffects1( point, radius, caster )
	caster = caster or (self and self.IsNull and not self:IsNull() and self:GetCaster())
	local particle_cast = "particles/units/heroes/hero_marci/marci_dispose_land_aoe.vpcf"
	local sound_cast = "Hero_Marci.Grapple.Impact"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, point )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( radius, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	if caster and not caster:IsNull() then
		EmitSoundOnLocationWithCaster( point, sound_cast, caster )
	end
end

function macan_w:PlayEffects2( point, caster )
	caster = caster or (self and self.IsNull and not self:IsNull() and self:GetCaster())
	local particle_cast = "particles/units/heroes/hero_marci/marci_dispose_aoe_damage.vpcf"
	local sound_cast = "Hero_Marci.Grapple.Stun"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 1, point )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	if caster and not caster:IsNull() then
		EmitSoundOnLocationWithCaster( point, sound_cast, caster )
	end
end

function macan_w:PlayEffects3( caster, target, duration )
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_marci/marci_dispose_debuff.vpcf"
	local sound_cast = "Hero_Marci.Grapple.Target"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_POINT_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		target,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		target,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:SetParticleControl( effect_cast, 5, Vector( duration, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, target )
end

function macan_w:PlayEffects4( caster )
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_marci/marci_grapple.vpcf"
	local sound_cast = "Hero_Marci.Grapple.Cast"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_POINT_FOLLOW, caster )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_attack1",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		2,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_attack2",
		Vector( 0, 0, 0 ),
		true
	)
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, caster )
	EmitSoundOn( "govor", caster )
end