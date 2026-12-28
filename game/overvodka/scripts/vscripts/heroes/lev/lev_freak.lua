LinkLuaModifier("modifier_lev_freak", "heroes/lev/lev_freak", LUA_MODIFIER_MOTION_NONE)

lev_freak = class({})

function lev_freak:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/lev_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/econ/items/nyx_assassin/nyx_ti9_immortal/nyx_ti9_carapace.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/ancient_apparition/aa_2021_immortal/aa_2021_immortal_chilling_projectile_hit.vpcf", context)
end

function lev_freak:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local reflect_duration = self:GetSpecialValueFor("reflect_duration")
    caster:AddNewModifier(caster, self, "modifier_lev_freak", { duration = reflect_duration })
    EmitSoundOn("freak", caster)
end

modifier_lev_freak = class({})

function modifier_lev_freak:IsPurgable() return false end
function modifier_lev_freak:IsHidden() return false end
function modifier_lev_freak:IsDebuff() return false end

function modifier_lev_freak:OnCreated()
    if not IsServer() then return end
    self.carapaced_units = {}
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.stun_duration = ability:GetSpecialValueFor("stun_duration")
    else
        self.stun_duration = 0
    end
end

function modifier_lev_freak:OnRefresh()
    if not IsServer() then return end
    self.carapaced_units = {}
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.stun_duration = ability:GetSpecialValueFor("stun_duration")
    end
end

function modifier_lev_freak:OnDestroy()
    if not IsServer() then return end
    self.carapaced_units = nil
end

function modifier_lev_freak:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_TAKEDAMAGE
    }
end

function modifier_lev_freak:GetEffectName()
    return "particles/econ/items/nyx_assassin/nyx_ti9_immortal/nyx_ti9_carapace.vpcf"
end

function modifier_lev_freak:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_lev_freak:OnTakeDamage(event)
    if not IsServer() then return end

    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    if event.unit ~= parent then return end

    local attacker = event.attacker
    if not attacker or attacker:IsNull() then return end
    if not attacker.GetTeamNumber or not attacker.AddNewModifier or not attacker.IsAlive then return end
    if not attacker:IsAlive() or attacker:IsBuilding() or attacker:IsOther() then return end
    if attacker:GetTeamNumber() == parent:GetTeamNumber() then return end

    self.carapaced_units = self.carapaced_units or {}
    local attacker_index = attacker:entindex()
    if self.carapaced_units[attacker_index] then return end

    self.carapaced_units[attacker_index] = true

    local stun_duration = self.stun_duration or 0
    local ability = self:GetAbility()
    if ability and ability:IsNull() then
        ability = nil
    end

    if stun_duration > 0 then
        attacker:AddNewModifier(parent, ability, "modifier_generic_stunned_lua", { duration = stun_duration })
    end

    if attacker and not attacker:IsNull() then
        local particle = ParticleManager:CreateParticle("particles/econ/items/ancient_apparition/aa_2021_immortal/aa_2021_immortal_chilling_projectile_hit.vpcf", PATTACH_ABSORIGIN_FOLLOW, attacker)
        ParticleManager:SetParticleControlEnt(particle, 1, attacker, PATTACH_POINT_FOLLOW, "attach_hitloc", attacker:GetAbsOrigin(), true)
        ParticleManager:SetParticleControlEnt(particle, 3, attacker, PATTACH_POINT_FOLLOW, "attach_hitloc", attacker:GetAbsOrigin(), true)
        ParticleManager:ReleaseParticleIndex(particle)
    end
end