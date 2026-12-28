t2x2_scepter = class({})
LinkLuaModifier( "modifier_t2x2_scepter", "heroes/t2x2/t2x2_scepter", LUA_MODIFIER_MOTION_NONE )

function t2x2_scepter:Spawn()
    if CustomIndicator and CustomIndicator.RegisterLinear then
        CustomIndicator:RegisterLinear(self, { range = "arrow_range", radius = "arrow_width" })
    end
end

function t2x2_scepter:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/t2x2_sounds.vsndevts", context )
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_muerta.vsndevts", context )
    PrecacheResource("particle", "particles/heroes/t2x2/t2x2_scepter_projectile.vpcf", context )
    PrecacheResource("particle", "particles/common/debuffs/fear/fear_debuff.vpcf", context )
    PrecacheResource("particle", "particles/status_fx/status_effect_doom.vpcf", context )
end

function t2x2_scepter:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return false end
    EmitSoundOn("t2x2_scepter_cast", caster)
    return true
end

function t2x2_scepter:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
end

function t2x2_scepter:OnSpellStart()
    if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local origin = caster:GetOrigin()
	local point = self:GetCursorPosition()
	local projectile_name = "particles/heroes/t2x2/t2x2_scepter_projectile.vpcf"
	local projectile_speed = self:GetSpecialValueFor("arrow_speed")
	local projectile_distance = self:GetSpecialValueFor("arrow_range")
	local projectile_start_radius = self:GetSpecialValueFor("arrow_width")
	local projectile_end_radius = self:GetSpecialValueFor("arrow_width")
	local projectile_vision = self:GetSpecialValueFor("arrow_vision")

	local min_damage = self:GetSpecialValueFor("damage")
	local bonus_damage = self:GetSpecialValueFor( "arrow_bonus_damage" )
	local min_stun = self:GetSpecialValueFor( "arrow_min_stun" )
	local max_stun = self:GetSpecialValueFor( "arrow_max_stun" )
	local max_distance = self:GetSpecialValueFor( "arrow_max_stunrange" )

	local dir = Vector( point.x - origin.x, point.y - origin.y, 0 )
	if dir:Length2D() < 0.01 then
		dir = caster:GetForwardVector()
		dir.z = 0
		if dir:Length2D() < 0.01 then
			dir = Vector( 1, 0, 0 )
		end
	end
	local projectile_direction = dir:Normalized()

	local attach = caster:ScriptLookupAttachment("attach_attack1")
	local spawn_origin = origin + Vector(0, 0, 100)
	if attach and attach > 0 then
		spawn_origin = caster:GetAttachmentOrigin(attach)
	end

	local info = {
		Source = caster,
		Ability = self,
		vSpawnOrigin = spawn_origin,
		
	    bDeleteOnHit = true,
	    
	    iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY,
	    iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,
	    iUnitTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
	    
	    EffectName = projectile_name,
	    fDistance = projectile_distance,
	    fStartRadius = projectile_start_radius,
	    fEndRadius = projectile_end_radius,
		vVelocity = projectile_direction * projectile_speed,
	
		bHasFrontalCone = false,
		bReplaceExisting = false,
		fExpireTime = GameRules:GetGameTime() + 10.0,
		
		bProvidesVision = true,
		iVisionRadius = projectile_vision,
		iVisionTeamNumber = caster:GetTeamNumber(),

		ExtraData = {
			originX = origin.x,
			originY = origin.y,
			originZ = origin.z,

			max_distance = max_distance,
			min_stun = min_stun,
			max_stun = max_stun,

			min_damage = min_damage,
			bonus_damage = bonus_damage,
		}
	}
	ProjectileManager:CreateLinearProjectile(info)
	EmitSoundOn( "t2x2_scepter_shoot", caster )
end

function t2x2_scepter:OnProjectileHit_ExtraData( hTarget, vLocation, extraData )
    if not IsServer() then return end
	if not hTarget or hTarget:IsNull() or not hTarget:IsAlive() then return false end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not extraData then return true end
	vLocation = vLocation or hTarget:GetAbsOrigin()
	local origin = Vector( extraData.originX or 0, extraData.originY or 0, extraData.originZ or 0 )
	local distance = (vLocation - origin):Length2D()
	local max_distance = extraData.max_distance or 0
	local bonus_pct = max_distance > 0 and math.min(1, distance / max_distance) or 1
	if (not hTarget:IsConsideredHero()) and (not hTarget:IsAncient()) then
		local damageTable = {
			victim = hTarget,
			attacker = caster,
			damage = hTarget:GetHealth() + 1,
			damage_type = DAMAGE_TYPE_PURE,
			ability = self,
			damage_flags = DOTA_DAMAGE_FLAG_HPLOSS,
		}
		ApplyDamage(damageTable)
		return true
	end
	EmitSoundOn( "Hero_Muerta.DeadShot.Ricochet.Impact", hTarget )
    EmitSoundOn( "Hero_Muerta.DeadShot.Fear", hTarget )
	local damageTable = {
		victim = hTarget,
		attacker = caster,
		damage = (extraData.min_damage or 0) + (extraData.bonus_damage or 0) * bonus_pct,
		damage_type = DAMAGE_TYPE_PURE,
		ability = self,
	}
	ApplyDamage(damageTable)
	if hTarget and not hTarget:IsNull() and hTarget:IsAlive() then
		local dur = math.max(extraData.min_stun or 0, (extraData.max_stun or 0) * bonus_pct)
		if dur > 0 then
			hTarget:AddNewModifier(
				caster,
				self,
				"modifier_t2x2_scepter",
				{ duration = dur }
			)
		end
	end
	AddFOWViewer( caster:GetTeamNumber(), vLocation, 500, 3, false )
	return true
end

modifier_t2x2_scepter = class({})

function modifier_t2x2_scepter:IsHidden() return false end
function modifier_t2x2_scepter:IsDebuff() return true end
function modifier_t2x2_scepter:IsPurgable() return false end
function modifier_t2x2_scepter:OnCreated()
    if not IsServer() then return end
end

function modifier_t2x2_scepter:CheckState()
	local state = {
		[MODIFIER_STATE_SILENCED] = true,
		[MODIFIER_STATE_MUTED] = true,
	}
	return state
end

function modifier_t2x2_scepter:GetStatusEffectName()
	return "particles/status_fx/status_effect_doom.vpcf"
end

function modifier_t2x2_scepter:StatusEffectPriority()
	return MODIFIER_PRIORITY_SUPER_ULTRA
end

function modifier_t2x2_scepter:GetEffectName()
	return "particles/common/debuffs/fear/fear_debuff.vpcf"
end

function modifier_t2x2_scepter:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end