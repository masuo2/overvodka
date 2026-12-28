modifier_custom_critical_strike = class({})

function modifier_custom_critical_strike:IsHidden() return false end
function modifier_custom_critical_strike:IsDebuff() return false end
function modifier_custom_critical_strike:IsPurgable() return false end

function modifier_custom_critical_strike:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow = ability:GetSpecialValueFor( "slow" )
        self.attack = ability:GetSpecialValueFor( "attack_fixed" )
        self.crit_mult = ability:GetSpecialValueFor( "crit_mult" )
        self.extra_range = ability:GetSpecialValueFor( "extra_range" )
    else
        self.slow = self.slow or 0
        self.attack = self.attack or 0
        self.crit_mult = self.crit_mult or 0
        self.extra_range = self.extra_range or 0
    end
end

function modifier_custom_critical_strike:OnRefresh()
    self:OnCreated()
end

function modifier_custom_critical_strike:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
        MODIFIER_EVENT_ON_ATTACK,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_FIXED_ATTACK_RATE,
    }
end

function modifier_custom_critical_strike:GetModifierMoveSpeedBonus_Percentage(params)
    return self.slow or 0
end

function modifier_custom_critical_strike:GetModifierFixedAttackRate(params)
    return self.attack or 0
end

function modifier_custom_critical_strike:GetModifierPreAttack_CriticalStrike(params)
    if not IsServer() then return end
    local parent = self:GetParent()
    if parent and not parent:IsNull() and parent == params.attacker then
        return self.crit_mult or 0
    end
end

function modifier_custom_critical_strike:OnAttack( params )
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or params.attacker ~= parent then return end
    if parent:HasModifier("modifier_windranger_focus_fire_lua") then return end
    parent:EmitSound("awp")
end

function modifier_custom_critical_strike:GetModifierAttackRangeBonus(params)
    return self.extra_range or 0
end
function modifier_custom_critical_strike:GetEffectName()
    return "particles/econ/items/shadow_fiend/sf_fire_arcana/sf_fire_arcana_trail.vpcf"
end

function modifier_custom_critical_strike:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end