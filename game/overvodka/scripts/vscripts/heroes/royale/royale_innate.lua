LinkLuaModifier("modifier_royale_innate", "heroes/royale/royale_innate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_royale_innate_buff", "heroes/royale/royale_innate", LUA_MODIFIER_MOTION_NONE)

royale_innate = class({})



function royale_innate:GetIntrinsicModifierName()
    return "modifier_royale_innate"
end

modifier_royale_innate = class({})

function modifier_royale_innate:IsHidden() return true end
function modifier_royale_innate:IsPurgable() return false end

function modifier_royale_innate:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) or parent:IsIllusion() then return end
    self.evolved = false
    self:StartIntervalThink(1.0)
end

function modifier_royale_innate:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) or parent:IsIllusion() then
        self:StartIntervalThink(-1)
        return
    end
    if self.evolved then
        self:StartIntervalThink(-1)
        return
    end
    if not parent:IsAlive() then return end
    local time = 750
    if GetMapName() == "overvodka_5x5" then
        time = 1200
    end
    if GameRules:GetGameTime() >= time and not parent:HasModifier("modifier_rune_regen") and not parent:HasModifier("modifier_fountain_aura_effect_lua") then
        self.evolved = true
        parent:AddNewModifier(parent, self:GetAbility(), "modifier_royale_innate_buff", {})
        EmitSoundOn("Royale.DoubleElixir", parent)
        self:StartIntervalThink(-1)
    end
end

modifier_royale_innate_buff = class({})
function modifier_royale_innate_buff:IsHidden() return false end
function modifier_royale_innate_buff:IsPurgable() return false end
function modifier_royale_innate_buff:RemoveOnDeath() return false end

function modifier_royale_innate_buff:OnCreated()
    self:SetHasCustomTransmitterData(true)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) then return end
    self.health_regen = parent:GetHealthRegen()
    self.mana_regen = parent:GetManaRegen()
    self:SendBuffRefreshToClients()
end

function modifier_royale_innate_buff:AddCustomTransmitterData()
    return {
        health_regen = self.health_regen or 0,
        mana_regen = self.mana_regen or 0
    }
end

function modifier_royale_innate_buff:HandleCustomTransmitterData(data)
    self.health_regen = data.health_regen or 0
    self.mana_regen = data.mana_regen or 0
end

function modifier_royale_innate_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
        MODIFIER_PROPERTY_MANA_REGEN_CONSTANT
    }
end

function modifier_royale_innate_buff:GetModifierConstantHealthRegen()
    return self.health_regen or 0
end

function modifier_royale_innate_buff:GetModifierConstantManaRegen()
    return self.mana_regen or 0
end