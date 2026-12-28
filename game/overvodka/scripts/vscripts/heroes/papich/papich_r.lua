LinkLuaModifier("modifier_papich_r", "heroes/papich/papich_r", LUA_MODIFIER_MOTION_NONE)

papich_r = class({})

local papich_clone_abilities = {
    [0] = { ability = "papich_q_clone" },
    [1] = { ability = "papich_w_clone" },
    [2] = { ability = "papich_maniac" },
    [3] = { ability = "papich_innate" },
    [5] = { ability = "papich_e_clone" },
}

local function EnsureAbility(unit, abilityName)
    local ability = unit:FindAbilityByName(abilityName)
    if ability and not ability:IsNull() then
        return ability
    end

    ability = unit:AddAbility(abilityName)
    if ability and not ability:IsNull() then
        ability:SetStolen(false)
        ability:SetHidden(false)
    end

    return ability
end

local function MoveAbilityToIndex(unit, abilityName, targetIndex)
    local desiredAbility = EnsureAbility(unit, abilityName)
    if not desiredAbility or desiredAbility:IsNull() then
        return
    end

    local currentAbility = unit:GetAbilityByIndex(targetIndex)
    if currentAbility == desiredAbility then
        desiredAbility:SetActivated(true)
        return
    end

    if currentAbility and not currentAbility:IsNull() then
        unit:SwapAbilities(currentAbility:GetAbilityName(), abilityName, false, true)
    else
        desiredAbility:SetActivated(true)
    end
end

local function ConfigurePapichCloneAbilities(clone, ability)
    for slotIndex = 0, 5 do
        local layoutInfo = papich_clone_abilities[slotIndex]
        if layoutInfo then
            MoveAbilityToIndex(clone, layoutInfo.ability, slotIndex)
        end
    end

    for _, layoutInfo in pairs(papich_clone_abilities) do
        local cloneAbility = EnsureAbility(clone, layoutInfo.ability)
        if cloneAbility and not cloneAbility:IsNull() then
            local maxLvl = cloneAbility:GetMaxLevel()
            local lvl = maxLvl and maxLvl > 0 and math.min(ability:GetLevel(), maxLvl) or ability:GetLevel()
            cloneAbility:SetLevel(lvl)
        end
    end

    local innate = clone:FindAbilityByName("papich_innate")
    if innate and not innate:IsNull() then
        innate:SetActivated(ability:GetSpecialValueFor("innate_activated") == 1)
    end
end

function papich_r:Precache(context)
    PrecacheResource( "soundfile", "soundevents/heroes/papich_sounds.vsndevts", context )
    PrecacheResource( "model", "models/arthas/papich_maniac.vmdl", context )
    PrecacheResource( "particle", "particles/econ/items/vengeful/vengeful_arcana/vengeful_arcana_nether_swap_v3_explosion.vpcf", context )
    PrecacheResource( "particle", "particles/econ/items/pudge/hungry_clown/hungry_clown_rot_dark.vpcf", context)
end

function papich_r:OnAbilityPhaseStart()
    if IsServer() then
        EmitSoundOn("papich_r_appear", self:GetCaster())
    end
    return true
end
function papich_r:OnAbilityPhaseInterrupted()
    if IsServer() then
        StopSoundOn("papich_r_appear", self:GetCaster())
    end
end

function papich_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if IsValid(self.knight) then
        self.knight:RemoveModifierByName("modifier_papich_r")
    end
    if IsValid(caster) then
        local spawn_point = self:GetCursorPosition()
        local knight = CreateUnitByName( caster:GetUnitName(), spawn_point, true, caster, caster, caster:GetTeamNumber() )
        if IsValid(knight) then
            self.knight = knight
            knight:AddNewModifier(caster, self, "modifier_papich_r", {duration = self:GetSpecialValueFor("duration")})
            knight:SetUnitCanRespawn(true)
            knight:SetRespawnsDisabled(true)
            knight:RemoveModifierByName("modifier_fountain_invulnerability")
            knight.IsRealHero = function() return true end
            knight.IsMainHero = function() return false end
            knight.IsTempestDouble = function() return true end
            knight:SetControllableByPlayer(caster:GetPlayerOwnerID(), true)
            knight:SetRenderColor(85, 85, 85)
            knight:SetAbilityPoints(0)
            knight:SetAttackCapability( DOTA_UNIT_CAP_MELEE_ATTACK )
            knight:SetPlayerID(caster:GetPlayerOwnerID())
            knight:SetCanSellItems(false)
            knight:StartGesture(ACT_DOTA_SPAWN)
            local particle = ParticleManager:CreateParticle( "particles/econ/items/vengeful/vengeful_arcana/vengeful_arcana_nether_swap_v3_explosion.vpcf", PATTACH_ABSORIGIN_FOLLOW, knight )
            ParticleManager:SetParticleControlEnt(particle, 0, knight, PATTACH_ABSORIGIN_FOLLOW, "attach_hitloc", knight:GetAbsOrigin(), true)
            ParticleManager:ReleaseParticleIndex(particle)

            local copy_slots = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 16 }
            for _, itemSlot in ipairs(copy_slots) do
                local itemName = caster:GetItemInSlot(itemSlot)
                if IsValid(itemName) then
                    local name = itemName:GetName()
                    if name ~= "item_tpscroll" and name ~= "item_rapier" and name ~= "item_ward_dispenser" and name ~= "item_gem" and name ~= "item_refresher" and name ~= "item_lesh" and name ~= "item_moon_shard" and name ~= "item_hand_of_midas" and name ~= "item_bablokrad" and itemName:IsPermanent() then
                        local newItem = CreateItem(name, nil, nil)
                        if IsValid(newItem) then
                            local added = knight:AddItem(newItem)
                            if IsValid(added) then
                                if itemName:GetCurrentCharges() > 0 then
                                    added:SetCurrentCharges(itemName:GetCurrentCharges())
                                end
                                if added:GetItemSlot() ~= itemSlot then
                                    knight:SwapItems(added:GetItemSlot(), itemSlot)
                                end
                                added:SetSellable(false)
                                added:SetDroppable(false)
                                added:SetShareability( ITEM_FULLY_SHAREABLE )
                                added:SetPurchaser( nil )
                            elseif IsValid(newItem) then
                                UTIL_Remove(newItem)
                            end
                        end
                    end
                end
            end
            knight:SetHasInventory(false)
            Timers:CreateTimer(FrameTime(), function()
                if not IsValid(knight) then return end
                for i = 0, DOTA_ITEM_MAX - 1 do
                    local item = knight:GetItemInSlot(i)
                    if IsValid(item) and item:GetName() == "item_tpscroll" then
                        knight:RemoveItem(item)
                    end
                end
            end)
            while knight:GetLevel() < caster:GetLevel() do
                local prev = knight:GetLevel()
                knight:HeroLevelUp( false )
                knight:SetAbilityPoints(0)
                if knight:GetLevel() <= prev then break end
            end
            ConfigurePapichCloneAbilities(knight, self)
            knight:CalculateStatBonus(true)
        end
    end
end


modifier_papich_r = class({})

function modifier_papich_r:IsPurgable() return false end
function modifier_papich_r:IsPurgeException() return false end

function modifier_papich_r:OnCreated()
    if not IsServer() then return end
    self:GetParent():EmitSound("papich_r_spawn")
    local particle_ambient = ParticleManager:CreateParticle( "particles/econ/items/pudge/hungry_clown/hungry_clown_rot_dark.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent() )
    self:AddParticle(particle_ambient, false, false, -1, false, false)
    self.check_interval = 0.1

    if IsServer() then
        self:StartIntervalThink(self.check_interval)
    end
end

function modifier_papich_r:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent) or not IsValid(caster) then
        self:Destroy()
        return
    end
    local current_health = parent:GetHealth()
    local max_health = parent:GetMaxHealth()
    local health_threshold = max_health * 0.01
    if current_health <= health_threshold then
        self:Destroy()
    end
end
function modifier_papich_r:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE,
        MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
        MODIFIER_PROPERTY_LIFETIME_FRACTION,
        MODIFIER_PROPERTY_MIN_HEALTH,
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
        MODIFIER_PROPERTY_MODEL_CHANGE,
        MODIFIER_PROPERTY_MODEL_SCALE,
        MODIFIER_PROPERTY_TRANSLATE_ATTACK_SOUND,
    }
end

function modifier_papich_r:GetAttackSound()
    return "fof"
end

function modifier_papich_r:GetModifierModelChange()
    return "models/arthas/papich_maniac.vmdl"
end

function modifier_papich_r:GetModifierModelScale()
    return 10
end

function modifier_papich_r:GetModifierAttackRangeBonus()
    return -350
end

function modifier_papich_r:GetModifierIncomingDamage_Percentage()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("incoming_damage") - 100
end

function modifier_papich_r:GetModifierTotalDamageOutgoing_Percentage()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("outgoing_damage") - 100
end

function modifier_papich_r:GetUnitLifetimeFraction( params )
	local dur = self:GetDuration()
	if not dur or dur <= 0 then return 0 end
	return math.max(0, ( self:GetDieTime() - GameRules:GetGameTime() ) / dur)
end

function modifier_papich_r:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if IsValid(ability) and ability.knight == parent then
        ability.knight = nil
    end
    if not IsValid(parent) then return end

    local pos = parent:GetAbsOrigin()
    EmitSoundOnLocationWithCaster(pos, "papich_r_end", IsValid(self:GetCaster()) and self:GetCaster() or parent)
    local particle_target = ParticleManager:CreateParticle( "particles/econ/items/vengeful/vengeful_arcana/vengeful_arcana_nether_swap_v3_explosion.vpcf", PATTACH_WORLDORIGIN, nil )
    ParticleManager:SetParticleControl(particle_target, 0, pos)
    ParticleManager:ReleaseParticleIndex(particle_target)

    parent:Stop()
    parent:AddNoDraw()

    for _, mod in pairs(parent:FindAllModifiers()) do
        if mod and not mod:IsNull() and mod ~= self then
            mod:Destroy()
        end
    end

    local units = FindUnitsInRadius( parent:GetTeamNumber(), pos, nil, -1, DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_HERO, DOTA_UNIT_TARGET_FLAG_INVULNERABLE + DOTA_UNIT_TARGET_FLAG_OUT_OF_WORLD + DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, 0, false )
    for _, unit in pairs(units) do
        if IsValid(unit) and unit ~= parent and unit:IsRealHero() and not unit:IsTempestDouble() then
            for _, mod in pairs(unit:FindAllModifiers()) do
                if mod and not mod:IsNull() and mod:GetCaster() == parent then
                    mod:Destroy()
                end
            end
        end
    end

    for i = 0, DOTA_ITEM_MAX - 1 do
        local item = parent:GetItemInSlot(i)
        if IsValid(item) then
            parent:RemoveItem(item)
        end
    end

    Timers:CreateTimer(FrameTime(), function()
        if IsValid(parent) then
            UTIL_Remove(parent)
        end
    end)
end

function modifier_papich_r:GetMinHealth()
    return 1
end