LinkLuaModifier("modifier_vihor_w", "heroes/vihor/vihor_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_vihor_w_illusion", "heroes/vihor/vihor_w", LUA_MODIFIER_MOTION_NONE)

vihor_w = class({})

function vihor_w:OnSpellStart()
    if not IsServer() then return end
    local caster, target = self:GetCaster(), self:GetCursorTarget()
    if not IsValid(target) or target:TriggerSpellAbsorb(self) then return end
    local position = target:GetAbsOrigin()
    local duration = self:GetSpecialValueFor("duration")
    local damage = target:GetMaxHealth() * self:GetSpecialValueFor("damage_percent") / 100
    local illusion_kv = {
        outgoing_damage = self:GetSpecialValueFor("illusion_outgoing_damage"),
        incoming_damage = self:GetSpecialValueFor("illusion_incoming_damage"),
        duration = duration,
    }
    local illusions = OvervodkaCreateIllusions(caster, target, illusion_kv, 1, 0, false, true)
    local illusion = illusions and illusions[1]
    if not IsValid(illusion) then return end
    local link = illusion:AddNewModifier(caster, self, "modifier_vihor_w_illusion", {})
    if not IsValid(link) then
        illusion:AddNoDraw()
        illusion:ForceKill(false)
        return
    end
    local old = caster:FindModifierByName("modifier_vihor_w")
    if IsValid(old) then old:Destroy() end
    FindClearSpaceForUnit(illusion, caster:GetAbsOrigin(), true)
    local invisibility = caster:AddNewModifier(caster, self, "modifier_vihor_w", {duration = duration, illusion = illusion:entindex()})
    if not IsValid(invisibility) then
        illusion:AddNoDraw()
        illusion:ForceKill(false)
        return
    end
    link.invisibility = invisibility
    EmitSoundOn("vihor_w", caster)
    ProjectileManager:ProjectileDodge(caster)
    FindClearSpaceForUnit(caster, position, false)
    if self:GetSpecialValueFor("facet") == 1 then
        OvervodkaCreateIllusions(caster, caster, illusion_kv, 1, 0, false, true)
    end
    if IsValid(target) then
        ApplyDamage({victim = target, attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_PURE,
            damage_flags = DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS, ability = self})
    end
end

modifier_vihor_w = class({})

function modifier_vihor_w:IsPurgable() return false end

function modifier_vihor_w:OnCreated(kv)
    if not IsServer() then return end
    self.illusion = EntIndexToHScript(kv.illusion)
end

function modifier_vihor_w:OnDestroy()
    if not IsServer() then return end
    self.removing = true
    StopSoundOn("vihor_w", self:GetParent())
    if IsValid(self.illusion) and self.illusion:IsAlive() then
        self.illusion:AddNoDraw()
        self.illusion:ForceKill(false)
    end
end

function modifier_vihor_w:CheckState()
    return {[MODIFIER_STATE_INVISIBLE] = true}
end

function modifier_vihor_w:DeclareFunctions()
    return {MODIFIER_EVENT_ON_ATTACK, MODIFIER_PROPERTY_INVISIBILITY_LEVEL, MODIFIER_EVENT_ON_ABILITY_EXECUTED}
end

function modifier_vihor_w:GetModifierInvisibilityLevel() return 1 end

function modifier_vihor_w:OnAbilityExecuted(params)
    if not IsServer() then return end
    if params.unit == self:GetParent() and params.ability ~= self:GetAbility() then self:Destroy() end
end

function modifier_vihor_w:OnAttack(params)
    if not IsServer() then return end
    if params.attacker == self:GetParent() then self:Destroy() end
end

modifier_vihor_w_illusion = class({})

function modifier_vihor_w_illusion:IsHidden() return true end
function modifier_vihor_w_illusion:IsPurgable() return false end

function modifier_vihor_w_illusion:OnDestroy()
    if not IsServer() then return end
    if IsValid(self.invisibility) and not self.invisibility.removing then self.invisibility:Destroy() end
end
