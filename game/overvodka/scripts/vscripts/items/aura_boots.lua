local VladmirAura = require("items/vladmir_aura")

LinkLuaModifier("modifier_item_aura_boots", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_aura_boots_vladmir_aura", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_aura_boots_summon_health", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_aura_boots_active", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_aura_farmer_controller", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_aura_farmer_buff", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_aura_farmer_mark", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_aura_farmer_mark_damage", "items/aura_boots", LUA_MODIFIER_MOTION_NONE)

local FARMER_UNIT_NAME = "npc_aura_farmer"
local FARMER_MODIFIER_SAFETY_DURATION = 10
local AURA_BOOTS_SOUND_COUNT = 5

local function IsOwnedSummon(unit, player_id)
    return unit
        and not unit:IsNull()
        and unit:GetUnitName() ~= FARMER_UNIT_NAME
        and unit:GetPlayerOwnerID() == player_id
        and not unit:IsHero()
        and not unit:IsIllusion()
        and not unit:IsBuilding()
        and not unit:IsWard()
        and not unit:IsOther()
end

local function FindOwnedSummons(owner)
    if not owner or owner:IsNull() then return {} end

    local units = FindUnitsInRadius(
        owner:GetTeamNumber(),
        owner:GetAbsOrigin(),
        nil,
        FIND_UNITS_EVERYWHERE,
        DOTA_UNIT_TARGET_TEAM_FRIENDLY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_PLAYER_CONTROLLED + DOTA_UNIT_TARGET_FLAG_INVULNERABLE,
        FIND_ANY_ORDER,
        false
    )

    local result = {}
    local player_id = owner:GetPlayerOwnerID()
    for _, unit in ipairs(units) do
        if IsOwnedSummon(unit, player_id) then
            table.insert(result, unit)
        end
    end
    return result
end

local function HasOtherModifier(parent, name, current)
    for _, modifier in ipairs(parent:FindAllModifiersByName(name)) do
        if modifier ~= current and not modifier:IsNull() then return true end
    end
    return false
end

item_aura_boots = class({})

function item_aura_boots:GetIntrinsicModifierName()
    return "modifier_item_aura_boots"
end

function item_aura_boots:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    caster:AddNewModifier(caster, self, "modifier_item_aura_boots_active", {
        duration = self:GetSpecialValueFor("active_duration"),
    })

    local sound_index = (caster._aura_boots_sound_index or 0) % AURA_BOOTS_SOUND_COUNT + 1
    caster._aura_boots_sound_index = sound_index
    EmitSoundOn("aura_boots_" .. sound_index, caster)

    local spawn_position = caster:GetAbsOrigin() + RandomVector(RandomInt(200, self:GetSpecialValueFor("farmer_spawn_radius")))
    local farmer = CreateUnitByName(FARMER_UNIT_NAME, spawn_position, true, caster, caster, caster:GetTeamNumber())
    if not farmer then return end

    local p = ParticleManager:CreateParticle("particles/units/heroes/hero_bounty_hunter/aura_farmer_spawn.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(p, 0, spawn_position)
    ParticleManager:SetParticleControl(p, 1, spawn_position)
    ParticleManager:ReleaseParticleIndex(p)

    local p2 = ParticleManager:CreateParticle("particles/items_fx/aoe_item_caster_additive_boots_of_bearing_base.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:SetParticleControl(p2, 1, caster:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(p2)

    farmer:SetOwner(caster)
    FindClearSpaceForUnit(farmer, spawn_position, true)

    local health = math.max(1, math.floor(caster:GetMaxHealth() * self:GetSpecialValueFor("farmer_health_pct") * 0.01))
    farmer:SetBaseMaxHealth(health)
    farmer:SetMaxHealth(health)
    farmer:SetHealth(health)

    farmer:AddNewModifier(caster, self, "modifier_kill", {
        duration = self:GetSpecialValueFor("farmer_duration"),
    })
    farmer:AddNewModifier(caster, self, "modifier_aura_farmer_controller", {})
end

modifier_item_aura_boots = class({})

function modifier_item_aura_boots:IsHidden() return true end
function modifier_item_aura_boots:IsPurgable() return false end
function modifier_item_aura_boots:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end
function modifier_item_aura_boots:IsAuraActiveOnDeath() return false end

function modifier_item_aura_boots:OnCreated()
    if not IsServer() then return end
    self:StartIntervalThink(0.5)
    self:OnIntervalThink()
end

function modifier_item_aura_boots:IsPrimary()
    if not IsServer() then return false end
    return self:GetParent():FindAllModifiersByName("modifier_item_aura_boots")[1] == self
end

function modifier_item_aura_boots:OnIntervalThink()
    if not IsServer() or not self:IsPrimary() then return end

    local parent = self:GetParent()
    for _, unit in ipairs(FindOwnedSummons(parent)) do
        if not unit:HasModifier("modifier_item_aura_boots_summon_health") then
            unit:AddNewModifier(parent, self:GetAbility(), "modifier_item_aura_boots_summon_health", {})
        end
    end
end

function modifier_item_aura_boots:OnDestroy()
    if not IsServer() then return end

    local parent = self:GetParent()
    if HasOtherModifier(parent, "modifier_item_aura_boots", self) then return end

    for _, unit in ipairs(FindOwnedSummons(parent)) do
        unit:RemoveModifierByName("modifier_item_aura_boots_summon_health")
    end
end

function modifier_item_aura_boots:IsAura()
    return self:IsPrimary()
end

function modifier_item_aura_boots:GetAuraRadius()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("aura_radius") or 0
end

function modifier_item_aura_boots:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_item_aura_boots:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_item_aura_boots:GetAuraSearchFlags()
    return DOTA_UNIT_TARGET_FLAG_INVULNERABLE
end

function modifier_item_aura_boots:GetModifierAura()
    return "modifier_item_aura_boots_vladmir_aura"
end

function modifier_item_aura_boots:GetAuraDuration()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("aura_linger") or 0.5
end

function modifier_item_aura_boots:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_UNIQUE,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
        MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
        MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
        MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
    }
end

function modifier_item_aura_boots:GetModifierMoveSpeedBonus_Special_Boots()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_movement_speed") or 0
end

function modifier_item_aura_boots:GetModifierAttackSpeedBonus_Constant()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_attack_speed") or 0
end

function modifier_item_aura_boots:GetModifierPreAttack_BonusDamage()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_damage") or 0
end

function modifier_item_aura_boots:GetModifierBonusStats_Strength()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_all_stats") or 0
end

function modifier_item_aura_boots:GetModifierBonusStats_Agility()
    return self:GetModifierBonusStats_Strength()
end

function modifier_item_aura_boots:GetModifierBonusStats_Intellect()
    return self:GetModifierBonusStats_Strength()
end

function modifier_item_aura_boots:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_armor") or 0
end

function modifier_item_aura_boots:GetModifierConstantManaRegen()
    local ability = self:GetAbility()
    return ability and ability:GetSpecialValueFor("bonus_mana_regen") or 0
end

modifier_item_aura_boots_vladmir_aura = class({})

function modifier_item_aura_boots_vladmir_aura:IsHidden() return false end
function modifier_item_aura_boots_vladmir_aura:IsPurgable() return false end

function modifier_item_aura_boots_vladmir_aura:OnCreated()
    VladmirAura.ReadValues(self)
end

function modifier_item_aura_boots_vladmir_aura:OnRefresh()
    VladmirAura.ReadValues(self)
end

function modifier_item_aura_boots_vladmir_aura:DeclareFunctions()
    return VladmirAura.DeclareFunctions()
end

function modifier_item_aura_boots_vladmir_aura:GetModifierPhysicalArmorBonus()
    return VladmirAura.GetArmor(self, false)
end

function modifier_item_aura_boots_vladmir_aura:GetModifierConstantManaRegen()
    return VladmirAura.GetManaRegen(self, false)
end

function modifier_item_aura_boots_vladmir_aura:GetModifierBaseDamageOutgoing_Percentage()
    return VladmirAura.GetDamage(self, false)
end

function modifier_item_aura_boots_vladmir_aura:OnTakeDamage(params)
    VladmirAura.OnTakeDamage(self, params, false)
end

modifier_item_aura_boots_summon_health = class({})

function modifier_item_aura_boots_summon_health:IsHidden() return true end
function modifier_item_aura_boots_summon_health:IsPurgable() return false end

function modifier_item_aura_boots_summon_health:OnCreated()
    if not IsServer() then return end

    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then
        self:Destroy()
        return
    end

    self.owner_player_id = self:GetCaster():GetPlayerOwnerID()
    self.original_base_max_health = parent:GetBaseMaxHealth()
    self.original_max_health = parent:GetMaxHealth()
    local health_pct = self.original_max_health > 0 and parent:GetHealth() / self.original_max_health or 1
    local multiplier = 1 + ability:GetSpecialValueFor("summon_health_pct") * 0.01
    local new_base_max = math.max(1, math.floor(self.original_base_max_health * multiplier))
    local new_max = math.max(1, math.floor(self.original_max_health * multiplier))

    parent:SetBaseMaxHealth(new_base_max)
    parent:SetMaxHealth(new_max)
    parent:SetHealth(math.max(1, math.floor(new_max * health_pct)))
    self:StartIntervalThink(0.5)
end

function modifier_item_aura_boots_summon_health:OnIntervalThink()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull()
        or not caster:HasModifier("modifier_item_aura_boots")
        or not IsOwnedSummon(self:GetParent(), self.owner_player_id)
    then
        self:Destroy()
    end
end

function modifier_item_aura_boots_summon_health:OnDestroy()
    if not IsServer() then return end

    local parent = self:GetParent()
    if not self.original_base_max_health or not self.original_max_health then return end

    local current_max = parent:GetMaxHealth()
    local health_pct = current_max > 0 and parent:GetHealth() / current_max or 0
    parent:SetBaseMaxHealth(self.original_base_max_health)
    parent:SetMaxHealth(self.original_max_health)
    if parent:IsAlive() then
        parent:SetHealth(math.max(1, math.floor(self.original_max_health * health_pct)))
    end
end

modifier_item_aura_boots_active = class({})

function modifier_item_aura_boots_active:IsPurgable() return false end

function modifier_item_aura_boots_active:OnCreated()
    local ability = self:GetAbility()
    self.movement_speed = ability and ability:GetSpecialValueFor("active_movement_speed") or 0
    if not IsServer() then return end
    local haste_pfx = ParticleManager:CreateParticle("particles/econ/events/fall_2022/phase_boots/phase_boots_fall_2022.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetCaster())
    ParticleManager:SetParticleControl(haste_pfx, 0, self:GetCaster():GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(haste_pfx)
end

function modifier_item_aura_boots_active:DeclareFunctions()
    return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end

function modifier_item_aura_boots_active:GetModifierMoveSpeedBonus_Percentage()
    return self.movement_speed
end

function modifier_item_aura_boots_active:CheckState()
    return { [MODIFIER_STATE_NO_UNIT_COLLISION] = true }
end

modifier_aura_farmer_controller = class({})

function modifier_aura_farmer_controller:IsHidden() return true end
function modifier_aura_farmer_controller:IsPurgable() return false end
function modifier_aura_farmer_controller:IsAura() return true end
function modifier_aura_farmer_controller:RemoveOnDeath() return true end

function modifier_aura_farmer_controller:DeclareFunctions()
    return { MODIFIER_EVENT_ON_DEATH }
end

function modifier_aura_farmer_controller:OnCreated()
    local ability = self:GetAbility()
    local caster = self:GetCaster()
    self.owner_player_id = caster and caster:GetPlayerOwnerID() or -1
    self.aura_radius = ability and ability:GetSpecialValueFor("farmer_aura_radius") or 900
    self.mark_damage = ability and ability:GetSpecialValueFor("farmer_mark_damage") or 30

    if not IsServer() then return end
    self.damage_modifiers = {}
    self:StartIntervalThink(0.25)
    self:OnIntervalThink()
end

function modifier_aura_farmer_controller:GetAuraRadius()
    return self.aura_radius or 900
end

function modifier_aura_farmer_controller:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_aura_farmer_controller:GetAuraSearchType()
    return DOTA_UNIT_TARGET_BASIC
end

function modifier_aura_farmer_controller:GetAuraSearchFlags()
    return DOTA_UNIT_TARGET_FLAG_PLAYER_CONTROLLED + DOTA_UNIT_TARGET_FLAG_INVULNERABLE
end

function modifier_aura_farmer_controller:GetModifierAura()
    return "modifier_aura_farmer_buff"
end

function modifier_aura_farmer_controller:GetAuraDuration()
    return 0.5
end

function modifier_aura_farmer_controller:GetAuraEntityReject(entity)
    return not IsOwnedSummon(entity, self.owner_player_id)
end

function modifier_aura_farmer_controller:FindMarkTarget()
    local parent = self:GetParent()
    local common_flags = DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_NOT_ILLUSIONS

    local heroes = FindUnitsInRadius(
        parent:GetTeamNumber(),
        parent:GetAbsOrigin(),
        nil,
        self.aura_radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        common_flags,
        FIND_CLOSEST,
        false
    )
    if heroes[1] then return heroes[1] end

    local units = FindUnitsInRadius(
        parent:GetTeamNumber(),
        parent:GetAbsOrigin(),
        nil,
        self.aura_radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_BASIC,
        common_flags,
        FIND_CLOSEST,
        false
    )
    for _, unit in ipairs(units) do
        if not unit:IsBuilding() and not unit:IsWard() and not unit:IsOther() then
            return unit
        end
    end
end

function modifier_aura_farmer_controller:RemoveOwnMark()
    if self.mark_modifier and not self.mark_modifier:IsNull() then
        self.mark_modifier:Destroy()
    end
    self.mark_modifier = nil
    self.marked_target = nil
end

function modifier_aura_farmer_controller:RefreshMark(target)
    if self.marked_target ~= target then
        self:RemoveOwnMark()
        self.marked_target = target
    end
    if not target then return end

    if self.mark_modifier and not self.mark_modifier:IsNull() then
        return
    end

    self.mark_modifier = target:AddNewModifier(self:GetParent(), self:GetAbility(), "modifier_aura_farmer_mark", {
        owner_player_id = self.owner_player_id,
    })
end

function modifier_aura_farmer_controller:ApplyDamageModifier(unit)
    local entindex = unit:entindex()
    local tracked_modifier = self.damage_modifiers[entindex]
    if tracked_modifier and not tracked_modifier:IsNull() then return end
    if unit:HasModifier("modifier_aura_farmer_mark_damage") then return end

    self.damage_modifiers[entindex] = unit:AddNewModifier(
        self:GetCaster(),
        self:GetAbility(),
        "modifier_aura_farmer_mark_damage",
        {
            owner_player_id = self.owner_player_id,
            damage_bonus = self.mark_damage,
            farmer_entindex = self:GetParent():entindex(),
        }
    )
end

function modifier_aura_farmer_controller:RemoveDamageModifiers()
    for _, modifier in pairs(self.damage_modifiers or {}) do
        if modifier and not modifier:IsNull() then
            modifier:Destroy()
        end
    end
    self.damage_modifiers = {}
end

function modifier_aura_farmer_controller:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:RemoveOwnMark()
        self:Destroy()
        return
    end

    self:RefreshMark(self:FindMarkTarget())
    local owner = self:GetCaster()
    for _, unit in ipairs(FindOwnedSummons(owner)) do
        self:ApplyDamageModifier(unit)
    end
end

function modifier_aura_farmer_controller:OnDeath(params)
    if not IsServer() or params.unit ~= self:GetParent() then return end
    self:RemoveOwnMark()
    self:Destroy()
end

function modifier_aura_farmer_controller:OnDestroy()
    if not IsServer() then return end
    self:RemoveOwnMark()
    self:RemoveDamageModifiers()
end

modifier_aura_farmer_buff = class({})

function modifier_aura_farmer_buff:IsPurgable() return false end

function modifier_aura_farmer_buff:OnCreated()
    local ability = self:GetAbility()
    self.attack_speed = ability and ability:GetSpecialValueFor("farmer_attack_speed") or 60
    self.movement_speed = ability and ability:GetSpecialValueFor("farmer_movement_speed") or 20
end

function modifier_aura_farmer_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_aura_farmer_buff:GetModifierAttackSpeedBonus_Constant()
    return self.attack_speed
end

function modifier_aura_farmer_buff:GetModifierMoveSpeedBonus_Percentage()
    return self.movement_speed
end

modifier_aura_farmer_mark = class({})

function modifier_aura_farmer_mark:IsDebuff() return true end
function modifier_aura_farmer_mark:IsPurgable() return false end
function modifier_aura_farmer_mark:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_aura_farmer_mark:OnCreated(kv)
    kv = kv or {}
    self.owner_player_id = tonumber(kv.owner_player_id) or -1
    if not IsServer() then return end

    local p = ParticleManager:CreateParticle("particles/items/aura_mark_overhead.vpcf", PATTACH_OVERHEAD_FOLLOW, self:GetParent())
    self:AddParticle(p, false, false, -1, false, true)

    local p2 = ParticleManager:CreateParticle("particles/items/aura_cross.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
    ParticleManager:SetParticleControlEnt(p2, 0, self:GetParent(), PATTACH_POINT_FOLLOW, "attach_hitloc", self:GetParent():GetAbsOrigin(), true)
    self:AddParticle(p2, false, false, -1, false, true)

    local modifier = self
    Timers:CreateTimer(FARMER_MODIFIER_SAFETY_DURATION, function()
        if modifier and not modifier:IsNull() then
            modifier:Destroy()
        end
    end)
end

modifier_aura_farmer_mark_damage = class({})

function modifier_aura_farmer_mark_damage:IsHidden() return true end
function modifier_aura_farmer_mark_damage:IsPurgable() return false end

function modifier_aura_farmer_mark_damage:OnCreated(kv)
    kv = kv or {}
    self.owner_player_id = tonumber(kv.owner_player_id) or -1
    self.damage_bonus = tonumber(kv.damage_bonus) or 0
    self.farmer_entindex = tonumber(kv.farmer_entindex) or -1

    if not IsServer() then return end
    self:StartIntervalThink(0.5)

    local modifier = self
    Timers:CreateTimer(FARMER_MODIFIER_SAFETY_DURATION, function()
        if modifier and not modifier:IsNull() then
            modifier:Destroy()
        end
    end)
end

function modifier_aura_farmer_mark_damage:OnIntervalThink()
    if not IsServer() then return end

    if self.farmer_entindex < 0 then
        self:Destroy()
        return
    end

    local farmer = EntIndexToHScript(self.farmer_entindex)
    if not farmer or farmer:IsNull() or not farmer:IsAlive()
        or not farmer:HasModifier("modifier_aura_farmer_controller")
        or not IsOwnedSummon(self:GetParent(), self.owner_player_id)
    then
        self:Destroy()
    end
end

function modifier_aura_farmer_mark_damage:DeclareFunctions()
    return { MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE }
end

function modifier_aura_farmer_mark_damage:GetModifierTotalDamageOutgoing_Percentage(params)
    if not IsServer() or not params.target or params.target:IsNull() then return 0 end

    local flags = params.damage_flags or 0
    if bit.band(flags, DOTA_DAMAGE_FLAG_REFLECTION) == DOTA_DAMAGE_FLAG_REFLECTION then return 0 end

    for _, modifier in ipairs(params.target:FindAllModifiersByName("modifier_aura_farmer_mark")) do
        if modifier.owner_player_id == self.owner_player_id then
            return self.damage_bonus
        end
    end
    return 0
end
