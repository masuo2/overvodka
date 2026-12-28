LinkLuaModifier("modifier_kolibri_q_movement", "heroes/kolibri/kolibri_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_kolibri_q_movement_damage", "heroes/kolibri/kolibri_q", LUA_MODIFIER_MOTION_NONE)

kolibri_q = class({})

function kolibri_q:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/heroes/kolibri_sounds.vsndevts", ctx)
    PrecacheResource("particle", "particles/econ/events/fall_2021/force_staff_fall_2021.vpcf", ctx)
    PrecacheResource("particle", "particles/common/attacks/shemelis_slash.vpcf", ctx)
end

function kolibri_q:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local range = self:GetSpecialValueFor("range")
    local speed = self:GetSpecialValueFor("speed")
    if not range or not speed or range <= 0 or speed <= 0 then return end
    local direction = caster:GetForwardVector()
    direction.z = 0
    if direction:Length2D() < 0.001 then
        direction = Vector(1, 0, 0)
    end
    direction = direction:Normalized()
    local duration = range / speed
    EmitSoundOn("kolibri_q", caster)
    caster:AddNewModifier(caster, self, "modifier_kolibri_q_movement", {duration = duration})
    caster:AddNewModifier(
        caster, self, "modifier_generic_knockback_lua",
        {
            direction_x = direction.x, direction_y = direction.y,
            distance = range, duration = duration,
        }
    )
    ProjectileManager:ProjectileDodge(caster)
    self:StartCooldown(0.15)
end

modifier_kolibri_q_movement = class({})
function modifier_kolibri_q_movement:IsPurgable() return false end
function modifier_kolibri_q_movement:IsHidden() return true end
function modifier_kolibri_q_movement:IsAura() return true end
function modifier_kolibri_q_movement:GetAuraDuration() return 0 end
function modifier_kolibri_q_movement:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_kolibri_q_movement:GetAuraSearchType() return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO end
function modifier_kolibri_q_movement:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES end
function modifier_kolibri_q_movement:GetModifierAura() return "modifier_kolibri_q_movement_damage" end
function modifier_kolibri_q_movement:GetAuraRadius() return 100 end

function modifier_kolibri_q_movement:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local p = ParticleManager:CreateParticle("particles/econ/events/fall_2021/force_staff_fall_2021.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControlEnt(p, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
    self:AddParticle(p, false, false, -1, false, false)
end

function modifier_kolibri_q_movement:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if parent:GetUnitName() ~= "npc_dota_hero_nyx_assassin" then
        FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
    end
end

modifier_kolibri_q_movement_damage = class({})
function modifier_kolibri_q_movement_damage:IsPurgable() return false end
function modifier_kolibri_q_movement_damage:IsHidden() return true end

function modifier_kolibri_q_movement_damage:OnCreated()
	if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if not caster or caster:IsNull() then return end
    if not ability or ability:IsNull() then return end
    local hit_blood = ParticleManager:CreateParticle("particles/common/attacks/shemelis_slash.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(hit_blood, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(hit_blood)
    local damage = ability:GetSpecialValueFor("damage")
    local attack = ability:GetSpecialValueFor("damage_from_attack")
    if attack > 0 then
        damage = damage + caster:GetAverageTrueAttackDamage(nil) * attack * 0.01
    end
    if parent and not parent:IsNull() and parent:IsAlive() and caster and not caster:IsNull() then
        local dmg_ability = (ability and not ability:IsNull()) and ability or nil
        ApplyDamage({victim = parent, attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_PHYSICAL, ability = dmg_ability})
    end
end

require("util/ability_charge_upgrades").Register(kolibri_q)
