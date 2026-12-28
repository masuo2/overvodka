LinkLuaModifier( "modifier_invincible_r_slow", "heroes/invincible/invincible_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_invincible_r_buff", "heroes/invincible/invincible_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_invincible_r_debuff", "heroes/invincible/invincible_r", LUA_MODIFIER_MOTION_NONE)
invincible_r = class({})

function invincible_r:Precache(context)
    PrecacheResource("particle", "particles/heroes/invincible/invincible_r_cast.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/skins/arcana/invincible_r_cast.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/invincible_r_cast_self.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/invincible_r_cast_chain.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/skins/arcana/invincible_r_cast_chain.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/invincible_r_marker.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/invincible_r_tether.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/skins/arcana/invincible_r_tether.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/invincible_r_debuff.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/skins/arcana/invincible_r_debuff.vpcf", context)
    PrecacheResource("particle", "particles/heroes/invincible/skins/arcana/invincible_r_cast_self.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/invincible_sounds.vsndevts", context)
end

function invincible_r:GetAbilityTextureName()
    local caster = self:GetCaster()
    if IsValid(caster) and caster:HasArcana() then
        return "invincible_r_arcana"
    end
    return "invincible_r"
end

function invincible_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local sound = "invincible_r"
    local self_particle = "particles/heroes/invincible/invincible_r_cast_self.vpcf"
    local cast_particle = "particles/heroes/invincible/invincible_r_cast.vpcf"
    local cast_chain = "particles/heroes/invincible/invincible_r_cast_chain.vpcf"
    if caster:HasArcana() then
        sound = "invincible_r_arcana"
        self_particle = "particles/heroes/invincible/skins/arcana/invincible_r_cast_self.vpcf"
        cast_particle = "particles/heroes/invincible/skins/arcana/invincible_r_cast.vpcf"
        cast_chain = "particles/heroes/invincible/skins/arcana/invincible_r_cast_chain.vpcf"
    end
    EmitSoundOn(sound, caster)
    local caster_origin = caster:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle( self_particle, PATTACH_ABSORIGIN_FOLLOW, caster )
    ParticleManager:SetParticleControl( effect_cast, 0, caster_origin )
    ParticleManager:SetParticleControl( effect_cast, 1, caster_origin )
    ParticleManager:SetParticleControl( effect_cast, 2, caster_origin )
    ParticleManager:SetParticleControl( effect_cast, 5, caster_origin )
    ParticleManager:SetParticleControl( effect_cast, 12, caster_origin )
    ParticleManager:ReleaseParticleIndex( effect_cast )
    local effect_cast_caster = ParticleManager:CreateParticle( cast_particle, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( effect_cast_caster, 0, caster_origin )
	ParticleManager:ReleaseParticleIndex( effect_cast_caster )
    caster:AddNewModifier(caster, self, "modifier_invincible_r_buff", {duration = self:GetSpecialValueFor("duration")})
    local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetOrigin(),
		nil,
		self:GetSpecialValueFor("radius"),
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_CLOSEST,
		false
	)
    local found = false
    local slow_dur = self:GetSpecialValueFor("slow_dur")
    local chain_dur = self:GetSpecialValueFor("chain_dur")
    for _,enemy in pairs(enemies) do
        if IsValid(enemy) and enemy:IsAlive() then
            local status_mult = math.max(0, 1 - enemy:GetStatusResistance())
            local slow_time = slow_dur * status_mult
            if slow_time > 0 then
                enemy:AddNewModifier(
                    caster,
                    self,
                    "modifier_invincible_r_slow",
                    {duration = slow_time}
                )
            end
            if not found and enemy:IsHero() then
                local chain_time = chain_dur * status_mult
                if chain_time > 0 then
                    enemy:AddNewModifier(caster, self, "modifier_invincible_r_debuff", { duration = chain_time })
                end
                local effect_cast_target = ParticleManager:CreateParticle( cast_chain, PATTACH_ABSORIGIN_FOLLOW, caster )
                ParticleManager:SetParticleControlEnt( effect_cast_target, 0, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
                ParticleManager:SetParticleControlEnt( effect_cast_target, 1, enemy, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
                ParticleManager:ReleaseParticleIndex( effect_cast_target )
                found = true
            else
                enemy:AddNewModifier(
                    caster,
                    self,
                    "modifier_knockback",
                    {
                        center_x = caster_origin.x,
                        center_y = caster_origin.y,
                        center_z = caster_origin.z,
                        duration = 0.5,
                        knockback_duration = 0.5,
                        knockback_distance = 500,
                        knockback_height = 100
                    }
                )
            end
        end
    end
end

modifier_invincible_r_slow = class({})
function modifier_invincible_r_slow:IsHidden() return false end
function modifier_invincible_r_slow:IsDebuff() return true end
function modifier_invincible_r_slow:IsPurgable() return false end

function modifier_invincible_r_slow:OnCreated()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.slow = ability:GetSpecialValueFor("slow")
    end
end

function modifier_invincible_r_slow:OnRefresh()
    self:OnCreated()
end

function modifier_invincible_r_slow:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_invincible_r_slow:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if IsValid(ability) then
        return ability:GetSpecialValueFor("slow")
    end
    return self.slow or 0
end

modifier_invincible_r_buff = class({})
function modifier_invincible_r_buff:IsHidden() return false end
function modifier_invincible_r_buff:IsDebuff() return false end
function modifier_invincible_r_buff:IsPurgable() return false end

function modifier_invincible_r_buff:OnCreated()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.bonus_ms = ability:GetSpecialValueFor("bonus_ms")
        self.bonus_armor = ability:GetSpecialValueFor("bonus_armor")
        self.bonus_as = ability:GetSpecialValueFor("bonus_as")
    end
end

function modifier_invincible_r_buff:OnRefresh()
    self:OnCreated()
end

function modifier_invincible_r_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
    }
end

function modifier_invincible_r_buff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if IsValid(ability) then
        return ability:GetSpecialValueFor("bonus_ms")
    end
    return self.bonus_ms or 0
end

function modifier_invincible_r_buff:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    if IsValid(ability) then
        return ability:GetSpecialValueFor("bonus_armor")
    end
    return self.bonus_armor or 0
end

function modifier_invincible_r_buff:GetModifierAttackSpeedBonus_Constant()
    local ability = self:GetAbility()
    if IsValid(ability) then
        return ability:GetSpecialValueFor("bonus_as")
    end
    return self.bonus_as or 0
end

modifier_invincible_r_debuff = class({})

function modifier_invincible_r_debuff:IsHidden() return false end
function modifier_invincible_r_debuff:IsDebuff() return true end
function modifier_invincible_r_debuff:IsPurgable()
	return false
end

function modifier_invincible_r_debuff:OnCreated( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	self.range = IsValid(ability) and ability:GetSpecialValueFor("range") or 300
	self.limit = 550
	self:PlayEffects1()
	self:PlayEffects2(true)
    self.effect_lifesteal = 0
	self:StartIntervalThink(0.1)
end

function modifier_invincible_r_debuff:OnRefresh( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	if IsValid(ability) then
		self.range = ability:GetSpecialValueFor("range")
	end
end

function modifier_invincible_r_debuff:OnDestroy( kv )
	if not IsServer() then return end
	self:PlayEffects2(false)
end

function modifier_invincible_r_debuff:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent, caster) or not parent:IsAlive() or not caster:IsAlive() then
        self:Destroy()
        return
    end
    local ability = self:GetAbility()
	local range = IsValid(ability) and ability:GetSpecialValueFor( "range" ) or (self.range or 300)
	local vector_distance = caster:GetAbsOrigin() - parent:GetAbsOrigin()
	local distance = vector_distance:Length2D()
	if distance >= range then
		local facingAngle = parent:GetAnglesAsVector().y
		local angleToPair = VectorToAngles(vector_distance).y
		local angleDifference = math.abs(AngleDiff( angleToPair, facingAngle ))
		if angleDifference > 90 then
			self.limit = 0.01
		else
			self.limit = 550
		end
	else
		self.limit = 550
	end
end

function modifier_invincible_r_debuff:DeclareFunctions()
	local funcs = 
	{
		MODIFIER_PROPERTY_MOVESPEED_LIMIT,
	}

	return funcs
end

function modifier_invincible_r_debuff:CheckState()
	local state = {
		[MODIFIER_STATE_TETHERED] = true,
	}
	return state
end

function modifier_invincible_r_debuff:GetModifierMoveSpeed_Limit()
	return self.limit
end

function modifier_invincible_r_debuff:PlayEffects1()
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent) then return end
    local has_arcana = IsValid(caster) and caster:HasArcana()
    local debuff = "particles/heroes/invincible/invincible_r_debuff.vpcf"
    if has_arcana then
        debuff = "particles/heroes/invincible/skins/arcana/invincible_r_debuff.vpcf"
    end
	local effect_cast1 = ParticleManager:CreateParticle( debuff, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt( effect_cast1, 2, parent, PATTACH_ABSORIGIN_FOLLOW, nil, parent:GetOrigin(), true )
	self:AddParticle( effect_cast1, false, false, -1, false, false )
    if not has_arcana then
        local effect_cast2 = ParticleManager:CreateParticle( "particles/heroes/invincible/invincible_r_marker.vpcf", PATTACH_OVERHEAD_FOLLOW, parent )
        self:AddParticle( effect_cast2, false, false, -1, false, true )
    end
end

function modifier_invincible_r_debuff:PlayEffects2(connect)
	if not connect then
		if self.effect_cast then
			ParticleManager:DestroyParticle( self.effect_cast, false )
			ParticleManager:ReleaseParticleIndex( self.effect_cast )
			self.effect_cast = nil
		end
		return
	end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent, caster) then return end
    if self.effect_cast then
        ParticleManager:DestroyParticle( self.effect_cast, false )
        ParticleManager:ReleaseParticleIndex( self.effect_cast )
        self.effect_cast = nil
    end
    local rope = "particles/heroes/invincible/invincible_r_tether.vpcf"
    if caster:HasArcana() then
        rope = "particles/heroes/invincible/skins/arcana/invincible_r_tether.vpcf"
    end
	self.effect_cast = ParticleManager:CreateParticle( rope, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt( self.effect_cast, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
	ParticleManager:SetParticleControlEnt( self.effect_cast, 1, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
end