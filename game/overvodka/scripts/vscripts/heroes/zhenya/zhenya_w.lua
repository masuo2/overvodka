LinkLuaModifier( "modifier_zhenya_w", "heroes/zhenya/zhenya_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_zhenya_w_buff", "heroes/zhenya/zhenya_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_zhenya_w_enemy_aura", "heroes/zhenya/zhenya_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_zhenya_w_enemy_debuff", "heroes/zhenya/zhenya_w", LUA_MODIFIER_MOTION_NONE )

zhenya_w = class({})

function zhenya_w:Precache(context)
    PrecacheResource("model", "models/burgers/burgers.vmdl", context)
    PrecacheResource("particle", "particles/heroes/zhenya/shared/zhenya_w_buff.vpcf", context)
end

function zhenya_w:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function zhenya_w:UpdateCasterBuff()
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local buff = caster:FindModifierByNameAndCaster("modifier_zhenya_w_buff", caster)
    if not IsValid(buff) and (next(self.mukbang_sources or {}) or next(self.mukbang_debuffs or {})) then
        buff = caster:AddNewModifier(caster, self, "modifier_zhenya_w_buff", {})
    end
    if IsValid(buff) then buff:UpdateStrength() end
end

function zhenya_w:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local duration = self:GetSpecialValueFor("duration")
    local burger = CreateUnitByName("npc_burger", self:GetCursorPosition(), false, caster, caster, caster:GetTeamNumber())
    burger:SetControllableByPlayer(caster:GetPlayerID(), false)
    burger:SetOwner(caster)
    burger:AddNewModifier(caster, self, "modifier_zhenya_w", {})
    burger:AddNewModifier(caster, self, "modifier_kill", {duration = duration})
    if caster:HasTalent("special_bonus_unique_zhenya_7") then
        burger:AddNewModifier(caster, self, "modifier_zhenya_w_enemy_aura", {})
    end
    EmitSoundOnLocationWithCaster(caster:GetAbsOrigin(), "zhenya_w_start", caster)
end

modifier_zhenya_w = class({})

function modifier_zhenya_w:IsHidden() return true end
function modifier_zhenya_w:IsPurgable() return false end

function modifier_zhenya_w:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    self.source = {unit = self:GetParent(), active = true, stacks = 0, expires = 0}
    ability.mukbang_sources = ability.mukbang_sources or {}
    ability.mukbang_sources[self] = self.source
    ability:UpdateCasterBuff()
    self:StartIntervalThink(1)
    EmitSoundOn("zhenya_w_loop", self:GetParent())
    local fx = ParticleManager:CreateParticle("particles/heroes/zhenya/shared/zhenya_w_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
    ParticleManager:SetParticleControl(fx, 1, Vector(self:GetAbility():GetSpecialValueFor("radius"), 0, 0))
    self:AddParticle(fx, false, false, -1, false, false)
end

function modifier_zhenya_w:OnIntervalThink()
    if not IsServer() then return end
    -- Restore the same owner buff after a purge, just as the friendly aura does.
    if IsValid(self:GetAbility()) then self:GetAbility():UpdateCasterBuff() end
end

function modifier_zhenya_w:OnDestroy()
    if not IsServer() then return end
    self.source.active = false
    if IsValid(self:GetAbility()) then self:GetAbility():UpdateCasterBuff() end
    StopSoundOn("zhenya_w_loop", self:GetParent())
    UTIL_Remove(self:GetParent())
end

function modifier_zhenya_w:CheckState()
    return {
        [MODIFIER_STATE_MAGIC_IMMUNE]      = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR]     = true,
        [MODIFIER_STATE_UNSELECTABLE]      = true,
        [MODIFIER_STATE_INVULNERABLE]      = true,
    }
end

function modifier_zhenya_w:IsAura() return true end
function modifier_zhenya_w:GetAuraRadius() return self:GetAbility():GetSpecialValueFor("radius") end
function modifier_zhenya_w:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_FRIENDLY end
function modifier_zhenya_w:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO end
function modifier_zhenya_w:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_NONE end
function modifier_zhenya_w:GetModifierAura() return "modifier_zhenya_w_buff" end
function modifier_zhenya_w:GetAuraDuration() return self:GetAbility():GetSpecialValueFor("aura_duration") end
function modifier_zhenya_w:GetAuraEntityReject(entity) return entity == self:GetCaster() end

modifier_zhenya_w_buff = class({})

function modifier_zhenya_w_buff:IsHidden()
    return self:GetParent() == self:GetCaster() and (self.bonus_strength or 0) == 0
end
function modifier_zhenya_w_buff:IsPurgable() return true end
function modifier_zhenya_w_buff:GetAttributes()
    if self:GetParent() == self:GetCaster() then return 0 end
    return MODIFIER_ATTRIBUTE_MULTIPLE
end
function modifier_zhenya_w_buff:RemoveOnDeath() return self:GetParent() ~= self:GetCaster() end

function modifier_zhenya_w_buff:OnCreated()
    self.bonus_strength = 0
    if not IsServer() then return end
    if self:GetParent() == self:GetCaster() then
        self:SetHasCustomTransmitterData(true)
        self:StartIntervalThink(0.1)
        self:UpdateStrength()
        return
    end
    self:SetStackCount(1)
    self:StartIntervalThink(1)
end

function modifier_zhenya_w_buff:OnIntervalThink()
    if not IsServer() then return end
    if self:GetParent() == self:GetCaster() then
        self:UpdateStrength()
        return
    end
    local parent = self:GetParent()
    local auraCaster = self:GetAuraOwner()
    if not IsValid(auraCaster) then return end
    local ability = self:GetAbility()
    if not IsValid(ability) then self:Destroy() return end
    local radius = ability:GetSpecialValueFor("radius")
    if (parent:GetAbsOrigin() - auraCaster:GetAbsOrigin()):Length2D() <= radius then
        self:IncrementStackCount()
        parent:CalculateStatBonus(true)
    end
end

function modifier_zhenya_w_buff:OnDestroy()
    if not IsServer() or self:GetParent() ~= self:GetCaster() then return end
    local ability = self:GetAbility()
    if not IsValid(ability) then return end
    for _, data in pairs(ability.mukbang_sources or {}) do
        data.stacks = 0
        data.expires = 0
    end
end

function modifier_zhenya_w_buff:UpdateStrength()
    local ability = self:GetAbility()
    if not IsValid(ability) then self:Destroy() return end
    local parent = self:GetParent()
    local now = GameRules:GetGameTime()
    local total = 0
    for source, data in pairs(ability.mukbang_sources or {}) do
        if not IsValid(data.unit) or not data.unit:IsAlive() then data.active = false end
        if data.active and parent:IsAlive() and
            (parent:GetAbsOrigin() - data.unit:GetAbsOrigin()):Length2D() <= ability:GetSpecialValueFor("radius") then
            if data.stacks == 0 then
                data.stacks = 1
                data.next_tick = now + 1
            elseif now >= data.next_tick then
                local ticks = math.floor(now - data.next_tick) + 1
                data.stacks = data.stacks + ticks
                data.next_tick = data.next_tick + ticks
            end
            data.expires = now + ability:GetSpecialValueFor("aura_duration")
        else
            if now >= data.expires or not parent:IsAlive() then
                data.stacks = 0
            elseif data.next_tick and now >= data.next_tick then
                -- Keep the tick phase, but do not award time spent outside the aura.
                data.next_tick = data.next_tick + math.floor(now - data.next_tick) + 1
            end
        end
        total = total + data.stacks * ability:GetSpecialValueFor("strength")
        if not data.active and data.stacks == 0 then ability.mukbang_sources[source] = nil end
    end
    for debuff in pairs(ability.mukbang_debuffs or {}) do
        if IsValid(debuff) then
            total = total + math.max(0, -debuff:GetModifierBonusStats_Strength())
        else
            ability.mukbang_debuffs[debuff] = nil
        end
    end
    if not next(ability.mukbang_sources or {}) and not next(ability.mukbang_debuffs or {}) then
        self:Destroy()
        return
    end
    if self.bonus_strength ~= total then
        self.bonus_strength = total
        self:SetStackCount(math.floor(total))
        self:SendBuffRefreshToClients()
        parent:CalculateStatBonus(true)
    end
end

function modifier_zhenya_w_buff:AddCustomTransmitterData()
    return {bonus_strength = self.bonus_strength or 0}
end

function modifier_zhenya_w_buff:HandleCustomTransmitterData(data)
    self.bonus_strength = data.bonus_strength or 0
end

function modifier_zhenya_w_buff:DeclareFunctions()
    return { MODIFIER_PROPERTY_STATS_STRENGTH_BONUS }
end

function modifier_zhenya_w_buff:GetModifierBonusStats_Strength()
    if self:GetParent() == self:GetCaster() then return self.bonus_strength or 0 end
    local ability = self:GetAbility()
    return IsValid(ability) and ability:GetSpecialValueFor("strength") * self:GetStackCount() or 0
end

modifier_zhenya_w_enemy_aura = class({})

function modifier_zhenya_w_enemy_aura:IsHidden() return true end
function modifier_zhenya_w_enemy_aura:IsPurgable() return false end

function modifier_zhenya_w_enemy_aura:IsAura() return true end
function modifier_zhenya_w_enemy_aura:GetAuraRadius() return self:GetAbility():GetSpecialValueFor("radius") end
function modifier_zhenya_w_enemy_aura:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_zhenya_w_enemy_aura:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO end
function modifier_zhenya_w_enemy_aura:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES end
function modifier_zhenya_w_enemy_aura:GetModifierAura() return "modifier_zhenya_w_enemy_debuff" end
function modifier_zhenya_w_enemy_aura:GetAuraDuration() return self:GetAbility():GetSpecialValueFor("aura_duration") end

modifier_zhenya_w_enemy_debuff = class({})

function modifier_zhenya_w_enemy_debuff:IsHidden() return false end
function modifier_zhenya_w_enemy_debuff:IsDebuff() return true end
function modifier_zhenya_w_enemy_debuff:IsPurgable() return true end
function modifier_zhenya_w_enemy_debuff:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_zhenya_w_enemy_debuff:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    ability.mukbang_debuffs = ability.mukbang_debuffs or {}
    ability.mukbang_debuffs[self] = true
    self:SetStackCount(1)
    self:StartIntervalThink(1)
end

function modifier_zhenya_w_enemy_debuff:OnIntervalThink()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if not IsValid(ability) then self:Destroy() return end
    ability:UpdateCasterBuff()
    local parent = self:GetParent()
    local auraCaster = self:GetAuraOwner()
    if not IsValid(auraCaster) then return end
    local radius = self:GetAbility():GetSpecialValueFor("radius")
    if (parent:GetAbsOrigin() - auraCaster:GetAbsOrigin()):Length2D() <= radius then
        self:IncrementStackCount()
        parent:CalculateStatBonus(true)
    end
end

function modifier_zhenya_w_enemy_debuff:OnStackCountChanged()
    if not IsServer() then return end
    if IsValid(self:GetAbility()) then self:GetAbility():UpdateCasterBuff() end
end

function modifier_zhenya_w_enemy_debuff:OnDestroy()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if not IsValid(ability) then return end
    ability.mukbang_debuffs[self] = nil
    ability:UpdateCasterBuff()
end

function modifier_zhenya_w_enemy_debuff:DeclareFunctions()
    return { MODIFIER_PROPERTY_STATS_STRENGTH_BONUS }
end

function modifier_zhenya_w_enemy_debuff:GetModifierBonusStats_Strength()
    local ability = self:GetAbility()
    return IsValid(ability) and ability:GetSpecialValueFor("strength_loss") * self:GetStackCount() or 0
end
