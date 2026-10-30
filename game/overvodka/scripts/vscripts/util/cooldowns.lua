-- Keep the original cooldown cycle for HUD progress; never replace engine methods.
Cooldowns = Cooldowns or {}

local function IsFinite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function Cooldowns:Init()
    if not IsServer() or self.initialized then return end
    self.initialized = true
    self.states = {}
    self.revision = 0
    self.lastSync = {}
    CustomGameEventManager:RegisterListener("overvodka_cooldown_sync", function(_, event)
        self:OnSync(event)
    end)
    local function OnUsed(event) self:OnAbilityUsed(event) end
    ListenToGameEvent("dota_player_used_ability", OnUsed, nil)
    ListenToGameEvent("dota_non_player_used_ability", OnUsed, nil)
end

function Cooldowns:NewState(ability, length, startedAt)
    local unit = ability:GetCaster()
    self.revision = self.revision + 1
    local state = { index = ability:entindex(), unit = unit, unitIndex = unit:entindex(),
        owner = unit:GetPlayerOwnerID(), name = ability:GetAbilityName(), length = length,
        generation = self.revision, revision = self.revision, startedAt = startedAt,
        lastRemaining = ability:GetCooldownTimeRemaining(), published = false }
    self.states[ability] = state
    self:EnsureCleanup()
    return state
end

function Cooldowns:OnAbilityUsed(event)
    local index = tonumber(event.caster_entindex)
    if not index or not event.abilityname then return end
    local ok, unit = pcall(EntIndexToHScript, index)
    if not ok or not IsValid(unit) or not unit.GetAbilityCount or unit:GetPlayerOwnerID() < 0 then return end
    local ability = unit:FindAbilityByName(event.abilityname)
    if not IsValid(ability) and unit.GetItemInSlot then
        for slot = 0, 16 do
            local item = unit:GetItemInSlot(slot)
            if IsValid(item) and item:GetAbilityName() == event.abilityname then
                -- Duplicate items cannot be disambiguated by this game event; use the safe fallback.
                if IsValid(ability) then ability = nil; break end
                ability = item
            end
        end
    end
    if not IsValid(ability) then return end
    self:Clear(ability)
    local startedAt = GameRules:GetGameTime()
    local remaining = ability:GetCooldownTimeRemaining()
    local state = remaining > 0 and self:NewState(ability, remaining, startedAt) or nil
    -- OnSpellStart may choose a different initial duration after the cast event.
    Timers:CreateTimer(function()
        if not IsValid(ability, unit) or self.states[ability] ~= state or (state and state.published) then return end
        local value = ability:GetCooldownTimeRemaining()
        if value > 0 then
            local length = value + math.max(0, GameRules:GetGameTime() - startedAt)
            if state then state.length = length else self:NewState(ability, length, startedAt) end
        end
    end)
end

function Cooldowns:Payload(state, length)
    return {
        ability_entindex = state.index, unit_entindex = state.unitIndex,
        ability_name = state.name, length = length or state.length,
        revision = state.revision, generation = state.generation,
    }
end

function Cooldowns:Send(state, length)
    if state.owner < 0 then return end
    local player = PlayerResource:GetPlayer(state.owner)
    if IsValid(player) then
        CustomGameEventManager:Send_ServerToPlayer(player, "overvodka_cooldown_state", self:Payload(state, length))
    end
end

function Cooldowns:Clear(ability)
    local state = self.states[ability]
    if not state then return end
    self.states[ability] = nil
    self.revision = self.revision + 1
    state.revision = self.revision
    if state.published then self:Send(state, 0) end
end

function Cooldowns:GetState(ability)
    local state = self.states[ability]
    if state and (not IsValid(ability, state.unit) or ability:GetCaster() ~= state.unit
        or state.unit:GetPlayerOwnerID() ~= state.owner or ability:GetAbilityName() ~= state.name
        or ability:GetCooldownTimeRemaining() <= 0
        or (state.lastRemaining and ability:GetCooldownTimeRemaining() > state.lastRemaining + 0.001)) then
        self:Clear(ability)
        return nil
    end
    if state then state.lastRemaining = ability:GetCooldownTimeRemaining() end
    return state
end

function Cooldowns:GetCycleLength(ability, state)
    -- GetCooldownTime() is an alias for the REMAINING time in the actual engine.
    -- Prefer the duration captured at cast time (before subsequent CDR/stack changes).
    if state then return state.length end
    return math.max(ability:GetCooldownTimeRemaining(), ability:GetEffectiveCooldown(math.max(0, ability:GetLevel() - 1)))
end

function Cooldowns:EnsureCleanup()
    if self.cleaning then return end
    self.cleaning = true
    Timers:CreateTimer(0.2, function()
        local finished = GameRules:State_Get() >= DOTA_GAMERULES_STATE_POST_GAME
        for ability in pairs(self.states) do
            if finished then self:Clear(ability) else self:GetState(ability) end
        end
        if not finished and next(self.states) then return 0.2 end
        self.cleaning = false
    end)
end

function Cooldowns:SetRemaining(ability, seconds, fullLength)
    if not IsServer() or not IsValid(ability) or not IsFinite(seconds) then return false end
    self:Init()
    local unit = ability:GetCaster()
    if not IsValid(unit) then return false end
    local remaining = math.max(0, ability:GetCooldownTimeRemaining())
    local state = self:GetState(ability)
    seconds = math.max(0, seconds)
    if seconds == 0 then
        if remaining > 0 then ability:EndCooldown() end
        self:Clear(ability)
        return true
    end

    local length = fullLength
    if not IsFinite(length) or length <= 0 then
        length = remaining > 0 and self:GetCycleLength(ability, state) or seconds
        if remaining > 0 and seconds > remaining then length = length + seconds - remaining end
    end
    length = math.max(length, seconds)
    local update = math.abs(remaining - seconds) > (fullLength and 0.001 or 0)
    if not update and not fullLength then return false end
    if update then
        ability:EndCooldown()
        ability:StartCooldown(seconds)
    end

    local changed = not state or not state.published or state.length ~= length
    if not state then
        state = self:NewState(ability, length)
    end
    state.length = length
    state.lastRemaining = ability:GetCooldownTimeRemaining()
    if changed then
        self.revision = self.revision + 1
        state.revision = self.revision
        state.published = true
        self:Send(state)
    end
    self:EnsureCleanup()
    return true
end

function Cooldowns:ReduceRemaining(ability, seconds)
    if not IsServer() or not IsValid(ability) or not IsFinite(seconds) or seconds <= 0 then return false end
    return self:SetRemaining(ability, math.max(0, ability:GetCooldownTimeRemaining() - seconds))
end

function Cooldowns:Copy(source, target)
    if not IsServer() or not IsValid(source, target) or source == target then return false end
    self:Init()
    local remaining = math.max(0, source:GetCooldownTimeRemaining())
    local state = self:GetState(source)
    local length = self:GetCycleLength(source, state)
    return self:SetRemaining(target, remaining, length)
end

function Cooldowns:OnSync(event)
    local playerID = tonumber(event and event.PlayerID)
    local index = tonumber(event and event.unit_entindex)
    if not playerID or not PlayerResource:IsValidPlayerID(playerID)
        or not IsFinite(index) or index < 0 or index ~= math.floor(index) then return end
    local now = GameRules:GetGameTime()
    if self.lastSync[playerID] and now - self.lastSync[playerID] < 0.2 then return end
    self.lastSync[playerID] = now
    local ok, unit = pcall(EntIndexToHScript, index)
    local player = PlayerResource:GetPlayer(playerID)
    if not ok or not IsValid(unit, player) or not unit.GetAbilityCount or unit:GetPlayerOwnerID() ~= playerID then return end
    local entries = {}
    for ability, state in pairs(self.states) do
        if state.unit == unit and state.published and self:GetState(ability) then entries[tostring(state.index)] = self:Payload(state) end
    end
    CustomGameEventManager:Send_ServerToPlayer(player, "overvodka_cooldown_state", {
        snapshot = 1, unit_entindex = index, revision = self.revision, entries = entries,
    })
end

return Cooldowns
