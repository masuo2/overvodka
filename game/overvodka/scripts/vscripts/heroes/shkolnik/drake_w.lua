drake_w = class({})

LinkLuaModifier( "modifier_drake_w_petrified", "heroes/shkolnik/drake_w", LUA_MODIFIER_MOTION_NONE )

function drake_w:Precache( context )
    PrecacheResource( "particle", "particles/heroes/shkolnik/drake_w_cast.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_medusa.vsndevts", context)
    PrecacheResource( "soundfile", "soundevents/heroes/shkolnik_sounds.vsndevts", context)
    PrecacheResource( "particle", "particles/units/heroes/hero_medusa/medusa_stone_gaze_debuff_stoned.vpcf", context)
    PrecacheResource( "particle", "particles/status_fx/status_effect_medusa_stone_gaze.vpcf", context)
end

function drake_w:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local radius = self:GetSpecialValueFor( "radius" )
    local damage = self:GetSpecialValueFor( "damage" )
    local stone_angle = self:GetSpecialValueFor( "stone_angle" )
    local stone_duration = self:GetSpecialValueFor( "stone_duration" )
    local physical_bonus = self:GetSpecialValueFor( "bonus_physical_damage" )
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetAbsOrigin(),
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        0,
        0,
        false
    )
    local p = ParticleManager:CreateParticle("particles/heroes/shkolnik/drake_w_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:SetParticleControl(p, 0, caster:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(p)
    EmitSoundOn( "drake_w", caster )
    local damage_table = { attacker = caster, damage = damage, damage_type = self:GetAbilityDamageType(), ability = self}
    for _, enemy in pairs(enemies) do
        if caster:IsNull() then break end
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            local to_caster = caster:GetAbsOrigin() - enemy:GetAbsOrigin()
            local angle = math.abs( AngleDiff( VectorToAngles( to_caster ).y, VectorToAngles( enemy:GetForwardVector() ).y ) )
            if angle < stone_angle then
                local dur = stone_duration * (1 - enemy:GetStatusResistance())
                if dur > 0 then
                    enemy:AddNewModifier(caster, self, "modifier_drake_w_petrified", {duration = dur, physical_bonus = physical_bonus, caster_entindex = caster:entindex()})
                end
                if not enemy:IsNull() and enemy:IsAlive() then
                    damage_table.victim = enemy
                    ApplyDamage(damage_table)
                end
            end
        end
    end
end

modifier_drake_w_petrified = class({})

function modifier_drake_w_petrified:IsHidden() return false end
function modifier_drake_w_petrified:IsDebuff() return true end
function modifier_drake_w_petrified:IsStunDebuff() return true end
function modifier_drake_w_petrified:IsPurgable() return true end

function modifier_drake_w_petrified:OnCreated( kv )
    local ability = self:GetAbility()
    if kv and kv.physical_bonus ~= nil then
        self.physical_bonus = kv.physical_bonus
    elseif ability and not ability:IsNull() then
        self.physical_bonus = ability:GetSpecialValueFor("bonus_physical_damage")
    else
        self.physical_bonus = 0
    end
    if not IsServer() then return end
    if kv and kv.caster_entindex then
        self.caster_unit = EntIndexToHScript( kv.caster_entindex )
    else
        self.caster_unit = self:GetCaster()
    end
    self:PlayEffects()
end

function modifier_drake_w_petrified:OnRefresh( kv )
    local ability = self:GetAbility()
    if kv and kv.physical_bonus ~= nil then
        self.physical_bonus = kv.physical_bonus
    elseif ability and not ability:IsNull() then
        self.physical_bonus = ability:GetSpecialValueFor("bonus_physical_damage")
    end
    if not IsServer() then return end
    if kv and kv.caster_entindex then
        self.caster_unit = EntIndexToHScript( kv.caster_entindex )
    else
        self.caster_unit = self:GetCaster()
    end
    self:PlayEffects()
end

function modifier_drake_w_petrified:DeclareFunctions()
    local funcs = {
        MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
    }
    return funcs
end

function modifier_drake_w_petrified:GetModifierIncomingDamage_Percentage( params )
    if not IsServer() then return 0 end
    if not params or not params.attacker or params.attacker:IsNull() then return 0 end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return 0 end
    if params.damage_type == DAMAGE_TYPE_PHYSICAL and params.attacker:GetTeamNumber() == caster:GetTeamNumber() and not params.attacker:IsRealHero() and params.attacker:GetOwner() == caster then
        return self.physical_bonus or 0
    end
    return 0
end

function modifier_drake_w_petrified:CheckState()
    local state = {
        [MODIFIER_STATE_STUNNED] = true,
        [MODIFIER_STATE_FROZEN] = true,
    }
    return state
end

function modifier_drake_w_petrified:GetStatusEffectName()
    return "particles/status_fx/status_effect_medusa_stone_gaze.vpcf"
end

function modifier_drake_w_petrified:StatusEffectPriority()
    return MODIFIER_PRIORITY_ULTRA
end

function modifier_drake_w_petrified:PlayEffects()
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    if not self.stone_particle then
        local effect_cast = ParticleManager:CreateParticle( "particles/units/heroes/hero_medusa/medusa_stone_gaze_debuff_stoned.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
        self:AddParticle(effect_cast, false, false, -1, false, false)
        self.stone_particle = effect_cast
    end
    if self.caster_unit and not self.caster_unit:IsNull() then
        ParticleManager:SetParticleControlEnt(self.stone_particle, 1, self.caster_unit, PATTACH_ABSORIGIN_FOLLOW, "attach_hitloc", Vector( 0,0,0 ), true)
    end
    EmitSoundOn( "Hero_Medusa.StoneGaze.Stun", parent )
end