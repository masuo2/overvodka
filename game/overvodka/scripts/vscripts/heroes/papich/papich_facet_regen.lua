LinkLuaModifier("modifier_papich_facet_regen_no_enemies", "heroes/papich/papich_facet_regen", LUA_MODIFIER_MOTION_NONE)

papich_facet_regen = class({})



function papich_facet_regen:GetIntrinsicModifierName()
    return "modifier_papich_facet_regen_no_enemies"
end

modifier_papich_facet_regen_no_enemies = class({})

function modifier_papich_facet_regen_no_enemies:IsHidden()
    return (self:GetStackCount() == 0)
end
function modifier_papich_facet_regen_no_enemies:IsPurgable() return false end
function modifier_papich_facet_regen_no_enemies:RemoveOnDeath() return false end

function modifier_papich_facet_regen_no_enemies:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(parent, ability) or parent:IsIllusion() then return end
    self.radius = ability:GetSpecialValueFor("radius")
    self.regen = ability:GetSpecialValueFor("regen")
    self:StartIntervalThink(0.2)
end

function modifier_papich_facet_regen_no_enemies:OnRefresh()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.radius = ability:GetSpecialValueFor("radius")
        self.regen = ability:GetSpecialValueFor("regen")
    end
end

function modifier_papich_facet_regen_no_enemies:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) or parent:IsIllusion() then return end
    if not parent:IsAlive() then
        if self:GetStackCount() ~= 0 then self:SetStackCount(0) end
        return
    end
    local enemies = FindUnitsInRadius(
        parent:GetTeamNumber(),
        parent:GetAbsOrigin(),
        nil, self.radius or 0,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_CLOSEST, false
    )

    local newVal = (#enemies == 0) and (self.regen or 0) or 0
    if self:GetStackCount() ~= newVal then
        self:SetStackCount(newVal)
    end
end

function modifier_papich_facet_regen_no_enemies:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET,
        MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE,
        MODIFIER_PROPERTY_LIFESTEAL_AMPLIFY_PERCENTAGE,
        MODIFIER_PROPERTY_SPELL_LIFESTEAL_AMPLIFY_PERCENTAGE,
        MODIFIER_PROPERTY_MP_REGEN_AMPLIFY_PERCENTAGE
    }
end

function modifier_papich_facet_regen_no_enemies:GetModifierHealAmplify_PercentageTarget()
    return self:GetStackCount()
end

function modifier_papich_facet_regen_no_enemies:GetModifierHPRegenAmplify_Percentage()
    return self:GetStackCount()
end

function modifier_papich_facet_regen_no_enemies:GetModifierLifestealRegenAmplify_Percentage()
    return self:GetStackCount()
end

function modifier_papich_facet_regen_no_enemies:GetModifierSpellLifestealRegenAmplify_Percentage()
    return self:GetStackCount()
end

function modifier_papich_facet_regen_no_enemies:GetModifierMPRegenAmplify_Percentage()
    return self:GetStackCount()
end

