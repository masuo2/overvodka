LinkLuaModifier("modifier_mellstroy_business", "heroes/mellstroy/mellstroy_business", LUA_MODIFIER_MOTION_NONE)

mellstroy_business = class({})

function mellstroy_business:Precache(context)
    PrecacheResource("particle", "particles/heroes/mellstroy/mellstroy_business_buff.vpcf", context)
    PrecacheResource("particle", "particles/heroes/mellstroy/skins/arcana/mellstroy_business_buff.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/mellstroy_sounds.vsndevts", context)
end

function mellstroy_business:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
        return "biznes_arcana"
    end
    return "biznes"
end

function mellstroy_business:GetGoldCost(iLevel)
    local base = self:GetSpecialValueFor("gold_cost")
    local caster = self:GetCaster()
    local low = (caster and not caster:IsNull()) and (tonumber(caster._low_gold) or 0) or 0
    if low == 1 then
        return math.floor(base * 0.75 + 0.5)
    end

    return base
end

function mellstroy_business:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local player_id = caster:GetPlayerOwnerID()
    if player_id and player_id >= 0 and PlayerResource:IsValidPlayerID(player_id) then
        local current_gold = PlayerResource:GetGold(player_id) or 0
        local extra_gold_cost = self:GetSpecialValueFor("shield_from_gold") * current_gold * 0.01
        if extra_gold_cost > 0 then
            PlayerResource:SpendGold(player_id, extra_gold_cost, 4)
        end
    end
    local duration = self:GetSpecialValueFor("duration")
    local existing = caster:FindAllModifiersByName("modifier_mellstroy_business")
    for _, mod in pairs(existing) do
        if mod and not mod:IsNull() then
            mod:Destroy()
        end
    end
    local sound = "biznes"
    if caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
        sound = "biznes_arcana"
    end
    caster:AddNewModifier(caster, self, "modifier_mellstroy_business", {duration = duration})
    caster:EmitSound(sound)
end

modifier_mellstroy_business = class({})

function modifier_mellstroy_business:IsPurgable() return true end

function modifier_mellstroy_business:OnCreated()
    local ability = self:GetAbility()
    self.bonus_movespeed = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("bonus_movespeed") or 0
    self.barrier_max = 0
    self.barrier_block = 0

    if IsServer() then
        local caster = self:GetCaster()
        local parent = self:GetParent()
        if not ability or ability:IsNull() or not caster or caster:IsNull() or not parent or parent:IsNull() then
            self:Destroy()
            return
        end
        local player_id = caster:GetPlayerOwnerID()
        local gold = (player_id and player_id >= 0 and PlayerResource:IsValidPlayerID(player_id)) and (PlayerResource:GetGold(player_id) or 0) or 0
        if caster:HasScepter() then
            gold = gold * 1.5
        end
        local particle = "particles/heroes/mellstroy/mellstroy_business_buff.vpcf"
        if caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
            particle = "particles/heroes/mellstroy/skins/arcana/mellstroy_business_buff.vpcf"
        end
        local p = ParticleManager:CreateParticle(particle, PATTACH_ABSORIGIN_FOLLOW, parent)
        self:AddParticle(p, false, false, -1, false, false)
        local shield_val = ability:GetSpecialValueFor("shield") + ability:GetSpecialValueFor("shield_from_gold") * gold * 0.01
        self.barrier_max = shield_val
        self.barrier_block = shield_val
        self:SetHasCustomTransmitterData( true )
        self:SendBuffRefreshToClients()
    end
end

function modifier_mellstroy_business:AddCustomTransmitterData()
    self._txData = self._txData or {}
    self._txData.barrier_max   = self.barrier_max or 0
    self._txData.barrier_block = self.barrier_block or 0
    return self._txData
end

function modifier_mellstroy_business:HandleCustomTransmitterData( data )
    if not data then return end
    self.barrier_max = data.barrier_max or 0
    self.barrier_block = data.barrier_block or 0
end

function modifier_mellstroy_business:GetAttributes()
    return MODIFIER_ATTRIBUTE_MULTIPLE
end

function modifier_mellstroy_business:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE
    }
end

function modifier_mellstroy_business:GetModifierIncomingDamageConstant(params)
    if IsClient() then
        if params and params.report_max then
            return self.barrier_max or 0
        else
            return self.barrier_block or 0
        end
    end
    if not params or not params.damage or params.damage <= 0 then
        return 0
    end
    local block = self.barrier_block or 0
    if block <= 0 then
        self:Destroy()
        return 0
    end
    if params.damage >= block then
        self.barrier_block = 0
        self:Destroy()
        return block * (-1)
    else
        self.barrier_block = block - params.damage
        self:SendBuffRefreshToClients()
        return params.damage * (-1)
    end
end

function modifier_mellstroy_business:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("bonus_movespeed")
    end
    return self.bonus_movespeed or 0
end