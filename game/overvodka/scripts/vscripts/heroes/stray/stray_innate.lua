LinkLuaModifier( "modifier_stray_innate", "heroes/stray/stray_innate", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_stray_innate_debuff", "heroes/stray/stray_innate", LUA_MODIFIER_MOTION_NONE )

stray_innate = class({})

function stray_innate:Precache(context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_tiny.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/stray/stray_innate_projectile.vpcf", context)
end

function stray_innate:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function stray_innate:GetIntrinsicModifierName()
    return "modifier_stray_innate"
end

function stray_innate:OnProjectileHit( target, vLocation )
    if not IsServer() then return end
    local caster = self:GetCaster()
    if IsValid(target, caster) then
        local radius = self:GetSpecialValueFor("radius")
        local bonus_damage = self:GetSpecialValueFor("bonus_damage")
        local damage = caster:GetAverageTrueAttackDamage(nil) * (1 + bonus_damage / 100)
        local duration = self:GetSpecialValueFor("duration")
        local enemies = FindUnitsInRadius( caster:GetTeamNumber(), target:GetAbsOrigin(), nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, 0, false )
        local damage_table = {
            attacker = caster,
            damage = damage,
            damage_type = DAMAGE_TYPE_PHYSICAL,
            ability = self,
        }
        target:EmitSound("Hero_Tiny_Tree.Impact")
        for _,enemy in pairs(enemies) do
            if IsValid(enemy) and enemy:IsAlive() then
                if not enemy:IsDebuffImmune() then
                    enemy:AddNewModifier(caster, self, "modifier_stray_innate_debuff", {duration = duration * (1-enemy:GetStatusResistance())})
                end
                damage_table.victim = enemy
                ApplyDamage(damage_table)
            end
        end
    end
    return true
end

modifier_stray_innate = class({})

function modifier_stray_innate:IsHidden()
    return true
end

function modifier_stray_innate:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_EVENT_ON_ATTACK_LANDED,
    }
    return funcs
end

function modifier_stray_innate:OnAttackLanded( params )
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    local attacker = params.attacker
    if not IsValid(parent, ability, attacker) then return end
    if params.target ~= parent then return end
    if attacker:GetTeamNumber() == parent:GetTeamNumber() then return end
    if parent:PassivesDisabled() then return end
    if not ability:IsFullyCastable() then return end
    if parent:IsIllusion() then return end
    if not attacker:IsRealHero() then return end
    if attacker:IsAttackImmune() or attacker:IsInvulnerable() then return end
    if attacker:GetUnitName() == "npc_nelya" then return end
    if attacker:IsBuilding() then return end
    local info = 
    {
        EffectName = "particles/heroes/stray/stray_innate_projectile.vpcf",
        Ability = self:GetAbility(),
        iMoveSpeed = 1000,
        Source = self:GetCaster(),
        Target = params.attacker,
        iSourceAttachment = DOTA_PROJECTILE_ATTACHMENT_ATTACK_1,
    }

    ProjectileManager:CreateTrackingProjectile(info)
    self:GetCaster():EmitSound("stray_innate")
    self:GetAbility():UseResources(false, false, false, true)
end

modifier_stray_innate_debuff = class({})

function modifier_stray_innate_debuff:IsPurgable() return true end
function modifier_stray_innate_debuff:IsDebuff() return true end

function modifier_stray_innate_debuff:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE
    }
    return funcs
end

function modifier_stray_innate_debuff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("slow")
end
