LinkLuaModifier("modifier_kolibri_w_slow", "heroes/kolibri/kolibri_w", LUA_MODIFIER_MOTION_NONE)

kolibri_w = class({})

function kolibri_w:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/heroes/kolibri_sounds.vsndevts", ctx)
    PrecacheResource("particle", "particles/heroes/kolibri/kolibri_w_land.vpcf", ctx)
    PrecacheResource("particle", "particles/econ/items/beastmaster/bm_weapon_2021/bm_weapon_2021_immortal_hawk_tail.vpcf", ctx)
    PrecacheResource("particle", "particles/econ/items/skywrath_mage/skywrath_arcana/skywrath_arcana_concussive_shot_slow_debuff.vpcf", ctx)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_beastmaster.vsndevts", ctx)
end

function kolibri_w:GetCastRange(vLocation, hTarget)
	if IsClient() then
		return self:GetSpecialValueFor("cast_range")
	end
end

function kolibri_w:GetAOERadius()
    return self:GetSpecialValueFor( "radius" )
end

function kolibri_w:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local point = self:GetCursorPosition()
    local origin = caster:GetAbsOrigin()

    local duration = self:GetSpecialValueFor("fly_time")
    if not duration or duration <= 0 then
        duration = 0.03
    end
    local direction = (point - origin)
    direction.z = 0
    local max_range = self:GetSpecialValueFor("cast_range") + caster:GetCastRangeBonus()
    if direction:Length2D() > max_range then
        direction = direction:Normalized() * max_range
    end

    local distance = direction:Length2D()
    point = origin + direction

    local cached_radius = self:GetSpecialValueFor("radius")
    local cached_damage = self:GetSpecialValueFor("damage")
    local cached_slow_duration = self:GetSpecialValueFor("slow_duration")
    local cached_slow_pct = self:GetSpecialValueFor("slow_pct")
    local cached_slow_as = self:GetSpecialValueFor("slow_as")

    caster:EmitSound("kolibri_w")
    local p = ParticleManager:CreateParticle("particles/econ/items/beastmaster/bm_weapon_2021/bm_weapon_2021_immortal_hawk_tail.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    local arc = caster:AddNewModifier(
        caster, self, "modifier_generic_arc_lua",
        {
            target_x = point.x, target_y = point.y, duration = duration, distance = distance,
            height = 50, start_offset = 0, end_offset = 0, fix_end = 0, fix_duration = 1, 
            fix_height = 0, isStun = 1, isRestricted = 0, isForward = 1, activity = 2,
        }
    )
    if arc and not arc:IsNull() then
        arc:SetEndCallback(function(interrupted)
            if not IsServer() then return end
            if p then
                ParticleManager:DestroyParticle(p, false)
                ParticleManager:ReleaseParticleIndex(p)
                p = nil
            end
            if interrupted then return end
            if not caster or caster:IsNull() or not caster:IsAlive() then return end

            local landing_pos = GetGroundPosition(point, caster)
            GridNav:DestroyTreesAroundPoint(landing_pos, 200, false)
            if caster:GetUnitName() ~= "npc_dota_hero_nyx_assassin" then
                FindClearSpaceForUnit(caster, landing_pos, true)
            end

            caster:EmitSound("Hero_Beastmaster.Hawk.Target")
            local ability_valid = self and not self:IsNull()
            local radius = ability_valid and self:GetSpecialValueFor("radius") or cached_radius
            local damage = ability_valid and self:GetSpecialValueFor("damage") or cached_damage
            local slow_duration = ability_valid and self:GetSpecialValueFor("slow_duration") or cached_slow_duration
            local slow_pct = ability_valid and self:GetSpecialValueFor("slow_pct") or cached_slow_pct
            local slow_as = ability_valid and self:GetSpecialValueFor("slow_as") or cached_slow_as
            local ability_handle = ability_valid and self or nil

            local particle = ParticleManager:CreateParticle("particles/heroes/kolibri/kolibri_w_land.vpcf", PATTACH_WORLDORIGIN, caster)
            ParticleManager:SetParticleControl(particle, 0, Vector(landing_pos.x, landing_pos.y, landing_pos.z))
            ParticleManager:ReleaseParticleIndex(particle)

            local units = FindUnitsInRadius(caster:GetTeamNumber(), landing_pos, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)

            local damage_table = {attacker = caster, ability = ability_handle, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL}
            for _,enemy in ipairs(units) do
                if enemy and not enemy:IsNull() and enemy:IsAlive() then
                    if slow_duration and slow_duration > 0 then
                        enemy:AddNewModifier(caster, ability_handle, "modifier_kolibri_w_slow", {
                            duration = slow_duration * (1 - enemy:GetStatusResistance()),
                            slow_pct = slow_pct,
                            slow_as = slow_as,
                        })
                    end
                    damage_table.victim = enemy
                    ApplyDamage(damage_table)
                end
            end
        end)
    else
        if p then
            ParticleManager:DestroyParticle(p, false)
            ParticleManager:ReleaseParticleIndex(p)
            p = nil
        end
    end
end

modifier_kolibri_w_slow = class({})

function modifier_kolibri_w_slow:IsHidden() return false end
function modifier_kolibri_w_slow:IsPurgable() return true end
function modifier_kolibri_w_slow:GetEffectName() return "particles/econ/items/skywrath_mage/skywrath_arcana/skywrath_arcana_concussive_shot_slow_debuff.vpcf" end

function modifier_kolibri_w_slow:OnCreated(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.slow_pct = ability:GetSpecialValueFor("slow_pct")
        self.slow_as = ability:GetSpecialValueFor("slow_as")
    elseif IsServer() and kv then
        self.slow_pct = tonumber(kv.slow_pct) or 0
        self.slow_as = tonumber(kv.slow_as) or 0
    end
end

function modifier_kolibri_w_slow:OnRefresh(kv)
    self:OnCreated(kv)
end

function modifier_kolibri_w_slow:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
    }
end

function modifier_kolibri_w_slow:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("slow_pct")
    end
    return self.slow_pct or 0
end

function modifier_kolibri_w_slow:GetModifierAttackSpeedBonus_Constant()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("slow_as")
    end
    return self.slow_as or 0
end