LinkLuaModifier("modifier_ashab_car_passive", "heroes/ashab/ashab_car", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ashab_car_passive_aura", "heroes/ashab/ashab_car", LUA_MODIFIER_MOTION_NONE)

ashab_car = class({})

function ashab_car:Precache(context)
    PrecacheResource( "model", "models/tamaev/car/tamaev_car.vmdl", context )
    PrecacheResource( "particle", "particles/heroes/ashab/ashab_car_aoe.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/ashab/ashab_car_destroy.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/heroes/ashab_sounds.vsndevts", context )
end

function ashab_car:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function ashab_car:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function ashab_car:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function ashab_car:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function ashab_car:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local point = self:GetCursorPosition()
    local duration = self:GetSpecialValueFor("duration")
    local gold = self:GetSpecialValueFor("gold")
    local xp = self:GetSpecialValueFor("xp")
    local car = CreateUnitByName("npc_ashab_car", point, true, caster, caster, caster:GetTeamNumber())
    if not car or car:IsNull() then return end
    FindClearSpaceForUnit(car, point, true)
    local pid = caster:GetPlayerOwnerID()
    if pid and pid >= 0 then
        car:SetControllableByPlayer(pid, false)
    end
    car:SetOwner(caster)
    car:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    car:AddNewModifier(caster, self, "modifier_phased", {duration = duration})
    car:SetMaximumGoldBounty(gold)
    car:SetMinimumGoldBounty(gold)
    car:SetDeathXP(xp)
    EmitSoundOn("ashab_car", caster)
    car:AddNewModifier(caster, self, "modifier_ashab_car_passive", {duration = duration})
end

modifier_ashab_car_passive = class({})

function modifier_ashab_car_passive:IsHidden()
    return true
end

function modifier_ashab_car_passive:IsPurgable()
    return false
end

function modifier_ashab_car_passive:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("radius")
        self.aura_duration = ability:GetSpecialValueFor("aura_duration")
    else
        self.radius = 500
        self.aura_duration = 1
    end

    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local base_hp = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("base_hp") or 1
    base_hp = math.max(1, base_hp)
    parent:SetBaseMaxHealth(base_hp)
    parent:SetMaxHealth(base_hp)
    parent:SetHealth(base_hp)
    local particle = ParticleManager:CreateParticle("particles/heroes/ashab/ashab_car_aoe.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, self.radius, self.radius))
    ParticleManager:SetParticleControl(particle, 2, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(particle, 3, parent:GetAbsOrigin())
    self:AddParticle(particle, false, false, -1, false, false)
end

function modifier_ashab_car_passive:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local particle = ParticleManager:CreateParticle("particles/heroes/ashab/ashab_car_destroy.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(particle)
    parent:AddNoDraw()
end

function modifier_ashab_car_passive:DeclareFunctions()
    local funcs = {
        MODIFIER_EVENT_ON_ATTACK_LANDED,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
        MODIFIER_PROPERTY_HEALTHBAR_PIPS,
        MODIFIER_PROPERTY_DISABLE_HEALING
    }
    return funcs
end

function modifier_ashab_car_passive:OnAttackLanded(keys)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if keys.target ~= parent then return end
    local attacker = keys.attacker
    if not attacker or attacker:IsNull() then return end

    if attacker:GetTeamNumber() == parent:GetTeamNumber() then
        if parent:GetHealthPercent() > 50 then
            parent:SetHealth(parent:GetHealth() - 10)
        else
            self:Destroy()
            if not parent:IsNull() and parent:IsAlive() then
                parent:Kill(nil, attacker)
            end
        end
        return
    end
    local new_health = math.floor(parent:GetHealth() - 1)
    if new_health <= 0 then
        self:Destroy()
        if not parent:IsNull() and parent:IsAlive() then
            parent:Kill(nil, attacker)
        end
    else
        parent:SetHealth(new_health)
    end
end

function modifier_ashab_car_passive:GetDisableHealing()
    return 1
end

function modifier_ashab_car_passive:CheckState()
	return {[MODIFIER_STATE_MAGIC_IMMUNE] = true}
end

function modifier_ashab_car_passive:GetModifierHealthBarPips()
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return 0 end
    return parent:GetMaxHealth()
end

function modifier_ashab_car_passive:GetAbsoluteNoDamageMagical()
    return 1
end

function modifier_ashab_car_passive:GetAbsoluteNoDamagePhysical()
    return 1
end

function modifier_ashab_car_passive:GetAbsoluteNoDamagePure()
    return 1
end

function modifier_ashab_car_passive:IsAura() return true end

function modifier_ashab_car_passive:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_ashab_car_passive:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO
end

function modifier_ashab_car_passive:GetModifierAura()
    return "modifier_ashab_car_passive_aura"
end

function modifier_ashab_car_passive:GetAuraDuration()
    return self.aura_duration or 1
end

function modifier_ashab_car_passive:GetAuraRadius()
    return self.radius or 500
end

modifier_ashab_car_passive_aura = class({})

function modifier_ashab_car_passive_aura:IsHidden()
    return false
end

function modifier_ashab_car_passive_aura:IsPurgable()
    return false
end

function modifier_ashab_car_passive_aura:UpdateValues()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.bonus_ms = ability:GetSpecialValueFor("bonus_ms")
        self.hpregen = ability:GetSpecialValueFor("hpregen")
        self.bonus_as = ability:GetSpecialValueFor("bonus_as")
    else
        self.bonus_ms = self.bonus_ms or 0
        self.hpregen = self.hpregen or 0
        self.bonus_as = self.bonus_as or 0
    end
end

function modifier_ashab_car_passive_aura:OnCreated()
    self:UpdateValues()
end

function modifier_ashab_car_passive_aura:OnRefresh()
    self:UpdateValues()
end

function modifier_ashab_car_passive_aura:OnDestroy()
    if not IsServer() then return end
end

function modifier_ashab_car_passive_aura:DeclareFunctions()
    local funcs = {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
    }
    return funcs
end

function modifier_ashab_car_passive_aura:GetModifierMoveSpeedBonus_Percentage()
    return self.bonus_ms or 0
end

function modifier_ashab_car_passive_aura:GetModifierHealthRegenPercentage()
    return self.hpregen or 0
end

function modifier_ashab_car_passive_aura:GetModifierAttackSpeedBonus_Constant()
    return self.bonus_as or 0
end