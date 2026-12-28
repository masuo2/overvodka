silvername_shard = class({})


LinkLuaModifier( "modifier_silvername_shard", "heroes/silvername/silvername_shard", LUA_MODIFIER_MOTION_NONE )

function silvername_shard:GetIntrinsicModifierName()
	return "modifier_silvername_shard"
end

modifier_silvername_shard = class({})

function modifier_silvername_shard:IsHidden()   return false end
function modifier_silvername_shard:IsDebuff()   return false end
function modifier_silvername_shard:IsPurgable() return false end

function modifier_silvername_shard:OnCreated()
    local ability = self:GetAbility()
    self.spell_amp = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "spell_amp" ) or 0
    if not IsServer() then return end
    self:UpdateDamageStacks()
    self:StartIntervalThink(0.5)
end

function modifier_silvername_shard:OnIntervalThink()
    self:UpdateDamageStacks()
end

function modifier_silvername_shard:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
end

function modifier_silvername_shard:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
        MODIFIER_EVENT_ON_DEATH,
    }
end

function modifier_silvername_shard:GetModifierSpellAmplify_Percentage()
    local amp = self.spell_amp or 0
    if not IsServer() then
        return self:GetStackCount() * amp
    end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not caster:HasShard() then
        return 0
    end
    return self:GetStackCount() * amp
end

function modifier_silvername_shard:UpdateDamageStacks()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent.GetKills then return end
    self:SetStackCount(parent:GetKills())
end

function modifier_silvername_shard:OnDeath(params)
    if not IsServer() then return end
    local caster = self:GetCaster()
    local parent = self:GetParent()
    if not caster or caster:IsNull() or not parent or parent:IsNull() then return end
    if not caster:HasShard() then return end
    if not params.attacker or params.attacker:IsNull() or not params.unit or params.unit:IsNull() then return end
    if params.attacker:GetTeamNumber() ~= parent:GetTeamNumber() then return end
    if params.unit:GetTeamNumber() == parent:GetTeamNumber() then return end
    if params.unit:IsRealHero() and not params.unit:IsIllusion() and RandomInt(1, 2) == 1 then
        parent:EmitSound("silvername_shard_facet_3")
    end
end