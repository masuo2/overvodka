local Cosmetics = require("heroes/sans/sans_cosmetics")

sans_shard = class({})
LinkLuaModifier("modifier_gaster_blaster_shard", "heroes/sans/sans_shard", LUA_MODIFIER_MOTION_NONE)

local LASER_HEIGHT_OFFSET = Vector(0, 0, 75)

local function RotateVector2D(vector, angle)
	local cos = math.cos(angle)
	local sin = math.sin(angle)
	return Vector(vector.x * cos - vector.y * sin, vector.x * sin + vector.y * cos, 0)
end

function sans_shard:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/sans_sounds.vsndevts", context)
    PrecacheUnitByNameSync("npc_gaster_blaster", context)
    PrecacheUnitByNameSync("npc_gaster_blaster_arcana", context)
    PrecacheUnitByNameSync("npc_gaster_blaster_error", context)
    PrecacheResource("particle", "particles/error_sans/sans_shard.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/error_burst.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/sans_laser_error.vpcf", context)
    PrecacheResource("particle", "particles/error_sans/gaster_blaster_spawn.vpcf", context)
    PrecacheResource("particle", "particles/sans/gaster_blaster_spawn.vpcf", context)
	PrecacheResource("particle", "particles/sans_shard.vpcf", context)
    PrecacheResource("particle", "particles/sans_shard_arcana.vpcf", context)
    PrecacheResource("particle", "particles/sans_laser_2.vpcf", context)
    PrecacheResource("particle", "particles/sans_laser_2_arcana.vpcf", context)
    Cosmetics.PrecacheBlasterMuzzleFlash(context)
    PrecacheResource("particle", "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf", context)
    PrecacheResource("particle", "particles/gaster_blaster_spawn_arcana.vpcf", context)
end

function sans_shard:GetAbilityTextureName()
	return Cosmetics.Texture(self:GetCaster(), "sans_shard")
end

function sans_shard:OnAbilityPhaseStart()
	if IsServer() and Cosmetics.IsError(self:GetCaster()) then
		EmitSoundOn("sans_encount", self:GetCaster())
	end
	return true
end

function sans_shard:OnSpellStart()
	local caster = self:GetCaster()
	local projectile_name = Cosmetics.Select(caster, "particles/sans_shard.vpcf", "particles/sans_shard_arcana.vpcf", "particles/error_sans/sans_shard.vpcf")
	ProjectileManager:CreateTrackingProjectile({
		EffectName = projectile_name,
		Ability = self,
		iMoveSpeed = self:GetSpecialValueFor("blast_speed"),
		Source = caster,
		Target = self:GetCursorTarget(),
		iSourceAttachment = DOTA_PROJECTILE_ATTACHMENT_ATTACK_2,
	})
	caster:EmitSound(Cosmetics.IsError(caster) and "sans_shard_launch_error" or "sans_shard")
end

function sans_shard:OnProjectileHit(target)
	if not IsValid(target) or target:IsInvulnerable() or target:IsMagicImmune() or target:TriggerSpellAbsorb(self) then
		return true
	end

	local caster = self:GetCaster()
	if not IsValid(caster) then return true end
	local target_origin = target:GetAbsOrigin()
	local backward_direction = -target:GetForwardVector():Normalized()
	local angle = math.rad(30)
	local delay = self:GetSpecialValueFor("blast_delay")
	local laser_width = self:GetSpecialValueFor("laser_width")
	local vision = self:GetSpecialValueFor("blaster_vision")
	local shot_damage = self:GetSpecialValueFor("damage")
	local damage_type = self:GetAbilityDamageType()
	local team = caster:GetTeamNumber()
	local is_error = Cosmetics.IsError(caster)
	local unit_name = Cosmetics.Select(caster, "npc_gaster_blaster", "npc_gaster_blaster_arcana", "npc_gaster_blaster_error")
	local spawn_particle_name = Cosmetics.Select(caster, "particles/sans/gaster_blaster_spawn.vpcf", "particles/gaster_blaster_spawn_arcana.vpcf", "particles/error_sans/gaster_blaster_spawn.vpcf")
	local laser_particle_name = caster:HasArcana() and "particles/sans_laser_2_arcana.vpcf" or "particles/sans_laser_2.vpcf"
	local shoot_sound = caster:HasArcana() and "gaster_blaster_shoot_arcana" or "gaster_blaster_shoot"

	target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {
		duration = self:GetSpecialValueFor("blast_stun_duration"),
	})

	local function CreateBlaster(position, quiet)
		position = GetGroundPosition(position, caster)
		local blaster = CreateUnitByName(unit_name, position, false, caster, caster, team)
		if not IsValid(blaster) then return end
		local delta = target_origin - position
		delta.z = 0
		local direction = delta:Length2D() > 0.001 and delta:Normalized() or Vector(1, 0, 0)
		blaster:SetForwardVector(direction)
		blaster:AddNewModifier(caster, self, "modifier_gaster_blaster_shard", { quiet = is_error and quiet and 1 or 0 })
		blaster:AddNewModifier(caster, nil, "modifier_kill", { duration = delay + 1.5 })

		local spawn_particle = ParticleManager:CreateParticle(spawn_particle_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
		ParticleManager:SetParticleControl(spawn_particle, 0, position)
		ParticleManager:ReleaseParticleIndex(spawn_particle)
		AddFOWViewer(team, position, vision, 2, false)

		Timers:CreateTimer(delay, function()
			if not IsValid(blaster) or not blaster:IsAlive() then return end
			if not IsValid(caster) then
				blaster:AddNoDraw()
				UTIL_Remove(blaster)
				return
			end

			local laser_end = IsValid(target) and target:GetAbsOrigin() or target_origin
			local units = FindUnitsInLine(team, position, laser_end, nil, laser_width, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0)

			if is_error then
				Cosmetics.PlayErrorLaser(blaster, laser_end, laser_width)
			else
				local particle = ParticleManager:CreateParticle(laser_particle_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
				ParticleManager:SetParticleControl(particle, 9, blaster:GetAbsOrigin() + LASER_HEIGHT_OFFSET)
				ParticleManager:SetParticleControl(particle, 1, laser_end)
				ParticleManager:ReleaseParticleIndex(particle)
				Cosmetics.PlayBlasterMuzzleFlash(caster, blaster:GetAbsOrigin() + LASER_HEIGHT_OFFSET)
			end
			if not is_error or not quiet then
				blaster:EmitSound(is_error and "gaster_blaster_shoot_error" or shoot_sound)
			end

			local damage_table = {attacker = caster, damage = shot_damage, damage_type = damage_type, ability = IsValid(self) and self or nil}
			for _, unit in ipairs(units) do
				if IsValid(unit) and unit:IsAlive() then
					damage_table.victim = unit
					ApplyDamage(damage_table)
				end
			end

			Timers:CreateTimer(0.75, function()
				if not IsValid(blaster) then return end
				blaster:AddNoDraw()
				UTIL_Remove(blaster)
			end)
		end)
	end

	CreateBlaster(target_origin + RotateVector2D(backward_direction, angle) * 600)
	CreateBlaster(target_origin + RotateVector2D(backward_direction, -angle) * 600, true)
	if is_error then
		local burst = ParticleManager:CreateParticle("particles/error_sans/error_burst.vpcf", PATTACH_ABSORIGIN_FOLLOW, target)
		ParticleManager:ReleaseParticleIndex(burst)
		target:EmitSound("sans_shard_hit_error")
	else
		target:EmitSound("sans_shard_hit")
	end
	return true
end

modifier_gaster_blaster_shard = class({})

function modifier_gaster_blaster_shard:IsHidden() return true end
function modifier_gaster_blaster_shard:IsPurgable() return false end

function modifier_gaster_blaster_shard:OnCreated(kv)
	if not IsServer() or (kv and kv.quiet == 1) then return end
	self:GetParent():EmitSound(Cosmetics.Select(self:GetCaster(), "gaster_blaster_start", "gaster_blaster_start_arcana", "gaster_blaster_start_error"))
end

function modifier_gaster_blaster_shard:CheckState()
	return {
		[MODIFIER_STATE_UNSELECTABLE] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
		[MODIFIER_STATE_NOT_ON_MINIMAP] = true,
	}
end

function modifier_gaster_blaster_shard:GetEffectName()
    if Cosmetics.IsError(self:GetCaster()) then return end
    return "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf"
end

function modifier_gaster_blaster_shard:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end
