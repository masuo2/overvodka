LinkLuaModifier("modifier_frisk_e_buff", "heroes/frisk/frisk_e", LUA_MODIFIER_MOTION_NONE)

frisk_e = class({})

function frisk_e:GetAOERadius()
	return self:GetSpecialValueFor( "radius" )
end

function frisk_e:Precache(context)
    PrecacheResource("particle", "particles/items3_fx/warmage_recipient.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_abaddon/abaddon_mist_coil_buff.vpcf", context)
    PrecacheResource("particle", "particles/heroes/frisk/frisk_e_heal.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/frisk_sounds.vsndevts", context)
end

function frisk_e:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local point = self:GetCursorPosition()
    local radius = self:GetSpecialValueFor("radius")
    local heal = self:GetSpecialValueFor("heal")
    local duration = self:GetSpecialValueFor("duration")
    EmitSoundOnLocationWithCaster(point, "frisk_e", caster)
    local friends = FindUnitsInRadius(caster:GetTeamNumber(), point, nil, radius, DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
    for _,friend in ipairs(friends) do
        if friend and not friend:IsNull() and friend:IsAlive() then
            friend:HealWithParams(heal, self, false, true, caster, false)
            friend:AddNewModifier(caster, self, "modifier_frisk_e_buff", { duration = duration })
            SendOverheadEventMessage(nil, OVERHEAD_ALERT_HEAL, friend, heal, caster:GetPlayerOwner())
            local particle = ParticleManager:CreateParticle("particles/items3_fx/warmage_recipient.vpcf", PATTACH_ABSORIGIN_FOLLOW, friend)
            ParticleManager:SetParticleControl(particle, 0, friend:GetAbsOrigin())
            ParticleManager:ReleaseParticleIndex(particle)
        end
    end
    local p = ParticleManager:CreateParticle("particles/heroes/frisk/frisk_e_heal.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(p, 0, point)
    ParticleManager:SetParticleControl(p, 1, Vector(radius + 30, 0, 0))
    ParticleManager:ReleaseParticleIndex(p)
end


modifier_frisk_e_buff = class({})

function modifier_frisk_e_buff:IsHidden() return false end
function modifier_frisk_e_buff:IsPurgable() return true end

function modifier_frisk_e_buff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.status_resist = ability:GetSpecialValueFor("status_resist")
    else
        self.status_resist = 0
    end
end

function modifier_frisk_e_buff:OnRefresh()
    self:OnCreated()
end

function modifier_frisk_e_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_STATUS_RESISTANCE,
    }
end

function modifier_frisk_e_buff:GetModifierStatusResistance()
    return self.status_resist or 0
end

function modifier_frisk_e_buff:GetEffectName()
    return "particles/units/heroes/hero_abaddon/abaddon_mist_coil_buff.vpcf"
end

function modifier_frisk_e_buff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end