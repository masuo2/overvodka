LinkLuaModifier( "modifier_speed_shake", "heroes/speed/speed_shake", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_speed_shake_scepter", "heroes/speed/speed_shake", LUA_MODIFIER_MOTION_NONE )

speed_shake = class({})

function speed_shake:Precache(context)
    PrecacheResource("particle", "particles/heroes/speed/speed_shake_buff.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/juggernaut/jugg_arcana/juggernaut_arcana_omni_slash_tgt.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/speed_sounds.vsndevts", context)
end

function speed_shake:GetAbilityTextureName()
    local caster = self:GetCaster()
    if IsValid(caster) and caster:HasModifier("modifier_overvodka_store_skin_5") then
        return "gena_skin"
    end
    return "gena"
end

function speed_shake:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function speed_shake:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function speed_shake:GetCastRange(location, target)
    return self:GetSpecialValueFor("radius")
end

function speed_shake:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if not IsValid(caster) then return false end
    local sound = "gennadiy_start"
    if caster:HasModifier("modifier_overvodka_store_skin_5") then
        sound = "gennadiy_start_skin"
    end
    EmitSoundOn(sound, caster)
    return true
end

function speed_shake:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    StopSoundOn("gennadiy_start", caster)
end

function speed_shake:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local duration = self:GetSpecialValueFor("duration")
    local sound = "gennadiy"
    if caster:HasModifier("modifier_overvodka_store_skin_5") then
        sound = "gennadiy_skin"
    end
    if not global_sounds_muted then
        caster:EmitSound(sound)
    end
    caster:AddNewModifier( caster, self, "modifier_speed_shake", { duration = duration } )
    if caster:HasScepter() then
        caster:AddNewModifier( caster, self, "modifier_speed_shake_scepter", { duration = duration } )
    end
end

modifier_speed_shake = class({})

function modifier_speed_shake:IsHidden() return false end
function modifier_speed_shake:IsPurgable() return false end

function modifier_speed_shake:_UpdateValues()
    local ability = self:GetAbility()
    if IsValid(ability) then
        self.magic_resist = ability:GetSpecialValueFor("magic_resist")
        if IsServer() then
            local tick = ability:GetSpecialValueFor("damage_tick")
            if tick <= 0 then tick = 0.25 end
            self.spinner_damage_tick = tick
            self.damage = ability:GetSpecialValueFor("damage") * tick
            self.radius = ability:GetSpecialValueFor("radius")
            self.dmg_scepter = ability:GetSpecialValueFor("dmg_scepter")
            self.lifesteal = ability:GetSpecialValueFor("lifesteal")
        end
    else
        self.magic_resist = self.magic_resist or 0
        if IsServer() then
            self.spinner_damage_tick = self.spinner_damage_tick or 0.25
            self.damage = self.damage or 0
            self.radius = self.radius or 350
            self.dmg_scepter = self.dmg_scepter or 0
            self.lifesteal = self.lifesteal or 0
        end
    end
end

function modifier_speed_shake:OnCreated()
    self:_UpdateValues()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not IsValid(parent) then return end

    self.damageTable =
    {
        attacker = parent,
        damage_type = DAMAGE_TYPE_PURE,
        ability = self:GetAbility(),
    }

    self.particle = ParticleManager:CreateParticle( "particles/heroes/speed/speed_shake_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
    ParticleManager:SetParticleControl( self.particle, 5, Vector( (self.radius or 350) + 60, 0, 0 ) )
    self:AddParticle( self.particle, false, false, -1, false, false )

    self:StartIntervalThink(self.spinner_damage_tick)
end

function modifier_speed_shake:OnRefresh()
    self:_UpdateValues()
    if not IsServer() then return end
    if self.particle then
        ParticleManager:SetParticleControl( self.particle, 5, Vector( (self.radius or 350) + 60, 0, 0 ) )
    end
    self:StartIntervalThink(self.spinner_damage_tick)
end

function modifier_speed_shake:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if IsValid(parent) then
        parent:StopSound("gennadiy")
        parent:StopSound("gennadiy_skin")
    end
end

function modifier_speed_shake:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not IsValid(parent, caster) or not parent:IsAlive() then
        self:StartIntervalThink(-1)
        return
    end
    local ability = self:GetAbility()
    local valid_ability = IsValid(ability)
    if valid_ability then
        self.radius = ability:GetSpecialValueFor("radius")
        self.dmg_scepter = ability:GetSpecialValueFor("dmg_scepter")
        self.lifesteal = ability:GetSpecialValueFor("lifesteal")
    end
    local radius = self.radius or 350
    local tick = self.spinner_damage_tick or 0.25
    local base_damage = self.damage or 0
    local scepter_damage = caster:GetIdealSpeed() * 0.01 * (self.dmg_scepter or 0) * tick
    local damage = base_damage + scepter_damage
    local heal = (self.lifesteal or 0) * base_damage * 0.01
    local heal_ability = valid_ability and ability or nil
    self.damageTable.ability = heal_ability

    local enemies = FindUnitsInRadius( caster:GetTeamNumber(), parent:GetOrigin(), nil, radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false )
    local total_heal = 0
    local creep_fx = 0
    for _,enemy in pairs(enemies) do
        if not IsValid(parent, caster) or not parent:IsAlive() then break end
        if IsValid(enemy) and enemy:IsAlive() then
            self.damageTable.victim = enemy
            self.damageTable.damage = damage
            if heal > 0 and caster:IsAlive() then
                caster:HealWithParams( heal, heal_ability, false, true, caster, false )
                total_heal = total_heal + heal
            end
            if enemy:IsHero() or creep_fx < 8 then
                if not enemy:IsHero() then
                    creep_fx = creep_fx + 1
                end
                local enemy_origin = enemy:GetAbsOrigin()
                local particle = ParticleManager:CreateParticle( "particles/econ/items/juggernaut/jugg_arcana/juggernaut_arcana_omni_slash_tgt.vpcf", PATTACH_ABSORIGIN_FOLLOW, enemy )
                ParticleManager:SetParticleControl( particle, 0, enemy_origin )
                ParticleManager:SetParticleControl( particle, 1, enemy_origin )
                ParticleManager:SetParticleControl( particle, 2, enemy_origin )
                ParticleManager:SetParticleControl( particle, 3, enemy_origin )
                ParticleManager:SetParticleControl( particle, 4, enemy_origin )
                ParticleManager:SetParticleControl( particle, 5, enemy_origin )
                ParticleManager:ReleaseParticleIndex( particle )
            end
            ApplyDamage( self.damageTable )
        end
    end
    if total_heal > 0 and IsValid(caster) and caster:IsAlive() then
        SendOverheadEventMessage( caster, OVERHEAD_ALERT_HEAL, caster, total_heal, nil )
    end
end

function modifier_speed_shake:CheckState()
    return {
        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
    }
end

function modifier_speed_shake:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
        MODIFIER_PROPERTY_PROCATTACK_BONUS_DAMAGE_PHYSICAL,
    }
end

function modifier_speed_shake:GetModifierProcAttack_BonusDamage_Physical( params )
    if not params or not params.damage then return 0 end
    return -params.damage
end

function modifier_speed_shake:GetOverrideAnimation()
    return ACT_DOTA_CAST_ABILITY_5
end

function modifier_speed_shake:GetModifierMagicalResistanceBonus()
    return self.magic_resist or 0
end

modifier_speed_shake_scepter = class({})

function modifier_speed_shake_scepter:IsHidden()
    return true
end
function modifier_speed_shake_scepter:IsPurgable()
    return false
end
function modifier_speed_shake_scepter:DeclareFunctions()
    return {MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT}
end

function modifier_speed_shake_scepter:GetModifierIgnoreMovespeedLimit()
    return 1
end