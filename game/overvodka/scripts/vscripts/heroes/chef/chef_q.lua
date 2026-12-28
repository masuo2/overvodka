chef_shout = class({})

function chef_shout:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/chef_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/econ/items/beastmaster/bm_shoulder_ti7/bm_shoulder_ti7_roar.vpcf", context)
end

function chef_shout:GetAOERadius()
    return self:GetSpecialValueFor( "radius" )
end

local CHEF_Q_SOUNDS = {"chef_q_1", "chef_q_2", "chef_q_3"}

function chef_shout:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return true end
    self.playedSoundIndex = RandomInt(1, #CHEF_Q_SOUNDS)
    EmitSoundOn(CHEF_Q_SOUNDS[self.playedSoundIndex], caster)
    return true
end

function chef_shout:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if self.playedSoundIndex and caster and not caster:IsNull() then
        StopSoundOn(CHEF_Q_SOUNDS[self.playedSoundIndex], caster)
    end
    self.playedSoundIndex = nil
end

function chef_shout:OnSpellStart()
    if not IsServer() then return end
    self.playedSoundIndex = nil
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end
    if target:TriggerSpellAbsorb( self ) then return end
	self:PlayEffects( target )
	local damage = self:GetSpecialValueFor( "damage" )
    local duration = self:GetSpecialValueFor( "duration" )
    local maxmana = caster:GetMaxMana()
    local pctmana = self:GetSpecialValueFor( "pctmana" )
    local dmgfinal = damage + maxmana * pctmana / 100
    local damage_table = {
        damage = dmgfinal,
        attacker = caster,
        damage_type = caster:HasScepter() and DAMAGE_TYPE_PURE or self:GetAbilityDamageType(),
        ability = self,
    }
    local radius = self:GetSpecialValueFor( "radius" )
    local talent = caster:FindAbilityByName("special_bonus_unique_chef_8")
    if talent and not talent:IsNull() and talent:GetLevel() > 0 and radius > 0 then
        local target_location = target:GetAbsOrigin()
        local target_teams = self:GetAbilityTargetTeam()
        local target_types = self:GetAbilityTargetType()
        local units = FindUnitsInRadius(caster:GetTeamNumber(), target_location, nil, radius, target_teams, target_types, 0, 0, false)
        for _, unit in ipairs(units) do
            if unit and not unit:IsNull() and unit:IsAlive() then
                damage_table.victim = unit
                unit:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {duration = duration})
                ApplyDamage(damage_table)
            end
        end
    else
        if target:IsAlive() then
            damage_table.victim = target
            target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", {duration = duration})
            ApplyDamage(damage_table)
        end
    end
end

function chef_shout:PlayEffects( target )
    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/econ/items/beastmaster/bm_shoulder_ti7/bm_shoulder_ti7_roar.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_CUSTOMORIGIN, nil )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		"attach_mouth",
		Vector(0,0,0),
		true
	)
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		1,
		target,
		PATTACH_POINT_FOLLOW,
		"attach_hitloc",
		Vector(0,0,0),
		true
	)
	ParticleManager:ReleaseParticleIndex( effect_cast )
end