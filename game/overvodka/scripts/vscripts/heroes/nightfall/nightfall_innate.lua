LinkLuaModifier("modifier_nightfall_innate_teleport", "heroes/nightfall/nightfall_innate", LUA_MODIFIER_MOTION_NONE)

local function CleanupTeleportCenter(center)
    if not center or center:IsNull() or center._nightfall_cleanup_scheduled then return end
    center._nightfall_cleanup_scheduled = true
    center:StopSound("Portal.Loop_Appear")
    center:AddNoDraw()
    Timers:CreateTimer(FrameTime(), function()
        if center and not center:IsNull() then
            UTIL_Remove(center)
        end
    end)
end

nightfall_innate = class({})

function nightfall_innate:Precache(context)
    PrecacheResource("particle", "particles/items_fx/black_king_bar_avatar.vpcf", context)
    PrecacheResource("particle", "particles/econ/events/spring_2021/teleport_start_spring_2021_lvl2.vpcf", context)
    PrecacheResource("particle", "particles/econ/events/spring_2021/teleport_end_spring_2021_lvl2.vpcf", context)
end

function nightfall_innate:GetChannelTime()
    return self:GetSpecialValueFor("channel_duration")
end

function nightfall_innate:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not caster:IsAlive() then return end

    self:CleanupTeleport(caster)

    local spawn_entity = FindSpawnEntityForTeam(caster:GetTeamNumber())
    if not spawn_entity or spawn_entity:IsNull() then
        caster:Interrupt()
        return
    end

    local channel_time = self:GetChannelTime()
    if not channel_time or channel_time <= 0 then
        channel_time = 3.0
    end

    self.point_start = caster:GetAbsOrigin()
    self.point = GetGroundPosition(spawn_entity:GetAbsOrigin(), nil)
    self.teleport_center = CreateUnitByName("npc_dota_companion", self.point, false, nil, nil, caster:GetTeamNumber())
    if self.teleport_center and not self.teleport_center:IsNull() then
        self.teleport_center:AddNewModifier(self.teleport_center, nil, "modifier_phased", {})
        self.teleport_center:AddNewModifier(self.teleport_center, nil, "modifier_invulnerable", {})
        self.teleport_center:AddNewModifier(self.teleport_center, nil, "modifier_kill", { duration = channel_time + 1.0 })
        self.teleport_center:SetAbsOrigin(self.point)
    end

    caster:StartGesture(ACT_DOTA_TELEPORT)
    AddFOWViewer(caster:GetTeamNumber(), self.point, 400, channel_time + 0.5, false)

    local modifier = caster:AddNewModifier(caster, self, "modifier_nightfall_innate_teleport", {
        duration = channel_time,
        center = (self.teleport_center and not self.teleport_center:IsNull()) and self.teleport_center:entindex() or nil,
    })

    if not modifier or modifier:IsNull() then
        self:CleanupTeleport(caster)
        caster:Interrupt()
        return
    end

    local particle_start = ParticleManager:CreateParticle("particles/econ/events/spring_2021/teleport_start_spring_2021_lvl2.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle_start, 0, caster:GetAbsOrigin())
    ParticleManager:SetParticleControl(particle_start, 2, Vector(255, 255, 255))
    modifier:AddParticle(particle_start, false, false, -1, false, false)

    if self.teleport_center and not self.teleport_center:IsNull() then
        local center_origin = self.teleport_center:GetAbsOrigin()
        local particle_end = ParticleManager:CreateParticle("particles/econ/events/spring_2021/teleport_end_spring_2021_lvl2.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.teleport_center)
        ParticleManager:SetParticleControlEnt(particle_end, 1, self.teleport_center, PATTACH_ABSORIGIN_FOLLOW, nil, center_origin, true)
        ParticleManager:SetParticleControlEnt(particle_end, 3, caster, PATTACH_ABSORIGIN_FOLLOW, "attach_hitloc", center_origin, true)
        ParticleManager:SetParticleControl(particle_end, 4, Vector(caster:GetModelScale() * 0.9, 0, 0))
        ParticleManager:SetParticleControlEnt(particle_end, 5, self.teleport_center, PATTACH_ABSORIGIN_FOLLOW, nil, center_origin, true)
        modifier:AddParticle(particle_end, false, false, -1, false, false)
    end
end

function nightfall_innate:OnChannelThink(_)
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() or not caster:IsAlive() then return end
    if caster:IsStunned() or caster:IsRooted() or caster:IsHexed() then
        caster:Stop()
        caster:Interrupt()
    end
end

function nightfall_innate:OnChannelFinish(bInterrupted)
    if not IsServer() then return end

    local caster = self:GetCaster()
    local destination = self.point
    local point_start = self.point_start or ((caster and not caster:IsNull()) and caster:GetAbsOrigin() or nil)

    self:CleanupTeleport(caster)

    if bInterrupted then return end
    if not caster or caster:IsNull() or not caster:IsAlive() then return end
    if not destination then return end

    if point_start then
        EmitSoundOnLocationWithCaster(point_start, "Portal.Hero_Disappear", caster)
    end
    caster:SetAbsOrigin(destination)
    FindClearSpaceForUnit(caster, destination, true)
    caster:Stop()
    caster:Interrupt()
    caster:EmitSound("Portal.Hero_Disappear")
    caster:StartGesture(ACT_DOTA_TELEPORT_END)
end

function nightfall_innate:CleanupTeleport(caster)
    if not IsServer() then return end

    local center = self.teleport_center
    self.teleport_center = nil
    self.point = nil
    self.point_start = nil

    if caster and not caster:IsNull() then
        caster:RemoveModifierByName("modifier_nightfall_innate_teleport")
        caster:RemoveGesture(ACT_DOTA_TELEPORT)
    end

    CleanupTeleportCenter(center)
end

modifier_nightfall_innate_teleport = class({})

function modifier_nightfall_innate_teleport:IsHidden() return false end
function modifier_nightfall_innate_teleport:IsPurgable() return false end
function modifier_nightfall_innate_teleport:GetTexture() return "item_black_king_bar" end

function modifier_nightfall_innate_teleport:OnCreated(kv)
    kv = kv or {}
    local ability = self:GetAbility()
    self.magic_resistance = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("magic_resistance") or 0

    if not IsServer() then return end

    self.parent = self:GetParent()
    if not self.parent or self.parent:IsNull() then return end

    self.center = kv.center and EntIndexToHScript(kv.center) or nil

    self.parent:EmitSound("DOTA_Item.BlackKingBar.Activate")
    self:StartTeleportLoopSound()
end

function modifier_nightfall_innate_teleport:OnRefresh(kv)
    if IsServer() then
        local parent = self.parent or self:GetParent()
        if parent and not parent:IsNull() then
            parent:StopSound("Portal.Loop_Appear")
        end

        local old_center = self.center
        local new_center = (kv and kv.center) and EntIndexToHScript(kv.center) or nil
        self.center = nil
        if old_center and not old_center:IsNull() then
            old_center:StopSound("Portal.Loop_Appear")
            if old_center ~= new_center then
                CleanupTeleportCenter(old_center)
            end
        end
    end

    self:OnCreated(kv)
end

function modifier_nightfall_innate_teleport:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
    }
end

function modifier_nightfall_innate_teleport:GetModifierMagicalResistanceBonus()
    return self.magic_resistance or 0
end

function modifier_nightfall_innate_teleport:GetOverrideAnimation()
    return ACT_DOTA_TELEPORT
end

function modifier_nightfall_innate_teleport:CheckState()
    return {
        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
    }
end

function modifier_nightfall_innate_teleport:GetEffectName()
    return "particles/items_fx/black_king_bar_avatar.vpcf"
end

function modifier_nightfall_innate_teleport:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_nightfall_innate_teleport:StartTeleportLoopSound()
    if not IsServer() then return end

    if self.parent and not self.parent:IsNull() then
        self.parent:EmitSound("Portal.Loop_Appear")
    end
    if self.center and not self.center:IsNull() then
        self.center:EmitSound("Portal.Loop_Appear")
    end
end

function modifier_nightfall_innate_teleport:OnDestroy()
    if not IsServer() then return end

    local parent = self.parent or self:GetParent()
    if parent and not parent:IsNull() then
        parent:StopSound("Portal.Loop_Appear")
    end

    local center = self.center
    self.center = nil
    CleanupTeleportCenter(center)
end
