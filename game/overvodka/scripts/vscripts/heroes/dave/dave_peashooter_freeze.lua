LinkLuaModifier("modifier_peashooter_pure_attack", "heroes/dave/dave_peashooter", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_peashooter_death", "heroes/dave/dave_peashooter", LUA_MODIFIER_MOTION_NONE)

dave_peashooter_freeze = class({})

function dave_peashooter_freeze:Precache(context)
    PrecacheResource("model", "models/pvz/peashooter_freeze.vmdl", context )
    PrecacheResource("particle", "particles/heroes/dave/dave_peashooter_death.vpcf", context)
end

function dave_peashooter_freeze:GetAbilityDamageType()
    if self:GetSpecialValueFor("pure_damage") > 0 then return DAMAGE_TYPE_PURE end
    return DAMAGE_TYPE_PHYSICAL
end

function dave_peashooter_freeze:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local point = self:GetCursorPosition()
    local duration = self:GetSpecialValueFor("duration")
    local base_damage = self:GetSpecialValueFor("base_damage")
    local base_hp = self:GetSpecialValueFor("base_hp")
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")
    local peashooter = CreateUnitByName("npc_peashooter_freeze", point, true, caster, caster, caster:GetTeamNumber())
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
