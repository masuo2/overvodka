LinkLuaModifier("modifier_zolo_tabletki", "heroes/zolo/zolo_tabletki", LUA_MODIFIER_MOTION_NONE)

zolo_tabletki = class({})

function zolo_tabletki:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/zolo_sounds.vsndevts", context)
end

function zolo_tabletki:GetIntrinsicModifierName()
    return "modifier_zolo_tabletki"
end

function zolo_tabletki:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local bonus_strength = self:GetSpecialValueFor("bonus_strength")

    local modifier = caster:FindModifierByName("modifier_zolo_tabletki")
    if not modifier or modifier:IsNull() then
        modifier = caster:AddNewModifier(caster, self, "modifier_zolo_tabletki", {})
    end

    if modifier and not modifier:IsNull() then
        modifier:AddBonusStrength(bonus_strength)
    end

    caster:EmitSound("zolo_tabletki")
end

function zolo_tabletki:GetCooldown(level)

    if GetMapName() == "overvodka_5x5" then
        return self.BaseClass.GetCooldown(self, level) + self:GetSpecialValueFor("dota_bonus_cooldown")
    end

    return self.BaseClass.GetCooldown(self, level)

end

modifier_zolo_tabletki = class({})

function modifier_zolo_tabletki:IsHidden() return (self:GetStackCount() == 0) end
function modifier_zolo_tabletki:IsPurgable() return false end
function modifier_zolo_tabletki:RemoveOnDeath() return false end
function modifier_zolo_tabletki:GetAttributes() return MODIFIER_ATTRIBUTE_PERMANENT end
function modifier_zolo_tabletki:AllowIllusionDuplicate() return true end

function modifier_zolo_tabletki:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    _G._zolo_tabletki_state = _G._zolo_tabletki_state or {}
    if parent:IsIllusion() then
        if self:GetStackCount() > 0 then return end
        local source_bonus = 0
        local caster = self:GetCaster()
        if caster and not caster:IsNull() and caster ~= parent then
            source_bonus = _G._zolo_tabletki_state[caster:GetEntityIndex()] or 0
        end
        if source_bonus == 0 and parent.GetPlayerOwnerID then
            local pid = parent:GetPlayerOwnerID()
            if pid and pid >= 0 then
                local hero = PlayerResource:GetSelectedHeroEntity(pid)
                if hero and not hero:IsNull() and hero:GetUnitName() == parent:GetUnitName() then
                    source_bonus = _G._zolo_tabletki_state[hero:GetEntityIndex()] or 0
                end
            end
        end
        self:SetStackCount(source_bonus)
        return
    end
    local key = parent:GetEntityIndex()
    self:SetStackCount(_G._zolo_tabletki_state[key] or 0)
end

function modifier_zolo_tabletki:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_STATS_STRENGTH_BONUS
    }
end

function modifier_zolo_tabletki:GetModifierBonusStats_Strength()
    return self:GetStackCount()
end

function modifier_zolo_tabletki:AddBonusStrength(amount)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then return end
    _G._zolo_tabletki_state = _G._zolo_tabletki_state or {}
    local key = parent:GetEntityIndex()
    local total = (_G._zolo_tabletki_state[key] or self:GetStackCount() or 0) + (amount or 0)
    _G._zolo_tabletki_state[key] = total
    self:SetStackCount(total)
    if parent.CalculateStatBonus then
        parent:CalculateStatBonus(true)
    end
end
