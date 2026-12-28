LinkLuaModifier( "modifier_stray_w_facet_damage", "heroes/stray/stray_w_facet", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stray_w_facet", "heroes/stray/stray_w_facet", LUA_MODIFIER_MOTION_NONE )
stray_w_facet = class({})
local k = 0
function stray_w_facet:Precache(context)
    PrecacheResource("particle", "particles/econ/items/bloodseeker/bloodseeker_ti7/bloodseeker_ti7_thirst_owner.vpcf", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_lion.vsndevts", context)
	PrecacheResource("particle", "particles/units/heroes/hero_rubick/rubick_finger_of_death.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/venomancer/veno_2021_immortal_arms/veno_2021_immortal_poison_debuff.vpcf", context)
end

function stray_w_facet:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not IsValid(caster, target) then return end
    local target_origin = target:GetAbsOrigin()
    if target:TriggerSpellAbsorb(self) then return end
    self:PlayEffects( target )
    if k == 0 then
        EmitSoundOn("stray_w_1", caster)
        k = 1
    elseif k == 1 then
        EmitSoundOn("stray_w_2", caster)
        k = 2
    elseif k == 2 then
        EmitSoundOn("stray_w_3", caster)
        k = 0
    end
    local damage = self:GetSpecialValueFor("damage")

    local vector = (target_origin - caster:GetAbsOrigin())
    local dist = vector:Length2D() + 30
    vector.z = 0
    if vector:Length2D() < 1e-3 then
        vector = caster:GetForwardVector()
        vector.z = 0
    end
    vector = vector:Normalized()

    local duration = 0.1

    if dist > 300 then
        duration = 0.3
    end

    local knockback = caster:AddNewModifier(
        caster,
        self,
        "modifier_generic_knockback_lua",
        {
            direction_x = vector.x,
            direction_y = vector.y,
            distance = dist,
            duration = duration,
            height = 30,
            IsStun = true,
            IsFlail = false,
        }
    )
    if not IsValid(knockback) then return end

    local particle = ParticleManager:CreateParticle("particles/econ/items/bloodseeker/bloodseeker_ti7/bloodseeker_ti7_thirst_owner.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    knockback:AddParticle(particle, false, false, -1, false, false)

    local damage_mod = caster:AddNewModifier(caster, self, "modifier_stray_w_facet_damage", {duration = duration, target = target:entindex()})

    local callback = function( bInterrupted )
        if IsValid(damage_mod) then
            damage_mod:Destroy()
        end
        if bInterrupted then return end
        if not IsValid(caster, self) or not caster:IsAlive() then return end
        FindClearSpaceForUnit(caster, caster:GetAbsOrigin(), true)
        if not IsValid(target) or not target:IsAlive() then return end
        target:EmitSound("Hero_Riki.Attack")
        caster:FaceTowards(target:GetAbsOrigin())
        ApplyDamage({ victim = target, attacker = caster, ability = self, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL })
        if IsValid(target) and target:IsAlive() then
            target:AddNewModifier(caster, self, "modifier_stray_w_facet", {duration = self:GetSpecialValueFor("debuff_duration") * (1 - target:GetStatusResistance())})
            FindClearSpaceForUnit(target, target:GetAbsOrigin(), true)
        end
    end
    knockback:SetEndCallback( callback )
end

function stray_w_facet:PlayEffects( target )
	local particle_cast = "particles/units/heroes/hero_rubick/rubick_finger_of_death.vpcf"
	local sound_cast = "Hero_Lion.FingerOfDeathImpact"
	local caster = self:GetCaster()
	local direction = (caster:GetAbsOrigin() - target:GetAbsOrigin()):Normalized()

	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN, caster )
	local attach = "attach_attack1"
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		caster,
		PATTACH_POINT_FOLLOW,
		attach,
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
	ParticleManager:SetParticleControl( effect_cast, 2, target:GetAbsOrigin() )
	ParticleManager:SetParticleControl( effect_cast, 3, target:GetAbsOrigin() + direction )
	ParticleManager:SetParticleControlForward( effect_cast, 3, -direction )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, target )
end

modifier_stray_w_facet_damage = class({})
function modifier_stray_w_facet_damage:IsPurgable() return false end
function modifier_stray_w_facet_damage:IsPurgeException() return false end
function modifier_stray_w_facet_damage:IsHidden() return true end
function modifier_stray_w_facet_damage:OnCreated(params)
    if not IsServer() then return end
    local ability = self:GetAbility()
    if not IsValid(ability) then
        self:Destroy()
        return
    end
    self.target = params and params.target and EntIndexToHScript(params.target) or nil
    self.targets = {}
    self.damage = ability:GetSpecialValueFor("damage")
    self:StartIntervalThink(0.05)
end
function modifier_stray_w_facet_damage:OnRefresh(params)
    self:OnCreated(params)
end
function modifier_stray_w_facet_damage:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not IsValid(caster, ability) or not caster:IsAlive() then
        self:Destroy()
        return
    end
    local units = FindUnitsInRadius(caster:GetTeamNumber(), caster:GetAbsOrigin(), nil, 200, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, 0, false)
    local damage_table = {
        attacker = caster,
        ability = ability,
        damage = self.damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
    }
    for _, unit in pairs(units) do
        if IsValid(unit) and unit:IsAlive() and unit ~= self.target and self.targets[unit:entindex()] == nil then
            self.targets[unit:entindex()] = true
            damage_table.victim = unit
            ApplyDamage(damage_table)
        end
    end
end

modifier_stray_w_facet = class({})

function modifier_stray_w_facet:IsDebuff() return true end
function modifier_stray_w_facet:IsPurgable() return true end

function modifier_stray_w_facet:OnCreated()
    local ability = self:GetAbility()
    self.slow = IsValid(ability) and ability:GetSpecialValueFor("slow") or 0
    if not IsServer() then return end
    if not IsValid(ability) then
        self:Destroy()
        return
    end
    self.interval = 0.5
    self.damage = ability:GetSpecialValueFor("damage_per_second") * self.interval
    self:StartIntervalThink(self.interval)
end

function modifier_stray_w_facet:OnRefresh()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.slow = ability:GetSpecialValueFor("slow")
        if IsServer() then
            self.damage = ability:GetSpecialValueFor("damage_per_second") * (self.interval or 0.5)
        end
    end
end

function modifier_stray_w_facet:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(caster, parent, ability) or not parent:IsAlive() then
        self:Destroy()
        return
    end
    ApplyDamage({
        victim = parent,
        attacker = caster,
        ability = ability,
        damage = self.damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
    })
end

function modifier_stray_w_facet:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
    return funcs
end

function modifier_stray_w_facet:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if IsValid(ability) then
        return ability:GetSpecialValueFor("slow")
    end
    return self.slow or 0
end

function modifier_stray_w_facet:GetEffectName()
    return "particles/econ/items/venomancer/veno_2021_immortal_arms/veno_2021_immortal_poison_debuff.vpcf"
end

function modifier_stray_w_facet:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end