LinkLuaModifier( "modifier_serega_topor", "heroes/pirat/serega_topor", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_topor", "heroes/pirat/serega_topor", LUA_MODIFIER_MOTION_NONE )

serega_topor = class({})

function serega_topor:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/pirat_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_razor.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_troll_warlord.vsndevts", context )
	PrecacheResource( "model", "models/heroes/troll_warlord/troll_warlord.vmdl", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_terrorblade/terrorblade_scepter_ground_proj.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/pirat/serega_topor_cast.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_marci/marci_sidekick_self_buff.vpcf", context )
	PrecacheResource( "particle", "particles/status_fx/status_effect_marci_sidekick.vpcf", context )
	PrecacheResource( "particle", "particles/generic_gameplay/generic_lifesteal.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/pirat/serega_topor_axe_projectile.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/pirat/serega_topor_attack_projectile.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/pirat/serega_topor_swipe.vpcf", context )
end

function serega_topor:Spawn()
	if not IsServer() then return end
end

function serega_topor:OnSpellStart()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local topor_duration = self:GetSpecialValueFor( "topor_duration" )
	caster:AddNewModifier( caster, self, "modifier_topor", { duration = topor_duration } )
	local radius = self:GetSpecialValueFor( "radius" )
	local speed = self:GetSpecialValueFor( "speed" )
	local buff_duration = self:GetSpecialValueFor( "buff_duration" )
	local effect = self:PlayEffects( radius, speed )
	self:PlayEffectsNew()
	if buff_duration > 0 then
		caster:AddNewModifier(
			caster,
			self,
			"modifier_generic_lifesteal_lua",
			{ duration = buff_duration }
		)
	end
	local pulse = caster:AddNewModifier(
		caster,
		self,
		"modifier_generic_ring_lua",
		{
			end_radius = radius,
			speed = speed,
			target_team = DOTA_UNIT_TARGET_TEAM_ENEMY,
			target_type = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		}
	)
	if pulse and not pulse:IsNull() then
		pulse:SetCallback( function( enemy )
			if not self or self:IsNull() then return end
			self:OnHit( enemy )
		end)
		pulse:SetEndCallback( function()
			if IsServer() and effect then
				ParticleManager:DestroyParticle( effect, false )
				ParticleManager:ReleaseParticleIndex( effect )
				effect = nil
			end
		end)
	elseif effect then
		ParticleManager:DestroyParticle( effect, false )
		ParticleManager:ReleaseParticleIndex( effect )
		effect = nil
	end
end

function serega_topor:OnHit( enemy )
	if not enemy or enemy:IsNull() or not enemy:IsAlive() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local radius = self:GetSpecialValueFor( "radius" )
	local damage_min = self:GetSpecialValueFor( "damage_min" )
	local damage_max = self:GetSpecialValueFor( "damage_max" )
	local slow_min = self:GetSpecialValueFor( "slow_min" )
	local slow_max = self:GetSpecialValueFor( "slow_max" )
	local duration = self:GetSpecialValueFor( "slow_duration" )
	local distance = (enemy:GetOrigin()-caster:GetOrigin()):Length2D()
	local pct = (radius > 0) and math.min(distance/radius, 1) or 1
	local damage = damage_min + (damage_max-damage_min)*pct
	local slow = slow_min + (slow_max-slow_min)*pct
	EmitSoundOn( "Ability.PlasmaFieldImpact", enemy )
	local damageTable = {
		victim = enemy,
		attacker = caster,
		damage = damage,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = self,
	}
	ApplyDamage(damageTable)
	if enemy and not enemy:IsNull() and enemy:IsAlive() and duration > 0 then
		enemy:AddNewModifier(caster, self, "modifier_dark_willow_debuff_fear", {duration = duration})
		if slow > 0 then
			enemy:AddNewModifier(
				caster,
				self,
				"modifier_serega_topor",
				{
					duration = duration,
					slow = slow,
				}
			)
		end
	end
end

function serega_topor:PlayEffects( radius, speed )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return nil end
	local particle_cast = "particles/units/heroes/hero_terrorblade/terrorblade_scepter_ground_proj.vpcf"
	local sound_cast = "serega_topor"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( speed, radius, 1 ) )
	if not global_sounds_muted then
		EmitSoundOn( sound_cast, caster )
	end
	return effect_cast
end

function serega_topor:PlayEffectsNew()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/pirat/serega_topor_cast.vpcf"
	local effect_cast_new = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:ReleaseParticleIndex( effect_cast_new )
end


modifier_topor = class({})

function modifier_topor:IsPurgable()
	return false
end

function modifier_topor:OnCreated( kv )
	local ability = self:GetAbility()
	local parent = self:GetParent()
	self.as = 1000
	self.projectile = 900
	if ability and not ability:IsNull() then
		self.bat = ability:GetSpecialValueFor( "bat" )
		self.speed = ability:GetSpecialValueFor( "bonus_speed" )
		self.bonus_dmg = ability:GetSpecialValueFor( "bonus_dmg" )
		self.range = ability:GetSpecialValueFor( "range" )
		self.slow = ability:GetSpecialValueFor( "slow_max" )
		self.slow_radius = ability:GetSpecialValueFor( "slow_radius" )
	else
		self.bat = self.bat or 1.4
		self.speed = self.speed or 0
		self.bonus_dmg = self.bonus_dmg or 0
		self.range = self.range or 0
		self.slow = self.slow or 0
		self.slow_radius = self.slow_radius or 0
	end
	if parent and not parent:IsNull() and parent:GetUnitName() == "npc_dota_hero_rubick" then
		self.range = 0
		self.projectile = 0
	end
	if not IsServer() then return end
	if not parent or parent:IsNull() then return end
	if self.original_attack_cap == nil then
		self.original_attack_cap = parent:GetAttackCapability()
	end
	parent:SetAttackCapability( DOTA_UNIT_CAP_RANGED_ATTACK )
	self:StartIntervalThink( 0.4 )
	self:OnIntervalThink()
end

function modifier_topor:OnIntervalThink()
    if not IsServer() then return end

    local parent  = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() then return end

    self:PlayEffects()

    if (self.slow_radius or 0) > 0 and (self.slow or 0) > 0 then
        local enemies = FindUnitsInRadius(
            parent:GetTeamNumber(),
            parent:GetOrigin(),
            nil,
            self.slow_radius,
            DOTA_UNIT_TARGET_TEAM_ENEMY,
            DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
            DOTA_UNIT_TARGET_FLAG_NONE,
            FIND_ANY_ORDER,
            false
        )
        for _, enemy in ipairs(enemies) do
            if enemy and not enemy:IsNull() and enemy:IsAlive() then
                enemy:AddNewModifier(
                    parent,
                    ability,
                    "modifier_serega_topor",
                    { duration = 1, slow = self.slow }
                )
            end
        end
    end

    local origin    = parent:GetAbsOrigin()
    local baseDir   = parent:GetForwardVector(); baseDir.z = 0
    if baseDir:Length2D() < 0.01 then baseDir = Vector(1,0,0) end

    local speed     = 1500
    local distance  = 600
    local startR    = 115
    local endR      = 120

    local baseAngle = math.atan2(baseDir.y, baseDir.x)
    local step      = math.pi / 4

    local info = {
        Ability            = ability,
        EffectName         = "particles/heroes/pirat/serega_topor_axe_projectile.vpcf",
        vSpawnOrigin       = origin,
        fDistance          = distance,
        fStartRadius       = startR,
        fEndRadius         = endR,
        Source             = parent,
        bHasFrontalCone    = false,
        bReplaceExisting   = false,
        iUnitTargetTeam    = DOTA_UNIT_TARGET_TEAM_ENEMY,
        iUnitTargetType    = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        iUnitTargetFlags   = DOTA_UNIT_TARGET_FLAG_NONE,
        bDeleteOnHit       = true,
        bProvidesVision    = true,
        iVisionRadius      = 200,
        iVisionTeamNumber  = parent:GetTeamNumber(),
    }

    for i = 0, 7 do
        local ang = baseAngle + i * step
        info.vVelocity = Vector(math.cos(ang), math.sin(ang), 0) * speed
        ProjectileManager:CreateLinearProjectile(info)
    end
end


function modifier_topor:OnRefresh( kv )
	self:OnCreated( kv )
end

function modifier_topor:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if self.original_attack_cap ~= nil then
		parent:SetAttackCapability( self.original_attack_cap )
	elseif parent:GetUnitName() ~= "npc_dota_hero_rubick" then
		parent:SetAttackCapability( DOTA_UNIT_CAP_MELEE_ATTACK )
	end
end

function modifier_topor:DeclareFunctions()
	local funcs = 
	{
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_BASE_ATTACK_TIME_CONSTANT,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_PROJECTILE_SPEED_BONUS,
		MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_PROJECTILE_NAME,
		MODIFIER_PROPERTY_TRANSLATE_ATTACK_SOUND,
		MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE,
	}
	return funcs
end
function modifier_topor:CheckState()
	local state = {
		[MODIFIER_STATE_SILENCED] = true,
	}

	return state
end
function modifier_topor:GetModifierTotalDamageOutgoing_Percentage()
    return self.bonus_dmg or 0
end
function modifier_topor:GetModifierBaseAttackTimeConstant()
	return self.bat or 1.4
end

function modifier_topor:GetModifierMoveSpeedBonus_Percentage()
	return self.speed or 0
end

function modifier_topor:GetModifierProjectileSpeedBonus()
	return self.projectile or 0
end

function modifier_topor:GetModifierAttackRangeBonus()
	return self.range or 0
end

function modifier_topor:GetModifierModelChange()
	return "models/heroes/troll_warlord/troll_warlord.vmdl"
end

function modifier_topor:GetModifierModelScale()
	return 30
end

function modifier_topor:GetModifierProjectileName()
	return "particles/heroes/pirat/serega_topor_attack_projectile.vpcf"
end

function modifier_topor:GetAttackSound()
	return "Hero_TrollWarlord.Attack"
end

function modifier_topor:GetModifierAttackSpeedBonus_Constant( params )
	return self.as or 0
end
function modifier_topor:PlayEffects()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local particle_cast = "particles/heroes/pirat/serega_topor_swipe.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end


modifier_serega_topor = class({})

function modifier_serega_topor:IsHidden()
	return false
end
function modifier_serega_topor:IsDebuff()
	return true
end
function modifier_serega_topor:IsPurgable()
	return true
end

function modifier_serega_topor:OnCreated( kv )
	self.slow = 0
	if not IsServer() then return end
	self:SetHasCustomTransmitterData( true )
	self.slow = tonumber( kv and kv.slow ) or 0
	self:SetStackCount( math.floor( self.slow + 0.5 ) )
end

function modifier_serega_topor:OnRefresh( kv )
	if not IsServer() then return end
	self.slow = math.max( tonumber( kv and kv.slow ) or 0, self.slow or 0 )
	self:SetStackCount( math.floor( self.slow + 0.5 ) )
	self:SendBuffRefreshToClients()
end


function modifier_serega_topor:AddCustomTransmitterData()
	local data = {
		slow = self.slow or 0
	}

	return data
end

function modifier_serega_topor:HandleCustomTransmitterData( data )
	self.slow = (data and data.slow) or 0
end

function modifier_serega_topor:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
	return funcs
end

function modifier_serega_topor:GetModifierMoveSpeedBonus_Percentage()
	return -(self.slow or 0)
end