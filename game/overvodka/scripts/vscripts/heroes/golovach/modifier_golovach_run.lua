modifier_golovach_run = class({})
function modifier_golovach_run:IsPurgable() return false end

function modifier_golovach_run:UpdateValues()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.speed = ability:GetSpecialValueFor("speed")
        self.radius = ability:GetSpecialValueFor("radius")
        self.damage = ability:GetSpecialValueFor("damage")
        self.debuff_immune = ability:GetSpecialValueFor("debuff_immune")
    else
        self.speed = self.speed or 700
        self.radius = self.radius or 0
        self.damage = self.damage or 0
        self.debuff_immune = self.debuff_immune or 0
    end
    self.talent = (self.debuff_immune == 1)
end

function modifier_golovach_run:StartChase(params)
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return false
    end
    self.target = params and params.target and EntIndexToHScript(params.target) or nil
    if not self.target or self.target:IsNull() or not self.target:IsAlive() then
        self:Destroy()
        return false
    end
    self.targets_table = {}
    local order =
    {
        UnitIndex = parent:entindex(),
        OrderType = DOTA_UNIT_ORDER_ATTACK_MOVE,
        TargetIndex = self.target:entindex()
    }
    ExecuteOrderFromTable(order)
    parent:SetForceAttackTarget(self.target)
    parent:MoveToTargetToAttack(self.target)
    return true
end

function modifier_golovach_run:OnCreated(params)
    self:UpdateValues()
    if not IsServer() then return end
    if not self:StartChase(params) then return end
    self:PlayEffects1()
    self:StartIntervalThink(0.1)
end

function modifier_golovach_run:OnRefresh(params)
    self:UpdateValues()
    if not IsServer() then return end
    self:StartChase(params)
end

function modifier_golovach_run:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    parent:SetForceAttackTarget(nil)
    parent:SetForceAttackTargetAlly(nil)
    if not parent:IsAlive() then return end
    parent:Interrupt()
    if self.target and not self.target:IsNull() and self.target:IsAlive() then
        parent:MoveToTargetToAttack(self.target)
    else
        parent:Stop()
    end
end

function modifier_golovach_run:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then
        caster = parent
    end
    local ability = self:GetAbility()
    if ability and ability:IsNull() then
        ability = nil
    end
    local parent_origin = parent:GetAbsOrigin()
    if self.target == nil or self.target:IsNull() then
        self:Destroy()
        return
    end
    local target_origin = self.target:GetAbsOrigin()
    local distance = (target_origin - parent_origin):Length2D()
    if not self.target:IsAlive() or ( self.target:IsInvisible() and not parent:CanEntityBeSeenByMyTeam(self.target) ) or distance > 3000 then
        if not self:IsNull() then
            self:Destroy()
        end
        return
    else
        AddFOWViewer(caster:GetTeamNumber(), target_origin, 100, 0.2, true)
        parent:MoveToTargetToAttack(self.target)
    end
    if (self.radius or 0) > 0 and (self.damage or 0) > 0 then
        local units = FindUnitsInRadius(caster:GetTeamNumber(), parent_origin, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
        local damage_table = {
            attacker = caster,
            damage = self.damage,
            damage_type = DAMAGE_TYPE_MAGICAL,
            damage_flags = DOTA_DAMAGE_FLAG_NONE,
            ability = ability,
        }
        local knockback_properties = {
            center_x = parent_origin.x,
            center_y = parent_origin.y,
            center_z = parent_origin.z,
            duration = 0.6,
            knockback_duration = 0.6,
            knockback_distance = 200,
            knockback_height = 50
        }
        for _, unit in pairs(units) do
            if unit and not unit:IsNull() and unit:IsAlive() and unit ~= self.target then
                local idx = unit:entindex()
                if not self.targets_table[idx] then
                    self.targets_table[idx] = true
                    damage_table.victim = unit
                    ApplyDamage(damage_table)
                    if self:IsNull() or not parent or parent:IsNull() or not parent:IsAlive() then
                        return
                    end
                    if unit and not unit:IsNull() and unit:IsAlive() then
                        unit:AddNewModifier(
                            caster,
                            ability,
                            "modifier_knockback",
                            knockback_properties
                        )
                        local particle = ParticleManager:CreateParticle( "particles/units/heroes/hero_spirit_breaker/spirit_breaker_greater_bash.vpcf", PATTACH_POINT_FOLLOW, unit )
                        ParticleManager:SetParticleControlEnt( particle, 0, unit, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
                        ParticleManager:ReleaseParticleIndex( particle )
                    end
                end
            end
        end
    end
end

function modifier_golovach_run:CheckState()
    return
    {
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
        [MODIFIER_STATE_UNSLOWABLE] = true,
        [MODIFIER_STATE_DEBUFF_IMMUNE] = self.talent or false,
    }
end

function modifier_golovach_run:DeclareFunctions()
    return
    {
        MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE,
    }
end

function modifier_golovach_run:GetModifierMoveSpeed_Absolute()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("speed")
    end
    return self.speed or 700
end

function modifier_golovach_run:PlayEffects1()
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local player = parent:GetPlayerOwner()
    if not player or player:IsNull() then return end
    local particle_cast = "particles/heroes/golovach/golovach_e_screen_overlay.vpcf"

    local effect_cast = ParticleManager:CreateParticleForPlayer( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent, player )
    ParticleManager:SetParticleControl( effect_cast, 1, Vector(1,0,0) )

    self:AddParticle(
        effect_cast,
        false,
        false,
        -1,
        false,
        false
    )
end