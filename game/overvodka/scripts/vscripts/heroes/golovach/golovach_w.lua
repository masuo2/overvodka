golovach_w = class({})

function golovach_w:Precache( context )
	PrecacheResource( "particle", "particles/units/heroes/hero_night_stalker/nightstalker_ulti.vpcf", context )
	PrecacheResource( "particle", "particles/econ/items/queen_of_pain/qop_2022_immortal/queen_2022_scream_of_pain_owner_blue.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/heroes/golovach_sounds.vsndevts", context )
end

function golovach_w:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	EmitSoundOn("golovach_w", caster)
	local caster_origin = caster:GetAbsOrigin()
	local fear_particle1 = ParticleManager:CreateParticle( "particles/econ/items/queen_of_pain/qop_2022_immortal/queen_2022_scream_of_pain_owner_blue.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( fear_particle1, 0, caster_origin )
	ParticleManager:SetParticleControl( fear_particle1, 1, caster_origin )
	ParticleManager:SetParticleControl( fear_particle1, 2, caster_origin )
	ParticleManager:ReleaseParticleIndex( fear_particle1 )
	local fear_particle2 = ParticleManager:CreateParticle( "particles/units/heroes/hero_night_stalker/nightstalker_ulti.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( fear_particle2, 0, caster_origin )
	ParticleManager:ReleaseParticleIndex( fear_particle2 )

	local caster_team = caster:GetTeamNumber()
	local fear_duration = self:GetSpecialValueFor("fear_duration")
	local fear_radius = self:GetSpecialValueFor("fear_radius")
	local damage_table = {
		attacker = caster,
		damage = self:GetSpecialValueFor("damage"),
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = self,
	}
	if fear_radius > 0 then
		local fear_enemies = FindUnitsInRadius(caster_team, caster_origin, nil, fear_radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, 0, FIND_ANY_ORDER, false)
		for _, unit in pairs(fear_enemies) do
			if unit and not unit:IsNull() and unit:IsAlive() then
				unit:AddNewModifier(caster, self, "modifier_dark_willow_debuff_fear", {duration = fear_duration})
				damage_table.victim = unit
				ApplyDamage(damage_table)
			end
		end
	end
	local invis_duration = self:GetSpecialValueFor("invis_duration")
	if invis_duration > 0 and caster and not caster:IsNull() and caster:IsAlive() then
		caster:AddNewModifier(caster, self, "modifier_invisible", {duration = invis_duration})
	end
	local silence_radius = self:GetSpecialValueFor("radius")
	if silence_radius > 0 and caster and not caster:IsNull() then
		local silence_duration = self:GetSpecialValueFor("duration")
		local silence_enemies = FindUnitsInRadius(caster_team, caster_origin, nil, silence_radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, 0, FIND_ANY_ORDER, false)
		for _, unit in pairs(silence_enemies) do
			if unit and not unit:IsNull() and unit:IsAlive() then
				unit:AddNewModifier(caster, self, "modifier_generic_silenced_lua", {duration = silence_duration})
			end
		end
	end
end