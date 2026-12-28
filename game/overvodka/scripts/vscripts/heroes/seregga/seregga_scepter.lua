LinkLuaModifier("modifier_seregga_scepter_flight", "heroes/seregga/seregga_scepter", LUA_MODIFIER_MOTION_HORIZONTAL)
LinkLuaModifier("modifier_seregga_scepter_slow",   "heroes/seregga/seregga_scepter", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_seregga_scepter_burn",   "heroes/seregga/seregga_scepter", LUA_MODIFIER_MOTION_NONE)

seregga_scepter = class({})

function seregga_scepter:GetCastRange(vLocation, hTarget)
	if IsClient() then
		return self:GetSpecialValueFor("path_length")
	end
end

local function _SafeRemoveProp(prop)
    if not prop or prop:IsNull() then return end
    if prop.AddNoDraw then
        prop:AddNoDraw()
    elseif prop.AddEffects then
        prop:AddEffects(EF_NODRAW)
    end
    Timers:CreateTimer(FrameTime(), function()
        if prop and not prop:IsNull() then
            UTIL_Remove(prop)
        end
    end)
end

function seregga_scepter:Precache(ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_dark_willow/dark_willow_wisp_aoe_cast.vpcf", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_phoenix/phoenix_icarus_dive.vpcf", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_phoenix/phoenix_icarus_dive_burn.vpcf", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_phoenix/phoenix_icarus_dive_burn_debuff.vpcf", ctx)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_phoenix.vsndevts", ctx)
    PrecacheResource("model", "models/heroes/phoenix/phoenix_bird.vmdl", ctx)
    PrecacheResource("model", "models/heroes/phoenix/phoenix_wings.vmdl", ctx)
    PrecacheResource("model", "models/heroes/phoenix/phoenix_wings_fx.vmdl", ctx)
    PrecacheResource("model", "models/heroes/phoenix/phoenix_bird_head.vmdl", ctx)
    PrecacheResource("model", "models/seregga/seregga_on_phoenix.vmdl", ctx)
end

function seregga_scepter:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    if caster:HasModifier("modifier_seregga_scepter_flight") then return end

    local duration = self:GetSpecialValueFor("duration")
    if duration <= 0 then return end

    local mod = caster:AddNewModifier(caster, self, "modifier_seregga_scepter_flight", {duration = duration})
    if not mod or mod:IsNull() then return end

    self:_SwapToStop(true)
    mod._swapped_stop = true
    mod._added_stop = self._added_stop

    caster:EmitSound("Hero_Phoenix.IcarusDive.Cast")
end

function seregga_scepter:_SwapToStop(bToStop)
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local stop = caster:FindAbilityByName("seregga_scepter_stop")
    if bToStop then
        if not stop then
            stop = caster:AddAbility("seregga_scepter_stop")
            if stop and not stop:IsNull() then
                self._added_stop = true
            end
        end
        if not stop or stop:IsNull() then return end
        stop:SetLevel(1)
        if not self._swapped_to_stop then
            caster:SwapAbilities("seregga_scepter", "seregga_scepter_stop", false, true)
            self._swapped_to_stop = true
        end
    else
        if self._swapped_to_stop then
            if stop and not stop:IsNull() and caster:HasAbility("seregga_scepter") then
                caster:SwapAbilities("seregga_scepter", "seregga_scepter_stop", true, false)
            elseif stop and not stop:IsNull() then
                stop:SetHidden(true)
            end
            self._swapped_to_stop = false
        end
        if self._added_stop and stop and not stop:IsNull() then
            caster:RemoveAbility("seregga_scepter_stop")
            self._added_stop = false
        end
    end
end

seregga_scepter_stop = class({})

function seregga_scepter_stop:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local flight = caster:FindModifierByName("modifier_seregga_scepter_flight")
    if flight and not flight:IsNull() then
        flight:_AbortNow()
    else
        local main = caster:FindAbilityByName("seregga_scepter")
        if main and not main:IsNull() then
            main:_SwapToStop(false)
            if not self:IsNull() and not self:IsHidden() then
                caster:SwapAbilities("seregga_scepter", "seregga_scepter_stop", true, false)
            end
        elseif not self:IsNull() then
            self:SetHidden(true)
        end
    end
end

modifier_seregga_scepter_flight = class({})

function modifier_seregga_scepter_flight:IsHidden() return true end
function modifier_seregga_scepter_flight:IsPurgable() return false end
function modifier_seregga_scepter_flight:RemoveOnDeath() return true end
function modifier_seregga_scepter_flight:GetPriority() return DOTA_MOTION_CONTROLLER_PRIORITY_HIGH end

function modifier_seregga_scepter_flight:OnCreated()
    self.parent   = self:GetParent()
    self.ability  = self:GetAbility()
    if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
        if IsServer() then self:Destroy() end
        return
    end

    self.radius   = self.ability:GetSpecialValueFor("radius")
    self.semi_major = self.ability:GetSpecialValueFor("path_length") / 2
    self.semi_minor = self.ability:GetSpecialValueFor("path_width") / 2
    self.duration = self.ability:GetSpecialValueFor("duration")
    self.ti       = math.max(FrameTime(), self.ability:GetSpecialValueFor("think_interval") or 0.06)

    self.slow_pct = self.ability:GetSpecialValueFor("slow_pct")
    self.slow_dur = self.ability:GetSpecialValueFor("slow_duration")
    self.burn_pct = self.ability:GetSpecialValueFor("burn_maxhp_pct")
    self.burn_dur = self.ability:GetSpecialValueFor("burn_duration")

    self.impact_damage = self.ability:GetSpecialValueFor("impact_damage")

    self._aborted = false
    self._motion_applied = false
    self._hit_once = {}
    self._wearables = {}
    self.elapsed = 0.0

    if not IsServer() then return end
    if not self.duration or self.duration <= 0 then
        self:Destroy()
        return
    end

    self.start_pos = self.parent:GetAbsOrigin()
    local fwd = self.parent:GetForwardVector()
    fwd.z = 0
    if fwd:Length2D() < 0.001 then
        fwd = Vector(1, 0, 0)
    else
        fwd = fwd:Normalized()
    end
    self.start_fwd = fwd
    self.fwd   = fwd
    self.right = Vector(-self.fwd.y, self.fwd.x, 0)

    self.center       = self.start_pos + self.fwd * self.semi_major
    self.theta_start  = -math.pi/2
    self.theta_total  = 2*math.pi

    if self:ApplyHorizontalMotionController() == false then
        self:Destroy()
        return
    end
    self._motion_applied = true

    self:_ApplyWearables()

    self.fx = ParticleManager:CreateParticle(
        "particles/units/heroes/hero_phoenix/phoenix_icarus_dive.vpcf",
        PATTACH_ABSORIGIN_FOLLOW,
        self.parent
    )
    self:StartIntervalThink(self.ti)
end

function modifier_seregga_scepter_flight:_ApplyWearables()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end
    self:_DestroyWearables()

    local function spawn_follow(model, attach)
        local ent = SpawnEntityFromTableSynchronous("prop_dynamic", {model = model})
        if ent and not ent:IsNull() then
            ent:FollowEntity(self.parent, true)
            if attach then
                ent:SetParent(self.parent, attach)
                ent:SetLocalOrigin(Vector(0, 0, 0))
                ent:SetLocalAngles(0, 0, 0)
                ent:SetModelScale(1)
            end
            table.insert(self._wearables, ent)
            return ent
        end
        return nil
    end

    self.parent.wings    = spawn_follow("models/heroes/phoenix/phoenix_wings.vmdl")
    self.parent.wings_fx = spawn_follow("models/heroes/phoenix/phoenix_wings_fx.vmdl")
    self.parent.head     = spawn_follow("models/heroes/phoenix/phoenix_bird_head.vmdl")
    self.parent.rider    = spawn_follow("models/seregga/seregga_on_phoenix.vmdl", "attach_neck")
end

function modifier_seregga_scepter_flight:_DestroyWearables()
    if not IsServer() then return end
    local seen = {}
    if self._wearables then
        for _, ent in ipairs(self._wearables) do
            if ent and not seen[ent] then
                seen[ent] = true
                _SafeRemoveProp(ent)
            end
        end
        self._wearables = {}
    end
    if self.parent and not self.parent:IsNull() then
        for _, key in ipairs({"wings", "wings_fx", "head", "rider"}) do
            local ent = self.parent[key]
            if ent then
                if not seen[ent] then
                    seen[ent] = true
                    _SafeRemoveProp(ent)
                end
                self.parent[key] = nil
            end
        end
    end
end

function modifier_seregga_scepter_flight:_AbortNow()
    self._aborted = true
    if not self:IsNull() then
        self:Destroy()
    end
end

function modifier_seregga_scepter_flight:OnDestroy()
    if not IsServer() then return end
    self:_DestroyWearables()

    if self.fx then
        ParticleManager:DestroyParticle(self.fx, false)
        ParticleManager:ReleaseParticleIndex(self.fx)
        self.fx = nil
    end

    if self.parent and not self.parent:IsNull() then
        if self._motion_applied then
            self.parent:RemoveHorizontalMotionController(self)
            self._motion_applied = false
        end
        if self.parent:IsAlive() then
            if not self._aborted and self.start_pos then
                FindClearSpaceForUnit(self.parent, self.start_pos, true)
            else
                FindClearSpaceForUnit(self.parent, self.parent:GetAbsOrigin(), true)
            end
            self.parent:StartGesture(ACT_DOTA_CAST_ABILITY_1_END)
        end
        self.parent:EmitSound("Hero_Phoenix.IcarusDive.Stop")
    end

    if self.ability and not self.ability:IsNull() then
        self.ability:_SwapToStop(false)
    elseif self.parent and not self.parent:IsNull() and self._swapped_stop then
        local stop = self.parent:FindAbilityByName("seregga_scepter_stop")
        if stop and not stop:IsNull() then
            if self.parent:HasAbility("seregga_scepter") then
                self.parent:SwapAbilities("seregga_scepter", "seregga_scepter_stop", true, false)
            else
                stop:SetHidden(true)
            end
            if self._added_stop then
                self.parent:RemoveAbility("seregga_scepter_stop")
            end
        end
    end
end

function modifier_seregga_scepter_flight:UpdateHorizontalMotion(unit, dt)
    if not IsServer() then return end
    if not unit or unit:IsNull() or not unit:IsAlive() or not self.duration or self.duration <= 0 then
        self:Destroy()
        return
    end

    self.elapsed = math.min(self.elapsed + dt, self.duration)

    local t = self.elapsed / self.duration
    local theta = self.theta_start + self.theta_total * t

    local a = self.semi_major
    local b = self.semi_minor
    local offset = self.right * (b * math.cos(theta)) + self.fwd * (a * math.sin(theta))

    local pos = self.center + offset
    pos.z = GetGroundHeight(pos, unit)
    unit:SetAbsOrigin(pos)

    local tangent = self.right * (-self.semi_minor * math.sin(theta)) + self.fwd * (self.semi_major * math.cos(theta))
    tangent = Vector(tangent.x, tangent.y, 0)

    if tangent:Length2D() > 0.001 then
        unit:FaceTowards( unit:GetAbsOrigin() + tangent )
    end
end

function modifier_seregga_scepter_flight:OnHorizontalMotionInterrupted()
    if not IsServer() then return end
    self._aborted = true
    if not self:IsNull() then
        self:Destroy()
    end
end

function modifier_seregga_scepter_flight:OnIntervalThink()
    if not IsServer() then return end
    local caster = self.parent
    if not caster or caster:IsNull() or not caster:IsAlive() then
        self:Destroy()
        return
    end

    local team   = caster:GetTeamNumber()
    local origin = caster:GetAbsOrigin()
    GridNav:DestroyTreesAroundPoint(origin, 120, false)
    local enemies = FindUnitsInRadius(
        team, origin, nil, self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER, false
    )

    local ability = (self.ability and not self.ability:IsNull()) and self.ability or nil

    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            local idx = enemy:entindex()
            if not self._hit_once[idx] then
                self._hit_once[idx] = true
                enemy:AddNewModifier(caster, ability, "modifier_seregga_scepter_slow", {
                    duration = self.slow_dur,
                    slow_pct = self.slow_pct,
                })
                enemy:AddNewModifier(caster, ability, "modifier_seregga_scepter_burn", {
                    duration = self.burn_dur,
                    burn_pct = self.burn_pct,
                })
                enemy:AddNewModifier(caster, ability, "modifier_knockback", {
                    center_x = origin.x,
                    center_y = origin.y,
                    center_z = origin.z,
                    duration = 0.6,
                    knockback_duration = 0.6,
                    knockback_distance = 200,
                    knockback_height = 50
                })
                ApplyDamage({
                    victim      = enemy,
                    attacker    = caster,
                    damage      = self.impact_damage,
                    damage_type = DAMAGE_TYPE_MAGICAL,
                    ability     = ability
                })
            end
        end
    end
    if self.elapsed >= self.duration then
        self:Destroy()
    end
end

function modifier_seregga_scepter_flight:DeclareFunctions()
    return { 
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
        MODIFIER_PROPERTY_MODEL_CHANGE,
    }
end

function modifier_seregga_scepter_flight:GetOverrideAnimation()
    return ACT_DOTA_OVERRIDE_ABILITY_1
end

function modifier_seregga_scepter_flight:GetModifierModelChange()
    return "models/heroes/phoenix/phoenix_bird.vmdl"
end

function modifier_seregga_scepter_flight:CheckState()
    return {
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
    }
end

modifier_seregga_scepter_slow = class({})

function modifier_seregga_scepter_slow:IsHidden() return false end
function modifier_seregga_scepter_slow:IsDebuff() return true end
function modifier_seregga_scepter_slow:IsPurgable() return true end

function modifier_seregga_scepter_slow:OnCreated(kv)
    self.ability = self:GetAbility()
    if self.ability and not self.ability:IsNull() then
        self.slow_pct = self.ability:GetSpecialValueFor("slow_pct") * -1
    elseif kv and kv.slow_pct then
        self.slow_pct = tonumber(kv.slow_pct) * -1
    end
end

function modifier_seregga_scepter_slow:OnRefresh(kv)
    self:OnCreated(kv)
end

function modifier_seregga_scepter_slow:DeclareFunctions()
    return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end

function modifier_seregga_scepter_slow:GetModifierMoveSpeedBonus_Percentage()
    return self.slow_pct or 0
end

modifier_seregga_scepter_burn = class({})

function modifier_seregga_scepter_burn:IsHidden() return false end
function modifier_seregga_scepter_burn:IsDebuff() return true end
function modifier_seregga_scepter_burn:IsPurgable() return true end

function modifier_seregga_scepter_burn:OnCreated(kv)
    if not IsServer() then return end
    self.ability = self:GetAbility()
    self.attacker = self:GetCaster()
    self.tick = 0.5
    local pct = 0
    if self.ability and not self.ability:IsNull() then
        pct = self.ability:GetSpecialValueFor("burn_maxhp_pct") or 0
    elseif kv and kv.burn_pct then
        pct = tonumber(kv.burn_pct) or 0
    end
    self.pct = pct * 0.01
    self:StartIntervalThink(self.tick)

    local p = ParticleManager:CreateParticle("particles/units/heroes/hero_phoenix/phoenix_icarus_dive_burn_debuff.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
    self:AddParticle(p, false, false, -1, false, false)
end

function modifier_seregga_scepter_burn:OnRefresh(kv)
    if not IsServer() then return end
    self.ability = self:GetAbility()
    self.attacker = self:GetCaster()
    local pct = 0
    if self.ability and not self.ability:IsNull() then
        pct = self.ability:GetSpecialValueFor("burn_maxhp_pct") or 0
    elseif kv and kv.burn_pct then
        pct = tonumber(kv.burn_pct) or 0
    end
    self.pct = pct * 0.01
end

function modifier_seregga_scepter_burn:OnIntervalThink()
    if not IsServer() then return end
    local victim = self:GetParent()
    if not victim or victim:IsNull() or not victim:IsAlive() then return end
    if not self.pct or self.pct <= 0 then return end

    local attacker = (self.attacker and not self.attacker:IsNull()) and self.attacker or victim
    local ability = (self.ability and not self.ability:IsNull()) and self.ability or nil
    local maxhp = victim:GetMaxHealth()
    local dmg = maxhp * self.pct * self.tick

    ApplyDamage({
        victim      = victim,
        attacker    = attacker,
        damage      = dmg,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability     = ability
    })
end