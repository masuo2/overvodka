LinkLuaModifier("modifier_bratishkin_q_knight", "heroes/bratishkin/bratishkin_q_knight", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_bratishkin_q_knight_upgrade", "heroes/bratishkin/bratishkin_q_knight", LUA_MODIFIER_MOTION_NONE)

bratishkin_q_base = class({})

function bratishkin_q_base:GetManaCost(iLevel)
    local base_cost = self:GetSpecialValueFor("base_manacost")
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then
        return base_cost
    end
    local manacost_from_current_mana = self:GetSpecialValueFor("manacost_from_current_mana")
    return base_cost + (caster:GetMana() / 100 * manacost_from_current_mana)
end

function bratishkin_q_base:IsStealable() return false end

function bratishkin_q_base:Precache( context )
    PrecacheResource( "particle", "particles/units/heroes/hero_dragon_knight/dragon_knight_transform_green.vpcf", context )
    PrecacheResource( "particle", "particles/econ/items/dark_willow/dark_willow_chakram_immortal/dark_willow_chakram_immortal_bramble_root.vpcf", context )
    PrecacheResource( "model", "models/bratishkin/knight/base.vmdl", context )
	PrecacheResource( "model", "models/items/sven/weapon_ruling_sword.vmdl", context )
    PrecacheResource( "soundfile", "soundevents/heroes/bratishkin_sounds.vsndevts", context )
end

function bratishkin_q_base:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    if not caster:HasModifier("modifier_bratishkin_q_knight_upgrade") then
        caster:AddNewModifier(caster, self, "modifier_bratishkin_q_knight_upgrade", {})
    end

    local modifier_bratishkin_q_knight = caster:FindModifierByName("modifier_bratishkin_q_knight")
    if modifier_bratishkin_q_knight and not modifier_bratishkin_q_knight:IsNull() then
        modifier_bratishkin_q_knight:Destroy()
    else
        caster:AddNewModifier(caster, self, "modifier_bratishkin_q_knight", {})
    end

    self.sound_index = self.sound_index or 0
    if self.sound_index == 0 then
        caster:EmitSound("bratishkin_q_base_1")
        self.sound_index = 1
    else
        caster:EmitSound("bratishkin_q_base_2")
        self.sound_index = 0
    end

    local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_dragon_knight/dragon_knight_transform_green.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:ReleaseParticleIndex(particle)

    local owner_id = caster:GetPlayerOwnerID()
    local illusions = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetAbsOrigin(),
        nil,
        6000,
        DOTA_UNIT_TARGET_TEAM_FRIENDLY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_INVULNERABLE,
        FIND_ANY_ORDER,
        false
    )

    for _, unit in pairs(illusions) do
        if unit and not unit:IsNull() and unit:IsIllusion() and unit:GetPlayerOwnerID() == owner_id then
            if unit:HasModifier("modifier_bratishkin_q_knight") then
                unit:RemoveModifierByName("modifier_bratishkin_q_knight")
            end
        end
    end
end