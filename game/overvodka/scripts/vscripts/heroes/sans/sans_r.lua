local Cosmetics = require("heroes/sans/sans_cosmetics")

sans_r = class({})
LinkLuaModifier( "modifier_sans_r", "heroes/sans/sans_r", LUA_MODIFIER_MOTION_NONE )
local k = 0

function sans_r:Precache(context)
    PrecacheResource("particle", "particles/error_sans/sans_r.vpcf", context)
    PrecacheResource( "particle", "particles/sans_r.vpcf", context)
    PrecacheResource( "particle", "particles/sans_r_arcana.vpcf", context )
end

function sans_r:GetAbilityTextureName()
    return Cosmetics.Texture(self:GetCaster(), "sans_r")
end

function sans_r:OnAbilityPhaseStart()
    if not IsServer() then return true end
    if Cosmetics.IsError(self:GetCaster()) then
        if not global_sounds_muted then
            self:GetCaster():StopSound("sans_r_error")
            self:GetCaster():EmitSound("sans_r_error")
            self.errorThemeInPhase = true
        end
    elseif self:GetCaster():HasArcana() then
        if k % 2 == 0 then
            EmitSoundOn( "sans_r_start_2_arcana", self:GetCaster())
        else
            EmitSoundOn( "sans_r_start_1_arcana", self:GetCaster() )
        end
    else
        if k % 3 == 0 then
            EmitSoundOn( "sans_r_start_1", self:GetCaster() )
        elseif k % 3 == 1 then
            EmitSoundOn( "sans_r_start_2", self:GetCaster() )
        elseif k % 3 == 2 then
            EmitSoundOn( "sans_r_start_3", self:GetCaster() )
        end
    end
    return true
end

function sans_r:OnAbilityPhaseInterrupted()
    if IsServer() and self.errorThemeInPhase then
        self:GetCaster():StopSound("sans_r_error")
        self.errorThemeInPhase = nil
    end
end

function sans_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local music_name = nil
    if not global_sounds_muted then
        if Cosmetics.IsError(caster) then
            if not self.errorThemeInPhase then
                caster:StopSound("sans_r_error")
                caster:EmitSound("sans_r_error")
            end
        elseif caster:HasArcana() then
            music_name = (k % 2 == 0) and "sans_r_2_arcana" or "sans_r_1_arcana"
        else
            if k % 3 == 0 then
                music_name = "sans_r_1"
            elseif k % 3 == 1 then
                music_name = "sans_r_2"
            else
                music_name = "sans_r_3"
            end
        end
        if music_name then
            EmitSoundOn(music_name, caster)
        end
        k = k + 1
    end
    self.errorThemeInPhase = nil
    local mod = caster:AddNewModifier( caster, self, "modifier_sans_r", { duration = self:GetSpecialValueFor( "duration" ) } )
    if mod and not mod:IsNull() and music_name then
        mod.active_music = music_name
    end
end

modifier_sans_r = class({})

function modifier_sans_r:IsPurgable()
    return false
end

function modifier_sans_r:OnCreated()
    if not IsServer() then return end
    self.errorSkin = Cosmetics.IsError(self:GetCaster())
    local particle_name = Cosmetics.Select(self:GetCaster(), "particles/sans_r.vpcf", "particles/sans_r_arcana.vpcf", "particles/error_sans/sans_r.vpcf")
    self.particle = ParticleManager:CreateParticle( particle_name, PATTACH_CUSTOMORIGIN, self:GetParent() )
    if self.errorSkin then
        ParticleManager:SetParticleControlEnt(self.particle, 0, self:GetParent(), PATTACH_ABSORIGIN_FOLLOW, "", self:GetParent():GetAbsOrigin(), true)
        ParticleManager:SetParticleShouldCheckFoW(self.particle, true)
    else
        ParticleManager:SetParticleControlEnt(self.particle, 0, self:GetParent(), PATTACH_POINT_FOLLOW, "attach_eye_l", self:GetParent():GetAbsOrigin(), true)
    end
end

function modifier_sans_r:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE
    }
end

function modifier_sans_r:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("bonus_ms")
    end
    return 0
end

function modifier_sans_r:GetModifierPercentageCooldown()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("cooldown_reduction")
    end
    return 0
end

function modifier_sans_r:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if IsValid(parent) then
        if self.errorSkin and (not IsValid(ability) or not ability.errorThemeInPhase) then
            parent:StopSound("sans_r_error")
        end
    end
    if self.particle then
        ParticleManager:DestroyParticle(self.particle, false)
        ParticleManager:ReleaseParticleIndex(self.particle)
        self.particle = nil
    end
end
