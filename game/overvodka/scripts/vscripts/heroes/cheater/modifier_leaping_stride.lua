modifier_leaping_stride = class({})

function modifier_leaping_stride:IsHidden() return true end
function modifier_leaping_stride:IsPurgable() return false end
function modifier_leaping_stride:RemoveOnDeath() return false end

function modifier_leaping_stride:OnCreated()
    if not IsServer() then return end
    self.jumping_active = false
    self.jump_sound_index = 0
    self.next_jump_time = 0
end

function modifier_leaping_stride:OnIntervalThink()
    if not IsServer() then return end
    if not self.jumping_active then
        self:StartIntervalThink(-1)
        return
    end

    local parent = self:GetParent()
    if not parent or parent:IsNull() then
        self:StartIntervalThink(-1)
        return
    end
    if not parent:IsAlive() then return end

    local now = GameRules:GetGameTime()
    if now < (self.next_jump_time or 0) then return end

    local playerID = parent:GetPlayerOwnerID()
    if playerID and playerID >= 0 and PlayerResource:IsValidPlayerID(playerID) then
        local connection_state = PlayerResource:GetConnectionState(playerID)
        if connection_state == DOTA_CONNECTION_STATE_DISCONNECTED or connection_state == DOTA_CONNECTION_STATE_ABANDONED then
            self.jumping_active = false
            self:StartIntervalThink(-1)
            return
        end
    end

    if parent:IsStunned() or parent:IsRooted() or parent:IsCommandRestricted() or parent:IsChanneling() or parent:IsOutOfGame() then
        return
    end
    if parent:HasModifier("modifier_custom_critical_strike")
        or parent:HasModifier("modifier_custom_vision_aura_lol")
        or parent:HasModifier("modifier_teleporting")
        or parent:HasModifier("modifier_invincible_r_debuff")
        or parent:HasModifier("modifier_generic_motion")
        or parent:IsCurrentlyHorizontalMotionControlled()
        or parent:IsCurrentlyVerticalMotionControlled() then
        return
    end

    local forward = parent:GetForwardVector()
    local velocity = Vector(forward.x, forward.y, 0)
    if velocity:Length2D() < 0.001 then return end
    velocity = velocity:Normalized()

    local ability = self:GetAbility()
    local jump_interval = 0.65
    if ability and not ability:IsNull() then
        local kv_interval = ability:GetSpecialValueFor("interval")
        if kv_interval and kv_interval > 0 then
            jump_interval = kv_interval
        end
    end

    local move_speed = parent:GetMoveSpeedModifier(parent:GetBaseMoveSpeed(), false)
    self:PerformJump(velocity, move_speed, jump_interval)
    self.next_jump_time = now + jump_interval
end

function modifier_leaping_stride:PerformJump(direction, speed, jump_duration)
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end

    local ability = self:GetAbility()
    local base_dist = 100
    local speed_dist = 40
    if ability and not ability:IsNull() then
        local kv_base = ability:GetSpecialValueFor("base_dist")
        local kv_speed = ability:GetSpecialValueFor("speed_dist")
        if kv_base and kv_base > 0 then base_dist = kv_base end
        if kv_speed and kv_speed > 0 then speed_dist = kv_speed end
    end

    self.jump_sound_index = (self.jump_sound_index or 0) + 1
    local jump_distance = base_dist + speed * (speed_dist * 0.01)
    local jump_height = 150
    jump_duration = jump_duration or 0.65
    local start_pos = parent:GetAbsOrigin()
    local end_pos = start_pos + direction * jump_distance
    if GetWorldMinX and GetWorldMaxX and GetWorldMinY and GetWorldMaxY then
        end_pos.x = math.max(GetWorldMinX() + 64, math.min(GetWorldMaxX() - 64, end_pos.x))
        end_pos.y = math.max(GetWorldMinY() + 64, math.min(GetWorldMaxY() - 64, end_pos.y))
    end
    if not parent:HasModifier("modifier_cheater_rage") then
        parent:StartGesture(ACT_DOTA_CAST_ABILITY_1)
    end
    parent:AddNewModifier(
        parent,
        (ability and not ability:IsNull()) and ability or nil,
        "modifier_generic_motion",
        {
            duration = jump_duration,
            height = jump_height,
            target_position_x = end_pos.x,
            target_position_y = end_pos.y,
            target_position_z = end_pos.z
        }
    )
    local sound_slot = self.jump_sound_index % 3
    if sound_slot == 0 then
        EmitSoundOn("jump", parent)
    elseif sound_slot == 1 then
        EmitSoundOn("jump_2", parent)
    else
        EmitSoundOn("jump_3", parent)
    end
end

function modifier_leaping_stride:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_ORDER,
        MODIFIER_EVENT_ON_ATTACK,
    }
end

function modifier_leaping_stride:CheckState()
    return {
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
    }
end

function modifier_leaping_stride:OnAttack( params )
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or params.attacker ~= parent then return end
    if parent:HasModifier("modifier_cheater_rage") then return end
    if parent:HasModifier("modifier_custom_critical_strike") then return end
    parent:EmitSound("scout")
end

function modifier_leaping_stride:OnOrder(keys)
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    if keys.unit == parent then
        if keys.order_type == DOTA_UNIT_ORDER_STOP or keys.order_type == DOTA_UNIT_ORDER_HOLD_POSITION then
            self.jumping_active = false
            self:StartIntervalThink(-1)
        elseif keys.order_type == DOTA_UNIT_ORDER_MOVE_TO_POSITION or keys.order_type == DOTA_UNIT_ORDER_MOVE_TO_TARGET or keys.order_type == DOTA_UNIT_ORDER_MOVE_TO_DIRECTION or keys.order_type == DOTA_UNIT_ORDER_ATTACK_MOVE or keys.order_type == DOTA_UNIT_ORDER_PICKUP_RUNE or keys.order_type == DOTA_UNIT_ORDER_PICKUP_ITEM or keys.order_type == DOTA_UNIT_ORDER_ATTACK_TARGET then
            if not self.jumping_active then
                self.jumping_active = true
                self:StartIntervalThink(0.05)
            end
        end
    end
end