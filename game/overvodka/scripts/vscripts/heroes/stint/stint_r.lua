LinkLuaModifier("modifier_stint_r_1", "heroes/stint/stint_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stint_r_1_debuff", "heroes/stint/stint_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stint_r_2", "heroes/stint/stint_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stint_r_3", "heroes/stint/stint_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stint_r_3_debuff", "heroes/stint/stint_r", LUA_MODIFIER_MOTION_NONE)

stint_r = class({})

function stint_r:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/stint_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/heroes/stint/stint_r_1_spotlight.vpcf", context)
    PrecacheResource("particle", "particles/heroes/stint/stint_r_3_fire.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_mars/mars_spear_impact_debuff_fire.vpcf", context)
    PrecacheResource("particle", "particles/units/heroes/hero_grimstroke/grimstroke_ink_swell_aoe.vpcf", context)
end

function stint_r:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    local random_modifier = RandomInt(1, 3)
    caster:AddNewModifier(caster, self, "modifier_stint_r_"..random_modifier, {duration = duration})
    if self:GetSpecialValueFor("all_effects") == 1 then
        local random_modifier2 = RandomInt(1, 2)
        if random_modifier2 >= random_modifier then
            random_modifier2 = random_modifier2 + 1
        end
        caster:AddNewModifier(caster, self, "modifier_stint_r_"..random_modifier2, {duration = duration})
        if not global_sounds_muted then
            EmitSoundOn("stint_r_all_"..random_modifier, caster)
        end
    else
        if not global_sounds_muted then
            EmitSoundOn("stint_r_"..random_modifier, caster)
        end
    end
end

modifier_stint_r_1 = class({})

function modifier_stint_r_1:IsHidden() return false end
function modifier_stint_r_1:IsPurgable() return false end
function modifier_stint_r_1:IsDebuff()   return false end

function modifier_stint_r_1:OnCreated(kv)
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.beam_radius = ab:GetSpecialValueFor("projector_radius")
        self.miss_chance = ab:GetSpecialValueFor("projector_miss")
        self.beam_width  = ab:GetSpecialValueFor("projector_width")
        self.bonus_ms    = ab:GetSpecialValueFor("bonus_ms")
        self.bonus_spell = ab:GetSpecialValueFor("bonus_spell")
    else
        self.beam_radius = 0
        self.miss_chance = 0
        self.beam_width  = 0
        self.bonus_ms    = 0
        self.bonus_spell = 0
    end
    if not IsServer() then return end
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    self.beam_count     = 3
    self.rotation_speed = 45
    self.particles = {}
    self.angles    = {}
    self.last_think = GameRules:GetGameTime()
    self.next_scan  = 0
    local origin = parent:GetAbsOrigin()
    for i = 1, self.beam_count do
        local angle_deg = (360 / self.beam_count) * (i - 1)
        self.angles[i] = angle_deg

        local rad = math.rad(angle_deg)
        local pos = origin + Vector(math.cos(rad), math.sin(rad), 0) * self.beam_radius
        local fx = ParticleManager:CreateParticle(
            "particles/heroes/stint/stint_r_1_spotlight.vpcf",
            PATTACH_WORLDORIGIN,
            nil
        )
        ParticleManager:SetParticleControl(fx, 0, pos)
        ParticleManager:SetParticleControl(fx, 1, Vector(self.beam_radius, self.miss_chance, 0))
        self.particles[i] = fx
    end
    self:StartIntervalThink(0.03)
end

function modifier_stint_r_1:OnRefresh(kv)
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.beam_radius = ab:GetSpecialValueFor("projector_radius")
        self.miss_chance = ab:GetSpecialValueFor("projector_miss")
        self.beam_width  = ab:GetSpecialValueFor("projector_width")
        self.bonus_ms    = ab:GetSpecialValueFor("bonus_ms")
        self.bonus_spell = ab:GetSpecialValueFor("bonus_spell")
    end
end

function modifier_stint_r_1:OnDestroy()
    if not IsServer() then return end
    self:StartIntervalThink(-1)
    if self.particles then
        for _, fx in pairs(self.particles) do
            ParticleManager:DestroyParticle(fx, false)
            ParticleManager:ReleaseParticleIndex(fx)
        end
        self.particles = nil
        self.angles = nil
    end
end

function modifier_stint_r_1:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ab = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() or not ab or ab:IsNull() then
        self:Destroy()
        return
    end
    local now = GameRules:GetGameTime()
    local dt = math.max(0, now - (self.last_think or now))
    self.last_think = now
    local do_scan = now >= (self.next_scan or 0)
    if do_scan then
        self.next_scan = now + 0.1
    end
    local origin = parent:GetAbsOrigin()
    local team = parent:GetTeamNumber()
    for i = 1, self.beam_count do
        self.angles[i] = (self.angles[i] + self.rotation_speed * dt) % 360
        local rad = math.rad(self.angles[i])
        local pos = origin + Vector(math.cos(rad), math.sin(rad), 0) * self.beam_radius
        if self.particles and self.particles[i] then
            ParticleManager:SetParticleControl(self.particles[i], 0, pos)
        end
        if do_scan then
            local enemies = FindUnitsInRadius(
                team,
                pos,
                nil,
                self.beam_width,
                DOTA_UNIT_TARGET_TEAM_ENEMY,
                DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
                DOTA_UNIT_TARGET_FLAG_NONE,
                FIND_ANY_ORDER,
                false
            )
            for _, enemy in pairs(enemies) do
                if enemy and not enemy:IsNull() and enemy:IsAlive() then
                    enemy:AddNewModifier(parent, ab, "modifier_stint_r_1_debuff", { duration = 0.15 })
                end
            end
        end
    end
end

function modifier_stint_r_1:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
    }
end

function modifier_stint_r_1:GetModifierMoveSpeedBonus_Percentage()
    return self.bonus_ms or 0
end

function modifier_stint_r_1:GetModifierSpellAmplify_Percentage()
    return self.bonus_spell or 0
end

modifier_stint_r_1_debuff = class({})

function modifier_stint_r_1_debuff:IsHidden() return false end
function modifier_stint_r_1_debuff:IsPurgable() return false end
function modifier_stint_r_1_debuff:IsDebuff()   return true end

function modifier_stint_r_1_debuff:OnCreated()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.miss_chance = ab:GetSpecialValueFor("projector_miss")
    end
end

function modifier_stint_r_1_debuff:OnRefresh()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.miss_chance = ab:GetSpecialValueFor("projector_miss")
    end
end

function modifier_stint_r_1_debuff:DeclareFunctions()
    return { MODIFIER_PROPERTY_MISS_PERCENTAGE }
end

function modifier_stint_r_1_debuff:GetModifierMiss_Percentage()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        return ab:GetSpecialValueFor("projector_miss")
    end
    return self.miss_chance or 0
end

modifier_stint_r_2 = class({})

function modifier_stint_r_2:IsHidden() return false end
function modifier_stint_r_2:IsPurgable() return false end
function modifier_stint_r_2:IsDebuff()   return false end

function modifier_stint_r_2:OnCreated()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    local heroID = parent.GetHeroID and parent:GetHeroID() or 0
    GameRules:BeginTemporaryNight(self:GetDuration(), heroID)
    self.interval = ab:GetSpecialValueFor("armageddon_interval")
    if not self.interval or self.interval <= 0 then self.interval = 0.75 end
    self.radius = ab:GetSpecialValueFor("armageddon_radius")
    self:StartIntervalThink(self.interval)
    self:OnIntervalThink()
end

function modifier_stint_r_2:OnRefresh()
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then return end
    local heroID = parent.GetHeroID and parent:GetHeroID() or 0
    GameRules:BeginTemporaryNight(self:GetDuration(), heroID)
    self.interval = ab:GetSpecialValueFor("armageddon_interval")
    if not self.interval or self.interval <= 0 then self.interval = 0.75 end
    self.radius = ab:GetSpecialValueFor("armageddon_radius")
end

function modifier_stint_r_2:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
    local origin = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle("particles/units/heroes/hero_grimstroke/grimstroke_ink_swell_aoe.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 0, origin)
    ParticleManager:SetParticleControl(effect_cast, 1, Vector(self.radius, self.radius, self.radius))
    ParticleManager:SetParticleControl(effect_cast, 4, origin)
    ParticleManager:ReleaseParticleIndex(effect_cast)
    local base_damage = ability:GetSpecialValueFor("armageddon_damage_base")
    local pct_damage = ability:GetSpecialValueFor("armageddon_damage_pct")
    local enemies = FindUnitsInRadius( caster:GetTeamNumber(), origin, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false )
    local damage_table = {
        attacker = caster,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = ability,
    }
    for _,enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            damage_table.victim = enemy
            damage_table.damage = base_damage + pct_damage * enemy:GetHealth() * 0.01
            ApplyDamage(damage_table)
        end
    end
end

modifier_stint_r_3 = class({})

function modifier_stint_r_3:IsHidden() return false end
function modifier_stint_r_3:IsPurgable() return false end
function modifier_stint_r_3:IsDebuff()   return false end

function modifier_stint_r_3:OnCreated(kv)
    if not IsServer() then return end
    local ab = self:GetAbility()
    local parent = self:GetParent()
    if not ab or ab:IsNull() or not parent or parent:IsNull() then
        self:Destroy()
        return
    end
    self.radius = ab:GetSpecialValueFor("fire_radius")
    self.dps = ab:GetSpecialValueFor("fire_dps")
    self.debuff_dur = ab:GetSpecialValueFor("fire_duration")
    self.interval = ab:GetSpecialValueFor("fire_interval")
    if not self.interval or self.interval <= 0 then self.interval = 0.5 end
    self.parent = parent
    local origin = parent:GetAbsOrigin()
    local effect_cast = ParticleManager:CreateParticle( "particles/heroes/stint/stint_r_3_fire.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
    ParticleManager:SetParticleControl(effect_cast, 0, origin)
    ParticleManager:SetParticleControl(effect_cast, 1, origin)
    ParticleManager:SetParticleControl(effect_cast, 2, Vector(300,1,1))
    ParticleManager:SetParticleControl(effect_cast, 20, origin)
    self:AddParticle(
		effect_cast,
		false,
		false,
		-1,
		false,
		false
	)
    self.ability = ab
    self:StartIntervalThink(self.interval)
end

function modifier_stint_r_3:OnRefresh(kv)
    if not IsServer() then return end
    local ab = self:GetAbility()
    if not ab or ab:IsNull() then return end
    self.radius = ab:GetSpecialValueFor("fire_radius")
    self.dps = ab:GetSpecialValueFor("fire_dps")
    self.debuff_dur = ab:GetSpecialValueFor("fire_duration")
    self.interval = ab:GetSpecialValueFor("fire_interval")
    if not self.interval or self.interval <= 0 then self.interval = 0.5 end
    self.ability = ab
end

function modifier_stint_r_3:OnIntervalThink()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() or not self.ability or self.ability:IsNull() then
        self:Destroy()
        return
    end
    local enemies = FindUnitsInRadius(
        self.parent:GetTeamNumber(),
        self.parent:GetAbsOrigin(),
        nil,
        self.radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )
    local damage_table = {
        attacker = self.parent,
        damage = self.dps * self.interval,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self.ability,
    }
    local debuff_kv = { duration = self.debuff_dur }
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            damage_table.victim = enemy
            ApplyDamage(damage_table)
            if enemy and not enemy:IsNull() and enemy:IsAlive() then
                local mod = enemy:FindModifierByName("modifier_stint_r_3_debuff")
                if mod and not mod:IsNull() then
                    mod:IncrementStackCount()
                    mod:SetDuration(self.debuff_dur, true)
                else
                    mod = enemy:AddNewModifier(self.parent, self.ability, "modifier_stint_r_3_debuff", debuff_kv)
                    if mod and not mod:IsNull() then mod:SetStackCount(1) end
                end
            end
        end
    end
end

modifier_stint_r_3_debuff = class({})

function modifier_stint_r_3_debuff:IsHidden() return false end
function modifier_stint_r_3_debuff:IsPurgable() return true end
function modifier_stint_r_3_debuff:IsDebuff()   return true end
function modifier_stint_r_3_debuff:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_stint_r_3_debuff:OnCreated()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.fire_decrease = ab:GetSpecialValueFor("fire_decrease")
    end
end

function modifier_stint_r_3_debuff:OnRefresh()
    local ab = self:GetAbility()
    if ab and not ab:IsNull() then
        self.fire_decrease = ab:GetSpecialValueFor("fire_decrease")
    end
end

function modifier_stint_r_3_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
        MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING,
    }
end

function modifier_stint_r_3_debuff:GetModifierMagicalResistanceBonus()
    local ab = self:GetAbility()
    local dec = (ab and not ab:IsNull()) and ab:GetSpecialValueFor("fire_decrease") or (self.fire_decrease or 0)
    return dec * self:GetStackCount()
end

function modifier_stint_r_3_debuff:GetModifierStatusResistanceStacking()
    local ab = self:GetAbility()
    local dec = (ab and not ab:IsNull()) and ab:GetSpecialValueFor("fire_decrease") or (self.fire_decrease or 0)
    return dec * self:GetStackCount()
end

function modifier_stint_r_3_debuff:GetEffectName()
    return "particles/units/heroes/hero_mars/mars_spear_impact_debuff_fire.vpcf"
end

function modifier_stint_r_3_debuff:GetEffectAttachType()
    return PATTACH_ABSORIGIN_FOLLOW
end