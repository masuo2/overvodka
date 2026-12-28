LinkLuaModifier( "modifier_bratishkin_e_primary", "heroes/bratishkin/bratishkin_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_bratishkin_e_primary_scepter", "heroes/bratishkin/bratishkin_e", LUA_MODIFIER_MOTION_NONE )

local function RemoveKnightWeapon(unit)
    if not unit or unit:IsNull() then return end
    local w = unit.weapon
    unit.weapon = nil
    if w and not w:IsNull() then
        if w.AddEffects then w:AddEffects(EF_NODRAW) end
        Timers:CreateTimer(FrameTime(), function()
            if w and not w:IsNull() then UTIL_Remove(w) end
        end)
    end
end

local function SpawnKnightWeapon(unit)
    if not unit or unit:IsNull() then return end
    RemoveKnightWeapon(unit)
    local weapon = SpawnEntityFromTableSynchronous("prop_dynamic", {model = "models/items/sven/weapon_ruling_sword.vmdl"})
    if weapon and not weapon:IsNull() then
        weapon:FollowEntityMerge(unit, "attach_sword")
        unit.weapon = weapon
    end
end

local function ComputeBonusStats(caster, ability)
    if not caster or caster:IsNull() or not ability or ability:IsNull() then
        return 0, 0
    end
    if not caster.GetPrimaryAttribute then
        return 0, 0
    end
    local bonus_percent = ability:GetSpecialValueFor("att_bonus")
    local primary = caster:GetPrimaryAttribute()
    if primary == DOTA_ATTRIBUTE_STRENGTH and caster.GetBaseStrength then
        return caster:GetBaseStrength() * bonus_percent / 100, 0
    elseif primary == DOTA_ATTRIBUTE_AGILITY and caster.GetBaseAgility then
        return 0, caster:GetBaseAgility() * bonus_percent / 100
    elseif primary == DOTA_ATTRIBUTE_ALL and caster.GetBaseAgility then
        return 0, caster:GetBaseAgility() * bonus_percent * 1.5 / 100
    end
    return 0, 0
end

local function ComputeAttackInterval(unit)
    if not unit or unit:IsNull() then return 1.0 end
    local bat = unit:GetBaseAttackTime(false)
    if not bat or bat <= 0 then
        bat = 1.7
    end
    local aps = unit:GetAttackSpeed(true) / bat
    if not aps or aps <= 0 then
        return 1.0
    end
    return math.max(0.05, 1 / aps)
end

bratishkin_e = class({})

function bratishkin_e:Precache(context)
    PrecacheResource("particle", "particles/econ/items/riki/riki_crownfall_immortal_weapon/riki_crownfall_immortal_tricks_cast.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/riki/riki_crownfall_immortal_weapon/riki_crownfall_immortal_tricks_end.vpcf", context)
    PrecacheResource("particle", "particles/heroes/bratishkin/bratishkin_e_zone.vpcf", context)
    PrecacheResource("particle", "particles/heroes/bratishkin/bratishkin_e_zone_scepter.vpcf", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_riki.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/heroes/bratishkin_sounds.vsndevts", context)
    PrecacheResource("model", "models/bratishkin/box/cardboardbox_lp.vmdl", context)
    PrecacheResource("model", "models/items/sven/weapon_ruling_sword.vmdl", context)
end

function bratishkin_e:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function bratishkin_e:GetCastRange(location, target)
    return self:GetSpecialValueFor("radius")
end

function bratishkin_e:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function bratishkin_e:GetChannelTime()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasScepter() then
        return 0
    else
        return self:GetSpecialValueFor("channel_duration")
    end
end

function bratishkin_e:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local origin = caster:GetAbsOrigin()
    local duration = self:GetSpecialValueFor("channel_duration")
    if caster:HasModifier("modifier_bratishkin_q_base_haste") then
        caster:RemoveModifierByName("modifier_bratishkin_q_base_haste")
    end
    if caster:HasScepter() then
        caster:AddNewModifier(caster, self, "modifier_bratishkin_e_primary_scepter", {duration = duration})
    else
        caster:AddNewModifier(caster, self, "modifier_bratishkin_e_primary", {duration = duration})
    end
    EmitSoundOnLocationWithCaster(origin, "bratishkin_e", caster)
end

function bratishkin_e:OnChannelFinish(interrupted)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    if caster:HasModifier("modifier_bratishkin_e_primary") then
        caster:RemoveModifierByName("modifier_bratishkin_e_primary")
    end
end

modifier_bratishkin_e_primary = class({})

function modifier_bratishkin_e_primary:IsHidden() return true end

function modifier_bratishkin_e_primary:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    if caster:HasModifier("modifier_bratishkin_q_knight") then
        RemoveKnightWeapon(caster)
    end
    self.origin = caster:GetAbsOrigin()
    self.bonus_str, self.bonus_agi = ComputeBonusStats(caster, ability)
    self:SetHasCustomTransmitterData(true)

    parent:EmitSound("Hero_Riki.TricksOfTheTrade")
    local radius = ability:GetSpecialValueFor("radius")
    local cast_particle = ParticleManager:CreateParticle("particles/econ/items/riki/riki_crownfall_immortal_weapon/riki_crownfall_immortal_tricks_cast.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(cast_particle, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(cast_particle)

    local particle = ParticleManager:CreateParticle("particles/heroes/bratishkin/bratishkin_e_zone.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(particle, 1, Vector(radius, 0, radius))
    ParticleManager:SetParticleControl(particle, 2, Vector(radius, 0, radius))
    self:AddParticle(particle, false, false, -1, false, false)

    parent:AddNoDraw()

    self:StartIntervalThink(ComputeAttackInterval(parent))
end

function modifier_bratishkin_e_primary:OnRefresh()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then return end

    self.bonus_str, self.bonus_agi = ComputeBonusStats(caster, ability)
    self:SendBuffRefreshToClients()
    self:StartIntervalThink(ComputeAttackInterval(parent))
end

function modifier_bratishkin_e_primary:AddCustomTransmitterData()
    return {
        bonus_str = self.bonus_str or 0,
        bonus_agi = self.bonus_agi or 0,
    }
end

function modifier_bratishkin_e_primary:HandleCustomTransmitterData(data)
    self.bonus_str = data.bonus_str or 0
    self.bonus_agi = data.bonus_agi or 0
end

function modifier_bratishkin_e_primary:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()

    if caster and not caster:IsNull() and caster:HasModifier("modifier_bratishkin_q_knight") and caster:IsAlive() then
        SpawnKnightWeapon(caster)
    end

    if not parent or parent:IsNull() then return end
    if self.origin and parent:IsAlive() then
        FindClearSpaceForUnit(parent, self.origin, true)
    end
    parent:RemoveNoDraw()
    local particle = ParticleManager:CreateParticle("particles/econ/items/riki/riki_crownfall_immortal_weapon/riki_crownfall_immortal_tricks_end.vpcf", PATTACH_ABSORIGIN, parent)
    ParticleManager:ReleaseParticleIndex(particle)
end

function modifier_bratishkin_e_primary:IsPurgable() return false end

function modifier_bratishkin_e_primary:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
        MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
    }
end

function modifier_bratishkin_e_primary:GetModifierBonusStats_Strength()
    if not IsServer() then
        return self.bonus_str or 0
    end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() or not ability or ability:IsNull() then
        return self.bonus_str or 0
    end
    local bonus_str = ComputeBonusStats(caster, ability)
    return bonus_str
end

function modifier_bratishkin_e_primary:GetModifierBonusStats_Agility()
    if not IsServer() then
        return self.bonus_agi or 0
    end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() or not ability or ability:IsNull() then
        return self.bonus_agi or 0
    end
    local _, bonus_agi = ComputeBonusStats(caster, ability)
    return bonus_agi
end

function modifier_bratishkin_e_primary:GetModifierAttackRangeBonus()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("radius")
end

function modifier_bratishkin_e_primary:CheckState()
    return {
        [MODIFIER_STATE_INVULNERABLE]   = true,
        [MODIFIER_STATE_UNSELECTABLE]   = true,
        [MODIFIER_STATE_OUT_OF_GAME]    = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
    }
end

function modifier_bratishkin_e_primary:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    if self.origin then
        caster:SetAbsOrigin(self.origin)
    end
    local origin = parent:GetAbsOrigin()
    local radius = ability:GetSpecialValueFor("radius")
    local targets = FindUnitsInRadius(caster:GetTeamNumber(), origin, nil, radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
        FIND_ANY_ORDER, false)
    for _, unit in pairs(targets) do
        if not parent or parent:IsNull() or not parent:IsAlive() then break end
        if unit and not unit:IsNull() and unit:IsAlive() and not unit:IsAttackImmune() and caster:CanEntityBeSeenByMyTeam(unit) then
            if parent:IsRangedAttacker() then
                parent:PerformAttack(unit, true, true, true, false, true, false, false)
            else
                parent:PerformAttack(unit, true, true, true, false, false, false, true)
            end
        end
    end
end

modifier_bratishkin_e_primary_scepter = class({})

function modifier_bratishkin_e_primary_scepter:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    if caster:HasModifier("modifier_bratishkin_q_knight") then
        RemoveKnightWeapon(caster)
    end
    self.origin = caster:GetAbsOrigin()
    self.bonus_str, self.bonus_agi = ComputeBonusStats(caster, ability)
    self:SetHasCustomTransmitterData(true)

    parent:EmitSound("Hero_Riki.TricksOfTheTrade")

    local radius = ability:GetSpecialValueFor("radius")
    local cast_particle = ParticleManager:CreateParticle("particles/econ/items/riki/riki_crownfall_immortal_weapon/riki_crownfall_immortal_tricks_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(cast_particle, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(cast_particle)

    local particle = ParticleManager:CreateParticle("particles/heroes/bratishkin/bratishkin_e_zone_scepter.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(particle, 1, Vector(radius, 0, radius))
    ParticleManager:SetParticleControl(particle, 2, Vector(radius, 0, radius))
    self:AddParticle(particle, false, false, -1, false, false)

    local ab_knight = caster:FindAbilityByName("bratishkin_q_knight")
    if ab_knight and not ab_knight:IsNull() then
        ab_knight:SetActivated(false)
    end
    local ab_base = caster:FindAbilityByName("bratishkin_q_base")
    if ab_base and not ab_base:IsNull() then
        ab_base:SetActivated(false)
    end

    self:StartIntervalThink(ComputeAttackInterval(parent))
end

function modifier_bratishkin_e_primary_scepter:OnRefresh()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then return end

    self.bonus_str, self.bonus_agi = ComputeBonusStats(caster, ability)
    self:SendBuffRefreshToClients()
    self:StartIntervalThink(ComputeAttackInterval(parent))
end

function modifier_bratishkin_e_primary_scepter:AddCustomTransmitterData()
    return {
        bonus_str = self.bonus_str or 0,
        bonus_agi = self.bonus_agi or 0,
    }
end

function modifier_bratishkin_e_primary_scepter:HandleCustomTransmitterData(data)
    self.bonus_str = data.bonus_str or 0
    self.bonus_agi = data.bonus_agi or 0
end

function modifier_bratishkin_e_primary_scepter:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()

    if caster and not caster:IsNull() then
        if caster:HasModifier("modifier_bratishkin_q_knight") and caster:IsAlive() then
            SpawnKnightWeapon(caster)
        end
        local ab_knight = caster:FindAbilityByName("bratishkin_q_knight")
        if ab_knight and not ab_knight:IsNull() then
            ab_knight:SetActivated(true)
        end
        local ab_base = caster:FindAbilityByName("bratishkin_q_base")
        if ab_base and not ab_base:IsNull() then
            ab_base:SetActivated(true)
        end
    end

    if not parent or parent:IsNull() then return end
    local particle = ParticleManager:CreateParticle("particles/econ/items/riki/riki_crownfall_immortal_weapon/riki_crownfall_immortal_tricks_end.vpcf", PATTACH_ABSORIGIN, parent)
    ParticleManager:ReleaseParticleIndex(particle)
end

function modifier_bratishkin_e_primary_scepter:IsPurgable() return false end

function modifier_bratishkin_e_primary_scepter:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_MODEL_CHANGE,
        MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
        MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
        MODIFIER_PROPERTY_MOVESPEED_LIMIT,
        MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE
    }
end

function modifier_bratishkin_e_primary_scepter:GetModifierBonusStats_Strength()
    if not IsServer() then
        return self.bonus_str or 0
    end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() or not ability or ability:IsNull() then
        return self.bonus_str or 0
    end
    local bonus_str = ComputeBonusStats(caster, ability)
    return bonus_str
end

function modifier_bratishkin_e_primary_scepter:GetModifierBonusStats_Agility()
    if not IsServer() then
        return self.bonus_agi or 0
    end
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not caster or caster:IsNull() or not ability or ability:IsNull() then
        return self.bonus_agi or 0
    end
    local _, bonus_agi = ComputeBonusStats(caster, ability)
    return bonus_agi
end

function modifier_bratishkin_e_primary_scepter:GetAbsoluteNoDamageMagical()
    return 1
end

function modifier_bratishkin_e_primary_scepter:GetAbsoluteNoDamagePhysical()
    return 1
end

function modifier_bratishkin_e_primary_scepter:GetAbsoluteNoDamagePure()
    return 1
end

function modifier_bratishkin_e_primary_scepter:GetModifierMoveSpeed_Limit()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return nil end
    return ability:GetSpecialValueFor("max_speed")
end

function modifier_bratishkin_e_primary_scepter:GetModifierMoveSpeed_Absolute()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return nil end
    return ability:GetSpecialValueFor("max_speed")
end

function modifier_bratishkin_e_primary_scepter:GetModifierAttackRangeBonus()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("radius")
end

function modifier_bratishkin_e_primary_scepter:GetModifierModelChange()
    return "models/bratishkin/box/cardboardbox_lp.vmdl"
end

function modifier_bratishkin_e_primary_scepter:CheckState()
    return {
        [MODIFIER_STATE_NOT_ON_MINIMAP] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_DISARMED] = true,
        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
        [MODIFIER_STATE_ATTACK_IMMUNE] = true,
        [MODIFIER_STATE_MUTED] = true,
        [MODIFIER_STATE_SILENCED] = true,
    }
end

function modifier_bratishkin_e_primary_scepter:GetModifierMagicalResistanceBonus()
    return 100
end

function modifier_bratishkin_e_primary_scepter:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    local origin = parent:GetAbsOrigin()
    local radius = ability:GetSpecialValueFor("radius")
    local targets = FindUnitsInRadius(caster:GetTeamNumber(), origin, nil, radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
        FIND_ANY_ORDER, false)
    for _, unit in pairs(targets) do
        if not parent or parent:IsNull() or not parent:IsAlive() then break end
        if unit and not unit:IsNull() and unit:IsAlive() and not unit:IsAttackImmune() and caster:CanEntityBeSeenByMyTeam(unit) then
            if parent:IsRangedAttacker() then
                parent:PerformAttack(unit, true, true, true, false, true, false, false)
            else
                parent:PerformAttack(unit, true, true, true, false, false, false, true)
            end
        end
    end
end
