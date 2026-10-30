AbilityGoldCost = AbilityGoldCost or {}

local function HasChanged(previous, current)
    if not previous or previous.unit_name ~= current.unit_name then
        return true
    end
    for index, entry in pairs(current.abilities) do
        local old = previous.abilities[index]
        if not old or old.ability_name ~= entry.ability_name or old.cost ~= entry.cost then
            return true
        end
    end
    for index in pairs(previous.abilities) do
        if not current.abilities[index] then
            return true
        end
    end
    return false
end

function AbilityGoldCost:Init()
    if not IsServer() or self.initialized then return end
    self.initialized = true
    self.published = {}
    self.loggedErrors = {}

    Timers:CreateTimer(function()
        if GameRules:State_Get() >= DOTA_GAMERULES_STATE_POST_GAME then return end
        self:Update()
        return 0.2
    end)
end

function AbilityGoldCost:GetCost(ability)
    local ok, cost = pcall(ability.GetGoldCost, ability, -1)
    if ok and type(cost) == "number" and cost == cost and math.abs(cost) < math.huge then
        return math.max(0, math.floor(cost))
    end

    local name = ability:GetAbilityName()
    if not self.loggedErrors[name] then
        self.loggedErrors[name] = true
        print("[AbilityGoldCost] Cannot read " .. name .. ": " .. tostring(cost))
    end
    return 0
end

function AbilityGoldCost:Update()
    local seen = {}
    for _, hero in pairs(HeroList:GetAllHeroes()) do
        if IsValid(hero) then
            local unitIndex = hero:entindex()
            local payload = { unit_name = hero:GetUnitName(), abilities = {} }
            for slot = 0, hero:GetAbilityCount() - 1 do
                local ability = hero:GetAbilityByIndex(slot)
                if IsValid(ability) and not ability:IsHidden() and not ability:IsItem()
                    and ability:GetAbilityType() ~= ABILITY_TYPE_ATTRIBUTES then
                    local cost = self:GetCost(ability)
                    if cost > 0 then
                        local index = ability:entindex()
                        payload.abilities[tostring(index)] = {
                            ability_entindex = index,
                            ability_name = ability:GetAbilityName(),
                            cost = cost,
                        }
                    end
                end
            end

            if next(payload.abilities) then
                seen[unitIndex] = true
                if HasChanged(self.published[unitIndex], payload) then
                    CustomNetTables:SetTableValue("ability_gold_costs", tostring(unitIndex), payload)
                    self.published[unitIndex] = payload
                end
            end
        end
    end

    for unitIndex in pairs(self.published) do
        if not seen[unitIndex] then
            CustomNetTables:SetTableValue("ability_gold_costs", tostring(unitIndex), {})
            self.published[unitIndex] = nil
        end
    end
end

return AbilityGoldCost
