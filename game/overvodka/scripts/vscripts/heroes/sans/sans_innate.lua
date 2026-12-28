local Cosmetics = require("heroes/sans/sans_cosmetics")

LinkLuaModifier("modifier_sans_innate", "heroes/sans/sans_innate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sans_innate_debuff", "heroes/sans/sans_innate", LUA_MODIFIER_MOTION_NONE)

sans_innate = class({})
function sans_innate:Precache(context)
    PrecacheResource("particle", "particles/error_sans/sans_innate_debuff.vpcf", context)
	PrecacheResource("particle", "particles/sans_innate_debuff.vpcf", context)
    PrecacheResource("particle", "particles/sans_innate_debuff_arcana.vpcf", context)
end
function sans_innate:GetIntrinsicModifierName()
    return "modifier_sans_innate"
end
function sans_innate:GetAbilityTextureName()
    return Cosmetics.Texture(self:GetCaster(), "sans_innate")
end
modifier_sans_innate = class({})

function modifier_sans_innate:IsHidden() return true end
function modifier_sans_innate:IsPermanent() return true end

function modifier_sans_innate:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_TAKEDAMAGE
    }
end

function modifier_sans_innate:OnTakeDamage(keys)
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    local victim = keys.unit
    if not IsValid(parent, victim, ability) then return end
    if parent:PassivesDisabled() then return end
    if keys.attacker ~= parent or victim == parent or not keys.damage or keys.damage <= 0 then return end
    if keys.inflictor == ability then return end
    if bit.band(keys.damage_flags or 0, DOTA_DAMAGE_FLAG_REFLECTION + DOTA_DAMAGE_FLAG_HPLOSS) ~= 0 then return end
    if not victim:IsAlive() or victim:IsBuilding() or victim:IsOther() then return end
    if victim:GetTeamNumber() == parent:GetTeamNumber() then return end

    local duration = ability:GetSpecialValueFor("dur_tooltip")
    if duration <= 0 then return end
    local damage_pct = ability:GetSpecialValueFor("pct_tooltip") * 0.01
    local damage = keys.damage
    local debuff = victim:FindModifierByName("modifier_sans_innate_debuff")
    local is_new = false
    if not debuff then
        debuff = victim:AddNewModifier(
            parent,
            ability,
            "modifier_sans_innate_debuff",
            { duration = duration }
        )
        is_new = true
    end

    if debuff and not debuff:IsNull() then
        local remaining_time = is_new and duration or math.max(debuff:GetRemainingTime(), 0)
        local carried_damage = (debuff.damage_per_second or 0) * remaining_time
        debuff.total_damage = carried_damage + (damage * damage_pct)
        debuff:ForceRefresh()
        debuff:SetDuration(duration, true)
        debuff.damage_per_second = debuff.total_damage / duration
        debuff:SetStackCount(math.floor(debuff.total_damage + 0.5))
    end
end

modifier_sans_innate_debuff = class({})

function modifier_sans_innate_debuff:OnCreated()
    if IsServer() then
        self.total_damage = 0
        self.damage_per_second = 0
        local particle_name = Cosmetics.Select(self:GetCaster(), "particles/sans_innate_debuff.vpcf", "particles/sans_innate_debuff_arcana.vpcf", "particles/error_sans/sans_innate_debuff.vpcf")
        self.particle = ParticleManager:CreateParticle(particle_name, PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
        self:AddParticle(self.particle, false, false, -1, false, false)
        self:StartIntervalThink(1.0)
    end
end

function modifier_sans_innate_debuff:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent, caster) or not parent:IsAlive() then
        self:Destroy()
        return
    end
    if (self.total_damage or 0) <= 1 then
        self:Destroy()
        return
    end

    local damage_to_deal = math.min(self.damage_per_second or 0, self.total_damage)
    self.total_damage = self.total_damage - damage_to_deal
    self:SetStackCount(math.floor(self.total_damage + 0.5))

    local ability = self:GetAbility()
    ApplyDamage({
        victim = parent,
        attacker = caster,
        damage = damage_to_deal,
        damage_type = DAMAGE_TYPE_MAGICAL,
        damage_flags = DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION + DOTA_DAMAGE_FLAG_REFLECTION,
        ability = IsValid(ability) and ability or nil
    })
end

function modifier_sans_innate_debuff:GetAttributes()
    return MODIFIER_ATTRIBUTE_NONE
end
function modifier_sans_innate_debuff:GetTexture()
    return Cosmetics.Texture(self:GetCaster(), "sans_innate")
end
function modifier_sans_innate_debuff:IsDebuff() return true end
function modifier_sans_innate_debuff:IsPurgable() return false end
