LinkLuaModifier( "modifier_ebanko_r", "heroes/ebanko/ebanko_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_ebanko_scepter", "heroes/ebanko/ebanko_r", LUA_MODIFIER_MOTION_NONE )

ebanko_r = class({})

function ebanko_r:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/ebanko_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/ebanko/ebanko_r_overhead.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/bloodseeker/bloodseeker_eztzhok_weapon/bloodseeker_bloodrage_ground_eztzhok_drips.vpcf", context)
end

function ebanko_r:GetIntrinsicModifierName()
    return "modifier_ebanko_scepter"
end

function ebanko_r:GetCooldown(level)
    return self.BaseClass.GetCooldown(self, level)
end

function ebanko_r:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function ebanko_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    caster:AddNewModifier(caster, self, "modifier_ebanko_r", { duration = duration })
    if not global_sounds_muted then
        caster:EmitSound("ebi_menya")
    end
end

modifier_ebanko_r = class({})

function modifier_ebanko_r:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bonus_damage       = ability:GetSpecialValueFor("bonus_damage")
        self.bonus_attack_speed = ability:GetSpecialValueFor("bonus_attack_speed")
        self.bonus_ms           = ability:GetSpecialValueFor("bonus_movespeed")
        self.model_scale        = ability:GetSpecialValueFor("model_scale")
    else
        self.bonus_damage       = self.bonus_damage or 0
        self.bonus_attack_speed = self.bonus_attack_speed or 0
        self.bonus_ms           = self.bonus_ms or 0
        self.model_scale        = self.model_scale or 20
    end
    if not IsServer() then return end
    local parent = self:GetParent()
    if parent and not parent:IsNull() then
        local particle = ParticleManager:CreateParticle("particles/heroes/ebanko/ebanko_r_overhead.vpcf", PATTACH_OVERHEAD_FOLLOW, parent)
        self:AddParticle(particle, false, false, -1, false, false)
    end
end

function modifier_ebanko_r:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bonus_damage       = ability:GetSpecialValueFor("bonus_damage")
        self.bonus_attack_speed = ability:GetSpecialValueFor("bonus_attack_speed")
        self.bonus_ms           = ability:GetSpecialValueFor("bonus_movespeed")
        self.model_scale        = ability:GetSpecialValueFor("model_scale")
    end
end

function modifier_ebanko_r:IsPurgable()
    return false
end

function modifier_ebanko_r:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if parent and not parent:IsNull() then
        parent:StopSound("ebi_menya")
    end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster ~= parent then
        caster:StopSound("ebi_menya")
    end
end

function modifier_ebanko_r:DeclareFunctions()
    local funcs = {
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
        MODIFIER_PROPERTY_MODEL_SCALE,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
    return funcs
end

function modifier_ebanko_r:GetModifierModelScale()
    return self.model_scale or 20
end

function modifier_ebanko_r:GetModifierAttackSpeedBonus_Constant()
    return self.bonus_attack_speed or 0
end

function modifier_ebanko_r:GetModifierPreAttack_BonusDamage()
    return self.bonus_damage or 0
end

function modifier_ebanko_r:GetModifierMoveSpeedBonus_Percentage()
    return self.bonus_ms or 0
end

function modifier_ebanko_r:GetEffectName()
    return "particles/econ/items/bloodseeker/bloodseeker_eztzhok_weapon/bloodseeker_bloodrage_ground_eztzhok_drips.vpcf"
end

function modifier_ebanko_r:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_ebanko_scepter = class({})

function modifier_ebanko_scepter:IsHidden()
    return true
end
function modifier_ebanko_scepter:IsPurgable()
    return false
end

function modifier_ebanko_scepter:DeclareFunctions()
    local funcs = {
        MODIFIER_EVENT_ON_HERO_KILLED,
    }
    return funcs
end

function modifier_ebanko_scepter:OnHeroKilled(params)
    if not IsServer() then return end
    if not params or not params.target or params.target:IsNull() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() or parent:IsIllusion() then return end
    if params.target:GetTeamNumber() == parent:GetTeamNumber() then return end
    if params.attacker ~= parent then return end
    if not params.target:IsRealHero() or params.target:IsIllusion() then return end
    if parent:HasScepter() then
        local ability = self:GetAbility()
        if not ability or ability:IsNull() or ability:GetLevel() <= 0 then return end
        local scepter_duration = ability:GetSpecialValueFor("scepter_duration")
        if scepter_duration <= 0 then return end
        local existingBuff = parent:FindModifierByName("modifier_ebanko_r")
        if existingBuff and not existingBuff:IsNull() then
            local newDuration = existingBuff:GetRemainingTime() + scepter_duration
            existingBuff:SetDuration(newDuration, true)
        else
            parent:AddNewModifier(parent, ability, "modifier_ebanko_r", { duration = scepter_duration })
            if not global_sounds_muted then
                parent:EmitSound("ebi_menya")
            end
        end
    end
end
