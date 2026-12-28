sasavot_e_new = class({})

function sasavot_e_new:Precache(context)
    PrecacheResource("particle", "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_green_mid.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_red.vpcf", context)
    PrecacheResource("particle", "particles/common/buffs/avatar/avatar_buff.vpcf", context)
    PrecacheResource("particle", "particles/heroes/sasavot/sasavot_e_new_buff.vpcf", context)
    PrecacheResource("particle", "particles/econ/events/ti9/radiance_ti9.vpcf", context)
end



LinkLuaModifier("modifier_sasavot_debuff", "heroes/sasavot/sasavot_e_new.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sasavot_bonus_buff", "heroes/sasavot/sasavot_e_new.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_magresist_sasavot", "heroes/sasavot/sasavot_e_new.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_sasavot_e_burn", "heroes/sasavot/sasavot_e_new.lua", LUA_MODIFIER_MOTION_NONE)

function sasavot_e_new:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    self.cast_duration = self:GetSpecialValueFor("cast_duration")
    self.buffs_duration = self:GetSpecialValueFor("buffs_duration")
    self.hp_perc = self:GetSpecialValueFor("hp_perc")
    self.mp_perc = self:GetSpecialValueFor("mp_perc")
    self.magresist_duration_min = self:GetSpecialValueFor("magresist_duration_min")
    self.magresist_duration_max = self:GetSpecialValueFor("magresist_duration_max")
    self.interval = 0.5
    self.interrupted_by_damage = false
    caster:AddNewModifier(caster, self, "modifier_sasavot_debuff", { duration = self.cast_duration })
end

function sasavot_e_new:OnChannelThink(flInterval)
    if not IsServer() then return end
    if self.magresist_duration_min > 0 then
        self.magresist_duration_min = math.min(self.magresist_duration_max, self.magresist_duration_min + flInterval)
    end
end

function sasavot_e_new:OnChannelFinish(interrupted)
    if not IsServer() then return end
    local caster = self:GetCaster() 
    caster:RemoveModifierByName("modifier_sasavot_debuff")
    if not caster:IsAlive() then return end
    if interrupted then
        caster:AddNewModifier(caster, self, "modifier_sasavot_bonus_buff", { duration = self.interrupted_by_damage and 5 or self.buffs_duration })
        caster:AddNewModifier(caster, self, "modifier_magresist_sasavot", { duration = self.magresist_duration_min })
        self:PlayEffects1()
    else
        local heal = self.hp_perc * caster:GetMaxHealth() * 0.01
        local mana = self.mp_perc * caster:GetMaxMana() * 0.01
        caster:HealWithParams( heal, self, false, true, caster, false )
        caster:GiveMana(mana)
        caster:AddNewModifier(caster, self, "modifier_sasavot_bonus_buff", { duration = self.buffs_duration })
        caster:AddNewModifier(
            caster,
            self,
            "modifier_magresist_sasavot",
            { duration = self.magresist_duration_max }
        )
        self:PlayEffects()
        EmitSoundOn("sasavot_dance_success", self:GetCaster())
    end
end

function sasavot_e_new:PlayEffects()
    self.nChannelFX = ParticleManager:CreateParticle( "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_green_mid.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetCaster() )
    ParticleManager:ReleaseParticleIndex(self.nChannelFX)
end

function sasavot_e_new:PlayEffects1()
    self.nChannelFX = ParticleManager:CreateParticle( "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_red.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetCaster() )
    ParticleManager:ReleaseParticleIndex(self.nChannelFX)
end

modifier_sasavot_debuff = class({})

function modifier_sasavot_debuff:IsHidden() return true end
function modifier_sasavot_debuff:IsDebuff() return true end
function modifier_sasavot_debuff:IsPurgable() return false end
function modifier_sasavot_debuff:IsAura() return true end
function modifier_sasavot_debuff:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_sasavot_debuff:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO end
function modifier_sasavot_debuff:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_NONE end
function modifier_sasavot_debuff:GetAuraRadius()
    local ability = self:GetAbility()
    return IsValid(ability) and ability:GetSpecialValueFor("radius") or 0
end
function modifier_sasavot_debuff:GetModifierAura() return "modifier_sasavot_e_burn" end
function modifier_sasavot_debuff:GetAuraDuration() return 0 end

function modifier_sasavot_debuff:CheckState()
    return {
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
    }
end

function modifier_sasavot_debuff:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_TAKEDAMAGE,
    }
end

function modifier_sasavot_debuff:OnCreated()
    if not IsServer() then return end
    self.random = RandomInt(1, 2)
    EmitSoundOn("sasavot_dance_"..self.random, self:GetCaster())
    self.damage = self:GetAbility():GetSpecialValueFor("damage_aoe")
    self.damage_threshold = self:GetAbility():GetSpecialValueFor("damage_threshold")
    self:StartIntervalThink(0.5)
end

function modifier_sasavot_debuff:OnIntervalThink()
    if not IsServer() then return end
    if not IsValid(self:GetAbility()) or not self:GetParent():IsAlive() then self:Destroy(); return end
    local targets = FindUnitsInRadius(self:GetParent():GetTeamNumber(),
        self:GetParent():GetAbsOrigin(),
        nil,
        self:GetAbility():GetSpecialValueFor("radius"),
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false) 

    local damage_table = {
        attacker = self:GetParent(),
        damage = self.damage * 0.5,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self:GetAbility(),
    }
    for _,unit in pairs(targets) do
        damage_table.victim = unit
        ApplyDamage(damage_table)
        if self.ended then return end
    end
end

function modifier_sasavot_debuff:OnTakeDamage(keys)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if keys.unit ~= caster then return end
    local ability = self:GetAbility()
    if not IsValid(ability) then self:Destroy(); return end
    if IsValid(keys.attacker) and keys.attacker:GetTeamNumber() ~= caster:GetTeamNumber() and keys.attacker:IsHero() and not keys.attacker:IsBuilding() and keys.damage > self.damage_threshold then
        ability.interrupted_by_damage = true
        EmitSoundOn("sasavot_dance_interrupt", caster)
        caster:InterruptChannel()
    end
end
function modifier_sasavot_debuff:OnDestroy()
    if not IsServer() then return end
    self.ended = true
    StopSoundOn("sasavot_dance_"..self.random, self:GetParent())
end
function modifier_sasavot_debuff:GetEffectName()
    return "particles/heroes/sasavot/sasavot_e_new_buff.vpcf"
end
function modifier_sasavot_debuff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_sasavot_e_burn = class({})
function modifier_sasavot_e_burn:IsHidden() return true end
function modifier_sasavot_e_burn:IsDebuff() return true end
function modifier_sasavot_e_burn:IsPurgable() return false end
function modifier_sasavot_e_burn:OnCreated()
    if not IsServer() then return end
    if not self:GetParent():IsHero() or not IsValid(self:GetCaster()) then self:Destroy(); return end
    local effect = ParticleManager:CreateParticle("particles/econ/events/ti9/radiance_ti9.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
    ParticleManager:SetParticleControlEnt(effect, 0, self:GetParent(), PATTACH_ABSORIGIN_FOLLOW, "", self:GetParent():GetAbsOrigin(), true)
    ParticleManager:SetParticleControlEnt(effect, 1, self:GetCaster(), PATTACH_ABSORIGIN_FOLLOW, "", self:GetCaster():GetAbsOrigin(), true)
    self:AddParticle(effect, false, false, -1, false, false)
end

modifier_sasavot_bonus_buff = class({})

function modifier_sasavot_bonus_buff:IsHidden() return false end
function modifier_sasavot_bonus_buff:IsDebuff() return false end
function modifier_sasavot_bonus_buff:IsPurgable() return true end

function modifier_sasavot_bonus_buff:OnCreated()
    self.movespeed = self:GetAbility():GetSpecialValueFor("movespeed")
    self.damage = self:GetAbility():GetSpecialValueFor("damage")

    if not IsServer() then return end
end

function modifier_sasavot_bonus_buff:OnRefresh()
    self.movespeed = self:GetAbility():GetSpecialValueFor("movespeed")
    self.damage = self:GetAbility():GetSpecialValueFor("damage")

    if not IsServer() then return end
end

function modifier_sasavot_bonus_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
    }
end

function modifier_sasavot_bonus_buff:GetModifierMoveSpeedBonus_Constant()
    return self.movespeed
end

function modifier_sasavot_bonus_buff:GetModifierPreAttack_BonusDamage()
    return self.damage
end

modifier_magresist_sasavot = class({})

function modifier_magresist_sasavot:IsPurgable() return false end

function modifier_magresist_sasavot:CheckState()
    return {
        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
    }
end
function modifier_magresist_sasavot:GetEffectName()
    return "particles/common/buffs/avatar/avatar_buff.vpcf"
end

function modifier_magresist_sasavot:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end