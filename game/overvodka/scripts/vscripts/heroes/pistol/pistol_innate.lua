LinkLuaModifier("modifier_pistol_innate", "heroes/pistol/pistol_innate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pistol_innate_shield", "heroes/pistol/pistol_innate", LUA_MODIFIER_MOTION_NONE)

pistol_innate = class({})

function pistol_innate:Precache(ctx)
    PrecacheResource("particle", "particles/heroes/pistol/pistol_innate_shield.vpcf", ctx)
    PrecacheResource("soundfile", "soundevents/heroes/pistol_sounds.vsndevts", ctx)
end

function pistol_innate:GetIntrinsicModifierName()
    return "modifier_pistol_innate"
end

local function GetMainHero(unit)
    if not unit or unit:IsNull() then return nil end

    local pid = unit:GetPlayerOwnerID()
    if pid ~= nil and pid ~= -1 then
        local hero = PlayerResource:GetSelectedHeroEntity(pid)
        if hero and not hero:IsNull() then
            return hero
        end
    end

    return nil
end

local function GetControllingEnemyHero(attacker)
    if not attacker or attacker:IsNull() then return nil end

    if attacker:IsRealHero() then
        return attacker
    end

    return GetMainHero(attacker)
end

modifier_pistol_innate = class({})

function modifier_pistol_innate:IsHidden() return self:GetStackCount() == 0 end
function modifier_pistol_innate:IsPurgable() return false end
function modifier_pistol_innate:RemoveOnDeath() return false end

function modifier_pistol_innate:OnCreated()
    self.ability = self:GetAbility()
    self.parent = self:GetParent()

    if not IsServer() then return end

    self._damage_accum = self._damage_accum or 0
    self._weapon_hidden = false
    self._last_weapon = nil

    if not self.parent or self.parent:IsNull() then return end

    if self.parent:IsIllusion() then
        self:SyncFromOwner()
    end

    if self.parent:GetUnitName() == "npc_dota_hero_slardar" or self.parent:IsIllusion() then
        self:StartIntervalThink(0.15)
    end
end

function modifier_pistol_innate:OnRefresh()
    self.ability = self:GetAbility()
    self.parent = self:GetParent()
end

function modifier_pistol_innate:_IsOriginalModelNow()
    if not self.parent or self.parent:IsNull() then return false end
    return (self.parent:GetModelName() == "models/pistoletov/alexpistol.vmdl" and (not self.parent:HasModifier("modifier_pistol_w_active")))
end

function modifier_pistol_innate:_GetValidWeapon()
    if not self.parent or self.parent:IsNull() then return nil end
    local weapon = self.parent.weapon
    if weapon and IsValidEntity(weapon) and not weapon:IsNull() then
        return weapon
    end
    return nil
end

function modifier_pistol_innate:_HideWeapon(weapon)
    if not IsServer() then return end
    weapon = weapon or self:_GetValidWeapon()
    if weapon then
        weapon:SetModelScale(0)
        weapon:SetParent(self.parent, "attach_hitloc")
    end
end

function modifier_pistol_innate:_ShowWeapon(weapon)
    if not IsServer() then return end
    weapon = weapon or self:_GetValidWeapon()
    if weapon then
        weapon:SetModelScale(0.5)
        weapon:SetParent(self.parent, "attach_sword")
        weapon:SetLocalOrigin(Vector(0, 0, 0))
        weapon:SetLocalAngles(0, 0, 0)
    end
end

function modifier_pistol_innate:OnIntervalThink()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then
        self:StartIntervalThink(-1)
        return
    end

    if self.parent:IsIllusion() then
        self:SyncFromOwner()
    end

    if self.parent:GetUnitName() ~= "npc_dota_hero_slardar" then
        if not self.parent:IsIllusion() then
            self:StartIntervalThink(-1)
        end
        return
    end

    local weapon = self:_GetValidWeapon()
    local weapon_changed = (weapon ~= self._last_weapon)
    self._last_weapon = weapon

    local is_original = self:_IsOriginalModelNow()

    if not is_original then
        if (not self._weapon_hidden) or weapon_changed then
            self._weapon_hidden = true
            self:_HideWeapon(weapon)
        end
        return
    end

    if self._weapon_hidden then
        self._weapon_hidden = false
        self:_ShowWeapon(weapon)
    end
end

function modifier_pistol_innate:SyncFromOwner()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then return end
    if not self.parent:IsIllusion() then return end

    local hero = GetMainHero(self.parent)
    if not hero or hero:IsNull() then return end

    local mod = hero:FindModifierByName("modifier_pistol_innate")
    if mod and not mod:IsNull() then
        self:SetStackCount(mod:GetStackCount())
    else
        self:SetStackCount(0)
    end
end

function modifier_pistol_innate:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_TAKEDAMAGE,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
    }
end

function modifier_pistol_innate:GetModifierPhysicalArmorBonus()
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:PassivesDisabled() then return 0 end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return (self:GetStackCount() or 0) * ability:GetSpecialValueFor("armor_per_charge")
end

function modifier_pistol_innate:GetModifierConstantHealthRegen()
    local parent = self:GetParent()
    if not parent or parent:IsNull() or parent:PassivesDisabled() then return 0 end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return (self:GetStackCount() or 0) * ability:GetSpecialValueFor("regen_per_charge")
end

function modifier_pistol_innate:OnTakeDamage(params)
    if not IsServer() then return end

    local parent = self.parent
    if not parent or parent:IsNull() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return end
    if parent:PassivesDisabled() then return end
    if parent:IsIllusion() then return end
    if params.unit ~= parent then return end
    local attacker = params.attacker
    if not attacker or attacker:IsNull() then return end
    if attacker.IsBuilding and attacker:IsBuilding() then return end
    if attacker:GetTeamNumber() == DOTA_TEAM_NEUTRALS then return end

    local flags = params.damage_flags or 0
    if bit.band(flags, DOTA_DAMAGE_FLAG_REFLECTION) == DOTA_DAMAGE_FLAG_REFLECTION then return end
    if bit.band(flags, DOTA_DAMAGE_FLAG_HPLOSS) == DOTA_DAMAGE_FLAG_HPLOSS then return end

    local controlling_hero = GetControllingEnemyHero(attacker)
    if not controlling_hero or controlling_hero:IsNull() then return end

    if controlling_hero:GetTeamNumber() == parent:GetTeamNumber() then return end

    local dmg = params.damage or 0
    if dmg <= 0 then return end

    self._damage_accum = (self._damage_accum or 0) + dmg

    local step = math.max(1, ability:GetSpecialValueFor("damage_per_charge"))

    if self._damage_accum >= step then
        local add = math.floor(self._damage_accum / step)
        self._damage_accum = self._damage_accum - add * step
        self:SetStackCount((self:GetStackCount() or 0) + add)
        parent:EmitSound("pistol_innate")
        local duration = ability:GetSpecialValueFor("shield_duration")
        if duration > 0 and parent:IsAlive() then
            parent:AddNewModifier(parent, ability, "modifier_pistol_innate_shield", {duration = duration})
        end
    end
end


modifier_pistol_innate_shield = class({})

function modifier_pistol_innate_shield:IsHidden() return false end
function modifier_pistol_innate_shield:IsPurgable() return true end

function modifier_pistol_innate_shield:OnCreated()
    local ability = self:GetAbility()
    self.shield_pct = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("shield_pct") or 0

    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local p = ParticleManager:CreateParticle("particles/heroes/pistol/pistol_innate_shield.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    self:AddParticle(p, false, false, -1, false, false)
end

function modifier_pistol_innate_shield:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.shield_pct = ability:GetSpecialValueFor("shield_pct")
    end
end

function modifier_pistol_innate_shield:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE
    }
end

function modifier_pistol_innate_shield:GetModifierIncomingDamage_Percentage()
    return -(self.shield_pct or 0)
end