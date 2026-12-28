LinkLuaModifier("modifier_epstein_w_debuff", "heroes/epstein/epstein_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pantera_w_debuff", "heroes/epstein/epstein_w", LUA_MODIFIER_MOTION_NONE)

local epstein_w_exceptions = {
	["dvoreckov_q"] = true,
	["dvoreckov_w"] = true,
	["dvoreckov_e"] = true
}

epstein_w = class({})


epstein_w_pantera = class(epstein_w)



function epstein_w:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/heroes/epstein_sounds.vsndevts", ctx)
    PrecacheResource("particle", "particles/generic_gameplay/generic_muted.vpcf", ctx)
end

function epstein_w:OnSpellStart()
    if not IsServer() then return end
    local target = self:GetCursorTarget()
    if not IsValid(target) then return end
    if target:TriggerSpellAbsorb(self) then return end
    local modifierName = self:GetAbilityName() == "epstein_w_pantera" and "modifier_pantera_w_debuff" or "modifier_epstein_w_debuff"
    target:AddNewModifier(self:GetCaster(), self, modifierName, { duration = self:GetSpecialValueFor("duration") * (1 - target:GetStatusResistance()) })
    target:EmitSound("epstein_w")
end


modifier_epstein_w_debuff = class({})

function modifier_epstein_w_debuff:IsHidden() return false end
function modifier_epstein_w_debuff:IsDebuff() return true end
function modifier_epstein_w_debuff:IsPurgable()
    local caster = self:GetCaster()
    if not IsValid(caster) then return true end
    return not (caster:HasTalent("special_bonus_unique_epstein_5") or caster:HasTalent("special_bonus_unique_epstein_5_pantera"))
end

function modifier_epstein_w_debuff:OnCreated()
    self.ability = self:GetAbility()
    self.caster = self:GetCaster()
    self.armor = 0
    self.damage = 0
    self.damage_interval = 0.25
    self.add_duration = 0
    self.add_armor = 0
    self.silence_duration = 0

    if not IsValid(self.ability) then
        if IsServer() then self:Destroy() end
        return
    end

    self.armor = self.ability:GetSpecialValueFor("armor")
    self.damage = self.ability:GetSpecialValueFor("damage")
    self.damage_interval = math.max(0.03, self.ability:GetSpecialValueFor("damage_interval") or 0.25)
    self.add_duration = self.ability:GetSpecialValueFor("add_duration")
    self.add_armor = self.ability:GetSpecialValueFor("add_armor")
    self.silence_duration = self.ability:GetSpecialValueFor("silence_duration")

    if not IsServer() then return end
    self:SetStackCount(0)
    local parent = self:GetParent()
    if IsValid(parent) then
        CustomGameEventManager:Send_ServerToAllClients("epstein_w_square_start", {entindex = parent:entindex()})
    end
    self:StartIntervalThink(self.damage_interval)
end

function modifier_epstein_w_debuff:OnRefresh()
    self.ability = self:GetAbility()
    self.caster = self:GetCaster()

    if not IsValid(self.ability) then return end

    self.armor = self.ability:GetSpecialValueFor("armor")
    self.damage = self.ability:GetSpecialValueFor("damage")
    self.add_duration = self.ability:GetSpecialValueFor("add_duration")
    self.add_armor = self.ability:GetSpecialValueFor("add_armor")
    self.silence_duration = self.ability:GetSpecialValueFor("silence_duration")
end

function modifier_epstein_w_debuff:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) then
        CustomGameEventManager:Send_ServerToAllClients("epstein_w_square_end", {entindex = parent:entindex()})
    end
end

function modifier_epstein_w_debuff:CheckState()
    return {
        [MODIFIER_STATE_UNTARGETABLE_ALLIED] = ((self.silence_duration or 0) > 0)
    }
end

function modifier_epstein_w_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_EVENT_ON_ABILITY_FULLY_CAST,
    }
end

function modifier_epstein_w_debuff:GetModifierPhysicalArmorBonus()
    local stacks = self:GetStackCount() or 0
    return -( (self.armor or 0) + stacks * (self.add_armor or 0) )
end

function modifier_epstein_w_debuff:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) or not parent:IsAlive() then
        self:Destroy()
        return
    end

    local caster = self.caster
    if not IsValid(caster) then
        caster = parent
    end
    ApplyDamage({victim = parent, attacker = caster, ability = IsValid(self.ability) and self.ability or nil, damage = self.damage * self.damage_interval, damage_type = DAMAGE_TYPE_PHYSICAL})
end

function modifier_epstein_w_debuff:OnAbilityFullyCast(params)
    if not IsServer() then return end
    if not params or not IsValid(params.ability) then return end

    local parent = self:GetParent()
    if not IsValid(parent) then return end

    if params.unit ~= parent then return end
    if params.ability:IsItem() then return end

    local aname = params.ability.GetAbilityName and params.ability:GetAbilityName() or nil
    if aname and epstein_w_exceptions[aname] then
        return
    end

    self:SetStackCount((self:GetStackCount() or 0) + 1)

    local add = self.add_duration or 0
    if add > 0 then
        local new_remaining = math.max(0.0, self:GetRemainingTime()) + add
        self:SetDuration(new_remaining, true)
    end

    local silence = self.silence_duration or 0
    if silence > 0 then
        local caster = self.caster
        if not IsValid(caster) then
            caster = self:GetCaster()
        end
        if not IsValid(caster) then
            caster = parent
        end

        parent:AddNewModifier(caster, IsValid(self.ability) and self.ability or nil, "modifier_generic_muted_lua", { duration = silence })
    end
end

modifier_pantera_w_debuff = modifier_epstein_w_debuff
