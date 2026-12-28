flash_shard = class({})


LinkLuaModifier( "modifier_flash_shard", "heroes/flash/flash_shard", LUA_MODIFIER_MOTION_NONE )

function flash_shard:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasModifier("modifier_overvodka_store_skin_6") then
        return "flash_shard_immortal"
    end
    return "flash_shard"
end

function flash_shard:GetIntrinsicModifierName()
	return "modifier_flash_shard"
end

modifier_flash_shard = class({})

function modifier_flash_shard:IsHidden()   return self:GetStackCount() <= 0 end
function modifier_flash_shard:IsDebuff()   return false end
function modifier_flash_shard:IsPurgable() return false end

function modifier_flash_shard:OnCreated(kv)
    if not IsServer() then return end
    local ability = self:GetAbility()
    self.agi_per_kill = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("agi_gain") or 0
    self:UpdateAgilityStacks()
    local parent = self:GetParent()
    if parent and not parent:IsNull() and not parent:IsIllusion() and parent.GetKills then
        self:StartIntervalThink(1.0)
    end
end

function modifier_flash_shard:OnRefresh(kv)
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.agi_per_kill = ability:GetSpecialValueFor("agi_gain")
    end
    self:UpdateAgilityStacks()
end

function modifier_flash_shard:OnIntervalThink()
    self:UpdateAgilityStacks()
end

function modifier_flash_shard:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
end

function modifier_flash_shard:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
    }
end

function modifier_flash_shard:GetModifierBonusStats_Agility()
    return self:GetStackCount()
end

function modifier_flash_shard:UpdateAgilityStacks()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent.GetKills then
        self:StartIntervalThink(-1)
        return
    end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.agi_per_kill = ability:GetSpecialValueFor("agi_gain")
    end
    local kills = parent:HasShard() and parent:GetKills() or 0
    local new_stacks = math.floor(kills * (self.agi_per_kill or 0))
    if self:GetStackCount() ~= new_stacks then
        self:SetStackCount(new_stacks)
    end
end
