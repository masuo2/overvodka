sans_shard = class({})
LinkLuaModifier("modifier_gaster_blaster_shard", "heroes/sans/sans_shard", LUA_MODIFIER_MOTION_NONE)

local LASER_HEIGHT_OFFSET = Vector(0, 0, 75)

local function RotateVector2D(vector, angle)
	local cos = math.cos(angle)
	local sin = math.sin(angle)
	return Vector(vector.x * cos - vector.y * sin, vector.x * sin + vector.y * cos, 0)
end

function sans_shard:Precache(context)
	PrecacheResource("particle", "particles/sans_shard.vpcf", context)
    PrecacheResource("particle", "particles/sans_shard_arcana.vpcf", context)
    PrecacheResource("particle", "particles/sans_laser_2.vpcf", context)
    PrecacheResource("particle", "particles/sans_laser_2_arcana.vpcf", context)
    PrecacheResource("particle", "particles/sams/gaster_blaster_shoot_endcap.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf", context)
    PrecacheResource("particle", "particles/gaster_blaster_spawn_arcana.vpcf", context)
end

function sans_shard:GetAbilityTextureName()
	return self:GetCaster():HasArcana() and "sans_shard_arcana" or "sans_shard"
end

function sans_shard:OnSpellStart()
	local caster = self:GetCaster()
	local projectile_name = caster:HasArcana() and "particles/sans_shard_arcana.vpcf" or "particles/sans_shard.vpcf"
	ProjectileManager:CreateTrackingProjectile({
		EffectName = projectile_name,
		Ability = self,
		iMoveSpeed = self:GetSpecialValueFor("blast_speed"),
		Source = caster,
		Target = self:GetCursorTarget(),
		iSourceAttachment = DOTA_PROJECTILE_ATTACHMENT_ATTACK_2,
	})
	caster:EmitSound("sans_shard")
end

function sans_shard:OnProjectileHit(target)
	if not IsValid(target) or target:IsInvulnerable() or target:IsMagicImmune() or target:TriggerSpellAbsorb(self) then
		return true
	end

	local caster = self:GetCaster()
	local target_origin = target:GetAbsOrigin()
	local backward_direction = -target:GetForwardVector():Normalized()
	local angle = math.rad(30)
	local delay = self:GetSpecialValueFor("blast_delay")
	local laser_width = self:GetSpecialValueFor("laser_width")
	local vision = self:GetSpecialValueFor("blaster_vision")
	local unit_name = caster:HasArcana() and "npc_gaster_blaster_arcana" or "npc_gaster_blaster"
	local spawn_particle_name = caster:HasArcana() and "particles/gaster_blaster_spawn_arcana.vpcf" or "particles/sans/gaster_blaster_spawn.vpcf"
	local laser_particle_name = caster:HasArcana() and "particles/sans_laser_2_arcana.vpcf" or "particles/sans_laser_2.vpcf"
	local shoot_sound = caster:HasArcana() and "gaster_blaster_shoot_arcana" or "gaster_blaster_shoot"

	target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {
		duration = self:GetSpecialValueFor("blast_stun_duration"),
	})

	local function CreateBlaster(position)
		local blaster = CreateUnitByName(unit_name, position, false, caster, caster, caster:GetTeamNumber())
		local direction = (target_origin - position):Normalized()
		blaster:SetForwardVector(direction)
		blaster:AddNewModifier(caster, self, "modifier_gaster_blaster_shard", {})

		local spawn_particle = ParticleManager:CreateParticle(spawn_particle_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
		ParticleManager:SetParticleControl(spawn_particle, 0, position)
		ParticleManager:ReleaseParticleIndex(spawn_particle)
		AddFOWViewer(caster:GetTeamNumber(), position, vision, 2, false)

		Timers:CreateTimer(delay, function()
			if not IsValid(blaster) or not blaster:IsAlive() then return end

			local laser_end = IsValid(target) and target:GetAbsOrigin() or target_origin
			local units = FindUnitsInLine(caster:GetTeamNumber(), position, laser_end, nil, laser_width, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0)

			local particle = ParticleManager:CreateParticle(laser_particle_name, PATTACH_ABSORIGIN_FOLLOW, blaster)
			ParticleManager:SetParticleControl(particle, 9, blaster:GetAbsOrigin() + LASER_HEIGHT_OFFSET)
			ParticleManager:SetParticleControl(particle, 1, laser_end)
			ParticleManager:ReleaseParticleIndex(particle)
			local endcap_particle = ParticleManager:CreateParticle("particles/sams/gaster_blaster_shoot_endcap.vpcf", PATTACH_WORLDORIGIN, nil)
			ParticleManager:SetParticleControl(endcap_particle, 3, blaster:GetAbsOrigin() + LASER_HEIGHT_OFFSET)
			ParticleManager:ReleaseParticleIndex(endcap_particle)
			blaster:EmitSound(shoot_sound)

			local damage_table = {attacker = caster, damage = self:GetSpecialValueFor("damage"), damage_type = self:GetAbilityDamageType(), ability = self}
			for _, unit in ipairs(units) do
				damage_table.victim = unit
				ApplyDamage(damage_table)
			end

			Timers:CreateTimer(0.75, function()
				if not IsValid(blaster) then return end
                blaster:AddNoDraw()
                blaster:ForceKill(false)
			end)
		end)
	end

	CreateBlaster(target_origin + RotateVector2D(backward_direction, angle) * 600)
	CreateBlaster(target_origin + RotateVector2D(backward_direction, -angle) * 600)
	target:EmitSound("sans_shard_hit")
	return true
end

modifier_gaster_blaster_shard = class({})

function modifier_gaster_blaster_shard:IsHidden() return true end
function modifier_gaster_blaster_shard:IsPurgable() return false end

function modifier_gaster_blaster_shard:OnCreated()
	if not IsServer() then return end
	self:GetParent():EmitSound(self:GetCaster():HasArcana() and "gaster_blaster_start_arcana" or "gaster_blaster_start")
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
    return "particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf"
end

function modifier_gaster_blaster_shard:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end