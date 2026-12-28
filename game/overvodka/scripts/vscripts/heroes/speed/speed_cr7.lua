speed_cr7 = class({})

LinkLuaModifier("modifier_speed_cr7_buff", "heroes/speed/speed_cr7", LUA_MODIFIER_MOTION_NONE)

function speed_cr7:Precache(context)
    PrecacheResource("particle", "particles/econ/items/omniknight/omni_ti8_head/omniknight_repel_buff_ti8.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/jakiro/jakiro_ti10_immortal/jakiro_ti10_macropyre_projectile_flame_child_blue.vpcf", context)
    PrecacheResource( "particle", "particles/heroes/speed/speed_cr7_overhead.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_brewmaster.vsndevts", context )
    PrecacheResource( "soundfile", "soundevents/heroes/speed_sounds.vsndevts", context )
end

function speed_cr7:GetAbilityTextureName()
    local caster = self:GetCaster()
    if IsValid(caster) and caster:HasModifier("modifier_overvodka_store_skin_5") then
        return "twenty_skin"
    end
    return "twenty"
end

function speed_cr7:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    if not caster:HasModifier("modifier_overvodka_store_skin_5") then
        EmitSoundOn("speed_cr7", caster)
        local particle_cast = "particles/econ/items/jakiro/jakiro_ti10_immortal/jakiro_ti10_macropyre_projectile_flame_child_blue.vpcf"
        local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_WORLDORIGIN, caster )
        ParticleManager:SetParticleControl(effect_cast, 0, caster:GetAbsOrigin())
        ParticleManager:SetParticleControl(effect_cast, 3, caster:GetAbsOrigin())
        ParticleManager:ReleaseParticleIndex( effect_cast )
    end
    local cooldown_reduction = self:GetSpecialValueFor("cooldown_reduction")
    for i = 0, caster:GetAbilityCount() - 1 do
        local ability = caster:GetAbilityByIndex(i)
        if IsValid(ability) and ability ~= self then
            Cooldowns:ReduceRemaining(ability, cooldown_reduction)
        end
    end
    caster:AddNewModifier(caster, self, "modifier_speed_cr7_buff", {duration = self:GetSpecialValueFor("duration")})
end

modifier_speed_cr7_buff = class({})

function modifier_speed_cr7_buff:IsPurgable()
    return true
end

function modifier_speed_cr7_buff:_UpdateValues()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.mana_hp_regen = ability:GetSpecialValueFor("mana_hp_regen")
    else
        self.mana_hp_regen = self.mana_hp_regen or 0
    end
end

function modifier_speed_cr7_buff:OnCreated()
    self:_UpdateValues()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) and parent:HasModifier("modifier_overvodka_store_skin_5") then
        local p = ParticleManager:CreateParticle("particles/heroes/speed/speed_cr7_overhead.vpcf", PATTACH_OVERHEAD_FOLLOW, parent)
        self:AddParticle(p, false, false, -1, false, false)
    end
end

function modifier_speed_cr7_buff:OnRefresh()
    self:_UpdateValues()
end

function modifier_speed_cr7_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE,
        MODIFIER_PROPERTY_MANA_REGEN_TOTAL_PERCENTAGE
    }
end

function modifier_speed_cr7_buff:GetModifierHealthRegenPercentage()
    return self.mana_hp_regen or 0
end
function modifier_speed_cr7_buff:GetModifierTotalPercentageManaRegen()
    return self.mana_hp_regen or 0
end

function modifier_speed_cr7_buff:GetEffectName()
    return "particles/econ/items/omniknight/omni_ti8_head/omniknight_repel_buff_ti8.vpcf"
end

function modifier_speed_cr7_buff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end