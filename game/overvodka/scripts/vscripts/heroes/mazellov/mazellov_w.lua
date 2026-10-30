local Path = require("heroes/mazellov/orb_path")

LinkLuaModifier("modifier_mazellov_w_thinker", "heroes/mazellov/mazellov_w", LUA_MODIFIER_MOTION_NONE)

local function UpdatePathIndicator(particle, path, radius)
    local points, sections, directions = Path.Preview(path)
    local left, right = Path.Edges(points, sections, radius * 0.875, directions)
    local widths = {}
    for i = 0, Path.PREVIEW_POINTS - 1 do
        local center = (left[i + 1] + right[i + 1]) * 0.5
        widths[i + 1] = (left[i + 1] - right[i + 1]):Length2D() / (2 * 0.875)
        ParticleManager:SetParticleControl(particle, 10 + i, center + Vector(0, 0, 128))
        ParticleManager:SetParticleControl(particle, 10 + Path.PREVIEW_POINTS + i, left[i + 1] + Vector(0, 0, 128))
        ParticleManager:SetParticleControl(particle, 10 + Path.PREVIEW_POINTS * 2 + i, right[i + 1] + Vector(0, 0, 128))
    end
    for i = 0, math.ceil(Path.PREVIEW_POINTS / 3) - 1 do
        ParticleManager:SetParticleControl(particle, i, Vector(widths[i * 3 + 1], widths[i * 3 + 2] or 0, widths[i * 3 + 3] or 0))
        local section = Vector(sections[i * 3 + 1], sections[i * 3 + 2] or 0, sections[i * 3 + 3] or 0)
        ParticleManager:SetParticleControl(particle, 10 + Path.PREVIEW_POINTS * 3 + i, section)
    end
end

mazellov_w = class({})

function mazellov_w:Spawn()
    if not IsServer() then CustomIndicator:RegisterAbility(self) end
end

function mazellov_w:Precache(context)
    PrecacheUnitByNameSync("npc_dummy_unit", context)
    PrecacheResource("particle", "particles/mazellov_w_carrier.vpcf", context)
    PrecacheResource("particle", "particles/mazellov_w_path.vpcf", context)
    PrecacheResource("particle", "particles/ui_mouseactions/range_finder_linear.vpcf", context)
    PrecacheResource("particle", "particles/heroes/mazellov/mazellov_w_teleport.vpcf", context)
end

function mazellov_w:GetBehavior()
    local behavior = tonumber(tostring(self.BaseClass.GetBehavior(self))) + 1099511627776
    local straight
    if IsServer() then
        straight = self:GetAltCastState()
    else
        local data = CustomNetTables:GetTableValue("vector_targeting", tostring(self:entindex()))
        straight = data and data.altCast == 1
    end
    if straight then
        behavior = behavior - DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING
    end
    return behavior
end

function mazellov_w:GetCastRange()
    return self:GetSpecialValueFor("max_distance")
end

function mazellov_w:GetOrbRange()
    return self:GetSpecialValueFor("max_distance") + self:GetCaster():GetCastRangeBonus()
end

function mazellov_w:GetVectorTargetRange() return 75 end
function mazellov_w:GetVectorTargetStartRadius() return 75 end
function mazellov_w:GetVectorTargetEndRadius() return 75 end

function mazellov_w:CreateCustomIndicator(position, unit, behavior)
    self.client_point = behavior == DOTA_CLICK_BEHAVIOR_VECTOR_CAST and position or nil
    self:UpdateCustomIndicator(position, unit, behavior)
end

function mazellov_w:UpdateCustomIndicator(position, unit, behavior)
    local data = CustomNetTables:GetTableValue("vector_targeting", tostring(self:entindex()))
    local straight = data and data.altCast == 1 or false
    if self.client_indicator and self.client_straight ~= straight then
        self:DestroyCustomIndicator()
    end
    local caster = self:GetCaster()
    local origin = caster:GetAbsOrigin()
    local point = not straight and self.client_point or position
    local delta = point - origin
    delta.z = 0
    local distance = delta:Length2D()
    local direction = distance > 0.001 and delta:Normalized() or caster:GetForwardVector()
    local range = self:GetOrbRange()
    point = origin + direction * math.min(distance, range)
    if not straight and self.client_point then
        local vector = position - self.client_point
        vector.z = 0
        if vector:Length2D() > 0.001 then direction = vector:Normalized() end
    end
    if not self.client_indicator then
        local name = straight and "particles/ui_mouseactions/range_finder_linear.vpcf" or "particles/mazellov_w_path.vpcf"
        self.client_indicator = ParticleManager:CreateParticle(name, PATTACH_WORLDORIGIN, caster)
        self.client_straight = straight
        ParticleManager:SetParticleControl(self.client_indicator, 3, Vector(1, 0, 0))
        ParticleManager:SetParticleControl(self.client_indicator, 15, Vector(0, 1, 0))
    end
    local particle = self.client_indicator
    local radius = self:GetSpecialValueFor("projectile_width")
    if straight then
        ParticleManager:SetParticleControl(particle, 0, origin)
        ParticleManager:SetParticleControl(particle, 1, origin + direction * range)
        ParticleManager:SetParticleControl(particle, 2, Vector(0, radius, radius))
    else
        local speed = self:GetSpecialValueFor("projectile_speed")
        local preview = self.client_preview
        -- Mouse events keep arriving while stationary. Retain only the last geometry inputs.
        if preview and preview.origin.x == origin.x and preview.origin.y == origin.y and preview.origin.z == origin.z
            and preview.point.x == point.x and preview.point.y == point.y and preview.point.z == point.z
            and preview.direction.x == direction.x and preview.direction.y == direction.y and preview.direction.z == direction.z
            and preview.range == range and preview.radius == radius and preview.speed == speed then
            return
        end
        self.client_preview = {origin = origin, point = point, direction = direction, range = range, radius = radius, speed = speed}
        local path = Path.Build(origin, point, direction, false, range, speed)
        ParticleManager:SetParticleControl(particle, 0, origin)
        UpdatePathIndicator(particle, path, radius)
    end
end

function mazellov_w:DestroyCustomIndicator()
    if self.client_indicator then
        ParticleManager:DestroyParticle(self.client_indicator, true)
        ParticleManager:ReleaseParticleIndex(self.client_indicator)
    end
    self.client_indicator = nil
    self.client_point = nil
    self.client_preview = nil
end

function Mazellov_GetActiveOrb(caster)
    local orbs = caster.mazellov_orbs or {}
    for i = #orbs, 1, -1 do
        if IsValid(orbs[i]) and not orbs[i].finished then return orbs[i] end
        table.remove(orbs, i)
    end
end

function Mazellov_DisableReturnAbility(caster)
    if not IsValid(caster) then return end
    local active = Mazellov_GetActiveOrb(caster) ~= nil
    local return_ability = caster:FindAbilityByName("mazellov_d")
    if IsValid(return_ability) then return_ability:SetActivated(active) end
    local base = caster.mazellov_orb_stolen_base
    if not active and IsValid(base, return_ability) then
        caster:SwapAbilities(base:GetAbilityName(), return_ability:GetAbilityName(), true, false)
        caster.mazellov_orb_stolen_base = nil
    end
end

function mazellov_w:OnSpellStart()
    if not IsServer() then return end
    local point = (not self:GetAltCastState() and self.vectorTargetPosition) or self:GetCursorPosition()
    local direction = self.vectorTargetDirection
    if self.vectorTargetPosition2 then
        direction = self.vectorTargetPosition2 - point
        direction.z = 0
        direction = direction:Normalized()
    end
    if self:GetAltCastState() then direction = nil end
    self:Launch(point, direction)
    self.vectorTargetDirection = nil
    self.vectorTargetPosition2 = nil
    self.vectorTargetPosition = nil
end

function mazellov_w:OnVectorCastStart(point, direction)
    self:Launch(point, direction)
end

function mazellov_w:OnAbilityPhaseInterrupted()
    self.vectorTargetPosition = nil
    self.vectorTargetPosition2 = nil
    self.vectorTargetDirection = nil
end

function mazellov_w:Launch(point, direction)
    if not IsServer() then return end
    local caster = self:GetCaster()
    local origin = caster:GetAbsOrigin()
    local delta = point - origin
    delta.z = 0
    local distance = delta:Length2D()
    local straight = self:GetAltCastState() or distance < 1
    if not direction or direction:Length2D() < 0.001 or straight then
        direction = distance > 0.001 and delta:Normalized() or caster:GetForwardVector()
    end
    local range = self:GetOrbRange()
    point = origin + delta:Normalized() * math.min(distance, range)
    local unit = CreateUnitByName("npc_dummy_unit", origin, false, caster, caster:GetOwner(), caster:GetTeamNumber())
    if not IsValid(unit) then return end
    unit:SetMoveCapability(DOTA_UNIT_CAP_MOVE_NONE)
    local modifier = unit:AddNewModifier(caster, self, "modifier_mazellov_w_thinker", {})
    if not IsValid(modifier) then
        unit:AddNoDraw()
        unit:ForceKill(false)
        return
    end
    modifier:Initialize(Path.Build(origin, point, direction, straight, range, self:GetSpecialValueFor("projectile_speed")))
    caster.mazellov_orbs = caster.mazellov_orbs or {}
    table.insert(caster.mazellov_orbs, modifier)
    local return_ability = caster:FindAbilityByName("mazellov_d")
    if self:IsStolen() then
        if not IsValid(return_ability) then return_ability = caster:AddAbility("mazellov_d") end
        if IsValid(return_ability) then
            return_ability:SetLevel(1)
            return_ability:SetStolen(true)
            caster.mazellov_orb_stolen_base = self
            caster:SwapAbilities(self:GetAbilityName(), return_ability:GetAbilityName(), false, true)
        end
    end
    if IsValid(return_ability) then return_ability:SetActivated(true) end
    caster:EmitSound("mazellov_w_start")
end

modifier_mazellov_w_thinker = class({})

function modifier_mazellov_w_thinker:IsHidden() return true end
function modifier_mazellov_w_thinker:IsPurgable() return false end

function modifier_mazellov_w_thinker:CheckState()
    return {
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_UNTARGETABLE] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_OUT_OF_GAME] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
    }
end

function modifier_mazellov_w_thinker:Initialize(path)
    local ability = self:GetAbility()
    local parent = self:GetParent()
    self.path = path
    self.radius = ability:GetSpecialValueFor("projectile_width")
    self.damage = ability:GetSpecialValueFor("damage")
    self.dot_interval = ability:GetSpecialValueFor("dot_interval")
    self.dot_damage = self.damage * ability:GetSpecialValueFor("dot_pct") / 100
    self.start = GameRules:GetGameTime()
    self.distance = 0
    self.next_dot = self.dot_interval
    self.hit = {}
    self.bank = 0
    self.visual_time = 0
    self.particle = ParticleManager:CreateParticle("particles/mazellov_w_carrier.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControlEnt(self.particle, 3, parent, PATTACH_ABSORIGIN_FOLLOW, nil, parent:GetAbsOrigin(), false)
    local player = self:GetCaster():GetPlayerOwner()
    if player then
        self.indicator = ParticleManager:CreateParticleForPlayer("particles/mazellov_w_path.vpcf", PATTACH_CUSTOMORIGIN, parent, player)
        ParticleManager:SetParticleControl(self.indicator, 1, Vector(Path.PREVIEW_POINTS, 0, 0))
        UpdatePathIndicator(self.indicator, path, self.radius)
    end
    self:Update(0)
    -- Run every simulation tick; a positive interval can skip a tick through rounding.
    self:StartIntervalThink(0)
end

function modifier_mazellov_w_thinker:Damage(target, amount)
    ApplyDamage({
        victim = target,
        attacker = self:GetCaster(),
        ability = self:GetAbility(),
        damage = amount,
        damage_type = DAMAGE_TYPE_MAGICAL,
    })
end

function modifier_mazellov_w_thinker:Update(elapsed)
    local caster = self:GetCaster()
    local parent = self:GetParent()
    local team = caster:GetTeamNumber()
    local distance = Path.DistanceAtTime(self.path, elapsed)
    local traveled = distance - self.distance
    local previous = Path.At(self.path, self.distance)
    -- A straight path needs one swept query; curves retain short segments through turns.
    local steps = #self.path == 2 and 1 or math.max(1, math.ceil(traveled / 20))
    for i = 1, steps do
        local position = Path.At(self.path, self.distance + traveled * i / steps)
        local enemies = FindUnitsInLine(
            team, previous, position, nil, self.radius,
            DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE
        )
        for _, enemy in ipairs(enemies) do
            if not self.hit[enemy] then
                self.hit[enemy] = true
                self:Damage(enemy, self.damage)
            end
        end
        previous = position
    end
    self.distance = distance
    local position, direction = Path.At(self.path, distance)
    local dt = math.max(0, elapsed - self.visual_time)
    local yaw = Path.Heading(self.visual_yaw, direction, dt)
    local turn_rate = dt > 0 and self.visual_yaw and (yaw - self.visual_yaw) / dt or 0
    self.bank = Path.Bank(self.bank, turn_rate, dt)
    self.visual_yaw = yaw
    self.visual_time = elapsed
    position = GetGroundPosition(position, parent)
    parent:SetAbsOrigin(position)
    ParticleManager:SetParticleControlForward(self.particle, 3, Vector(math.cos(yaw), math.sin(yaw), 0))
    local speed = dt > 0 and traveled / dt or self.spin_speed or self.path[2].length / self.path[2].time
    self.spin_speed = speed
    ParticleManager:SetParticleControl(self.particle, 6, Vector(math.deg(self.bank), math.deg(yaw) + 90, speed / 200))
    while self.next_dot <= math.min(elapsed, self.path[#self.path].time) + 0.00001 do
        local tick_position = Path.At(self.path, Path.DistanceAtTime(self.path, self.next_dot))
        local enemies = FindUnitsInRadius(
            team, tick_position, nil, self.radius,
            DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
            DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false
        )
        for _, enemy in ipairs(enemies) do
            self:Damage(enemy, self.dot_damage)
        end
        self.next_dot = self.next_dot + self.dot_interval
    end
    AddFOWViewer(team, position, 300, 0.1, false)
end

function modifier_mazellov_w_thinker:OnIntervalThink()
    if not IsValid(self:GetCaster(), self:GetAbility()) then
        self:Destroy()
        return
    end
    local elapsed = GameRules:GetGameTime() - self.start
    self:Update(elapsed)
    if elapsed >= self.path[#self.path].time then self:Destroy() end
end

function modifier_mazellov_w_thinker:OnDestroy()
    if not IsServer() or self.finished then return end
    self.finished = true
    for _, particle in pairs({self.particle, self.indicator}) do
        ParticleManager:DestroyParticle(particle, particle == self.indicator)
        ParticleManager:ReleaseParticleIndex(particle)
    end
    local caster = self:GetCaster()
    if IsValid(caster) then
        local orbs = caster.mazellov_orbs or {}
        for i = #orbs, 1, -1 do
            if orbs[i] == self then table.remove(orbs, i) end
        end
        Mazellov_DisableReturnAbility(caster)
    end
    self:GetParent():AddNoDraw()
    self:GetParent():ForceKill(false)
end
