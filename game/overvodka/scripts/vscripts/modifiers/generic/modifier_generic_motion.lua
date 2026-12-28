modifier_generic_motion = class({})

function modifier_generic_motion:IsHidden() return true end
function modifier_generic_motion:IsPurgable() return false end
function modifier_generic_motion:RemoveOnDeath() return true end
function modifier_generic_motion:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_generic_motion:OnCreated(params)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not params then
        self:Destroy()
        return
    end

    self.start_pos = parent:GetAbsOrigin()
    self.end_pos = Vector(params.target_position_x or self.start_pos.x, params.target_position_y or self.start_pos.y, params.target_position_z or self.start_pos.z)
    self.duration = math.max(FrameTime(), params.duration or 0.5)
    self.height = params.height or 200
    self.elapsed_time = 0
    local delta = self.end_pos - self.start_pos
    delta.z = 0
    self.distance = delta:Length2D()
    self.direction = self.distance > 0.01 and delta:Normalized() or parent:GetForwardVector()
    if not self:ApplyHorizontalMotionController() or not self:ApplyVerticalMotionController() then
        self:Destroy()
    end
end

function modifier_generic_motion:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    parent:RemoveHorizontalMotionController(self)
    parent:RemoveVerticalMotionController(self)
    local pos = parent:GetAbsOrigin()
    pos.z = GetGroundHeight(pos, parent)
    parent:SetAbsOrigin(pos)
end

function modifier_generic_motion:UpdateHorizontalMotion(parent, dt)
    if not IsServer() then return end
    if not parent or parent:IsNull() then return end
    self.elapsed_time = self.elapsed_time + dt
    local progress = math.min(self.elapsed_time / self.duration, 1)
    local current_pos = self.start_pos + self.direction * self.distance * progress
    current_pos.z = parent:GetAbsOrigin().z
    parent:SetAbsOrigin(current_pos)
end

function modifier_generic_motion:UpdateVerticalMotion(parent, dt)
    if not IsServer() then return end
    if not parent or parent:IsNull() then return end
    local progress = math.min(self.elapsed_time / self.duration, 1)
    local height = self.height * 4 * progress * (1 - progress)
    local current_pos = parent:GetAbsOrigin()
    local ground_z = GetGroundHeight(current_pos, parent)
    current_pos.z = math.max(ground_z, self.start_pos.z + height)
    parent:SetAbsOrigin(current_pos)
end

function modifier_generic_motion:OnHorizontalMotionInterrupted()
    if IsServer() then self:Destroy() end
end

function modifier_generic_motion:OnVerticalMotionInterrupted()
    if IsServer() then self:Destroy() end
end