LinkLuaModifier("modifier_kachok_big_tasty_buff", "heroes/kachok/modifier_kachok_big_tasty_buff", LUA_MODIFIER_MOTION_NONE)

modifier_kachok_big_tasty_transformation = class ({})

function modifier_kachok_big_tasty_transformation:IsPurgable()
    return false
end

function modifier_kachok_big_tasty_transformation:IsBuff()
    return true
end

function modifier_kachok_big_tasty_transformation:IsHidden()
    return true
end

function modifier_kachok_big_tasty_transformation:GetAttributes()
    return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE
end

function modifier_kachok_big_tasty_transformation:CheckState()
    return {
        [MODIFIER_STATE_STUNNED] = true
    }
end

function modifier_kachok_big_tasty_transformation:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.buff_duration = ability:GetSpecialValueFor("duration")
    end
end

function modifier_kachok_big_tasty_transformation:OnRefresh()
    self:OnCreated()
end

function modifier_kachok_big_tasty_transformation:OnDestroy()
    if not IsServer() then return end

    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()

    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if not ability or ability:IsNull() then return end
    if not caster or caster:IsNull() then caster = parent end

    local duration = ability:GetSpecialValueFor("duration")
    if (not duration or duration <= 0) and self.buff_duration then
        duration = self.buff_duration
    end

    parent:AddNewModifier(caster, ability, "modifier_kachok_big_tasty_buff", { duration = duration } )
end

