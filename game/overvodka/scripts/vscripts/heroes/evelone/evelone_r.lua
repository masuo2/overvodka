LinkLuaModifier("modifier_evelone_r", "heroes/evelone/evelone_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_evelone_r_debuff", "heroes/evelone/evelone_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_evelone_r_aura", "heroes/evelone/evelone_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_evelone_r_silence", "heroes/evelone/evelone_r", LUA_MODIFIER_MOTION_NONE)

evelone_r = class({})

function evelone_r:Precache(context)
    PrecacheResource("particle", "particles/units/heroes/hero_night_stalker/nightstalker_ulti.vpcf", context)
    PrecacheResource("particle", "particles/heroes/evelone/evelone_r_aura.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_night_stalker/nightstalker_crippling_fear_aura.vpcf", context)
    PrecacheResource("particle", "particles/heroes/evelone/evelone_r_buff.vpcf", context)
    PrecacheResource("particle", "particles/generic_gameplay/generic_silenced.vpcf", context)
    PrecacheResource("model", "models/evelone/evelone_ultimate.vmdl", context )
    PrecacheResource("soundfile", "soundevents/heroes/evelone_sounds.vsndevts", context)
end

function evelone_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    local vision_duration = self:GetSpecialValueFor("vision_duration")
    local cast_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_night_stalker/nightstalker_ulti.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:ReleaseParticleIndex(cast_particle)
    if caster:HasScepter() and vision_duration > 0 then
        AddFOWViewer(caster:GetTeamNumber(), Vector(0, 0, 0), 12000, vision_duration, false)
    end
    if duration > 0 then
        caster:AddNewModifier(caster, self, "modifier_evelone_r", {duration = duration})
    end
    EmitGlobalSound("evelone_night")
    EmitGlobalSound("evelone_r_ambient")
    EmitGlobalSound("evelone_r_"..RandomInt(1,3))
end

function evelone_r:GetCooldown(level)
    return self.BaseClass.GetCooldown(self, level)
end

function evelone_r:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

modifier_evelone_r = class({})

function modifier_evelone_r:IsHidden() return false end
function modifier_evelone_r:IsPurgable() return false end
function modifier_evelone_r:RemoveOnDeath() return false end

function modifier_evelone_r:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bonus_movespeed = ability:GetSpecialValueFor("bonus_movespeed")
        self.radius = ability:GetSpecialValueFor("silence_radius")
    else
        self.bonus_movespeed = 0
        self.radius = 0
    end
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local hero_id = parent.GetHeroID and parent:GetHeroID() or 0
    GameRules:BeginTemporaryNight(self:GetDuration(), hero_id)
    local particle = ParticleManager:CreateParticle("particles/heroes/evelone/evelone_r_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    self:AddParticle(particle, false, false, -1, false, false)
    self.particle_2 = ParticleManager:CreateParticle("particles/units/heroes/hero_night_stalker/nightstalker_crippling_fear_aura.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(self.particle_2, 2, Vector(self.radius, self.radius, self.radius))
    self:AddParticle(self.particle_2, false, false, -1, false, false)
    parent:AddNewModifier(parent, ability, "modifier_evelone_r_aura", {duration = self:GetDuration()})
    self:OnIntervalThink()
    self:StartIntervalThink(0.5)
end

function modifier_evelone_r:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bonus_movespeed = ability:GetSpecialValueFor("bonus_movespeed")
        self.radius = ability:GetSpecialValueFor("silence_radius")
    end
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local hero_id = parent.GetHeroID and parent:GetHeroID() or 0
    GameRules:BeginTemporaryNight(self:GetDuration(), hero_id)
    if self.particle_2 then
        ParticleManager:SetParticleControl(self.particle_2, 2, Vector(self.radius or 0, self.radius or 0, self.radius or 0))
    end
    parent:AddNewModifier(parent, ability, "modifier_evelone_r_aura", {duration = self:GetDuration()})
    self:OnIntervalThink()
    self:StartIntervalThink(0.5)
end

function modifier_evelone_r:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() then return end
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetAbsOrigin(),
        nil,
        FIND_UNITS_EVERYWHERE,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )

    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            enemy:AddNewModifier(caster, ability, "modifier_evelone_r_debuff", {duration = 0.75})
        end
    end
end

function modifier_evelone_r:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
    local parent = self:GetParent()
    if parent and not parent:IsNull() then
        parent:RemoveModifierByName("modifier_evelone_r_aura")
    end
end

function modifier_evelone_r:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_MODEL_CHANGE,
    }
end

function modifier_evelone_r:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("bonus_movespeed")
    end
    return self.bonus_movespeed or 0
end
function modifier_evelone_r:GetModifierModelChange()
    return "models/evelone/evelone_ultimate.vmdl"
end

function modifier_evelone_r:CheckState()
    return {
        [MODIFIER_STATE_FLYING] = true,
        [MODIFIER_STATE_FORCED_FLYING_VISION] = true,
    }
end

function modifier_evelone_r:GetEffectName()
    return "particles/heroes/evelone/evelone_r_aura.vpcf"
end

function modifier_evelone_r:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_evelone_r_aura = class({})

function modifier_evelone_r_aura:IsHidden() return true end
function modifier_evelone_r_aura:IsPurgable() return false end
function modifier_evelone_r_aura:IsAura() return true end

function modifier_evelone_r_aura:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("silence_radius")
    else
        self.radius = 0
    end
end

function modifier_evelone_r_aura:OnRefresh()
    self:OnCreated()
end

function modifier_evelone_r_aura:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_evelone_r_aura:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO
end

function modifier_evelone_r_aura:GetModifierAura()
    return "modifier_evelone_r_silence"
end

function modifier_evelone_r_aura:GetAuraRadius()
    return self.radius or 0
end

function modifier_evelone_r_aura:OnDestroy()
end

modifier_evelone_r_silence = class({})

function modifier_evelone_r_silence:IsHidden() return false end
function modifier_evelone_r_silence:IsDebuff() return true end
function modifier_evelone_r_silence:IsPurgable() return false end
function modifier_evelone_r_silence:GetTexture() return "evelone_r" end

function modifier_evelone_r_silence:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local particle = ParticleManager:CreateParticle("particles/generic_gameplay/generic_silenced.vpcf", PATTACH_OVERHEAD_FOLLOW, parent)
    self:AddParticle(particle, false, false, -1, false, false)
end

function modifier_evelone_r_silence:CheckState()
    return {
        [MODIFIER_STATE_SILENCED] = true,
    }
end

modifier_evelone_r_debuff = class({})

function modifier_evelone_r_debuff:IsHidden() return true end
function modifier_evelone_r_debuff:IsPurgable() return false end

function modifier_evelone_r_debuff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.vision_reduction = ability:GetSpecialValueFor("vision_reduction")
    else
        self.vision_reduction = 0
    end
end

function modifier_evelone_r_debuff:OnRefresh()
    self:OnCreated()
end

function modifier_evelone_r_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_BONUS_DAY_VISION,
        MODIFIER_PROPERTY_BONUS_NIGHT_VISION
    }
end

function modifier_evelone_r_debuff:GetBonusDayVision()
    return -(self.vision_reduction or 0)
end

function modifier_evelone_r_debuff:GetBonusNightVision()
    return -(self.vision_reduction or 0)
end