LinkLuaModifier("modifier_seregga_q_biceps",        "heroes/seregga/seregga_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_seregga_q_aegis",         "heroes/seregga/seregga_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_seregga_q_shard_window",  "heroes/seregga/seregga_q", LUA_MODIFIER_MOTION_NONE)
seregga_q = class({})

local function _ShardMul(unit)
    return (unit and not unit:IsNull() and unit:HasModifier("modifier_seregga_q_shard_window")) and 2 or 1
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

function seregga_q:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_legion_commander.vsndevts", ctx)
    PrecacheResource("soundfile", "soundevents/heroes/seregga_sounds.vsndevts", ctx)
    PrecacheResource("particle", "particles/heroes/seregga/seregga_q_shard_buff.vpcf", ctx)
    PrecacheResource("model", "models/creeps/roshan/aegis.vmdl", ctx)
    PrecacheResource("particle", "particles/items_fx/aegis_respawn.vpcf", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_sven/sven_spell_gods_strength.vpcf", ctx)
    PrecacheResource("particle", "particles/econ/items/centaur/centaur_2022_immortal/centaur_2022_immortal_stampede_cast_crimson.vpcf", ctx)
end

function seregga_q:OnUpgrade()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    if not self._initialized then
        self._initialized = true
        if caster:HasModifier("modifier_seregga_q_aegis") then
            self._mode = "aegis"
            local mod = caster:FindModifierByName("modifier_seregga_q_aegis")
            if mod then mod:ForceRefresh() end
        else
            self._mode = "biceps"
            if not caster:HasModifier("modifier_seregga_q_biceps") then
                caster:AddNewModifier(caster, self, "modifier_seregga_q_biceps", {})
            end
        end
        self:EndCooldown()
        return
    end

    if self._mode == "aegis" then
        local mod = caster:FindModifierByName("modifier_seregga_q_aegis")
        if mod then mod:ForceRefresh() end
    else
        local mod = caster:FindModifierByName("modifier_seregga_q_biceps")
        if mod then mod:ForceRefresh() end
    end
end

function seregga_q:OnUnStolen()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    caster:RemoveModifierByName("modifier_seregga_q_biceps")
    caster:RemoveModifierByName("modifier_seregga_q_aegis")
    caster:RemoveModifierByName("modifier_seregga_q_shard_window")
end

function seregga_q:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasModifier("modifier_seregga_q_aegis") then
        return "seregga_q_aegis"
    end
    return "seregga_q_biceps"
end

function seregga_q:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_NO_TARGET + DOTA_ABILITY_BEHAVIOR_IMMEDIATE
end

function seregga_q:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local mode = self._mode or (caster:HasModifier("modifier_seregga_q_aegis") and "aegis" or "biceps")

    if mode == "biceps" then
        caster:RemoveModifierByName("modifier_seregga_q_biceps")
        caster:AddNewModifier(caster, self, "modifier_seregga_q_aegis", {})
        self._mode = "aegis"
    else
        caster:RemoveModifierByName("modifier_seregga_q_aegis")
        caster:AddNewModifier(caster, self, "modifier_seregga_q_biceps", {})
        self._mode = "biceps"
    end

    if caster:HasShard() then
        local shard_dur = self:GetSpecialValueFor("shard_duration")
        if shard_dur > 0 then
            caster:AddNewModifier(caster, self, "modifier_seregga_q_shard_window", { duration = shard_dur })
        end
    end

    caster:EmitSound("seregga_q")
    self:UseResources(false, false, false, true)
end


modifier_seregga_q_biceps = class({})

function modifier_seregga_q_biceps:IsHidden() return false end
function modifier_seregga_q_biceps:IsPurgable() return false end
function modifier_seregga_q_biceps:RemoveOnDeath() return false end
function modifier_seregga_q_biceps:GetTexture() return "seregga_q_biceps" end

function modifier_seregga_q_biceps:_UpdateValues()
    self.ability = self:GetAbility()
    self.parent  = self:GetParent()
    if not self.ability or self.ability:IsNull() then return end
    self.crit_chance = self.ability:GetSpecialValueFor("biceps_crit_chance")
    self.crit_damage = self.ability:GetSpecialValueFor("biceps_crit_mult")
    self.range_bonus = self.ability:GetSpecialValueFor("biceps_attack_range")
end

function modifier_seregga_q_biceps:OnCreated()
    self:_UpdateValues()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end

    self.pseudoseed = RandomInt(1, 100)
    local origin = self.parent:GetAbsOrigin()
    local p = ParticleManager:CreateParticle("particles/units/heroes/hero_sven/sven_spell_gods_strength.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent)
    ParticleManager:SetParticleControl(p, 0, origin)
    ParticleManager:ReleaseParticleIndex(p)
    local p2 = ParticleManager:CreateParticle("particles/econ/items/centaur/centaur_2022_immortal/centaur_2022_immortal_stampede_cast_crimson.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent)
    ParticleManager:SetParticleControl(p2, 0, origin)
    ParticleManager:ReleaseParticleIndex(p2)
    self:StartIntervalThink(0.5)
end

function modifier_seregga_q_biceps:OnRefresh()
    self:_UpdateValues()
end

function modifier_seregga_q_biceps:OnIntervalThink()
    if not IsServer() then return end

    if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
        self:Destroy()
        return
    end

    if not self.parent:HasAbility("seregga_q") then
        self:Destroy()
        return
    end
end

function modifier_seregga_q_biceps:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_TOOLTIP
    }
end

function modifier_seregga_q_biceps:GetModifierPreAttack_CriticalStrike(params)
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end
    if not self.ability or self.ability:IsNull() then return end
    local chance = self.crit_chance or 0
    if chance <= 0 then return end
    local mul = _ShardMul(self.parent)
    if RollPseudoRandomPercentage(chance, self.pseudoseed or 1, self.parent) then
        return (self.crit_damage or 0) * mul
    end
end

function modifier_seregga_q_biceps:GetModifierAttackRangeBonus()
    local mul = _ShardMul(self.parent)
    return (self.range_bonus or 0) * mul
end

function modifier_seregga_q_biceps:OnTooltip()
    local mul = _ShardMul(self.parent)
    return (self.crit_damage or 0) * mul
end


modifier_seregga_q_aegis = class({})

function modifier_seregga_q_aegis:IsHidden() return false end
function modifier_seregga_q_aegis:IsPurgable() return false end
function modifier_seregga_q_aegis:RemoveOnDeath() return false end
function modifier_seregga_q_aegis:GetTexture() return "seregga_q_aegis" end

function modifier_seregga_q_aegis:_UpdateValues()
    self.ability = self:GetAbility()
    self.parent  = self:GetParent()
    if not self.ability or self.ability:IsNull() then return end

    self.bonus_armor   = self.ability:GetSpecialValueFor("aegis_armor")
    self.reflect_pct   = self.ability:GetSpecialValueFor("aegis_reflect_pct")
    self.status_resist = self.ability:GetSpecialValueFor("aegis_status_resist")
end

function modifier_seregga_q_aegis:OnCreated()
    self:_UpdateValues()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end

    if (not self.parent.aegis) or self.parent.aegis:IsNull() then
        local aegis = SpawnEntityFromTableSynchronous("prop_dynamic", {
            model = "models/creeps/roshan/aegis.vmdl",
        })
        if aegis and not aegis:IsNull() then
            aegis:FollowEntity(self.parent, true)
            aegis:SetParent(self.parent, "attach_attack2")
            aegis:SetLocalOrigin(Vector(0, 0, 0))
            aegis:SetModelScale(0.5)
            self.parent.aegis = aegis
            self.aegis = aegis
        end
    else
        self.aegis = self.parent.aegis
    end

    local origin = self.parent:GetAbsOrigin()
    local p = ParticleManager:CreateParticle("particles/items_fx/aegis_respawn.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent)
    ParticleManager:SetParticleControl(p, 0, origin)
    ParticleManager:SetParticleControl(p, 1, origin)
    ParticleManager:ReleaseParticleIndex(p)
    self:StartIntervalThink(0.5)
end

function modifier_seregga_q_aegis:OnRefresh()
    self:_UpdateValues()
end

function modifier_seregga_q_aegis:OnIntervalThink()
    if not IsServer() then return end

    if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
        self:Destroy()
        return
    end

    if not self.parent:HasAbility("seregga_q") then
        self:Destroy()
        return
    end
end

function modifier_seregga_q_aegis:OnDestroy()
    if not IsServer() then return end
    local prop = self.aegis
    self.aegis = nil
    if self.parent and not self.parent:IsNull() then
        if self.parent.aegis and self.parent.aegis ~= prop then
            _SafeRemoveProp(self.parent.aegis)
        end
        self.parent.aegis = nil
    end
    _SafeRemoveProp(prop)
end

function modifier_seregga_q_aegis:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING,
        MODIFIER_EVENT_ON_TAKEDAMAGE
    }
end

function modifier_seregga_q_aegis:GetModifierPhysicalArmorBonus()
    local mul = _ShardMul(self.parent)
    return (self.bonus_armor or 0) * mul
end

function modifier_seregga_q_aegis:GetModifierStatusResistanceStacking()
    local mul = _ShardMul(self.parent)
    return (self.status_resist or 0) * mul
end

function modifier_seregga_q_aegis:OnTakeDamage(event)
    if not IsServer() then return end
    local parent = self.parent or self:GetParent()
    if not parent or parent:IsNull() then return end
    if event.unit ~= parent then return end
    if not self.ability or self.ability:IsNull() then return end

    local attacker = event.attacker
    if not attacker or attacker:IsNull() or not attacker:IsAlive() then return end
    if attacker:GetTeamNumber() == parent:GetTeamNumber() then return end
    if attacker:IsBuilding() then return end
    if not event.original_damage or event.original_damage <= 0 then return end

    local flags = event.damage_flags or 0
    if bit.band(flags, DOTA_DAMAGE_FLAG_REFLECTION) ~= 0 or bit.band(flags, DOTA_DAMAGE_FLAG_HPLOSS) ~= 0 then
        return
    end

    local mul = _ShardMul(parent)
    local pct = math.max(0, (self.reflect_pct or 0) * mul) * 0.01
    if pct <= 0 then return end

    local dmg = event.original_damage * pct
    ApplyDamage({
        victim = attacker,
        attacker = parent,
        damage = dmg,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self.ability,
        damage_flags = DOTA_DAMAGE_FLAG_REFLECTION + DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION + DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL
    })
end


modifier_seregga_q_shard_window = class({})

function modifier_seregga_q_shard_window:IsHidden() return false end
function modifier_seregga_q_shard_window:IsPurgable() return false end
function modifier_seregga_q_shard_window:RemoveOnDeath() return true end
function modifier_seregga_q_shard_window:GetEffectName() return "particles/heroes/seregga/seregga_q_shard_buff.vpcf" end
function modifier_seregga_q_shard_window:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end

function modifier_seregga_q_shard_window:OnCreated()
    self.ability = self:GetAbility()
    self.parent = self:GetParent()
    if not IsServer() then return end
    self:StartIntervalThink(0.5)
end

function modifier_seregga_q_shard_window:OnRefresh()
    self.ability = self:GetAbility()
    self.parent = self:GetParent()
end

function modifier_seregga_q_shard_window:OnIntervalThink()
    if not IsServer() then return end

    if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
        self:Destroy()
        return
    end

    if not self.parent:HasAbility("seregga_q") then
        self:Destroy()
        return
    end
end