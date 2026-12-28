LinkLuaModifier( "modifier_t2x2_w_buff", "heroes/t2x2/t2x2_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_t2x2_w_debuff", "heroes/t2x2/t2x2_w", LUA_MODIFIER_MOTION_NONE )

t2x2_w = class({})

function t2x2_w:Precache( context )
    PrecacheResource( "soundfile", "soundevents/heroes/t2x2_sounds.vsndevts", context )
    PrecacheResource( "particle", "particles/units/heroes/hero_huskar/huskar_aoe_heal.vpcf", context )
    PrecacheResource( "particle", "particles/units/heroes/hero_mars/mars_arena_of_blood_heal.vpcf", context )
    PrecacheResource( "particle", "particles/econ/items/wraith_king/wraith_king_arcana/wk_arc_slow_debuff.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/t2x2/t2x2_w_enemy_cast.vpcf", context )
end

function t2x2_w:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local point = caster:GetAbsOrigin()
    local team = DOTA_UNIT_TARGET_TEAM_FRIENDLY
    local effect = "modifier_t2x2_w_buff"
    local sound = "t2x2_w_buff_"..RandomInt(1,2)
    local particle = "particles/units/heroes/hero_huskar/huskar_aoe_heal.vpcf"
    if self:GetAltCastState() then
        team = DOTA_UNIT_TARGET_TEAM_ENEMY
        effect = "modifier_t2x2_w_debuff"
        sound = "t2x2_w_debuff"
        particle = "particles/heroes/t2x2/t2x2_w_enemy_cast.vpcf"
    end
    local radius = self:GetSpecialValueFor("radius")
    local duration = self:GetSpecialValueFor("duration")
    local units = FindUnitsInRadius(caster:GetTeamNumber(), point, nil, radius, team, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
    for _,unit in ipairs(units) do
        if unit and not unit:IsNull() and unit:IsAlive() then
            unit:AddNewModifier(caster, self, effect, { duration = duration })
        end
    end
    local effect_cast = ParticleManager:CreateParticle( particle, PATTACH_WORLDORIGIN, nil )
	ParticleManager:SetParticleControl( effect_cast, 0, point )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( radius + 50, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
    EmitSoundOn(sound, caster)
end

modifier_t2x2_w_buff = class({})
function modifier_t2x2_w_buff:IsHidden() return false end
function modifier_t2x2_w_buff:IsPurgable() return true end
function modifier_t2x2_w_buff:IsDebuff() return false end

function modifier_t2x2_w_buff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.armor = ability:GetSpecialValueFor("armor")
        self.attack_speed = ability:GetSpecialValueFor("attack_speed")
        self.hp_regen = ability:GetSpecialValueFor("hp_regen")
    else
        self.armor = self.armor or 0
        self.attack_speed = self.attack_speed or 0
        self.hp_regen = self.hp_regen or 0
    end
end

function modifier_t2x2_w_buff:OnRefresh()
    self:OnCreated()
end

function modifier_t2x2_w_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
    }
end

function modifier_t2x2_w_buff:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("armor")
    end
    return self.armor or 0
end

function modifier_t2x2_w_buff:GetModifierAttackSpeedBonus_Constant()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("attack_speed")
    end
    return self.attack_speed or 0
end

function modifier_t2x2_w_buff:GetModifierConstantHealthRegen()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("hp_regen")
    end
    return self.hp_regen or 0
end

function modifier_t2x2_w_buff:GetEffectName()
    return "particles/units/heroes/hero_mars/mars_arena_of_blood_heal.vpcf"
end

function modifier_t2x2_w_buff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_t2x2_w_debuff = class({})
function modifier_t2x2_w_debuff:IsHidden() return false end
function modifier_t2x2_w_debuff:IsPurgable() return true end
function modifier_t2x2_w_debuff:IsDebuff() return true end

function modifier_t2x2_w_debuff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.armor = ability:GetSpecialValueFor("armor")
        self.movespeed = ability:GetSpecialValueFor("movespeed")
    else
        self.armor = self.armor or 0
        self.movespeed = self.movespeed or 0
    end
end

function modifier_t2x2_w_debuff:OnRefresh()
    self:OnCreated()
end

function modifier_t2x2_w_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_t2x2_w_debuff:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return -ability:GetSpecialValueFor("armor")
    end
    return -(self.armor or 0)
end

function modifier_t2x2_w_debuff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("movespeed")
    end
    return self.movespeed or 0
end

function modifier_t2x2_w_debuff:GetEffectName()
    return "particles/econ/items/wraith_king/wraith_king_arcana/wk_arc_slow_debuff.vpcf"
end

function modifier_t2x2_w_debuff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end