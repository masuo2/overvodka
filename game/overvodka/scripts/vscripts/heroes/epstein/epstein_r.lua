LinkLuaModifier("modifier_epstein_r_house",          "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_epstein_r_pull",           "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_epstein_r_grab_warning",   "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_epstein_r_hand_pull",      "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_HORIZONTAL)
LinkLuaModifier("modifier_epstein_r_imprisoned",     "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_epstein_r_grab_cd",        "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_epstein_r_diddy_state",    "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_epstein_r_diddy_ai",       "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_epstein_r_diddy_oil",      "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pantera_r_pull",           "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pantera_r_grab_warning",   "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pantera_r_imprisoned",     "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pantera_r_diddy_oil",      "heroes/epstein/epstein_r", LUA_MODIFIER_MOTION_NONE)

epstein_r = class({})
epstein_r_pantera = class(epstein_r)



local function RModifier(ability, suffix, is_pantera)
    local pantera = is_pantera
    if pantera == nil then
        pantera = IsValid(ability) and ability:GetAbilityName() == "epstein_r_pantera"
    end
    local prefix = pantera and "modifier_pantera_r_" or "modifier_epstein_r_"
    return prefix .. suffix
end

local function HasRModifier(unit, suffix)
    return unit:HasModifier("modifier_epstein_r_" .. suffix) or unit:HasModifier("modifier_pantera_r_" .. suffix)
end

function epstein_r:Precache(ctx)
    PrecacheResource("particle", "particles/heroes/epstein/shared/epstein_grab_warning.vpcf", ctx)
    PrecacheResource("particle", "particles/heroes/epstein/shared/epstein_grab_projectile.vpcf", ctx)
    PrecacheResource("particle", "particles/heroes/epstein/epstein_r_house_spawn.vpcf", ctx)
    PrecacheResource("soundfile", "soundevents/heroes/epstein_sounds.vsndevts", ctx)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_batrider.vsndevts", ctx)
    PrecacheUnitByNameSync("npc_epstein_house", ctx)
    PrecacheUnitByNameSync("npc_epstein_clone", ctx)
    PrecacheUnitByNameSync("npc_diddy", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_batrider/batrider_stickynapalm_impact.vpcf", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_batrider/batrider_stickynapalm_debuff.vpcf", ctx)
    PrecacheResource("particle", "particles/status_fx/status_effect_stickynapalm.vpcf", ctx)
    PrecacheResource("particle", "particles/econ/items/earthshaker/earthshaker_arcana/earthshaker_arcana_spawn_v2.vpcf", ctx)
end

function epstein_r:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    local point = self:GetCursorPosition()
    self.already_playing_sound = false
    local house_duration = self:GetSpecialValueFor("house_duration")

    local house = CreateUnitByName("npc_epstein_house", point, true, caster, caster, caster:GetTeamNumber())
    if not house or house:IsNull() then return end
    house:SetOwner(caster)
    house:SetAngles(0, -90, 0)
    house:SetControllableByPlayer(caster:GetPlayerOwnerID(), false)
    EmitSoundOn("epstein_r", house)
    FindClearSpaceForUnit(house, point, true)

    house:AddNewModifier(house, nil, "modifier_kill", { duration = house_duration + 0.1 })
    house:AddNewModifier(house, self, "modifier_epstein_r_house", { duration = house_duration })

    local p = ParticleManager:CreateParticle("particles/heroes/epstein/epstein_r_house_spawn.vpcf", PATTACH_ABSORIGIN_FOLLOW, house)
    ParticleManager:ReleaseParticleIndex(p)
end

modifier_epstein_r_house = class({})

function modifier_epstein_r_house:IsHidden() return true end
function modifier_epstein_r_house:IsPurgable() return false end

function modifier_epstein_r_house:OnCreated(kv)
    local ability = self:GetAbility()
    local caster = IsValid(ability) and ability:GetCaster() or nil
    self.is_pantera = IsValid(ability) and (ability:GetAbilityName() == "epstein_r_pantera") or false
    self.pull_radius = IsValid(ability) and ability:GetSpecialValueFor("pull_radius") or 0
    self.grab_radius = IsValid(ability) and ability:GetSpecialValueFor("grab_radius") or 0

    if not IsServer() then return end
    if not IsValid(ability, caster) then
        self:Destroy()
        return
    end
    self:StartIntervalThink(0.15)

    if caster:HasScepter() then
        local house_eidx = self:GetParent():entindex()
        local caster_eidx = caster:entindex()
        local delay = ability:GetSpecialValueFor("scepter_delay")
        local diddy_duration = math.max(1.0, ability:GetSpecialValueFor("diddy_duration"))
        Timers:CreateTimer(delay, function()
            local house = EntIndexToHScript(house_eidx)
            local c = EntIndexToHScript(caster_eidx)
            if not IsValid(house) or not house:IsAlive() then return end
            if not IsValid(c) or not c:HasScepter() then return end
            if not self or self:IsNull() or self._diddy_spawned then return end
            self._diddy_spawned = true

            local ab = IsValid(ability) and ability or nil
            local diddy = CreateUnitByName("npc_diddy", house:GetAbsOrigin(), true, c, c, c:GetTeamNumber())
            if not diddy or diddy:IsNull() then return end

            diddy:SetOwner(c)
            diddy:SetControllableByPlayer(c:GetPlayerOwnerID(), false)
            FindClearSpaceForUnit(diddy, house:GetAbsOrigin() + RandomVector(150), true)

            diddy:AddNewModifier(diddy, nil, "modifier_kill", { duration = diddy_duration })
            diddy:AddNewModifier(c, ab, "modifier_epstein_r_diddy_state", { duration = diddy_duration })

            diddy:AddNewModifier(c, ab, "modifier_epstein_r_diddy_ai", {duration = diddy_duration, caster_entindex = c:entindex(), is_pantera = self.is_pantera and 1 or 0})
            local p = ParticleManager:CreateParticle("particles/econ/items/earthshaker/earthshaker_arcana/earthshaker_arcana_spawn_v2.vpcf", PATTACH_ABSORIGIN_FOLLOW, diddy)
            ParticleManager:ReleaseParticleIndex(p)
            EmitSoundOn("epstein_house_diddy", diddy)
        end)
    end
end

function modifier_epstein_r_house:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(parent) then
        self:Destroy()
        return
    end
    if not IsValid(ability) then
        return
    end

    local enemies = FindUnitsInRadius(
        parent:GetTeamNumber(), parent:GetAbsOrigin(), nil,
        self.grab_radius, DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
        FIND_CLOSEST, false
    )

    for _, enemy in pairs(enemies) do
        if IsValid(enemy) and enemy:IsAlive() then
            if not HasRModifier(enemy, "imprisoned")
                and not enemy:HasModifier("modifier_epstein_r_hand_pull")
                and not HasRModifier(enemy, "grab_warning")
                and not enemy:HasModifier("modifier_epstein_r_grab_cd")
                and not enemy:IsOutOfGame()
            then
                enemy:AddNewModifier(parent, ability, RModifier(ability, "grab_warning", self.is_pantera), {
                    house_entindex = parent:entindex()
                })
            end
        end
    end
end

function modifier_epstein_r_house:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) then
        parent:AddNoDraw()
        Timers:CreateTimer(FrameTime(), function()
            if parent and not parent:IsNull() and IsValidEntity(parent) then
                UTIL_Remove(parent)
            end
        end)
    end
end

function modifier_epstein_r_house:IsAura() return true end
function modifier_epstein_r_house:GetModifierAura() return RModifier(self:GetAbility(), "pull", self.is_pantera) end
function modifier_epstein_r_house:GetAuraRadius() return self.pull_radius or 0 end
function modifier_epstein_r_house:GetAuraDuration() return 0.2 end
function modifier_epstein_r_house:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_epstein_r_house:GetAuraSearchType() return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC end
function modifier_epstein_r_house:GetAuraSearchFlags() return 0 end

function modifier_epstein_r_house:GetAuraEntityReject(ent)
    if not ent or ent:IsNull() then return true end
    if ent:IsOutOfGame() or ent:IsDebuffImmune() then return true end
    if HasRModifier(ent, "imprisoned") then return true end
    if ent:HasModifier("modifier_epstein_r_hand_pull") then return true end
    return false
end

function modifier_epstein_r_house:CheckState()
    return {
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_OUT_OF_GAME] = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
    }
end

modifier_epstein_r_pull = class({})

function modifier_epstein_r_pull:IsHidden() return false end
function modifier_epstein_r_pull:IsDebuff() return true end
function modifier_epstein_r_pull:IsPurgable() return false end

function modifier_epstein_r_pull:OnCreated(kv)
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(parent, ability) or HasRModifier(parent, "imprisoned") or parent:HasModifier("modifier_epstein_r_hand_pull") or parent:IsDebuffImmune() then
        self:Destroy()
        return
    end
    self.pull_speed = ability:GetSpecialValueFor("pull_speed")
    self._dt = 0.05
    self:StartIntervalThink(self._dt)
end

function modifier_epstein_r_pull:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    local house = self:GetCaster()
    if not IsValid(parent, house) then
        self:Destroy()
        return
    end
    if not parent:IsAlive() or parent:IsOutOfGame() or parent:IsDebuffImmune() then
        self:Destroy()
        return
    end

    if HasRModifier(parent, "imprisoned") or parent:HasModifier("modifier_epstein_r_hand_pull") then
        self:Destroy()
        return
    end
    if parent:IsCurrentlyHorizontalMotionControlled() then
        return
    end

    local center = house:GetAbsOrigin()
    local pos = parent:GetAbsOrigin()
    local delta = center - pos
    delta.z = 0
    local dist = delta:Length2D()

    if dist <= 60 then
        return
    end

    local dir = delta:Normalized()
    local step = self.pull_speed * self._dt
    if step > dist then step = dist end

    parent:SetAbsOrigin(GetGroundPosition(pos + dir * step, parent))
end

function modifier_epstein_r_pull:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) and parent:IsAlive() and not parent:IsOutOfGame() and not HasRModifier(parent, "imprisoned") and not parent:HasModifier("modifier_epstein_r_hand_pull") and not parent:IsDebuffImmune() then
        FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
    end
end

modifier_epstein_r_grab_warning = class({})

function modifier_epstein_r_grab_warning:IsHidden() return false end
function modifier_epstein_r_grab_warning:IsDebuff() return true end
function modifier_epstein_r_grab_warning:IsPurgable() return true end

function modifier_epstein_r_grab_warning:OnCreated(kv)
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(parent, ability) then
        self:Destroy()
        return
    end

    self.grab_radius = ability:GetSpecialValueFor("grab_radius")
    self.grab_windup = ability:GetSpecialValueFor("grab_windup")
    self.is_pantera = (ability:GetAbilityName() == "epstein_r_pantera")
    self.end_time = GameRules:GetGameTime() + self.grab_windup

    self.house = nil
    if kv and kv.house_entindex then
        self.house = EntIndexToHScript(tonumber(kv.house_entindex))
    end

    local p = ParticleManager:CreateParticle("particles/heroes/epstein/shared/epstein_grab_warning.vpcf", PATTACH_OVERHEAD_FOLLOW, parent)
    self:AddParticle(p, false, false, -1, false, false)
    if parent:IsRealHero() and not ability.already_playing_sound then
        parent:EmitSound("epstein_warning")
        ability.already_playing_sound = true
        self._started_sound = true
    end
    self.fired = false
    self:StartIntervalThink(0.1)
end

function modifier_epstein_r_grab_warning:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    if not IsValid(parent) or not parent:IsAlive() or parent:IsOutOfGame() then
        self:Destroy()
        return
    end

    if HasRModifier(parent, "imprisoned") or parent:HasModifier("modifier_epstein_r_hand_pull") then
        self:Destroy()
        return
    end

    local house = self.house
    if not IsValid(house) then
        self:Destroy()
        return
    end

    local ability = self:GetAbility()
    local dist = (house:GetAbsOrigin() - parent:GetAbsOrigin()):Length2D()
    if dist > self.grab_radius then
        parent:AddNewModifier(house, IsValid(ability) and ability or nil, "modifier_epstein_r_grab_cd", { duration = 0.5 })
        self:Destroy()
        return
    end

    if not self.fired and GameRules:GetGameTime() >= self.end_time then
        self.fired = true
        self:FireHandProjectile(house, parent)
        self:Destroy()
    end
end

function modifier_epstein_r_grab_warning:FireHandProjectile(house, target)
    if not IsServer() then return end
    if not IsValid(house, target) then return end
    local ability = self:GetAbility()
    if not IsValid(ability) then return end

    target:RemoveModifierByNameAndCaster(RModifier(ability, "pull", self.is_pantera), house)

    local info = {
        Target = target,
        Source = house,
        Ability = ability,
        EffectName = "particles/heroes/epstein/shared/epstein_grab_projectile.vpcf",
        iMoveSpeed = 1200,
        bDodgeable = true,
        bVisibleToEnemies = true,
        bProvidesVision = true,
        iVisionRadius = 200,
        iVisionTeamNumber = house:GetTeamNumber(),
        iSourceAttachment = DOTA_PROJECTILE_ATTACHMENT_HITLOCATION,
        ExtraData = {
            house_entindex = house:entindex()
        }
    }
    ProjectileManager:CreateTrackingProjectile(info)
    house:EmitSound("Item.Harpoon.Cast")
end

function modifier_epstein_r_grab_warning:OnDestroy()
    if not IsServer() then return end
    if self._started_sound then
        local parent = self:GetParent()
        if IsValid(parent) then
            parent:StopSound("epstein_warning")
        end
        local ability = self:GetAbility()
        if IsValid(ability) then
            ability.already_playing_sound = false
        end
    end
end

modifier_epstein_r_grab_cd = class({})
function modifier_epstein_r_grab_cd:IsHidden() return true end
function modifier_epstein_r_grab_cd:IsPurgable() return false end

function epstein_r:OnProjectileHit_ExtraData(target, location, extraData)
    if not IsServer() then return end
    if not target or target:IsNull() or not IsValidEntity(target) then return true end
    if not target:IsAlive() then return true end

    local house = nil
    if extraData and extraData.house_entindex then
        house = EntIndexToHScript(tonumber(extraData.house_entindex))
    end
    if not house or house:IsNull() or not IsValidEntity(house) then
        return true
    end

    if HasRModifier(target, "imprisoned") or target:HasModifier("modifier_epstein_r_hand_pull") then
        return true
    end
    target:EmitSound("Item.Harpoon.Target")
    target:AddNewModifier(house, self, "modifier_epstein_r_hand_pull", {
        duration = 2.5,
        house_entindex = house:entindex()
    })

    return true
end

modifier_epstein_r_hand_pull = class({})

function modifier_epstein_r_hand_pull:IsHidden() return true end
function modifier_epstein_r_hand_pull:IsPurgable() return false end
function modifier_epstein_r_hand_pull:RemoveOnDeath() return true end

function modifier_epstein_r_hand_pull:OnCreated(kv)
    if not IsServer() then return end

    self.hand_pull_speed = 1200
    self.hand_pull_stop_distance = 80

    self.house = nil
    if kv and kv.house_entindex then
        self.house = EntIndexToHScript(tonumber(kv.house_entindex))
    end

    if not self.house or self.house:IsNull() or not IsValidEntity(self.house) then
        self:Destroy()
        return
    end

    if not self:ApplyHorizontalMotionController() then
        self:Destroy()
        return
    end
    self.motion_applied = true
end

function modifier_epstein_r_hand_pull:CheckState()
    return {
        [MODIFIER_STATE_STUNNED] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
    }
end

function modifier_epstein_r_hand_pull:UpdateHorizontalMotion(unit, dt)
    if not IsServer() then return end

    local house = self.house
    if not IsValid(house) or not IsValid(unit) or not unit:IsAlive() then
        self:Destroy()
        return
    end

    local center = house:GetAbsOrigin()
    local pos = unit:GetAbsOrigin()
    local delta = center - pos
    delta.z = 0
    local dist = delta:Length2D()

    if dist <= self.hand_pull_stop_distance then
        self:Imprison(unit, house)
        self:Destroy()
        return
    end

    local dir = delta:Normalized()
    local step = self.hand_pull_speed * dt
    if step > dist then step = dist end

    unit:SetAbsOrigin(GetGroundPosition(pos + dir * step, unit))
end

function modifier_epstein_r_hand_pull:OnHorizontalMotionInterrupted(unit)
    if not IsServer() then return end
    self:Destroy()
end

function modifier_epstein_r_hand_pull:Imprison(unit, house)
    if not IsServer() then return end
    if not IsValid(unit, house) then return end

    local ability = self:GetAbility()
    local dur = IsValid(ability) and ability:GetSpecialValueFor("house_duration") or 1.0
    local house_mod = house:FindModifierByName("modifier_epstein_r_house")
    if house_mod and not house_mod:IsNull() then
        dur = house_mod:GetRemainingTime()
    end
    if dur < 0.1 then dur = 0.1 end

    unit:AddNewModifier(house, IsValid(ability) and ability or nil, RModifier(ability, "imprisoned"), {
        duration = dur,
        house_entindex = house:entindex()
    })
end

function modifier_epstein_r_hand_pull:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) then
        if self.motion_applied then
            parent:RemoveHorizontalMotionController(self)
        end
        if parent:IsAlive() and not parent:IsOutOfGame() then
            FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
        end
    end
end

modifier_epstein_r_imprisoned = class({})

function modifier_epstein_r_imprisoned:IsHidden() return false end
function modifier_epstein_r_imprisoned:IsDebuff() return true end
function modifier_epstein_r_imprisoned:IsPurgable() return false end

function modifier_epstein_r_imprisoned:OnCreated(kv)
    if not IsServer() then return end
    local ability = self:GetAbility()
    local parent = self:GetParent()
    if not IsValid(parent, ability) then
        self:Destroy()
        return
    end

    self.damage_interval = math.max(0.1, ability:GetSpecialValueFor("imprison_damage_interval"))
    self.damage_base = ability:GetSpecialValueFor("imprison_damage_base")
    self.damage_pct = ability:GetSpecialValueFor("imprison_damage_pct")
    self.caster_hero = ability:GetCaster()

    self.house = nil
    if kv and kv.house_entindex then
        self.house = EntIndexToHScript(tonumber(kv.house_entindex))
    end

    parent:AddNoDraw()
    if IsValid(self.house) then
        parent:SetAbsOrigin(self.house:GetAbsOrigin())
    end

    self._tick = 0.1
    self._acc = 0
    self:StartIntervalThink(self._tick)
end

function modifier_epstein_r_imprisoned:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    if not IsValid(parent) or not parent:IsAlive() then
        self:Destroy()
        return
    end

    local house = self.house
    if not IsValid(house) then
        self:Destroy()
        return
    end

    local hpos = house:GetAbsOrigin()
    if (hpos - parent:GetAbsOrigin()):Length2D() > 1 then
        parent:SetAbsOrigin(hpos)
    end

    self._acc = (self._acc or 0) + self._tick
    if self._acc < self.damage_interval then return end
    self._acc = self._acc - self.damage_interval

    local ability = self:GetAbility()
    local caster_hero = IsValid(ability) and ability:GetCaster() or self.caster_hero
    if not IsValid(caster_hero) then
        return
    end

    local maxhp = parent:GetMaxHealth()
    local damage_per_sec = self.damage_base + (maxhp * self.damage_pct * 0.01)
    local damage = damage_per_sec * self.damage_interval
    ApplyDamage({victim = parent, attacker = caster_hero, ability = IsValid(ability) and ability or nil, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL})
end

function modifier_epstein_r_imprisoned:CheckState()
    return {
        [MODIFIER_STATE_OUT_OF_GAME] = true,
        [MODIFIER_STATE_FROZEN] = true,
        [MODIFIER_STATE_NIGHTMARED] = true,
        [MODIFIER_STATE_HEXED] = true,
        [MODIFIER_STATE_STUNNED] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_ATTACK_IMMUNE] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
    }
end

function modifier_epstein_r_imprisoned:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_AVOID_DAMAGE
    }
end

function modifier_epstein_r_imprisoned:GetModifierAvoidDamage(params)
    if not IsServer() then return 0 end
    local ability = self:GetAbility()
    local caster_hero = IsValid(ability) and ability:GetCaster() or self.caster_hero
    if not IsValid(caster_hero) then
        return 0
    end

    if params and params.attacker and params.attacker ~= caster_hero then
        return 1
    end
    return 0
end

function modifier_epstein_r_imprisoned:OnDestroy()
    if not IsServer() then return end

    local parent = self:GetParent()
    if IsValid(parent) then
        parent:RemoveNoDraw()
        if not parent:IsAlive() then return end

        local house = self.house
        local pos = IsValid(house) and (house:GetAbsOrigin() + RandomVector(180)) or parent:GetAbsOrigin()
        FindClearSpaceForUnit(parent, pos, true)
    end
end


modifier_epstein_r_diddy_state = class({})

function modifier_epstein_r_diddy_state:IsHidden() return true end
function modifier_epstein_r_diddy_state:IsPurgable() return false end

function modifier_epstein_r_diddy_state:CheckState()
    return {
        [MODIFIER_STATE_INVULNERABLE] = true,
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_DISARMED] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
    }
end

modifier_epstein_r_diddy_ai = class({})

function modifier_epstein_r_diddy_ai:IsHidden() return true end
function modifier_epstein_r_diddy_ai:IsPurgable() return false end

function modifier_epstein_r_diddy_ai:OnCreated(kv)
    if not IsServer() then return end

    self.parent = self:GetParent()
    self.ability = self:GetAbility()
    self.caster = self:GetCaster()
    self.is_pantera = (kv and tonumber(kv.is_pantera) == 1) or (IsValid(self.ability) and self.ability:GetAbilityName() == "epstein_r_pantera") or false

    self.caster_entindex = kv and kv.caster_entindex and tonumber(kv.caster_entindex) or -1

    self.guard_radius = 800
    self.guard_tp_dist = 1000
    self.follow_tp_dist = 2000
    self.follow_dist_min = 300
    self.follow_dist_max = 400

    self.enemy_search_radius = IsValid(self.ability) and self.ability:GetSpecialValueFor("diddy_enemy_search_radius") or 800
    self.oil_interval = math.max(0.3, IsValid(self.ability) and self.ability:GetSpecialValueFor("diddy_oil_cooldown") or 2.0)

    self.oil_aoe = (IsValid(self.ability) and self.ability:GetSpecialValueFor("diddy_oil_aoe")) or 275

    self.oil_duration = (IsValid(self.ability) and self.ability:GetSpecialValueFor("diddy_oil_duration")) or 6
    if self.oil_duration <= 0 then self.oil_duration = 6 end

    self._oil_winding = false
    self._next_order_t = 0
    self._orbit_angle = RandomFloat(0, math.pi * 2)
    self._orbit_dir = (RandomInt(0, 1) == 1) and 1 or -1
    self._next_oil_t = GameRules:GetGameTime()

    self:StartIntervalThink(0.2)
end

local function _Valid(u)
    return u and (not u:IsNull()) and IsValidEntity(u)
end

function modifier_epstein_r_diddy_ai:OnIntervalThink()
    if not IsServer() then return end
    if not _Valid(self.parent) or not self.parent:IsAlive() then self:Destroy(); return end
    if self._oil_winding then return end
    local caster = EntIndexToHScript(self.caster_entindex or -1)
    local now = GameRules:GetGameTime()
    local caster_alive = _Valid(caster) and caster:IsAlive() and (not caster:IsOutOfGame())

    if caster_alive then
        local cpos = caster:GetAbsOrigin()
        local ppos = self.parent:GetAbsOrigin()
        local dist = (cpos - ppos):Length2D()

        if dist > self.follow_tp_dist then
            local dir = caster:GetForwardVector()
            dir.z = 0
            dir = dir:Length2D() > 0.001 and dir:Normalized() or Vector(1, 0, 0)
            local r = RotatePosition(Vector(0,0,0), QAngle(0, RandomInt(-110,110), 0), dir * RandomInt(self.follow_dist_min, self.follow_dist_max))
            local tp = cpos + r
            FindClearSpaceForUnit(self.parent, tp, true)
        else
            if now >= (self._next_order_t or 0) then
                self._next_order_t = now + 0.35

                local owner_dir = caster:GetForwardVector()
                owner_dir.z = 0
                owner_dir = owner_dir:Length2D() > 0.001 and owner_dir:Normalized() or Vector(1, 0, 0)

                local base = owner_dir * RandomInt(self.follow_dist_min, self.follow_dist_max)
                local right = RotatePosition(Vector(0,0,0), QAngle(0, -90, 0), base) + cpos
                local left  = RotatePosition(Vector(0,0,0), QAngle(0,  90, 0), base) + cpos

                if (ppos - right):Length2D() > (ppos - left):Length2D() then
                    self.parent:MoveToPosition(left)
                else
                    self.parent:MoveToPosition(right)
                end
            end
        end
    else
        return
    end

    if now < (self._next_oil_t or 0) then return end

    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        self.parent:GetAbsOrigin(), nil,
        self.enemy_search_radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
        FIND_CLOSEST, false
    )

    if not enemies or #enemies == 0 then return end
    local sortedEnemies = SortUnits_HeroesFirst(enemies)

    local target = sortedEnemies[1]
    if not _Valid(target) or (not target:IsAlive()) or target:IsOutOfGame() then return end

    self._next_oil_t = now + self.oil_interval
    self:BeginOil(target, caster)
end

function modifier_epstein_r_diddy_ai:BeginOil(target, caster)
    if not IsServer() then return end
    if self._oil_winding then return end
    if not _Valid(self.parent) or not self.parent:IsAlive() or not _Valid(caster) then return end

    self._oil_winding = true

    local target_entindex = (_Valid(target) and target:entindex()) or -1
    local fallback_pos = (_Valid(target) and target:GetAbsOrigin()) or self.parent:GetAbsOrigin()
    local caster_entindex = caster:entindex()

    do
        local face_pos = fallback_pos
        if target_entindex ~= -1 then
            local t = EntIndexToHScript(target_entindex)
            if _Valid(t) and t:IsAlive() and (not t:IsOutOfGame()) then
                face_pos = t:GetAbsOrigin()
            end
        end
        self.parent:FaceTowards(face_pos)
    end

    self.parent:StartGesture(ACT_DOTA_CAST_ABILITY_1)

    Timers:CreateTimer(0.25, function()
        if not self or self:IsNull() or not _Valid(self.parent) or not self.parent:IsAlive() then return end

        local c = EntIndexToHScript(caster_entindex)
        if not _Valid(c) or not c:IsAlive() or c:IsOutOfGame() then
            self._oil_winding = false
            self.parent:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
            return
        end

        local pos = fallback_pos
        if target_entindex ~= -1 then
            local t = EntIndexToHScript(target_entindex)
            if _Valid(t) and t:IsAlive() and (not t:IsOutOfGame()) then
                pos = t:GetAbsOrigin()
            end
        end

        self.parent:FaceTowards(pos)
        self:OilAt(pos, c)
        self._oil_winding = false
    end)
end


function modifier_epstein_r_diddy_ai:OilAt(pos, caster)
    if not IsServer() then return end
    if not _Valid(self.parent) or not self.parent:IsAlive() or not _Valid(caster) then return end

    local p = ParticleManager:CreateParticle("particles/units/heroes/hero_batrider/batrider_stickynapalm_impact.vpcf", PATTACH_WORLDORIGIN, self.parent)
	ParticleManager:SetParticleControl(p, 0, pos)
	ParticleManager:SetParticleControl(p, 1, Vector(self.oil_aoe, 0, 0))
	ParticleManager:SetParticleControl(p, 2, self.parent:GetAbsOrigin())
	ParticleManager:ReleaseParticleIndex(p)
    caster:EmitSound("epstein_diddy_oil")
    EmitSoundOnLocationWithCaster(pos, "Hero_Batrider.StickyNapalm.Impact", caster)

    local victims = FindUnitsInRadius(
        caster:GetTeamNumber(), pos, nil, self.oil_aoe,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
        FIND_ANY_ORDER, false
    )

    local ab = IsValid(self.ability) and self.ability or nil
    local oil_mod = RModifier(ab, "diddy_oil", self.is_pantera)
    for _, v in pairs(victims) do
        if _Valid(v) and v:IsAlive() and (not v:IsOutOfGame()) then
            v:AddNewModifier(caster, ab, oil_mod, { duration = self.oil_duration })
        end
    end
end


modifier_epstein_r_diddy_oil = class({})

function modifier_epstein_r_diddy_oil:IsHidden() return false end
function modifier_epstein_r_diddy_oil:IsDebuff() return true end
function modifier_epstein_r_diddy_oil:IsPurgable() return true end

function modifier_epstein_r_diddy_oil:GetStatusEffectName()
    return "particles/status_fx/status_effect_stickynapalm.vpcf"
end

function modifier_epstein_r_diddy_oil:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
    }
end

function modifier_epstein_r_diddy_oil:GetModifierMoveSpeedBonus_Percentage()
    local s = self:GetStackCount() or 0
    return -(self.ms_slow_per_stack or 0) * s
end

function modifier_epstein_r_diddy_oil:GetModifierAttackSpeedBonus_Constant()
    local s = self:GetStackCount() or 0
    return -(self.as_slow_per_stack or 0) * s
end

function modifier_epstein_r_diddy_oil:_ReadSpecials()
    local ability = self:GetAbility()
    self.ability = ability
    self.caster = self:GetCaster()
    local valid_ab = IsValid(ability)

    self.ms_slow_per_stack = (valid_ab and ability:GetSpecialValueFor("diddy_oil_ms_slow")) or self.ms_slow_per_stack or 0
    self.as_slow_per_stack = (valid_ab and ability:GetSpecialValueFor("diddy_oil_as_slow")) or self.as_slow_per_stack or 0
    self.damage_per_stack = (valid_ab and ability:GetSpecialValueFor("diddy_oil_damage")) or self.damage_per_stack or 0
    self.max_stacks = (valid_ab and ability:GetSpecialValueFor("diddy_oil_max_stacks")) or self.max_stacks or 20
end

function modifier_epstein_r_diddy_oil:_EnsureFx()
    if self._fx_applied then return end
    self._fx_applied = true

    local parent = self:GetParent()
    local fx = ParticleManager:CreateParticle("particles/units/heroes/hero_batrider/batrider_stickynapalm_debuff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    self:AddParticle(fx, false, false, -1, false, false)
end

function modifier_epstein_r_diddy_oil:_DealOilDamage(stacks)
    if not IsServer() then return end
    local dmg = (self.damage_per_stack or 0) * (stacks or 0)
    if dmg <= 0 then return end

    local parent = self:GetParent()
    if not parent or parent:IsNull() or not IsValidEntity(parent) or not parent:IsAlive() or parent:IsOutOfGame() then return end

    local attacker = self.caster
    if not attacker or attacker:IsNull() or not IsValidEntity(attacker) then
        attacker = parent
    end

    ApplyDamage({victim = parent, attacker = attacker, ability = IsValid(self.ability) and self.ability or nil, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL})
end

function modifier_epstein_r_diddy_oil:OnCreated()
    self:_ReadSpecials()
    if not IsServer() then return end
    self:SetStackCount(1)
    self:_EnsureFx()
    self:_DealOilDamage(1)
end

function modifier_epstein_r_diddy_oil:OnRefresh()
    self:_ReadSpecials()
    if not IsServer() then return end

    local s = (self:GetStackCount() or 0) + 1
    local cap = self.max_stacks or 0
    if cap > 0 then s = math.min(s, cap) end

    self:SetStackCount(s)
    self:_EnsureFx()
    self:_DealOilDamage(s)
end

modifier_pantera_r_pull = modifier_epstein_r_pull
modifier_pantera_r_grab_warning = modifier_epstein_r_grab_warning
modifier_pantera_r_imprisoned = modifier_epstein_r_imprisoned
modifier_pantera_r_diddy_oil = modifier_epstein_r_diddy_oil
