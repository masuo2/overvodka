LinkLuaModifier( "modifier_azazin_w", "heroes/azazin/azazin_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_azazin_w_target", "heroes/azazin/azazin_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_azazin_w_root", "heroes/azazin/azazin_w", LUA_MODIFIER_MOTION_NONE )

azazin_w = class({})

function azazin_w:Precache(context)
    PrecacheResource("particle", "particles/econ/items/earthshaker/earthshaker_arcana/earthshaker_arcana_spawn.vpcf", context)
    PrecacheResource("particle", "particles/heroes/azazin/azazin_w_pulse.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/earthshaker/earthshaker_arcana/earthshaker_arcana_death.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/hoodwink/hoodwink_2022_taunt/hoodwink_2022_taunt_blossom_music_notes.vpcf", context)
    PrecacheResource("particle", "particles/heroes/azazin/azazin_w_root_debuff.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/azazin_sounds.vsndevts", context)
end

function azazin_w:GetAOERadius()
    return self:GetSpecialValueFor( "radius" )
end

function azazin_w:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    local point = self:GetCursorPosition()
    local taunt = CreateUnitByName("npc_dota_azazin_clone", point, false, caster, caster, caster:GetTeamNumber())
    if not taunt or taunt:IsNull() then return end
    local playerID = caster.GetPlayerOwnerID and caster:GetPlayerOwnerID() or -1
    if playerID and playerID >= 0 then
        taunt:SetControllableByPlayer(playerID, true)
    end
    taunt:SetOwner(caster)
    taunt:AddNewModifier(caster, self, "modifier_azazin_w", {})
    taunt:AddNewModifier(caster, self, "modifier_kill", { duration = duration })

    local particle = ParticleManager:CreateParticle("particles/econ/items/earthshaker/earthshaker_arcana/earthshaker_arcana_spawn.vpcf", PATTACH_ABSORIGIN_FOLLOW, taunt)
    ParticleManager:SetParticleControl(particle, 0, taunt:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(particle)
    if not global_sounds_muted then
        taunt:EmitSound("azazin_w")
    end
    local radius = self:GetSpecialValueFor("radius")
    local root_duration = self:GetSpecialValueFor("root_duration")
    if root_duration > 0 then
        local targets = FindUnitsInRadius(caster:GetTeamNumber(), point, nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, 0, 0, false)
        for _, unit in pairs(targets) do
            if unit and not unit:IsNull() and unit:IsAlive() then
                unit:AddNewModifier(caster, self, "modifier_azazin_w_root", { duration = root_duration * (1 - unit:GetStatusResistance()) })
            end
        end
    end
end

modifier_azazin_w = class({})

function modifier_azazin_w:IsHidden() return true end
function modifier_azazin_w:IsPurgable() return false end

function modifier_azazin_w:OnCreated()
    if not IsServer() then return end
    self.time = 0
    self.taunt_started = false
    self.radius = 450
    self.damage = 0
    self.heal_reduction = 0
    self.disarm = 0
    self:CacheAbilityValues()
    self:StartIntervalThink(0.5)
    self:OnIntervalThink()
end

function modifier_azazin_w:CacheAbilityValues()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return end
    self.radius = ability:GetSpecialValueFor("radius")
    self.damage = ability:GetSpecialValueFor("damage")
    self.heal_reduction = ability:GetSpecialValueFor("heal_reduction")
    self.disarm = ability:GetSpecialValueFor("disarm")
end

function modifier_azazin_w:CheckState()
    return 
    {
        [MODIFIER_STATE_NO_HEALTH_BAR] = true,
        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
        [MODIFIER_STATE_UNSELECTABLE] = true,
        [MODIFIER_STATE_INVULNERABLE] = true,
    }
end

function modifier_azazin_w:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,        
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
        MODIFIER_PROPERTY_DISABLE_HEALING,
    }
end

function modifier_azazin_w:GetAbsoluteNoDamageMagical()
    return 1
end

function modifier_azazin_w:GetAbsoluteNoDamagePhysical()
    return 1
end

function modifier_azazin_w:GetAbsoluteNoDamagePure()
    return 1
end

function modifier_azazin_w:GetDisableHealing()
    return 1
end

function modifier_azazin_w:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:StartIntervalThink(-1)
        return
    end
    self:CacheAbilityValues()
    self.time = self.time + 0.5
    if not self.taunt_started and self.time >= 1.0 then
        self.taunt_started = true
        parent:StartGesture(ACT_DOTA_TAUNT)
    end
    local ability = self:GetAbility()
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    local caster = self:GetCaster()
    local attacker = (caster and not caster:IsNull()) and caster or parent
    local caster_particle = ParticleManager:CreateParticle("particles/heroes/azazin/azazin_w_pulse.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:ReleaseParticleIndex(caster_particle)
    local targets = FindUnitsInRadius(parent:GetTeamNumber(), parent:GetAbsOrigin(), nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, 0, FIND_ANY_ORDER, false)
    local damage_table = {
        attacker = attacker,
        damage = self.damage * 0.5,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = valid_ability,
    }
    local target_kv = {
        duration = 1,
        heal_reduction = self.heal_reduction,
        disarm = self.disarm,
    }
    for _, unit in pairs(targets) do
        if unit and not unit:IsNull() and unit:IsAlive() then
            unit:AddNewModifier(parent, valid_ability, "modifier_azazin_w_target", target_kv)
            damage_table.victim = unit
            ApplyDamage(damage_table)
        end
    end
end

function modifier_azazin_w:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local pos = parent:GetAbsOrigin()
    self.tauntdeath = ParticleManager:CreateParticle("particles/econ/items/earthshaker/earthshaker_arcana/earthshaker_arcana_death.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(self.tauntdeath, 0, pos)
    ParticleManager:SetParticleControl(self.tauntdeath, 1, pos)
    ParticleManager:ReleaseParticleIndex(self.tauntdeath)
end

function modifier_azazin_w:GetEffectName()
    return "particles/econ/items/hoodwink/hoodwink_2022_taunt/hoodwink_2022_taunt_blossom_music_notes.vpcf"
end

function modifier_azazin_w:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end

modifier_azazin_w_target = class({})

function modifier_azazin_w_target:IsHidden() return true end
function modifier_azazin_w_target:IsPurgable() return false end

function modifier_azazin_w_target:OnCreated(kv)
    self:UpdateValues(kv)
    if IsServer() then
        local parent = self:GetParent()
        if parent and not parent:IsNull() and parent:HasInventory() then
            self:StartIntervalThink(0.1)
        end
    end
end

function modifier_azazin_w_target:OnRefresh(kv)
    self:UpdateValues(kv)
end

function modifier_azazin_w_target:UpdateValues(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.heal_reduction = ability:GetSpecialValueFor("heal_reduction")
        self.talent = ability:GetSpecialValueFor("disarm") == 1
    else
        self.heal_reduction = (kv and tonumber(kv.heal_reduction)) or self.heal_reduction or 0
        self.talent = (kv and tonumber(kv.disarm) == 1) or self.talent or false
    end
end

function modifier_azazin_w_target:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if parent:IsDebuffImmune() or parent:IsMagicImmune() then return end
    if not parent:HasInventory() then
        self:StartIntervalThink(-1)
        return
    end
    for i = 5, 1, -1 do
        local j = RandomInt(0, i)
        if i ~= j and (parent:GetItemInSlot(i) ~= nil or parent:GetItemInSlot(j) ~= nil) then
            parent:SwapItems(i, j)
        end
    end
end

function modifier_azazin_w_target:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET,
        MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE,
        MODIFIER_PROPERTY_LIFESTEAL_AMPLIFY_PERCENTAGE,
        MODIFIER_PROPERTY_SPELL_LIFESTEAL_AMPLIFY_PERCENTAGE,
    }
end

function modifier_azazin_w_target:GetModifierHealAmplify_PercentageTarget()
    return -(self.heal_reduction or 0)
end

function modifier_azazin_w_target:GetModifierHPRegenAmplify_Percentage()
    return -(self.heal_reduction or 0)
end

function modifier_azazin_w_target:GetModifierLifestealRegenAmplify_Percentage()
    return -(self.heal_reduction or 0)
end

function modifier_azazin_w_target:GetModifierSpellLifestealRegenAmplify_Percentage()
    return -(self.heal_reduction or 0)
end

function modifier_azazin_w_target:CheckState()
    return {
        [MODIFIER_STATE_SILENCED] = self.talent == true
    }
end

modifier_azazin_w_root = class({})

function modifier_azazin_w_root:IsHidden() return false end
function modifier_azazin_w_root:IsDebuff() return true end
function modifier_azazin_w_root:IsPurgable() return true end

function modifier_azazin_w_root:CheckState()
    return {
        [MODIFIER_STATE_ROOTED] = true
    }
end

function modifier_azazin_w_root:GetEffectName()
    return "particles/heroes/azazin/azazin_w_root_debuff.vpcf"
end

function modifier_azazin_w_root:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end