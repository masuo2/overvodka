LinkLuaModifier("modifier_seregga_r_field", "heroes/seregga/seregga_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_seregga_r_debuff", "heroes/seregga/seregga_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_seregga_innate_proc", "heroes/seregga/seregga_innate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_seregga_r_ally_aura", "heroes/seregga/seregga_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_seregga_r_reveal", "heroes/seregga/seregga_r", LUA_MODIFIER_MOTION_NONE)

seregga_r = class({})

function seregga_r:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/heroes/seregga_sounds.vsndevts", ctx)
    PrecacheResource("particle", "particles/heroes/seregga/seregga_r_zone.vpcf", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_brewmaster/brewmaster_cinder_brew_debuff.vpcf", ctx)
end

function seregga_r:GetAOERadius()
    return self:GetSpecialValueFor("radius")
end

function seregga_r:OnSpellStart()
    if not IsServer() then return end
    local caster  = self:GetCaster()
    local point   = self:GetCursorPosition()
    if not caster or caster:IsNull() or not point then return end

    local dur = self:GetSpecialValueFor("duration")
    if dur <= 0 then return end

    CreateModifierThinker(
        caster, self, "modifier_seregga_r_field",
        {duration = dur}, point, caster:GetTeamNumber(), false
    )
end


modifier_seregga_r_field = class({})

function modifier_seregga_r_field:IsHidden() return true end
function modifier_seregga_r_field:IsPurgable() return false end
function modifier_seregga_r_field:IsAura() return true end

function modifier_seregga_r_field:GetAuraRadius()
    if self.radius then return self.radius end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("radius")
    end
    return 0
end

function modifier_seregga_r_field:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_seregga_r_field:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_seregga_r_field:GetAuraSearchFlags()
    return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES
end

function modifier_seregga_r_field:GetModifierAura()
    return "modifier_seregga_r_debuff"
end

function modifier_seregga_r_field:OnCreated()
    self.ability = self:GetAbility()
    self.parent  = self:GetParent()
    self.caster  = self:GetCaster()
    if self.ability and not self.ability:IsNull() then
        self.radius         = self.ability:GetSpecialValueFor("radius")
        self.slow_pct       = self.ability:GetSpecialValueFor("slow_pct")
        self.wall_width     = self.ability:GetSpecialValueFor("wall_width")
        self.min_edge_speed = self.ability:GetSpecialValueFor("min_edge_speed")
        self.max_edge_bonus = self.ability:GetSpecialValueFor("max_edge_bonus")
    else
        self.radius = 0
    end

    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
        self:Destroy()
        return
    end

    self.origin = self.parent:GetAbsOrigin()

    self.pfx = ParticleManager:CreateParticle("particles/heroes/seregga/seregga_r_zone.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(self.pfx, 0, self.origin)
    ParticleManager:SetParticleControl(self.pfx, 1, Vector(self.radius, 0, 0))
    if not global_sounds_muted and self.caster and not self.caster:IsNull() then
        EmitSoundOnLocationWithCaster(self.origin, "seregga_r", self.caster)
    end
    if self.caster and not self.caster:IsNull() and self.caster:HasTalent("special_bonus_unique_seregga_8") then
        self.parent:AddNewModifier(
            self.caster,
            self.ability,
            "modifier_seregga_r_ally_aura",
            { duration = self:GetRemainingTime() }
        )
    end
end

function modifier_seregga_r_field:OnDestroy()
    if not IsServer() then return end
    if self.pfx then
        ParticleManager:DestroyParticle(self.pfx, false)
        ParticleManager:ReleaseParticleIndex(self.pfx)
        self.pfx = nil
    end
    local parent = self.parent
    if parent and not parent:IsNull() then
        parent:AddNoDraw()
        Timers:CreateTimer(FrameTime(), function()
            if parent and not parent:IsNull() then
                UTIL_Remove(parent)
            end
        end)
    end
end

modifier_seregga_r_debuff = class({})

function modifier_seregga_r_debuff:IsHidden() return false end
function modifier_seregga_r_debuff:IsPurgable() return false end
function modifier_seregga_r_debuff:IsDebuff() return true end
function modifier_seregga_r_debuff:GetPriority() return MODIFIER_PRIORITY_HIGH end

function modifier_seregga_r_debuff:_UpdateValues()
    self.parent  = self:GetParent()
    self.caster  = self:GetCaster()
    self.ability = self:GetAbility()

    if self.ability and not self.ability:IsNull() then
        self.slow_pct       = self.ability:GetSpecialValueFor("slow_pct")
        self.radius         = self.ability:GetSpecialValueFor("radius")
        self.wall_width     = self.ability:GetSpecialValueFor("wall_width")
        self.min_speed      = self.ability:GetSpecialValueFor("min_edge_speed")
        self.max_edge_bonus = self.ability:GetSpecialValueFor("max_edge_bonus")
    end

    self.max_min = self.max_edge_bonus or 0
end

function modifier_seregga_r_debuff:OnCreated()
    self:_UpdateValues()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end

    local thinker = self:GetAuraOwner()
    if thinker and not thinker:IsNull() then
        self.aura_origin = thinker:GetAbsOrigin()
    else
        self.aura_origin = self.parent:GetAbsOrigin()
    end

    self.inside = true
    self.last_pos = self.parent:GetAbsOrigin()

    self:StartIntervalThink(0.05)
end

function modifier_seregga_r_debuff:OnRefresh()
    self:_UpdateValues()
end

function modifier_seregga_r_debuff:OnIntervalThink()
    if not IsServer() then return end
    local parent = self.parent
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if not self.aura_origin or not self.radius or self.radius <= 0 then return end

    local pos = parent:GetAbsOrigin()
    local last = self.last_pos or pos
    local moved = (pos - last):Length2D()

    if moved > 1000 then
        self:Destroy()
        return
    end

    if parent:IsDebuffImmune() or parent:IsMagicImmune() or parent:IsInvulnerable() then
        self.last_pos = pos
        return
    end

    local v = pos - self.aura_origin
    v.z = 0
    local dist = v:Length2D()

    if dist > self.radius + 4 then
        local dir = v:Normalized()
        local clamp_radius = math.max(0, self.radius - 4)
        local back_pos = self.aura_origin + dir * clamp_radius
        parent:InterruptMotionControllers(true)
        parent:RemoveModifierByName("modifier_knockback")
        parent:RemoveModifierByName("modifier_generic_knockback_lua")
        FindClearSpaceForUnit(parent, back_pos, true)
    end

    self.last_pos = parent:GetAbsOrigin()
end

function modifier_seregga_r_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_MOVESPEED_LIMIT,
    }
end

function modifier_seregga_r_debuff:GetModifierMoveSpeedBonus_Percentage()
    return -math.abs(self.slow_pct or 0)
end

function modifier_seregga_r_debuff:GetModifierMoveSpeed_Limit(params)
    if not IsServer() then return 0 end

    local parent = self.parent or self:GetParent()
    if not parent or parent:IsNull() then return 0 end
    if not self.aura_origin or not self.radius or not self.wall_width or self.wall_width <= 0 then return 0 end

    local parent_vector  = parent:GetAbsOrigin() - self.aura_origin
    parent_vector.z = 0
    local dist           = parent_vector:Length2D()
    if dist < 0.01 then return 0 end

    local dir_from_center = parent_vector:Normalized()
    local wall_distance   = dist - self.radius
    local over_walls      = false

    if self.inside ~= (wall_distance < 0) then
        if math.abs(wall_distance) > self.wall_width then
            self.inside = not self.inside
        else
            over_walls = true
        end
    end

    local distance_abs = math.abs(wall_distance)

    if distance_abs > self.wall_width then
        return 0
    end

    local parent_angle
    if self.inside then
        parent_angle = VectorToAngles(dir_from_center).y
    else
        parent_angle = VectorToAngles(-dir_from_center).y
    end
    local unit_angle = parent:GetAnglesAsVector().y
    local wall_angle = math.abs( AngleDiff(parent_angle, unit_angle) )

    if wall_angle <= 90 then
        local min_speed = self.min_speed or 0.01
        local limit
        if over_walls then
            limit = min_speed
        else
            local t = distance_abs / self.wall_width
            limit = min_speed + t * (self.max_min or 0)
        end
        return math.max(min_speed, limit)
    end

    return 0
end

function modifier_seregga_r_debuff:CheckState()
    return {
        [MODIFIER_STATE_TETHERED] = true,
        [MODIFIER_STATE_PROVIDES_VISION] = true,
        [MODIFIER_STATE_INVISIBLE] = false,
    }
end

function modifier_seregga_r_debuff:OnDestroy()
    if not IsServer() then return end
end

modifier_seregga_r_ally_aura = class({})

function modifier_seregga_r_ally_aura:IsHidden() return true end
function modifier_seregga_r_ally_aura:IsPurgable() return false end
function modifier_seregga_r_ally_aura:IsAura() return true end

function modifier_seregga_r_ally_aura:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("radius")
    else
        self.radius = 0
    end
end

function modifier_seregga_r_ally_aura:GetAuraRadius()
    if self.radius then return self.radius end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("radius")
    end
    return 0
end

function modifier_seregga_r_ally_aura:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_seregga_r_ally_aura:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_seregga_r_ally_aura:GetAuraSearchFlags()
    return DOTA_UNIT_TARGET_FLAG_NONE
end

function modifier_seregga_r_ally_aura:GetModifierAura()
    return "modifier_seregga_innate_proc"
end

function modifier_seregga_r_ally_aura:GetAuraDuration()
    return 0.3
end

modifier_seregga_r_reveal = class({})

function modifier_seregga_r_reveal:IsHidden() return true end
function modifier_seregga_r_reveal:IsPurgable() return false end
function modifier_seregga_r_reveal:GetPriority() return MODIFIER_PRIORITY_HIGH end

function modifier_seregga_r_reveal:CheckState()
    return {
        [MODIFIER_STATE_INVISIBLE] = false,
    }
end
