modifier_custom_vision_aura = class({})

function modifier_custom_vision_aura:IsHidden() return true end
function modifier_custom_vision_aura:IsDebuff() return false end
function modifier_custom_vision_aura:IsPurgable() return false end

function modifier_custom_vision_aura:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor( "radius" )
    else
        self.radius = 550
    end
    self:StartIntervalThink(0.2)
end

function modifier_custom_vision_aura:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor( "radius" )
    end
end

function modifier_custom_vision_aura:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
    if not parent:IsAlive() or ability:GetLevel() <= 0 then return end

    local radius = ability:GetSpecialValueFor( "radius" )
    if not radius or radius <= 0 then
        radius = self.radius or 550
    end
    self.radius = radius

    local team = parent:GetTeamNumber()
    local enemies = FindUnitsInRadius(
        team,
        parent:GetAbsOrigin(),
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_ALL,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    for _, enemy in ipairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:IsBuilding() then
            AddFOWViewer(team, enemy:GetAbsOrigin(), 50, 0.25, false)
        end
    end
end
function modifier_custom_vision_aura:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_BONUS_DAY_VISION,
        MODIFIER_PROPERTY_BONUS_NIGHT_VISION,
    }
end
function modifier_custom_vision_aura:GetBonusDayVision()
    return -1000
end
function modifier_custom_vision_aura:GetBonusNightVision()
    return -400
end