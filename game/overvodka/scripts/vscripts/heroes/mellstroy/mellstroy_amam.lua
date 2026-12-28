LinkLuaModifier("modifier_mell_amam", "heroes/mellstroy/mellstroy_amam", LUA_MODIFIER_MOTION_NONE)

mellstroy_amam = class({})

local function GetAmamamSoundName(caster)
    if caster and not caster:IsNull() and caster:HasModifier("modifier_overvodka_store_skin_14") then
        return "amamam_arcana"
    end

    return "amamam"
end

function mellstroy_amam:Precache(context)
    PrecacheResource( "particle", "particles/heroes/mellstroy/mellstroy_amam_impact.vpcf", context)
    PrecacheResource( "particle", "particles/mellstroy_arcana/mellstroy_amam.vpcf", context)
    PrecacheResource( "soundfile", "soundevents/heroes/mellstroy_sounds.vsndevts", context)
end

function mellstroy_amam:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
        return "amamam_arcana"
    end
    return "amamam"
end

function mellstroy_amam:GetGoldCost(iLevel)
    local base = self:GetSpecialValueFor("gold_cost")
    local caster = self:GetCaster()
    local low = (caster and not caster:IsNull()) and (tonumber(caster._low_gold) or 0) or 0
    if low == 1 then
        return math.floor(base * 0.75 + 0.5)
    end

    return base
end

function mellstroy_amam:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return false end
    self._amam_sound = GetAmamamSoundName(caster)
    if not global_sounds_muted then
        EmitSoundOn(self._amam_sound, caster)
    end
    return true
end

function mellstroy_amam:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    StopSoundOn(self._amam_sound or GetAmamamSoundName(caster), caster)
end

function mellstroy_amam:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    caster:AddNewModifier(caster, self, "modifier_mell_amam", {duration = self:GetSpecialValueFor("duration")}) 
end

modifier_mell_amam = class({})

function modifier_mell_amam:IsPurgable() return false end

function modifier_mell_amam:OnDestroy()
    if not IsServer() then return end
    if self.parent and not self.parent:IsNull() then
        if not self.parent:IsAlive() then
            StopSoundOn(self.sound_name or GetAmamamSoundName(self.parent), self.parent)
        end
    end
end

function modifier_mell_amam:OnCreated()
    if not IsServer() then return end
    self.parent = self:GetParent()
    self.ability = self:GetAbility()
    if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
        self:Destroy()
        return
    end
    self.sound_name = self.ability._amam_sound or GetAmamamSoundName(self.parent)
    self.damage = self.ability:GetSpecialValueFor("damage")
    self.bonus_gold = self.ability:GetSpecialValueFor("bonus_gold")
    self.radius = self.ability:GetSpecialValueFor("radius")
    self.stun_dur = self.ability:GetSpecialValueFor("stun_dur")
    local interval = math.max(0.03, self.ability:GetSpecialValueFor("interv"))
    self:StartIntervalThink(interval)
    self:OnIntervalThink()
end

function modifier_mell_amam:OnRefresh()
    if not IsServer() then return end
    self.parent = self:GetParent()
    self.ability = self:GetAbility()
    if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then return end
    self.sound_name = self.ability._amam_sound or GetAmamamSoundName(self.parent)
    self.damage = self.ability:GetSpecialValueFor("damage")
    self.bonus_gold = self.ability:GetSpecialValueFor("bonus_gold")
    self.radius = self.ability:GetSpecialValueFor("radius")
    self.stun_dur = self.ability:GetSpecialValueFor("stun_dur")
end

function modifier_mell_amam:OnIntervalThink()
    if not IsServer() then return end
    self:Knock()
end

function modifier_mell_amam:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MODEL_SCALE,
    }
end

function modifier_mell_amam:GetModifierModelScale()
	return 40
end

function modifier_mell_amam:Knock()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() then
        self:Destroy()
        return
    end
    local valid_ability = (self.ability and not self.ability:IsNull()) and self.ability or nil
    local stun_dur = valid_ability and valid_ability:GetSpecialValueFor("stun_dur") or (self.stun_dur or 0.45)
    local origin = self.parent:GetAbsOrigin()
    local particle = ParticleManager:CreateParticle("particles/heroes/mellstroy/mellstroy_amam_impact.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent)
    ParticleManager:SetParticleControl(particle, 0, origin)
    ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, self.radius, 1))
    ParticleManager:ReleaseParticleIndex(particle)
    local targets = FindUnitsInRadius(self.parent:GetTeamNumber(), origin, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO, 0, 0, false)
    local knockbackProperties =
    {
        center_x = 0,
        center_y = 0,
        center_z = 0,
        duration = stun_dur,
        knockback_duration = stun_dur,
        knockback_distance = 0,
        knockback_height = 300,
    }
    local damage_table = {
        attacker = self.parent,
        damage = self.damage,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = valid_ability
    }
    for _,unit in pairs(targets) do
        if not self.parent or self.parent:IsNull() then break end
        if unit and not unit:IsNull() and unit:IsAlive() then
            if unit:IsRealHero() then 
                self.parent:ModifyGold(self.bonus_gold, true, 0)
            end
            if unit:HasModifier("modifier_knockback") then
                unit:RemoveModifierByName("modifier_knockback")
            end
            unit:AddNewModifier(self.parent, valid_ability, "modifier_knockback", knockbackProperties)
            if not unit:IsNull() and unit:IsAlive() then
                damage_table.victim = unit
                ApplyDamage(damage_table)
            end
        end
    end
end
