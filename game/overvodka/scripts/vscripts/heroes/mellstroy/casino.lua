LinkLuaModifier("modifier_mellstroy_casino_sounds", "heroes/mellstroy/casino", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_mellstroy_casino_sounds_cd", "heroes/mellstroy/casino", LUA_MODIFIER_MOTION_NONE)

mellstroy_casino = class({})



function mellstroy_casino:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/mellstroy_sounds.vsndevts", context)
end

function mellstroy_casino:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
        return "casino_arcana"
    end
    return "casino"
end

function mellstroy_casino:GetGoldCost(iLevel)
    local base = self:GetSpecialValueFor("base_cost")
    local each = self:GetSpecialValueFor("each_level")
    local caster = self:GetCaster()
    local hero_level = (caster and not caster:IsNull()) and math.max(0, caster:GetLevel() - 1) or 0
    return base + each * hero_level
end

function mellstroy_casino:GetIntrinsicModifierName()
    return "modifier_mellstroy_casino_sounds"
end

function mellstroy_casino:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local hero_level = math.max(0, caster:GetLevel() - 1)
    local base_cost = self:GetSpecialValueFor( "base_cost" )
    local each_level = self:GetSpecialValueFor( "each_level" )
    local jackpot_chance = self:GetSpecialValueFor( "jackpot_chance" )
    local ability_cost = base_cost + (each_level * hero_level)

    local random_chance = RandomInt(1, 100)
    if random_chance <= jackpot_chance then
        local reward = ability_cost * 10
        local notion = reward - ability_cost
        caster:ModifyGold(reward, false, 0)
        caster:EmitSound("jackpot")
        SendOverheadEventMessage(nil, OVERHEAD_ALERT_GOLD, caster, notion, nil)
        local abilities_count = caster:GetAbilityCount()
        for i = 0, abilities_count - 1 do
            local ability = caster:GetAbilityByIndex(i)
            if ability and not ability:IsNull() and ability ~= self and ability:GetCooldownTimeRemaining() > 0 then
                Cooldowns:SetRemaining(ability, ability:GetCooldownTimeRemaining() * 0.5)
            end
        end
    else
        local reward = ability_cost * 2
        caster:ModifyGold(reward, false, 0)
        caster:EmitSound("normalwin")
        SendOverheadEventMessage(nil, OVERHEAD_ALERT_GOLD, caster, ability_cost, nil)
    end
end

modifier_mellstroy_casino_sounds = class({})

function modifier_mellstroy_casino_sounds:IsHidden() return true end
function modifier_mellstroy_casino_sounds:IsPurgable() return false end

function modifier_mellstroy_casino_sounds:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then return end
    self:StartIntervalThink(0.5)
    self:OnIntervalThink()
end

function modifier_mellstroy_casino_sounds:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then
        self:StartIntervalThink(-1)
        return
    end
    if not parent:IsAlive() then return end
    local player_id = parent:GetPlayerOwnerID()
    if not player_id or player_id < 0 or not PlayerResource:IsValidPlayerID(player_id) then return end
    local gold = PlayerResource:GetGold(player_id)
    if gold < 50 then
        if not parent:HasModifier("modifier_mellstroy_casino_sounds_cd") then
            parent:EmitSound("mellstroy_nishiy")
            local ability = self:GetAbility()
            parent:AddNewModifier(parent, (ability and not ability:IsNull()) and ability or nil, "modifier_mellstroy_casino_sounds_cd", {duration = 30})
        end
    end
end

function modifier_mellstroy_casino_sounds:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_ATTACK,
        MODIFIER_EVENT_ON_DEATH
    }
end

function modifier_mellstroy_casino_sounds:OnAttack(params)
    if not IsServer() then return end
    if not params or not params.attacker then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then return end
    if params.attacker == parent then
        if RandomInt(1, 100) <= 3 then
            parent:EmitSound("mellstroy_attack")
        end
    end
end

function modifier_mellstroy_casino_sounds:OnDeath(params)
    if not IsServer() then return end
    if not params or not params.unit then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then return end
    if params.unit == parent then
        if RandomInt(1, 2) >= 1 then
            parent:EmitSound("mellstroy_death")
        end
    end
end

modifier_mellstroy_casino_sounds_cd = class({})

function modifier_mellstroy_casino_sounds_cd:IsHidden() return true end
function modifier_mellstroy_casino_sounds_cd:IsPurgable() return false end
