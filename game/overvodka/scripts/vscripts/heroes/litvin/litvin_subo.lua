litvin_subo = class({})

function litvin_subo:Precache(context)
    PrecacheResource( "particle", "particles/heroes/litvin/subo_dance_buff.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/litvin/subo_dance_cast.vpcf", context )
    PrecacheResource( "particle", "particles/econ/items/enchantress/enchantress_2022_immortal/enchantress_2022_immortal_untouchable_base.vpcf", context)
    PrecacheResource( "soundfile", "soundevents/heroes/litvin_sounds.vsndevts", context )
    PrecacheUnitByNameSync("npc_subo", context)
end

function litvin_subo:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local point = self:GetCursorPosition()
    local duration = self:GetSpecialValueFor("duration")
    local base_hp = math.max(1, self:GetSpecialValueFor("base_hp"))
    local base_damage = self:GetSpecialValueFor("base_damage")
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")
    local subo = CreateUnitByName("npc_subo", point, true, caster, caster, caster:GetTeamNumber())
    if not subo or subo:IsNull() then return end
    FindClearSpaceForUnit(subo, point, true)
    if caster.GetPlayerOwnerID then
        local pid = caster:GetPlayerOwnerID()
        if pid and pid >= 0 then
            subo:SetControllableByPlayer(pid, false)
        end
    end
    subo:SetOwner(caster)
    subo:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    if caster.HasTalent and caster:HasTalent("special_bonus_unique_litvin_5") then
        subo:AddNewModifier(caster, self, "modifier_magic_immune", {})
    end
    subo:SetBaseMaxHealth(base_hp)
    subo:SetMaxHealth(base_hp)
    subo:SetHealth(base_hp)
    subo:SetBaseDamageMin(base_damage)
    subo:SetBaseDamageMax(base_damage)
    subo:SetMaximumGoldBounty(gold)
    subo:SetMinimumGoldBounty(gold)
    subo:SetDeathXP(xp)
    local dance = subo:FindAbilityByName("subo_dance")
    if dance and not dance:IsNull() then
        dance:SetLevel(self:GetLevel())
    end
    EmitSoundOn("subo", caster)
end


LinkLuaModifier("modifier_subo_dance", "heroes/litvin/litvin_subo", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier("modifier_subo_dance_debuff", "heroes/litvin/litvin_subo", LUA_MODIFIER_MOTION_NONE )

subo_dance = class({})



function subo_dance:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local mod = caster:AddNewModifier(caster, self, "modifier_subo_dance", {duration = self:GetSpecialValueFor("duration")})
    if not global_sounds_muted then
        local sound_name = "subo_dance_"..RandomInt(1,2)
        caster:EmitSound(sound_name)
        if mod and not mod:IsNull() then
            mod.dance_sound = sound_name
        end
    end
    local owner = caster:GetOwner()
    if owner and not owner:IsNull() then
        owner:StopSound("subo")
    end
    local p = ParticleManager:CreateParticle("particles/heroes/litvin/subo_dance_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:ReleaseParticleIndex(p)
end

modifier_subo_dance = class({})

function modifier_subo_dance:IsHidden() return false end
function modifier_subo_dance:IsPurgable() return false end

function modifier_subo_dance:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local smash = parent:FindAbilityByName("ogre_bruiser_ogre_smash")
    if smash and not smash:IsNull() then
        smash:SetActivated(false)
    end
    local p = ParticleManager:CreateParticle("particles/heroes/litvin/subo_dance_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(p, 0, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(p, 1, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(p, 2, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(p, 3, parent:GetAbsOrigin())
    self:AddParticle(p, false, false, -1, false, false)
end

function modifier_subo_dance:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local smash = parent:FindAbilityByName("ogre_bruiser_ogre_smash")
    if smash and not smash:IsNull() then
        smash:SetActivated(true)
    end
end

function modifier_subo_dance:IsAura() return true end

function modifier_subo_dance:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_subo_dance:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO
end

function modifier_subo_dance:GetModifierAura()
    return "modifier_subo_dance_debuff"
end

function modifier_subo_dance:GetAuraDuration()
    return 0.25
end

function modifier_subo_dance:GetAuraRadius()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("radius")
    end
    return 0
end

function modifier_subo_dance:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION
    }
end

function modifier_subo_dance:CheckState()
    return {
        [MODIFIER_STATE_DISARMED] = true,
    }
end

function modifier_subo_dance:GetOverrideAnimation()
    return ACT_DOTA_OVERRIDE_ABILITY_1
end

modifier_subo_dance_debuff = class({})

function modifier_subo_dance_debuff:GetEffectName()
    return "particles/econ/items/enchantress/enchantress_2022_immortal/enchantress_2022_immortal_untouchable_base.vpcf"
end

function modifier_subo_dance_debuff:GetEffectAttachType()
    return PATTACH_OVERHEAD_FOLLOW
end

function modifier_subo_dance_debuff:IsHidden() return false end
function modifier_subo_dance_debuff:IsPurgable() return false end

function modifier_subo_dance_debuff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow_as = ability:GetSpecialValueFor("slow_as")
        self.slow_ms = ability:GetSpecialValueFor("slow_ms")
    else
        self.slow_as = 0
        self.slow_ms = 0
    end
end

function modifier_subo_dance_debuff:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow_as = ability:GetSpecialValueFor("slow_as")
        self.slow_ms = ability:GetSpecialValueFor("slow_ms")
    end
end

function modifier_subo_dance_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_subo_dance_debuff:GetModifierAttackSpeedBonus_Constant()
    return self.slow_as or 0
end

function modifier_subo_dance_debuff:GetModifierMoveSpeedBonus_Percentage()
    return self.slow_ms or 0
end
