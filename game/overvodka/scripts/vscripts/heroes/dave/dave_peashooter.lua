LinkLuaModifier("modifier_peashooter_pure_attack", "heroes/dave/dave_peashooter", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_peashooter_death", "heroes/dave/dave_peashooter", LUA_MODIFIER_MOTION_NONE)

dave_peashooter = class({})

function dave_peashooter:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/dave_sounds.vsndevts", context)
    PrecacheResource("model", "models/pvz/peashooter.vmdl", context )
    PrecacheResource("particle", "particles/heroes/dave/dave_peashooter_death.vpcf", context)
end

function dave_peashooter:GetAbilityDamageType()
    if self:GetSpecialValueFor("pure_damage") > 0 then
        return DAMAGE_TYPE_PURE
    end
    return DAMAGE_TYPE_PHYSICAL
end

function dave_peashooter:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local point = self:GetCursorPosition()
    local duration = self:GetSpecialValueFor("duration")
    local base_damage = self:GetSpecialValueFor("base_damage")
    local base_hp = self:GetSpecialValueFor("base_hp")
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")
    local peashooter = CreateUnitByName("npc_peashooter_1", point, true, caster, caster, caster:GetTeamNumber())
    if not IsValid(peashooter) then return end
    peashooter:SetControllableByPlayer(caster:GetPlayerID(), false)
    peashooter:SetOwner(caster)
    peashooter:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    peashooter:AddNewModifier(caster, self, "modifier_phased", {duration = duration})
    peashooter:SetBaseMaxHealth(base_hp)
    peashooter:SetMaxHealth(base_hp)
    peashooter:SetHealth(base_hp)
    peashooter:SetBaseDamageMin(base_damage)
    peashooter:SetBaseDamageMax(base_damage)
    peashooter:SetMaximumGoldBounty(gold)
    peashooter:SetMinimumGoldBounty(gold)
    peashooter:SetDeathXP(xp)
    if self:GetSpecialValueFor("pure_damage") > 0 then
        peashooter:AddNewModifier(caster, self, "modifier_peashooter_pure_attack", {})
    end
    peashooter:AddNewModifier(caster, self, "modifier_peashooter_death", {})
    EmitSoundOn("gribochki", peashooter)
end

modifier_peashooter_pure_attack = class({})

function modifier_peashooter_pure_attack:IsHidden()    return true end
function modifier_peashooter_pure_attack:IsPurgable()  return false end

function modifier_peashooter_pure_attack:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    self:SetStackCount(parent:GetBaseDamageMin())
    parent:SetBaseDamageMin(0)
    parent:SetBaseDamageMax(0)
end

function modifier_peashooter_pure_attack:DeclareFunctions()
    return { MODIFIER_PROPERTY_PROCATTACK_BONUS_DAMAGE_PURE }
end

function modifier_peashooter_pure_attack:GetModifierProcAttack_BonusDamage_Pure()
    return self:GetStackCount()
end

modifier_peashooter_death = class({})

function modifier_peashooter_death:IsHidden() return true end
function modifier_peashooter_death:IsPurgable() return false end

function modifier_peashooter_death:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if parent:IsAlive() then return end
    local color = Vector(95, 220, 45)
    if parent:GetUnitName() == "npc_peashooter_freeze" then color = Vector(90, 205, 255) end
    local particle = ParticleManager:CreateParticle("particles/heroes/dave/dave_peashooter_death.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(particle, 2, color)
    ParticleManager:ReleaseParticleIndex(particle)
    parent:AddNoDraw()
end
