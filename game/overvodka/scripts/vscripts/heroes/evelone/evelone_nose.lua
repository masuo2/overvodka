LinkLuaModifier("modifier_evelone_nose", "heroes/evelone/evelone_nose", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_evelone_nose_vision", "heroes/evelone/evelone_nose", LUA_MODIFIER_MOTION_NONE)

local function RotateVector(v, degrees)
    local radians = math.rad(degrees)
    local cos = math.cos(radians)
    local sin = math.sin(radians)
    local rot = Vector(
        v.x * cos - v.y * sin,
        v.x * sin + v.y * cos,
        v.z
    )
    if rot:Length2D() > 0.001 then
        return rot:Normalized()
    end
    return Vector(1, 0, 0)
end

evelone_nose = class({})

function evelone_nose:GetIntrinsicModifierName()
    return "modifier_evelone_nose"
end

function evelone_nose:Precache(context)
    PrecacheResource("particle", "particles/heroes/evelone/evelone_nose_indicator.vpcf", context)
    PrecacheResource("particle", "particles/heroes/evelone/evelone_nose_indicator_ultimate.vpcf", context)
end

modifier_evelone_nose = class({})

function modifier_evelone_nose:IsHidden() return true end
function modifier_evelone_nose:IsPurgable() return false end

function modifier_evelone_nose:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:IsIllusion() then
        self:Destroy()
        return
    end
    self.vision_radius = 100
    self.vision_tick_interval = 0.15
    self.next_vision_time = 0
    self.effect_cast = nil
    self.effect_is_ult = nil
    self.last_origin = nil
    self.last_forward = nil
    self:StartIntervalThink(FrameTime())
end

function modifier_evelone_nose:DestroyIndicator()
    if self.effect_cast then
        ParticleManager:DestroyParticle(self.effect_cast, true)
        ParticleManager:ReleaseParticleIndex(self.effect_cast)
        self.effect_cast = nil
    end
    self.effect_is_ult = nil
    self.last_origin = nil
    self.last_forward = nil
end

function modifier_evelone_nose:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then
        self:DestroyIndicator()
        return
    end
    if not parent:IsAlive() then
        self:DestroyIndicator()
        return
    end

    local now = GameRules:GetGameTime()
    if now >= (self.next_vision_time or 0) then
        self.next_vision_time = now + self.vision_tick_interval
        self:UpdateVisionCone(parent, ability)
        self:ProcessEnemies(parent, ability)
    end

    local is_ult = parent:HasModifier("modifier_evelone_r")
    if not self.effect_cast or self.effect_is_ult ~= is_ult then
        self:DestroyIndicator()
        local particle_cast = is_ult
            and "particles/heroes/evelone/evelone_nose_indicator_ultimate.vpcf"
            or "particles/heroes/evelone/evelone_nose_indicator.vpcf"
        self.effect_cast = ParticleManager:CreateParticleForTeam(
            particle_cast,
            PATTACH_POINT_FOLLOW,
            parent,
            parent:GetTeamNumber()
        )
        self.effect_is_ult = is_ult
    end

    local origin = parent:GetAbsOrigin()
    local parent_forward = parent:GetForwardVector()
    if not self.last_origin or (origin - self.last_origin):Length() > 1 or not self.last_forward or (parent_forward - self.last_forward):Length() > 0.01 then
        ParticleManager:SetParticleControl(self.effect_cast, 0, origin + parent_forward * 450)
        ParticleManager:SetParticleControl(self.effect_cast, 2, origin + parent_forward * 1000)
        self.last_origin = origin
        self.last_forward = parent_forward
    end
end

function modifier_evelone_nose:UpdateVisionCone(parent, ability)
    local radius = ability:GetSpecialValueFor("cone_radius")
    local cone_angle = ability:GetSpecialValueFor("cone_angle")
    if not radius or radius <= 0 or not cone_angle or cone_angle <= 0 then return end

    local origin = parent:GetAbsOrigin()
    local forward = parent:GetForwardVector()
    local team = parent:GetTeamNumber()
    local angle = math.rad(cone_angle * 0.5)
    local steps = 12
    local distance_step = radius / 4
    local angle_step = math.pi * 2 / steps
    for distance = distance_step, radius, distance_step do
        for i = -steps / 2, steps / 2 do
            local current_angle = angle_step * i
            if math.abs(current_angle) <= angle then
                local dir = RotateVector(forward, math.deg(current_angle))
                local pos = origin + dir * distance
                AddFOWViewer(team, pos, self.vision_radius, 0.25, false)
            end
        end
    end
end

function modifier_evelone_nose:ProcessEnemies(parent, ability)
    local radius = ability:GetSpecialValueFor("cone_radius")
    local cone_angle = ability:GetSpecialValueFor("cone_angle")
    if not radius or radius <= 0 or not cone_angle or cone_angle <= 0 then return end

    local angle = cone_angle * 0.5
    local origin = parent:GetAbsOrigin()
    local forward = parent:GetForwardVector()
    forward.z = 0
    if forward:Length2D() > 0.001 then
        forward = forward:Normalized()
    else
        forward = Vector(1, 0, 0)
    end

    local enemies = FindUnitsInRadius(
        parent:GetTeamNumber(),
        origin,
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )

    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            local diff = enemy:GetAbsOrigin() - origin
            diff.z = 0
            local angle_to_target = 0
            if diff:Length2D() > 1 then
                local to_target = diff:Normalized()
                local dot = forward:Dot(to_target)
                if dot > 1 then dot = 1 elseif dot < -1 then dot = -1 end
                angle_to_target = math.deg(math.acos(dot))
            end

            if angle_to_target <= angle then
                enemy:AddNewModifier(parent, ability, "modifier_evelone_nose_vision", {duration = 0.5})
            elseif enemy:HasModifier("modifier_evelone_nose_vision") then
                enemy:RemoveModifierByNameAndCaster("modifier_evelone_nose_vision", parent)
            end
        end
    end
end

function modifier_evelone_nose:OnDestroy()
    if IsServer() then
        self:DestroyIndicator()
    end
end

modifier_evelone_nose_vision = class({})

function modifier_evelone_nose_vision:IsHidden() return true end
function modifier_evelone_nose_vision:IsPurgable() return false end

function modifier_evelone_nose_vision:CheckState()
    return {
        [MODIFIER_STATE_INVISIBLE] = false,
        [MODIFIER_STATE_TRUESIGHT_IMMUNE] = false
    }
end

function modifier_evelone_nose_vision:GetPriority()
    return MODIFIER_PRIORITY_SUPER_ULTRA
end