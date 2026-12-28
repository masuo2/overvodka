local ChargeUpgrades = {}

local function LevelValue(raw, level)
    local values = {}
    for token in tostring(raw or ""):gmatch("%S+") do
        values[#values + 1] = tonumber(token) or 0
    end
    return values[math.min(level, #values)] or 0
end

local function GetBonuses(ability)
    local kv = ability:GetAbilityKeyValues()
    local charges = kv.AbilityValues and kv.AbilityValues.AbilityCharges
    if type(charges) ~= "table" then return {} end

    local caster = ability:GetCaster()
    local level = ability:GetLevel()
    local bonuses = {}
    for source, value in pairs(charges) do
        local active = false
        if source == "special_bonus_scepter" then
            active = caster:HasScepter()
        elseif source == "special_bonus_shard" then
            active = caster:HasShard()
        elseif source:find("special_bonus_unique_", 1, true) == 1 and LevelValue(charges.value, level) > 0 then
            local talent = caster:FindAbilityByName(source)
            active = IsValid(talent) and talent:GetLevel() > 0
        end
        if active then
            bonuses[source] = math.max(0, LevelValue(value, level))
        end
    end
    return bonuses
end

local function Initialize(ability)
    local caster = ability:GetCaster()
    if ability:GetLevel() <= 0 or not IsValid(caster) or caster:IsIllusion() then return end
    caster._abilityChargeUpgradeGrants = caster._abilityChargeUpgradeGrants or {}
    local states = caster._abilityChargeUpgradeGrants
    local name = ability:GetAbilityName()
    if not states[name] then
        states[name] = GetBonuses(ability)
    end
    return states[name]
end

function ChargeUpgrades.Sync(ability)
    if not IsServer() then return end
    local granted = Initialize(ability)
    if not granted then return end

    local added = 0
    for source, bonus in pairs(GetBonuses(ability)) do
        local previous = granted[source] or 0
        added = added + math.max(0, bonus - previous)
        granted[source] = math.max(previous, bonus)
    end
    if added <= 0 then return end

    local current = math.max(0, ability:GetCurrentAbilityCharges())
    local maximum = ability:GetSpecialValueFor("AbilityCharges")
    local desired = math.min(maximum, current + added)
    if desired > current then
        ability:SetCurrentAbilityCharges(desired)
    end
end

local function ScheduleSync(ability)
    if not Initialize(ability) or ability._chargeUpgradeSyncPending then return end
    ability._chargeUpgradeSyncPending = true
    Timers:CreateTimer(FrameTime(), function()
        if not IsValid(ability) then return end
        ability._chargeUpgradeSyncPending = nil
        ChargeUpgrades.Sync(ability)
    end)
end

function ChargeUpgrades.Register(abilityClass)
    if not IsServer() or abilityClass._chargeUpgradesRegistered then return end
    abilityClass._chargeUpgradesRegistered = true
    for _, callback in ipairs({"OnUpgrade", "OnAbilityUpgrade", "OnInventoryContentsChanged", "OnHeroCalculateStatBonus"}) do
        local previous = rawget(abilityClass, callback)
        abilityClass[callback] = function(self, ...)
            local base = self.BaseClass and self.BaseClass[callback]
            local handler = previous or base
            local result
            if handler then result = handler(self, ...) end
            ScheduleSync(self)
            return result
        end
    end
end

return ChargeUpgrades