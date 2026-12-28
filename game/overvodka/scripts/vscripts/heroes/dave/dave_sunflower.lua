LinkLuaModifier( "modifier_dave_sunflower_passive", "heroes/dave/dave_sunflower", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_dave_sunflower_passive_aura", "heroes/dave/dave_sunflower", LUA_MODIFIER_MOTION_NONE )

dave_sunflower = class({})

function dave_sunflower:Precache(context)
    PrecacheResource("model", "models/pvz/sunflower_defaultflower_mesh.vmdl", context )
    PrecacheResource("particle", "particles/units/heroes/hero_treant/treant_eyesintheforest.vpcf", context )
end

function dave_sunflower:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function dave_sunflower:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local point = self:GetCursorPosition()
    if point == caster:GetAbsOrigin() then
        point = point + caster:GetForwardVector()
    end
    self:SpawnSunflower(point, true)
end

function dave_sunflower:SpawnSunflower(point, clear_trees)
    local caster = self:GetCaster()
    local duration = self:GetSpecialValueFor('duration')
    local radius = self:GetSpecialValueFor( "radius" )
    local sunflower = CreateUnitByName("npc_sunflower", point, true, caster, nil, caster:GetTeamNumber())
    if not IsValid(sunflower) then return end
    caster:EmitSound("gribochki")
    if clear_trees then GridNav:DestroyTreesAroundPoint(point, radius, false) end
    sunflower:SetOwner(caster)
    FindClearSpaceForUnit(sunflower, sunflower:GetAbsOrigin(), true)
    sunflower:AddNewModifier(caster, self, "modifier_dave_sunflower_passive", {duration = duration})
end

modifier_dave_sunflower_passive = class({})

function modifier_dave_sunflower_passive:IsHidden()
    return true
end

function modifier_dave_sunflower_passive:IsPurgable()
    return false
end

function modifier_dave_sunflower_passive:OnCreated()
    if not IsServer() then return end
    self:StartIntervalThink(1)
    local radius = self:GetAbility():GetSpecialValueFor( "radius" )
    local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_treant/treant_eyesintheforest.vpcf", PATTACH_WORLDORIGIN, self:GetParent())
    ParticleManager:SetParticleControl(particle, 0, self:GetParent():GetAbsOrigin())
    ParticleManager:SetParticleControl(particle, 1, Vector(radius, radius, radius))
    self:AddParticle(particle, false, false, -1, false, false)
end

function modifier_dave_sunflower_passive:OnIntervalThink()
    if not IsServer() then return end
    local ability = self:GetAbility()
    local caster = self:GetCaster()
    if not IsValid(ability, caster) then self:Destroy() return end
    local caster_team = caster:GetTeamNumber()
    local radius = ability:GetSpecialValueFor( "radius" )
    local heal_pct = ability:GetSpecialValueFor( "pct_heal" )
    local base_damage = ability:GetSpecialValueFor("base_damage")
    local damage_pct = ability:GetSpecialValueFor("pct_damage")
    local damage_type = ability:GetAbilityDamageType()
    local units = FindUnitsInRadius(caster_team, self:GetParent():GetAbsOrigin(), nil, radius, DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)
    local damage_table = {
        attacker = caster,
        ability = ability,
        damage_type = damage_type,
    }

    for i,unit in ipairs(units) do
        if IsValid(unit) then
            if unit:GetTeamNumber() ~= caster_team then
                damage_table.victim = unit
                damage_table.damage = unit:GetHealth() * damage_pct / 100 + base_damage
                ApplyDamage(damage_table)
                if not IsValid(caster, ability, self) then return end
            else
                unit:GiveMana(heal_pct)
            end
        end
    end
end


function modifier_dave_sunflower_passive:CheckState()
    local state = 
    { 
        [MODIFIER_STATE_STUNNED] = true,
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_ATTACK_IMMUNE] = true,
        [MODIFIER_STATE_SILENCED] = true,
        [MODIFIER_STATE_MUTED] = true,
        [MODIFIER_STATE_ROOTED] = true,
        [MODIFIER_STATE_DISARMED] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_INVULNERABLE] = true
    }
    return state
end

function modifier_dave_sunflower_passive:IsAura() return true end

function modifier_dave_sunflower_passive:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY 
end

function modifier_dave_sunflower_passive:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO
end

function modifier_dave_sunflower_passive:GetModifierAura()
    return "modifier_dave_sunflower_passive_aura"
end

function modifier_dave_sunflower_passive:GetAuraDuration() return 0 end

function modifier_dave_sunflower_passive:GetAuraRadius()
    if IsValid(self:GetAbility()) then
        return self:GetAbility():GetSpecialValueFor("radius")
    end
    return 0
end

function modifier_dave_sunflower_passive:OnDestroy()
    if not IsServer() then return end
    if self.retiring then return end
    self.retiring = true
    local parent = self:GetParent()
    parent:AddNoDraw()
    if parent:IsAlive() then parent:ForceKill(false) end
end

modifier_dave_sunflower_passive_aura = class({})

function modifier_dave_sunflower_passive_aura:IsHidden()
    return false
end

function modifier_dave_sunflower_passive_aura:IsPurgable()
    return false
end

function modifier_dave_sunflower_passive_aura:DeclareFunctions()
    local funcs = {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
    return funcs
end

function modifier_dave_sunflower_passive_aura:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if not IsValid(ability) then return 0 end
    return ability:GetSpecialValueFor("slow")
end