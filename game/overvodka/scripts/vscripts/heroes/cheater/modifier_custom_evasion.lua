modifier_custom_evasion = class({})

function modifier_custom_evasion:IsHidden() return true end
function modifier_custom_evasion:IsPurgable() return false end
function modifier_custom_evasion:RemoveOnDeath() return false end

function modifier_custom_evasion:OnCreated()
    if not IsServer() then return end
    self:SetStackCount(0)
    self:OnIntervalThink()
    self:StartIntervalThink(0.2)
end

function modifier_custom_evasion:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetParent()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() or not ability or ability:IsNull() then return end
    if ability:GetLevel() <= 0 or caster:PassivesDisabled() then
        if self:GetStackCount() ~= 0 then
            self:SetStackCount(0)
        end
        return
    end
    if not caster:IsAlive() then return end

    local max_evasion = ability:GetSpecialValueFor( "max_evasion" )
    local mid_evasion = ability:GetSpecialValueFor( "mid_evasion" )
    local min_evasion = ability:GetSpecialValueFor( "min_evasion" )
    local close_range = ability:GetSpecialValueFor( "close_range" )
    local mid_range = ability:GetSpecialValueFor( "mid_range" )
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetAbsOrigin(),
        nil,
        mid_range,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_CLOSEST,
        false
    )
    local evasion = max_evasion
    if #enemies > 0 then
        local closest = enemies[1]
        if closest and not closest:IsNull() then
            local closest_distance = (closest:GetAbsOrigin() - caster:GetAbsOrigin()):Length2D()
            if closest_distance <= close_range then
                evasion = min_evasion
            elseif closest_distance <= mid_range then
                evasion = mid_evasion
            end
        end
    end
    evasion = math.floor(evasion or 0)
    if self:GetStackCount() ~= evasion then
        self:SetStackCount(evasion)
    end
end

function modifier_custom_evasion:DeclareFunctions()
    local funcs = 
	{
		MODIFIER_PROPERTY_EVASION_CONSTANT,
	}
	return funcs
end

function modifier_custom_evasion:GetModifierEvasion_Constant()
    return self:GetStackCount()
end