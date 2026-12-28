LinkLuaModifier("modifier_drake_scepter", "heroes/shkolnik/drake_scepter", LUA_MODIFIER_MOTION_NONE)

drake_scepter = class({})

function drake_scepter:Precache(context)
    PrecacheResource( "particle", "particles/step_effect.vpcf", context )
    PrecacheResource( "soundfile", "soundevents/heroes/shkolnik_sounds.vsndevts", context )
    PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_primal_beast.vsndevts", context )
end

function drake_scepter:GetBehavior()
    return DOTA_ABILITY_BEHAVIOR_NO_TARGET + DOTA_ABILITY_BEHAVIOR_IMMEDIATE
end

function drake_scepter:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local duration = self:GetSpecialValueFor("duration")
	caster:AddNewModifier(caster, self, "modifier_drake_scepter", {duration = duration})
end

modifier_drake_scepter = class({})

function modifier_drake_scepter:IsPurgable() return false end

function modifier_drake_scepter:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then
        self:Destroy()
        return
    end
	self.radius = ability:GetSpecialValueFor("radius")
    self.bonus_radius = ability:GetSpecialValueFor("bonus_radius")
    self.interval = ability:GetSpecialValueFor("interval")
    if not self.interval or self.interval <= 0 then
        self.interval = 0.4
    end
    self.damage = ability:GetSpecialValueFor("damage")
    self.stun_duration = ability:GetSpecialValueFor("stun_duration")
    self.sound_name = "drake_scepter_"..RandomInt(1,2)
	parent:EmitSound(self.sound_name)
	self:StartIntervalThink(self.interval)
    self:OnIntervalThink()
end

function modifier_drake_scepter:OnRefresh()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then
        return
    end
    self.radius = ability:GetSpecialValueFor("radius")
    self.bonus_radius = ability:GetSpecialValueFor("bonus_radius")
    self.interval = ability:GetSpecialValueFor("interval")
    if not self.interval or self.interval <= 0 then
        self.interval = 0.4
    end
    self.damage = ability:GetSpecialValueFor("damage")
    self.stun_duration = ability:GetSpecialValueFor("stun_duration")
    self.sound_name = "drake_scepter_"..RandomInt(1,2)
    parent:EmitSound(self.sound_name)
    self:StartIntervalThink(self.interval)
end

function modifier_drake_scepter:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
    }
    return funcs
end

function modifier_drake_scepter:OnDestroy()
	if not IsServer() then return end
    local parent = self:GetParent()
end

function modifier_drake_scepter:OnIntervalThink()
	if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
	self:Pulse()
    self.radius = self.radius + self.bonus_radius
end

function modifier_drake_scepter:Pulse()
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    local ability = self:GetAbility()
    if ability and ability:IsNull() then ability = nil end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then caster = parent end

	local effect_cast = ParticleManager:CreateParticle( "particles/step_effect.vpcf", PATTACH_ABSORIGIN, parent )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( self.radius, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	parent:EmitSound("Hero_PrimalBeast.Trample")

    local parent_origin = parent:GetAbsOrigin()
    local caster_origin = caster:GetAbsOrigin()
	local enemies = FindUnitsInRadius( parent:GetTeamNumber(), parent_origin, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )
    local damage_table = {
        attacker = parent,
        damage = self.damage,
        ability = ability,
        damage_type = DAMAGE_TYPE_MAGICAL,
    }
	for _, target in pairs(enemies) do
        if parent:IsNull() or not parent:IsAlive() then break end
        if target and not target:IsNull() and target:IsAlive() then
            damage_table.victim = target
            ApplyDamage(damage_table)
            if target and not target:IsNull() and target:IsAlive() and not caster:IsNull() then
                local target_origin = target:GetAbsOrigin()
                local diff = caster_origin - target_origin
                diff.z = 0
                local distance = diff:Length2D()
                local direction = distance > 0.01 and (diff / distance) or parent:GetForwardVector()
                local bump_point = target_origin + direction * (distance + 20)
            
                local knockbackProperties =
                {
                    should_stun = true,
                    center_x = bump_point.x,
                    center_y = bump_point.y,
                    center_z = bump_point.z,
                    duration = self.stun_duration,
                    knockback_duration = self.stun_duration,
                    knockback_distance = 40,
                    knockback_height = 40
                }
                target:AddNewModifier( caster, ability, "modifier_knockback", knockbackProperties )
            end
        end
	end
end

function modifier_drake_scepter:GetOverrideAnimation()
    return ACT_DOTA_CAST_ABILITY_4
end