LinkLuaModifier( "modifier_speed_bark_effect", "heroes/speed/speed_bark", LUA_MODIFIER_MOTION_NONE )

speed_bark = class({})

function speed_bark:Precache( context )
    PrecacheResource( "particle", "particles/heroes/speed/speed_bark_cast.vpcf", context )
    PrecacheResource( "particle", "particles/units/heroes/hero_lycan/lycan_summon_wolves_spawn.vpcf", context )
    PrecacheResource( "particle", "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_blue.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/heroes/speed_sounds.vsndevts", context )
end

function speed_bark:GetAbilityTextureName()
    local caster = self:GetCaster()
    if IsValid(caster) and caster:HasModifier("modifier_overvodka_store_skin_5") then
        return "bleval_skin"
    end
    return "bleval"
end

function speed_bark:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local point    = caster:GetAbsOrigin()
    local radius   = self:GetSpecialValueFor("radius")
    local duration = self:GetSpecialValueFor("duration")
    local units = FindUnitsInRadius(
        caster:GetTeamNumber(),
        point,
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_BOTH,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    for _,unit in ipairs(units) do
        if IsValid(unit) then
            unit:AddNewModifier(caster, self, "modifier_speed_bark_effect", { duration = duration })
        end
    end
    local p = ParticleManager:CreateParticle(
        "particles/heroes/speed/speed_bark_cast.vpcf",
        PATTACH_ABSORIGIN_FOLLOW,
        caster
    )
    ParticleManager:ReleaseParticleIndex(p)
    local sound = "speed_bark"
    if caster:HasModifier("modifier_overvodka_store_skin_5") then
        sound = "blue"
    end
    EmitSoundOn(sound, caster)
end

modifier_speed_bark_effect = class({})

function modifier_speed_bark_effect:IsDebuff()
    if self.is_debuff ~= nil then
        return self.is_debuff
    end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if IsValid(parent, caster) then
        return parent:GetTeamNumber() ~= caster:GetTeamNumber()
    end
    return false
end

function modifier_speed_bark_effect:_UpdateValues()
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if IsValid(parent, caster) then
        self.is_debuff = parent:GetTeamNumber() ~= caster:GetTeamNumber()
    end
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.movespeed = ability:GetSpecialValueFor("movespeed")
        self.armor = ability:GetSpecialValueFor("armor")
        self.magic_resist = ability:GetSpecialValueFor("magic_resist")
    else
        self.movespeed = self.movespeed or 0
        self.armor = self.armor or 0
        self.magic_resist = self.magic_resist or 0
    end
end

function modifier_speed_bark_effect:_CreateEffect()
    if self.pfx then
        ParticleManager:DestroyParticle(self.pfx, false)
        ParticleManager:ReleaseParticleIndex(self.pfx)
        self.pfx = nil
    end
    local parent = self:GetParent()
    if not IsValid(parent) then return end
    if self.is_debuff then
        self.pfx = ParticleManager:CreateParticle(
            "particles/units/heroes/hero_lycan/lycan_summon_wolves_spawn.vpcf",
            PATTACH_ABSORIGIN_FOLLOW,
            parent
        )
    else
        self.pfx = ParticleManager:CreateParticle(
            "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_blue.vpcf",
            PATTACH_ABSORIGIN_FOLLOW,
            parent
        )
    end
    ParticleManager:SetParticleControlEnt(self.pfx, 0, parent, PATTACH_ABSORIGIN_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
end

function modifier_speed_bark_effect:OnCreated(kv)
    self:_UpdateValues()
    if not IsServer() then return end
    self:_CreateEffect()
end

function modifier_speed_bark_effect:OnRefresh(kv)
    self:_UpdateValues()
    if not IsServer() then return end
    self:_CreateEffect()
end

function modifier_speed_bark_effect:OnDestroy()
    if not IsServer() then return end
    if self.pfx then
        ParticleManager:DestroyParticle(self.pfx, false)
        ParticleManager:ReleaseParticleIndex(self.pfx)
        self.pfx = nil
    end
end

function modifier_speed_bark_effect:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
    }
end

function modifier_speed_bark_effect:GetModifierMoveSpeedBonus_Percentage()
    local value = self.movespeed or 0
    if self:IsDebuff() then
        return -value
    end
    return value
end

function modifier_speed_bark_effect:GetModifierPhysicalArmorBonus()
    local value = self.armor or 0
    if self:IsDebuff() then
        return -value
    end
    return value
end

function modifier_speed_bark_effect:GetModifierMagicalResistanceBonus()
    local value = self.magic_resist or 0
    if self:IsDebuff() then
        return -value
    end
    return value
end
