LinkLuaModifier( "modifier_kolyan_innate", "heroes/kolyan/kolyan_innate", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_kolyan_innate_buff", "heroes/kolyan/kolyan_innate", LUA_MODIFIER_MOTION_NONE )

kolyan_innate = class({})

function kolyan_innate:Precache(context)
    PrecacheResource("particle", "particles/heroes/kolyan/kolyan_innate_kill_impact.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_lone_druid/lone_druid_spirit_bear_fetch_loop_blue.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/kolyan_sounds.vsndevts", context)
end

function kolyan_innate:GetIntrinsicModifierName()
    return "modifier_kolyan_innate"
end

modifier_kolyan_innate = class({})

function modifier_kolyan_innate:IsHidden() return true end
function modifier_kolyan_innate:IsPurgable() return false end

function modifier_kolyan_innate:DeclareFunctions()
    local funcs = {
        MODIFIER_EVENT_ON_HERO_KILLED,
    }
    return funcs
end

function modifier_kolyan_innate:OnHeroKilled(params)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then return end
    local target = params.target
    if not target or target:IsNull() then return end
    if params.attacker ~= parent then return end
    if target:GetTeamNumber() == parent:GetTeamNumber() then return end
    if not target:IsRealHero() or target:IsIllusion() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return end
    local duration = ability:GetSpecialValueFor("duration")
    if duration <= 0 then return end

    local existingBuff = parent:FindModifierByName("modifier_kolyan_innate_buff")
    if existingBuff and not existingBuff:IsNull() then
        local newDuration = math.max(0, existingBuff:GetRemainingTime()) + duration
        existingBuff:SetDuration(newDuration, true)
    else
        parent:AddNewModifier(parent, ability, "modifier_kolyan_innate_buff", { duration = duration })
    end
    local effect_cast = ParticleManager:CreateParticle( "particles/heroes/kolyan/kolyan_innate_kill_impact.vpcf", PATTACH_WORLDORIGIN, parent )
    ParticleManager:SetParticleControl( effect_cast, 0, parent:GetAbsOrigin() )
    ParticleManager:ReleaseParticleIndex( effect_cast )
    EmitSoundOn("kolyan_innate", parent)
    if RandomInt(1,2) == 1 then
        EmitSoundOn("kolyan_innate_2", parent)
    end
end

modifier_kolyan_innate_buff = class({})

function modifier_kolyan_innate_buff:IsHidden() return false end
function modifier_kolyan_innate_buff:IsPurgable() return true end

function modifier_kolyan_innate_buff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.evasion = ability:GetSpecialValueFor("evasion")
        self.magic_resist = ability:GetSpecialValueFor("magic_resist")
        self.hp_regen = ability:GetSpecialValueFor("hp_regen")
    else
        self.evasion = 0
        self.magic_resist = 0
        self.hp_regen = 0
    end
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local effect = ParticleManager:CreateParticle("particles/units/heroes/hero_lone_druid/lone_druid_spirit_bear_fetch_loop_blue.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControlEnt( effect, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
    self:AddParticle(effect, false, false, -1, false, false)
end

function modifier_kolyan_innate_buff:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.evasion = ability:GetSpecialValueFor("evasion")
        self.magic_resist = ability:GetSpecialValueFor("magic_resist")
        self.hp_regen = ability:GetSpecialValueFor("hp_regen")
    end
end

function modifier_kolyan_innate_buff:DeclareFunctions()
    local funcs = {
        MODIFIER_PROPERTY_EVASION_CONSTANT,
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
    }
    return funcs
end

function modifier_kolyan_innate_buff:GetModifierEvasion_Constant()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("evasion")
    end
    return self.evasion or 0
end

function modifier_kolyan_innate_buff:GetModifierMagicalResistanceBonus()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("magic_resist")
    end
    return self.magic_resist or 0
end

function modifier_kolyan_innate_buff:GetModifierConstantHealthRegen()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("hp_regen")
    end
    return self.hp_regen or 0
end