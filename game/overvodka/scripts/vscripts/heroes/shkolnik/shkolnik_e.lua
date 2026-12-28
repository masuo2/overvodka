LinkLuaModifier("modifier_overvodka_creep", "modifiers/modifier_overvodka_creep", LUA_MODIFIER_MOTION_NONE)

shkolnik_e = class({})

function shkolnik_e:Precache(context)
	PrecacheResource( "particle", "particles/econ/items/queen_of_pain/qop_arcana/qop_arcana_blink_v2_start.vpcf", context )
	PrecacheResource( "particle", "particles/econ/items/queen_of_pain/qop_arcana/qop_arcana_blink_v2_end.vpcf", context )
	PrecacheResource( "soundfile", "soundevents/heroes/shkolnik_sounds.vsndevts", context )
	PrecacheResource( "model", "models/drake/shkolnik/shkolnik.vmdl", context )
end

function shkolnik_e:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	local origin = caster:GetOrigin()
	EmitSoundOnLocationWithCaster( origin, "zveni", caster )
	local max_range = self:GetSpecialValueFor("blink_range")
	local direction = point - origin
	direction.z = 0
	ProjectileManager:ProjectileDodge(caster)
	if direction:Length2D() > max_range then
		direction = direction:Normalized() * max_range
	end
	FindClearSpaceForUnit( caster, origin + direction, true )
	local ab = caster:FindAbilityByName("shkolnik_peremena")
	if ab and not ab:IsNull() and ab:GetLevel() > 0 then
		self:SpawnSchoolboys(caster, origin, ab)
		local duration = self:GetSpecialValueFor("immun")
		if duration > 0 then
			caster:AddNewModifier( caster, self, "modifier_black_king_bar_immune", { duration = duration } )
		end
	end
	self:PlayEffects( origin, direction )
end

function shkolnik_e:SpawnSchoolboys(caster, origin, ab)
	if not caster or caster:IsNull() or not ab or ab:IsNull() then return end
	local level = math.max(1, math.min(4, ab:GetLevel()))
	if caster:HasTalent("special_bonus_unique_shkolnik_7") then level = 6 end
	local duration = ab:GetSpecialValueFor("schoolboys_duration")
	if not duration or duration <= 0 then duration = 15 end
	local playerID = caster.GetPlayerOwnerID and caster:GetPlayerOwnerID() or (caster.GetPlayerID and caster:GetPlayerID() or -1)
	local has_phased_talent = caster:HasTalent("special_bonus_unique_shkolnik_3")
	local team = caster:GetTeamNumber()

	local function spawn_one(pos)
		local unit = CreateUnitByName("npc_schoolboy_"..level, pos, true, caster, nil, team)
		if not unit or unit:IsNull() then return end
		unit:SetOwner(caster)
		if playerID and playerID >= 0 then
			unit:SetControllableByPlayer(playerID, true)
		end
		FindClearSpaceForUnit(unit, unit:GetAbsOrigin(), true)
		unit:AddNewModifier(caster, ab, "modifier_kill", {duration = duration})
		unit:AddNewModifier(caster, ab, "modifier_overvodka_creep", {})
		if has_phased_talent then
			unit:AddNewModifier(caster, ab, "modifier_phased", {})
		end
	end

	spawn_one(origin)
	spawn_one(caster:GetAbsOrigin())
end

function shkolnik_e:PlayEffects( origin, direction )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local dir = (direction and direction:Length2D() > 0.01) and direction:Normalized() or caster:GetForwardVector()
	local particle_cast_a = "particles/econ/items/queen_of_pain/qop_arcana/qop_arcana_blink_v2_start.vpcf"
	local particle_cast_b = "particles/econ/items/queen_of_pain/qop_arcana/qop_arcana_blink_v2_end.vpcf"
	local effect_cast_a = ParticleManager:CreateParticle( particle_cast_a, PATTACH_ABSORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast_a, 0, origin )
	ParticleManager:SetParticleControlForward( effect_cast_a, 0, dir )
	ParticleManager:SetParticleControl( effect_cast_a, 1, origin + direction )
	ParticleManager:ReleaseParticleIndex( effect_cast_a )
	local effect_cast_b = ParticleManager:CreateParticle( particle_cast_b, PATTACH_ABSORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast_b, 0, caster:GetOrigin() )
	ParticleManager:SetParticleControlForward( effect_cast_b, 0, dir )
	ParticleManager:ReleaseParticleIndex( effect_cast_b )
end