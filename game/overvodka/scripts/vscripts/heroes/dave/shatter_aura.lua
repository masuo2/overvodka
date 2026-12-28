LinkLuaModifier("modifier_shatter_aura", "heroes/dave/shatter_aura", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_shatter_aura_debuff", "heroes/dave/shatter_aura", LUA_MODIFIER_MOTION_NONE)

shatter_aura = class({})

function shatter_aura:GetIntrinsicModifierName()
    return "modifier_shatter_aura"
end

modifier_shatter_aura = class({})

function modifier_shatter_aura:IsHidden() return true end
function modifier_shatter_aura:IsPurgable() return false end
function modifier_shatter_aura:IsAura() return true end
function modifier_shatter_aura:GetAuraRadius() return self.radius end
function modifier_shatter_aura:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_shatter_aura:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end
function modifier_shatter_aura:GetModifierAura() return "modifier_shatter_aura_debuff" end

function modifier_shatter_aura:OnCreated()
    self:OnRefresh()
    if not IsServer() then return end
    self:OnIntervalThink()
    self:StartIntervalThink(0.25)
end

function modifier_shatter_aura:OnRefresh()
    self.base_reduction = self:GetAbility():GetSpecialValueFor( "base_tooltip" )
    self.unit_reduction = self:GetAbility():GetSpecialValueFor( "unit_tooltip" )
    self.radius = self:GetAbility():GetSpecialValueFor( "radius_tooltip" )
    self.max_reduction = self:GetAbility():GetSpecialValueFor( "max_tooltip" )
end

function modifier_shatter_aura:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local friendly_units = FindUnitsInRadius(parent:GetTeamNumber(), parent:GetAbsOrigin(), nil,
        self.radius, DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_INVULNERABLE, FIND_ANY_ORDER, false)
    local count = 0
    for _, unit in ipairs(friendly_units) do
        local name = unit:GetUnitName()
        if unit:GetOwner() == parent and (name == "npc_peashooter_1"
            or name == "npc_peashooter_freeze" or name == "npc_sunflower") then
            count = count + 1
        end
    end
    local total_reduction = math.min(self.base_reduction + count * self.unit_reduction, self.max_reduction)
    self:SetStackCount(total_reduction)
end

modifier_shatter_aura_debuff = class({})

function modifier_shatter_aura_debuff:IsHidden() return false end
function modifier_shatter_aura_debuff:IsPurgable() return false end

function modifier_shatter_aura_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS
    }
end

function modifier_shatter_aura_debuff:GetModifierMagicalResistanceBonus()
    local caster = self:GetCaster()
    if not IsValid(caster) then return 0 end
    return -caster:GetModifierStackCount("modifier_shatter_aura", caster)
end
