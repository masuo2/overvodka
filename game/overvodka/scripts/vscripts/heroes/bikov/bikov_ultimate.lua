bikov_ultimate = class({})

LinkLuaModifier("modifier_bikov_r_caster",      "heroes/bikov/bikov_ultimate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_bikov_r_hold",        "heroes/bikov/bikov_ultimate", LUA_MODIFIER_MOTION_BOTH)
LinkLuaModifier("modifier_bikov_r_throw_timer", "heroes/bikov/bikov_ultimate", LUA_MODIFIER_MOTION_NONE)

function bikov_ultimate:Precache(ctx)
    PrecacheResource("soundfile",  "soundevents/heroes/bikov_sounds.vsndevts", ctx)
    PrecacheResource("soundfile",  "soundevents/game_sounds_heroes/game_sounds_primal_beast.vsndevts", ctx)
    PrecacheResource("particle",   "particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf", ctx)
    PrecacheResource("particle",   "particles/units/heroes/hero_primal_beast/primal_beast_footstomp.vpcf", ctx)
    PrecacheResource("particle",   "particles/items_fx/black_king_bar_avatar.vpcf", ctx)
end

function bikov_ultimate:GetChannelAnimation()
    return ACT_DOTA_GENERIC_CHANNEL_1
end

function bikov_ultimate:GetChannelTime()
    return self:GetSpecialValueFor("hold_time")
end

function bikov_ultimate:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() or not target:IsAlive() then
        if caster and not caster:IsNull() then
            caster:Interrupt()
        end
        return
    end
    if target:TriggerSpellAbsorb(self) then
        caster:Interrupt()
        return
    end

    if self._windup_timer then
        Timers:RemoveTimer(self._windup_timer)
        self._windup_timer = nil
    end

    local hold = math.max(0.1, self:GetChannelTime())
    self._grabbed = target
    self._hold = target:AddNewModifier(caster, self, "modifier_bikov_r_hold", { duration = hold + 0.1 })
    caster:AddNewModifier(caster, self, "modifier_bikov_r_caster", { duration = hold + 0.1 })
    local windup   = math.max(0.0, self:GetSpecialValueFor("throw_windup"))
    local animRate = self:GetSpecialValueFor("throw_anim_rate")
    local throw_dur = self:GetSpecialValueFor("throw_duration")
    local total_stun = hold + throw_dur + 0.1
    if target and not target:IsNull() and target:IsAlive() then
        self._grab_stun = target:AddNewModifier(caster, self, "modifier_generic_stunned_lua", { duration = total_stun })
    end
    self._windup_timer = Timers:CreateTimer(math.max(0.03, hold - windup), function()
        self._windup_timer = nil
        if not caster or caster:IsNull() or not caster:IsAlive() or not caster:IsChanneling() then return end
        caster:FadeGesture(ACT_DOTA_GENERIC_CHANNEL_1)
        caster:StartGestureWithPlaybackRate(ACT_DOTA_CAST_ABILITY_5, animRate)
    end)

    if not global_sounds_muted then
        EmitSoundOn("bikov_r", caster)
    end
end

function bikov_ultimate:OnChannelFinish(bInterrupted)
    if not IsServer() then return end
    if self._windup_timer then
        Timers:RemoveTimer(self._windup_timer)
        self._windup_timer = nil
    end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        caster:FadeGesture(ACT_DOTA_GENERIC_CHANNEL_1)
        if bInterrupted then
            caster:FadeGesture(ACT_DOTA_CAST_ABILITY_5)
        end
        local cm = caster:FindModifierByName("modifier_bikov_r_caster")
        if cm and not cm:IsNull() then cm:Destroy() end
    end

    local target = self._grabbed
    self._grabbed = nil

    local hold_mod = self._hold
    self._hold = nil
    local was_holding = (hold_mod ~= nil and not hold_mod:IsNull())
    if was_holding then
        hold_mod._ended_by_ability = true
        hold_mod:Destroy()
    end

    local stun = self._grab_stun
    self._grab_stun = nil

    if bInterrupted and caster and not caster:IsNull() then
        StopSoundOn("bikov_r", caster)
    end

    if not target or target:IsNull() or not target:IsAlive() then
        if stun and not stun:IsNull() then
            stun:Destroy()
        end
        return
    end

    if bInterrupted then
        if stun and not stun:IsNull() then
            stun:Destroy()
        end
        if caster and not caster:IsNull() and not target:IsOutOfGame() then
            FindClearSpaceForUnit(target, caster:GetAbsOrigin() + caster:GetForwardVector() * 100, true)
        end
        return
    end

    if (not was_holding) or target:IsOutOfGame() or target:IsInvulnerable() then
        if stun and not stun:IsNull() then
            stun:Destroy()
        end
        return
    end

    self:ThrowTarget(caster, target)
end


function bikov_ultimate:ThrowTarget(caster, target)
    if not IsServer() then return end
    if not caster or caster:IsNull() or not target or target:IsNull() or not target:IsAlive() then return end

    local distance = self:GetSpecialValueFor("throw_distance")
    local height   = self:GetSpecialValueFor("throw_height")
    local dur      = math.max(0.05, self:GetSpecialValueFor("throw_duration"))

    target:RemoveModifierByName("modifier_knockback")
    target:AddNewModifier(caster, self, "modifier_knockback", {
        center_x = caster:GetAbsOrigin().x,
        center_y = caster:GetAbsOrigin().y,
        center_z = caster:GetAbsOrigin().z,
        duration = dur,
        knockback_duration = dur,
        knockback_distance = distance,
        knockback_height   = height,
    })

    target:AddNewModifier(caster, self, "modifier_bikov_r_throw_timer", {
        duration = dur
    })
end


modifier_bikov_r_caster = class({})

function modifier_bikov_r_caster:IsHidden() return true end
function modifier_bikov_r_caster:IsPurgable() return false end

function modifier_bikov_r_caster:OnCreated()
    self._scale = 0
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self._scale = ab:GetSpecialValueFor("caster_scale") or 0
    end
end

function modifier_bikov_r_caster:OnRefresh()
    self:OnCreated()
end

function modifier_bikov_r_caster:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_DISABLE_TURNING,
        MODIFIER_PROPERTY_MODEL_SCALE,
    }
end

function modifier_bikov_r_caster:CheckState()
    local parent = self:GetParent()
    local has_shard = (parent and not parent:IsNull() and parent.HasShard and parent:HasShard()) or false
    return {
        [MODIFIER_STATE_DEBUFF_IMMUNE] = has_shard,
    }
end

function modifier_bikov_r_caster:GetEffectName()
    local parent = self:GetParent()
    if parent and not parent:IsNull() and parent.HasShard and parent:HasShard() then
        return "particles/items_fx/black_king_bar_avatar.vpcf"
    else
        return ""
    end
end

function modifier_bikov_r_caster:GetModifierDisableTurning() return 1 end
function modifier_bikov_r_caster:GetModifierModelScale()     return self._scale or 0 end


modifier_bikov_r_hold = class({})

function modifier_bikov_r_hold:IsHidden() return false end
function modifier_bikov_r_hold:IsPurgable() return true end
function modifier_bikov_r_hold:IsStunDebuff() return true end

function modifier_bikov_r_hold:OnCreated()
    if not IsServer() then return end
    self.caster = self:GetCaster()
    self.parent = self:GetParent()
    if not self.caster or self.caster:IsNull() or not self.parent or self.parent:IsNull() then
        self:Destroy()
        return
    end

    self._orig_angles = self.parent:GetAnglesAsVector()
    self._ended_by_ability = false
    self._interrupted = false

    local fallbacks = { "attach_attack2", "attach_attack1", "attach_hitloc" }
    self.attach_name = "attach_attack2"
    for _,name in ipairs(fallbacks) do
        if self.caster:ScriptLookupAttachment(name) ~= 0 then
            self.attach_name = name
            break
        end
    end

    local hit = self.parent:ScriptLookupAttachment("attach_hitloc")
    local hit_pos = (hit ~= 0) and self.parent:GetAttachmentOrigin(hit) or self.parent:GetAbsOrigin()
    self.delta = self.parent:GetAbsOrigin() - hit_pos

    self._has_h_motion = self:ApplyHorizontalMotionController()
    if not self._has_h_motion then self:Destroy() return end
    self._has_v_motion = self:ApplyVerticalMotionController()
    if not self._has_v_motion then self:Destroy() return end
    if self.SetPriority then
        self:SetPriority(DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST)
    end
end

function modifier_bikov_r_hold:CheckState()
    return {
        [MODIFIER_STATE_STUNNED]           = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_PROVIDES_VISION] = true,
    }
end

function modifier_bikov_r_hold:UpdateHorizontalMotion(me, dt)
    if not me or me:IsNull() or not self.parent or self.parent:IsNull() or not self.caster or self.caster:IsNull() then
        self._interrupted = true
        self:Destroy()
        return
    end
    if not self.parent:IsAlive() or not self.caster:IsAlive() or self.parent:IsOutOfGame() or self.parent:IsInvulnerable() then
        self._interrupted = true
        self:Destroy()
        return
    end

    local attach = self.caster:ScriptLookupAttachment(self.attach_name)
    local pos
    if attach ~= 0 then
        pos = self.caster:GetAttachmentOrigin(attach)
        local ang = self.caster:GetAttachmentAngles(attach)
        local d = RotatePosition(Vector(0,0,0), QAngle(180-ang.x, 180+ang.y, 0), self.delta)
        pos = pos + d
        me:SetLocalAngles(180-ang.x, 180+ang.y, 0)
    else
        pos = self.caster:GetAbsOrigin() + self.caster:GetForwardVector() * 80 + Vector(0, 0, 120)
    end
    me:SetOrigin(pos)
end

function modifier_bikov_r_hold:UpdateVerticalMotion(me, dt)
    if not me or me:IsNull() or not self.parent or self.parent:IsNull() or not self.caster or self.caster:IsNull() then
        self._interrupted = true
        self:Destroy()
        return
    end
    if not self.parent:IsAlive() or not self.caster:IsAlive() or self.parent:IsOutOfGame() or self.parent:IsInvulnerable() then
        self._interrupted = true
        self:Destroy()
        return
    end

    local a = self.caster:ScriptLookupAttachment(self.attach_name)
    local p
    if a ~= 0 then
        p = self.caster:GetAttachmentOrigin(a)
        local ang = self.caster:GetAttachmentAngles(a)
        local d = RotatePosition(Vector(0,0,0), QAngle(180-ang.x, 180+ang.y, 0), self.delta)
        p = p + d
    else
        p = self.caster:GetAbsOrigin() + Vector(0, 0, 120)
    end
    local cur = me:GetOrigin()
    cur.z = p.z
    me:SetOrigin(cur)
end

function modifier_bikov_r_hold:OnHorizontalMotionInterrupted()
    self._interrupted = true
    self:Destroy()
end

function modifier_bikov_r_hold:OnVerticalMotionInterrupted()
    self._interrupted = true
    self:Destroy()
end

function modifier_bikov_r_hold:OnDestroy()
    if not IsServer() then return end
    local parent = self.parent
    local caster = self.caster
    local ability = self:GetAbility()
    if ability and ability:IsNull() then ability = nil end

    if parent and not parent:IsNull() then
        if self._has_h_motion then
            parent:RemoveHorizontalMotionController(self)
        end
        if self._has_v_motion then
            parent:RemoveVerticalMotionController(self)
        end

        if self._orig_angles then
            parent:SetAngles(0, self._orig_angles.y, 0)
        else
            local yaw = parent:GetAnglesAsVector().y
            parent:SetAngles(0, yaw, 0)
        end
    end

    if not self._ended_by_ability then
        Timers:CreateTimer(FrameTime(), function()
            if parent and not parent:IsNull() and parent:IsAlive() and not parent:IsOutOfGame() then
                local gpos = GetGroundPosition(parent:GetAbsOrigin(), parent)
                FindClearSpaceForUnit(parent, gpos, true)
            end
            if caster and not caster:IsNull() and caster:IsAlive() and caster:IsChanneling() then
                if (not ability) or caster:GetCurrentActiveAbility() == ability then
                    caster:Interrupt()
                end
            end
        end)
    end
end

modifier_bikov_r_throw_timer = class({})

function modifier_bikov_r_throw_timer:IsHidden() return true end
function modifier_bikov_r_throw_timer:IsPurgable() return false end

function modifier_bikov_r_throw_timer:OnCreated()
    if not IsServer() then return end
    self.caster = self:GetCaster()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor("impact_radius")
        self.dmg    = ability:GetSpecialValueFor("impact_damage")
        self.stun   = ability:GetSpecialValueFor("impact_stun")
        self.pct    = ability:GetSpecialValueFor("damage_hp") or 0
    else
        self.radius = 0
        self.dmg    = 0
        self.stun   = 0
        self.pct    = 0
    end
end

function modifier_bikov_r_throw_timer:OnDestroy()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and ability:IsNull() then ability = nil end
    local caster  = self.caster or self:GetCaster() or (ability and ability:GetCaster() or nil)
    local parent  = self:GetParent()
    if not caster or caster:IsNull() or not parent or parent:IsNull() then return end

    local yaw = parent:GetAnglesAsVector().y
    parent:SetAngles(0, yaw, 0)

    local radius = ability and ability:GetSpecialValueFor("impact_radius") or (self.radius or 0)
    local dmg    = ability and ability:GetSpecialValueFor("impact_damage") or (self.dmg or 0)
    local stun   = ability and ability:GetSpecialValueFor("impact_stun") or (self.stun or 0)
    local pct    = ability and (ability:GetSpecialValueFor("damage_hp") or 0) or (self.pct or 0)

    local pos = parent:GetAbsOrigin()

    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(), pos, nil, radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER, false
    )

    local damageTable = {
        attacker = caster,
        damage = dmg,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = ability,
    }
    local stun_kv = { duration = stun }

    for _,e in ipairs(enemies) do
        if e and not e:IsNull() and e:IsAlive() then
            damageTable.victim = e
            ApplyDamage(damageTable)
            if e and not e:IsNull() and e:IsAlive() and stun > 0 then
                e:AddNewModifier(caster, ability, "modifier_generic_stunned_lua", stun_kv)
            end
        end
    end
    if pct > 0 and parent and not parent:IsNull() and parent:IsAlive() then
        local extra = parent:GetMaxHealth() * pct * 0.01
        damageTable.victim = parent
        damageTable.damage = extra
        ApplyDamage(damageTable)
    end
    local fx = ParticleManager:CreateParticle("particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(fx, 0, pos)
    ParticleManager:SetParticleControl(fx, 1, Vector(radius, radius, radius))
    ParticleManager:ReleaseParticleIndex(fx)

    EmitSoundOnLocationWithCaster(pos, "Hero_PrimalBeast.Pulverize.Impact", caster)
end
