LinkLuaModifier("modifier_bombardiro_bombs",  "units/bombardiro/bombardiro_bombs", LUA_MODIFIER_MOTION_NONE)
bombardiro_bombs = class({})

function bombardiro_bombs:IsStealable()
    return false
end

function bombardiro_bombs:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function bombardiro_bombs:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function bombardiro_bombs:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function bombardiro_bombs:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function bombardiro_bombs:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local point = self:GetCursorPosition()
    if point == self:GetCaster():GetAbsOrigin() then
        point = self:GetCaster():GetAbsOrigin() + self:GetCaster():GetForwardVector()
    end
    local radius = self:GetSpecialValueFor("radius")
    local duration = 2

    local direction = (point - self:GetCaster():GetAbsOrigin())
    direction.z = 0
    direction = direction:Normalized()

    CreateModifierThinker(caster, self, "modifier_bombardiro_bombs", {duration = duration, target_point_x = point.x , target_point_y = point.y}, point, caster:GetTeamNumber(), false)
    self:StartCooldown(self:GetCooldown(self:GetLevel() - 1))
end

modifier_bombardiro_bombs = class({})

function modifier_bombardiro_bombs:IsHidden() return true end

function modifier_bombardiro_bombs:OnCreated()
    if not IsServer() then return end
    self.ability = self:GetAbility()
    self.caster = self:GetCaster()
    if not IsValid(self.ability, self.caster) then
        self:Destroy()
        return
    end

    self.radius = self.ability:GetSpecialValueFor("radius")
    self.damage = self.ability:GetSpecialValueFor("damage")
    self.stun_duration = self.ability:GetSpecialValueFor("duration")
    local particle = "particles/bombardiro_bombs_marker.vpcf"
    self.marker_particle = ParticleManager:CreateParticle(particle, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(self.marker_particle, 0, self:GetParent():GetAbsOrigin())
    ParticleManager:SetParticleControl(self.marker_particle, 1, Vector(self.radius, 1, self.radius * (-1)))
    self:AddParticle(self.marker_particle, false, false, -1, false, false)
    
    local calldown_first_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_gyrocopter/gyro_calldown_first.vpcf", PATTACH_WORLDORIGIN, self:GetParent())
    if self.caster and not self.caster:IsNull() then
        ParticleManager:SetParticleControl(calldown_first_particle, 0, self.caster:GetAttachmentOrigin(self.caster:ScriptLookupAttachment("attach_attack1")))
    end
    ParticleManager:SetParticleControl(calldown_first_particle, 1, self:GetParent():GetAbsOrigin())
    ParticleManager:SetParticleControl(calldown_first_particle, 5, Vector(self.radius, self.radius, self.radius))
    ParticleManager:ReleaseParticleIndex(calldown_first_particle)
    
    self:StartIntervalThink(2)
end

function modifier_bombardiro_bombs:OnIntervalThink()
    if not IsServer() then return end
    if not IsValid(self.ability, self.caster) then
        self:Destroy()
        return
    end

    local caster = self.caster

    self:GetParent():EmitSound("Hero_Gyrocopter.CallDown.Damage")
    local damageTable = { attacker = caster, damage_type = DAMAGE_TYPE_PURE, ability = self.ability }
    local enemies = FindUnitsInRadius( self:GetParent():GetTeamNumber(), self:GetParent():GetOrigin(), nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )
    for _,enemy in pairs(enemies) do
        damageTable.victim = enemy
        damageTable.damage = self.damage * enemy:GetMaxHealth() * 0.01
        if caster and not caster:IsNull() and not enemy:IsDebuffImmune() then
            enemy:AddNewModifier(caster, self.ability, "modifier_generic_stunned_lua", { duration = self.stun_duration })
        end
        if ChaosOrb and ChaosOrb.IsEffectActive and ChaosOrb:IsEffectActive("bombardiro_execute") and IsRealHero(enemy) and not enemy:IsInvulnerable() and not enemy:IsOutOfGame() and not enemy:IsDebuffImmune() then
            enemy:Kill(self.ability, caster)
        elseif not enemy:IsDebuffImmune() then
            ApplyDamage( damageTable )
        end
    end

end
