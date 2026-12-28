dave_loonboon = class({})
LinkLuaModifier( "modifier_dave_loonboon", "heroes/dave/dave_loonboon", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_dave_loonboon_plants", "heroes/dave/dave_loonboon", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_dave_sunflower_passive", "heroes/dave/dave_sunflower", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_dave_sunflower_passive_aura", "heroes/dave/dave_sunflower", LUA_MODIFIER_MOTION_NONE )

function dave_loonboon:Precache(context)
    PrecacheResource( "particle", "particles/heroes/dave/dave_loonboon_projectile.vpcf", context )
    PrecacheResource( "particle", "particles/econ/items/huskar/huskar_ti8/huskar_ti8_shoulder_heal.vpcf", context )
    PrecacheResource( "model", "models/pvz/sunflower_defaultflower_mesh.vmdl", context )
    PrecacheResource( "particle", "particles/units/heroes/hero_treant/treant_eyesintheforest.vpcf", context )
end

function dave_loonboon:OnSpellStart()
    if not IsServer() then return end
    if not global_sounds_muted then
        EmitSoundOn( "dave_loonboon", self:GetCaster() )
    end
    self:GetCaster():AddNewModifier( self:GetCaster(), self, "modifier_dave_loonboon", { duration = self:GetSpecialValueFor( "duration" ) } )
end

function dave_loonboon:LaunchNut(origin, target, bounces, ignore_target)
    local caster = self:GetCaster()
    local direction = target:GetAbsOrigin() - origin
    direction.z = 0
    if direction:Length2D() == 0 then direction = caster:GetForwardVector() end
    ProjectileManager:CreateLinearProjectile({
        Ability = self,
        EffectName = "particles/heroes/dave/dave_loonboon_projectile.vpcf",
        vSpawnOrigin = origin,
        fDistance = self:GetSpecialValueFor("radius"),
        fStartRadius = 115,
        fEndRadius = 120,
        Source = caster,
        iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY,
        iUnitTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        bDeleteOnHit = false,
        vVelocity = direction:Normalized() * 1000,
        bProvidesVision = true,
        iVisionRadius = 200,
        iVisionTeamNumber = caster:GetTeamNumber(),
        ExtraData = { bounces = bounces, ignore_target = ignore_target or -1 },
    })
end

function dave_loonboon:OnProjectileHit_ExtraData(target, location, data)
    if not IsServer() then return true end
    if not IsValid(target) then return true end
    if target:entindex() == data.ignore_target then return false end
    local caster = self:GetCaster()
    if not IsValid(caster) then return true end
    local origin = target:GetAbsOrigin()
    local target_index = target:entindex()
    target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", { duration = self:GetSpecialValueFor("stun_dur") })
    ApplyDamage({
        victim = target,
        attacker = caster,
        damage = self:GetSpecialValueFor("damage"),
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self,
    })
    if data.bounces <= 0 or not IsValid(caster, self) then return true end
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(), origin, nil, self:GetSpecialValueFor("radius"),
        DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE + DOTA_UNIT_TARGET_FLAG_NO_INVIS, FIND_CLOSEST, false
    )
    for _, enemy in ipairs(enemies) do
        if enemy:entindex() ~= target_index then
            self:LaunchNut(origin, enemy, data.bounces - 1, target_index)
            break
        end
    end
    return true
end

modifier_dave_loonboon = class({})

function modifier_dave_loonboon:IsPurgable()
    return false
end

function modifier_dave_loonboon:OnCreated( kv )
    self:OnRefresh()
    if not IsServer() then return end
    if self:GetAbility():GetSpecialValueFor("hasfacet") == 1 then
        local ability = self:GetParent():FindAbilityByName("dave_sunflower")
        if IsValid(ability) and ability:IsTrained() then
            ability:SpawnSunflower(self:GetParent():GetAbsOrigin())
        end
    end
    self:OnIntervalThink()
end

function modifier_dave_loonboon:OnRefresh()
    self.move_speed = self:GetAbility():GetSpecialValueFor("move_speed")
    self.radius = self:GetAbility():GetSpecialValueFor("radius")
    self.interval = self:GetAbility():GetSpecialValueFor("interval")
    if IsServer() then self:StartIntervalThink(self.interval) end
end

function modifier_dave_loonboon:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(ability) then self:Destroy() return end
    local parent_origin = parent:GetAbsOrigin()
    local parent_team = parent:GetTeamNumber()
    local plants = FindUnitsInRadius(parent_team,
        parent_origin,
        nil,
        12000,
        DOTA_UNIT_TARGET_TEAM_FRIENDLY,
        DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_PLAYER_CONTROLLED,
        FIND_ANY_ORDER,
        false)
    for _,unit in ipairs(plants) do
        if unit:GetOwner() == parent then
            unit:AddNewModifier(parent, ability, "modifier_dave_loonboon_plants", { duration = self.interval + 0.05 } )
        end
    end
    local enemies = FindUnitsInRadius(
        parent_team,
        parent_origin,
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE + DOTA_UNIT_TARGET_FLAG_NO_INVIS,
        FIND_CLOSEST,
        false
    )
    if enemies[1] then ability:LaunchNut(parent_origin, enemies[1], 1) end
end


function modifier_dave_loonboon:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }

    return funcs
end
function modifier_dave_loonboon:CheckState()
    local state = {
        [MODIFIER_STATE_DISARMED] = true,
    }

    return state
end

function modifier_dave_loonboon:GetModifierMoveSpeedBonus_Percentage( params )
    return self.move_speed
end

function modifier_dave_loonboon:GetEffectName()
    return "particles/econ/items/huskar/huskar_ti8/huskar_ti8_shoulder_heal.vpcf"
end

function modifier_dave_loonboon:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_dave_loonboon_plants = class({})

function modifier_dave_loonboon_plants:IsPurgable()
    return false
end

function modifier_dave_loonboon_plants:OnCreated( kv )
    self.bonus_as_aura = self:GetAbility():GetSpecialValueFor( "bonus_as_aura" )
end


function modifier_dave_loonboon_plants:OnRefresh()
    self:OnCreated()
end


function modifier_dave_loonboon_plants:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
    }

    return funcs
end

function modifier_dave_loonboon_plants:GetModifierAttackSpeedBonus_Constant( params )
    return self.bonus_as_aura
end

function modifier_dave_loonboon_plants:GetEffectName()
    return "particles/econ/items/huskar/huskar_ti8/huskar_ti8_shoulder_heal.vpcf"
end

function modifier_dave_loonboon_plants:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end