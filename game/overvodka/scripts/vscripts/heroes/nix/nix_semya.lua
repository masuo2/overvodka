LinkLuaModifier( "modifier_nix_semya_debuff", "heroes/nix/nix_semya", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_nix_semya_steal_debuff", "heroes/nix/nix_semya", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_nix_semya_steal_buff", "heroes/nix/nix_semya", LUA_MODIFIER_MOTION_NONE)

nix_semya = class({}) 

function nix_semya:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function nix_semya:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function nix_semya:GetCastRange(location, target)
    return self.BaseClass.GetCastRange(self, location, target)
end

function nix_semya:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/nix_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/heroes/nix/nix_semya_tether.vpcf", context)
	PrecacheResource("particle", "particles/heroes/nix/forms/pravin/nix_semya_tether.vpcf", context)
end

function nix_semya:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end
    if target:TriggerSpellAbsorb( self ) then return end
    local duration = self:GetSpecialValueFor("duration")
    self.modifier = target:AddNewModifier( caster, self, "modifier_nix_semya_debuff", { duration = duration } )
    if self.modifier and not self.modifier:IsNull() then
        caster:EmitSound("semya")
    end
end

modifier_nix_semya_debuff = class({})

function modifier_nix_semya_debuff:IsDebuff() return true end
function modifier_nix_semya_debuff:IsPurgable() return false end

function modifier_nix_semya_debuff:GetCurrentParticleName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasModifier("modifier_nix_swap_pravin") then
        return "particles/heroes/nix/forms/pravin/nix_semya_tether.vpcf"
    end

    return "particles/heroes/nix/nix_semya_tether.vpcf"
end

function modifier_nix_semya_debuff:RefreshParticle()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not parent or parent:IsNull() or not caster or caster:IsNull() then return end

    local particle_name = self:GetCurrentParticleName()
    if self.current_particle_name == particle_name then return end

    if self.particle then
        ParticleManager:DestroyParticle(self.particle, false)
        ParticleManager:ReleaseParticleIndex(self.particle)
        self.particle = nil
    end

    self.particle = ParticleManager:CreateParticle(particle_name, PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControlEnt(self.particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0, 0, 0), true)
    ParticleManager:SetParticleControlEnt(self.particle, 1, caster, PATTACH_POINT_FOLLOW, "attach_attack1", Vector(0, 0, 0), true)
    self.current_particle_name = particle_name
end

function modifier_nix_semya_debuff:ApplySemyaTick()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if not caster or caster:IsNull() or not caster:IsAlive() then return end

    local ability = self:GetAbility()
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    local duration = valid_ability and valid_ability:GetSpecialValueFor("duration") or (self.duration or 10)
    local damage = valid_ability and valid_ability:GetSpecialValueFor("dps") or (self.dps or 0)
    local damage_steal = valid_ability and valid_ability:GetSpecialValueFor("damage_steal") or (self.damage_steal or 0)
    local magresist = valid_ability and valid_ability:GetSpecialValueFor("magresist") or (self.magresist or 0)
    local ms = valid_ability and valid_ability:GetSpecialValueFor("ms") or (self.ms or 0)
    if valid_ability then
        self.duration = duration
        self.dps = damage
        self.damage_steal = damage_steal
        self.magresist = magresist
        self.ms = ms
    end

    if damage > 0 then
        ApplyDamage({ victim = parent, attacker = caster, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL, ability = valid_ability })
    end

    if self:IsNull() then return end
    if parent:IsNull() or not parent:IsAlive() then return end
    if caster:IsNull() or not caster:IsAlive() then return end

    if not parent:IsDebuffImmune() then
        local mod_ability = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
        local buff = caster:AddNewModifier(caster, mod_ability, "modifier_nix_semya_steal_buff", { duration = duration })
        if buff and not buff:IsNull() then
            buff:AddStack({
                damage = damage_steal,
                magresist = magresist,
                ms = ms,
            })
        end

        if parent:IsNull() or not parent:IsAlive() then return end
        local debuff = parent:AddNewModifier(caster, mod_ability, "modifier_nix_semya_steal_debuff", { duration = duration })
        if debuff and not debuff:IsNull() then
            debuff:AddStack({
                damage = damage_steal,
                magresist = magresist,
                ms = ms,
            })
        end
    end
end

function modifier_nix_semya_debuff:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.duration = ability:GetSpecialValueFor("duration")
        self.dps = ability:GetSpecialValueFor("dps")
        self.damage_steal = ability:GetSpecialValueFor("damage_steal")
        self.magresist = ability:GetSpecialValueFor("magresist")
        self.ms = ability:GetSpecialValueFor("ms")
        self.break_distance = ability:GetSpecialValueFor("break_distance")
    end
    self.logic_interval = 1
    local now = GameRules:GetGameTime()
    self.next_logic_time = now + self.logic_interval
    self._next_fow_time = 0

    self:ApplySemyaTick()
    if self:IsNull() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    self:RefreshParticle()
    self:StartIntervalThink(0.1)
end

function modifier_nix_semya_debuff:OnDestroy()
    if not IsServer() then return end
    if self.particle then
        ParticleManager:DestroyParticle(self.particle, false)
        ParticleManager:ReleaseParticleIndex(self.particle)
        self.particle = nil
    end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        caster:StopSound("semya")
    end
end

function modifier_nix_semya_debuff:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() then
        if not self:IsNull() then
            self:Destroy()
        end
        return
    end

    if parent:IsInvulnerable() or parent:IsIllusion() or (not caster:IsAlive()) then
        if not self:IsNull() then
            self:Destroy()
        end
        return
    end

    local ability = self:GetAbility()
    local radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("break_distance") or (self.break_distance or 800)
    self.break_distance = radius

    if (parent:GetAbsOrigin() - caster:GetAbsOrigin()):Length2D() > radius then
        if not self:IsNull() then
            self:Destroy()
        end
        return
    end

    self:RefreshParticle()

    local game_time = GameRules:GetGameTime()
    if game_time >= (self._next_fow_time or 0) then
        AddFOWViewer(caster:GetTeamNumber(), parent:GetAbsOrigin(), 150, 0.25, false)
        self._next_fow_time = game_time + 0.2
    end

    local interval = self.logic_interval or 1
    local ticks = 0
    while game_time >= (self.next_logic_time or game_time) and ticks < 4 do
        self.next_logic_time = (self.next_logic_time or game_time) + interval
        ticks = ticks + 1
        self:ApplySemyaTick()
        if self:IsNull() then return end
    end
    if (self.next_logic_time or game_time) < game_time then
        self.next_logic_time = game_time + interval
    end
end

modifier_nix_semya_steal_buff = class ({})

function modifier_nix_semya_steal_buff:IsPurgable() return false end

function modifier_nix_semya_steal_buff:OnCreated()
    self.damage_total = 0
    self.magresist_total = 0
    self.ms_total = 0
    self._txData = self._txData or {}

    if not IsServer() then return end
    self:SetHasCustomTransmitterData(true)
end

function modifier_nix_semya_steal_buff:AddCustomTransmitterData()
    self._txData = self._txData or {}
    self._txData.damage_total = self.damage_total or 0
    self._txData.magresist_total = self.magresist_total or 0
    self._txData.ms_total = self.ms_total or 0
    return self._txData
end

function modifier_nix_semya_steal_buff:HandleCustomTransmitterData(data)
    if not data then return end
    self.damage_total = tonumber(data.damage_total) or 0
    self.magresist_total = tonumber(data.magresist_total) or 0
    self.ms_total = tonumber(data.ms_total) or 0
end

function modifier_nix_semya_steal_buff:AddStack(values)
    if not IsServer() then return end
    values = values or {}

    self.damage_total = (self.damage_total or 0) + (tonumber(values.damage) or 0)
    self.magresist_total = (self.magresist_total or 0) + (tonumber(values.magresist) or 0)
    self.ms_total = (self.ms_total or 0) + (tonumber(values.ms) or 0)

    self:SetStackCount((self:GetStackCount() or 0) + 1)
    self:SendBuffRefreshToClients()
end

function modifier_nix_semya_steal_buff:DeclareFunctions()
    return {MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS, MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE, MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE}
end

function modifier_nix_semya_steal_buff:GetModifierMagicalResistanceBonus()
    return self.magresist_total or 0
end

function modifier_nix_semya_steal_buff:GetModifierPreAttack_BonusDamage()
	return self.damage_total or 0
end

function modifier_nix_semya_steal_buff:GetModifierMoveSpeedBonus_Percentage()
	return self.ms_total or 0
end

modifier_nix_semya_steal_debuff = class ({})

function modifier_nix_semya_steal_debuff:OnCreated()
    self.damage_total = 0
    self.magresist_total = 0
    self.ms_total = 0
    self._txData = self._txData or {}

    if not IsServer() then return end
    self:SetHasCustomTransmitterData(true)
end

function modifier_nix_semya_steal_debuff:AddCustomTransmitterData()
    self._txData = self._txData or {}
    self._txData.damage_total = self.damage_total or 0
    self._txData.magresist_total = self.magresist_total or 0
    self._txData.ms_total = self.ms_total or 0
    return self._txData
end

function modifier_nix_semya_steal_debuff:HandleCustomTransmitterData(data)
    if not data then return end
    self.damage_total = tonumber(data.damage_total) or 0
    self.magresist_total = tonumber(data.magresist_total) or 0
    self.ms_total = tonumber(data.ms_total) or 0
end

function modifier_nix_semya_steal_debuff:AddStack(values)
    if not IsServer() then return end
    values = values or {}

    self.damage_total = (self.damage_total or 0) + (tonumber(values.damage) or 0)
    self.magresist_total = (self.magresist_total or 0) + (tonumber(values.magresist) or 0)
    self.ms_total = (self.ms_total or 0) + (tonumber(values.ms) or 0)

    self:SetStackCount((self:GetStackCount() or 0) + 1)
    self:SendBuffRefreshToClients()
end

function modifier_nix_semya_steal_debuff:IsDebuff() return true end
function modifier_nix_semya_steal_debuff:IsPurgable() return false end

function modifier_nix_semya_steal_debuff:DeclareFunctions()
    local declfuncs = {MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS, MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE, MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE}
    return declfuncs
end

function modifier_nix_semya_steal_debuff:GetModifierMagicalResistanceBonus()
    return -(self.magresist_total or 0)
end

function modifier_nix_semya_steal_debuff:GetModifierPreAttack_BonusDamage()
	return -(self.damage_total or 0)
end

function modifier_nix_semya_steal_debuff:GetModifierMoveSpeedBonus_Percentage()
	return -(self.ms_total or 0)
end