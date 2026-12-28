LinkLuaModifier("modifier_frisk_innate", "heroes/frisk/frisk_innate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_frisk_innate_buff", "heroes/frisk/frisk_innate", LUA_MODIFIER_MOTION_NONE)

frisk_innate = class({})

function frisk_innate:Precache(context)
    PrecacheResource("particle", "particles/econ/events/seasonal_reward_line_fall_2025/lotus_orb_fallrewardline_2025_shield_fallrewardline_2025.vpcf", context)
end

function frisk_innate:GetIntrinsicModifierName()
    return "modifier_frisk_innate"
end


modifier_frisk_innate = class({})

function modifier_frisk_innate:IsHidden() return true end
function modifier_frisk_innate:IsPurgable() return false end

function modifier_frisk_innate:DeclareFunctions()
    return {MODIFIER_EVENT_ON_TAKEDAMAGE}
end

function modifier_frisk_innate:OnTakeDamage(params)
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if not ability or ability:IsNull() then return end
    if not params or not params.attacker or params.attacker:IsNull() or not params.unit or params.unit:IsNull() then return end
    if not ability:IsCooldownReady() then return end
    if params.attacker == parent then return end
    if params.unit ~= parent then return end
    if parent:IsIllusion() or parent:PassivesDisabled() then return end
    parent:AddNewModifier(parent, ability, "modifier_frisk_innate_buff", {duration = ability:GetSpecialValueFor("duration")})
    self.cooldown = ability:GetCooldown( ability:GetLevel() )
    ability:StartCooldown(self.cooldown)
    EmitSoundOn("sans_damage", parent)
end


modifier_frisk_innate_buff = class({})

function modifier_frisk_innate_buff:IsHidden() return false end
function modifier_frisk_innate_buff:IsPurgable() return true end

function modifier_frisk_innate_buff:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local p = ParticleManager:CreateParticle("particles/econ/events/seasonal_reward_line_fall_2025/lotus_orb_fallrewardline_2025_shield_fallrewardline_2025.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControlEnt(p, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
    self:AddParticle(p, false, false, -1, false, false)
end

function modifier_frisk_innate_buff:DeclareFunctions()
    return {MODIFIER_PROPERTY_AVOID_DAMAGE}
end

function modifier_frisk_innate_buff:GetModifierAvoidDamage(params)
    return 1
end