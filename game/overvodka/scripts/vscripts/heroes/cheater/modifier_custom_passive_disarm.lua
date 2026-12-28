modifier_custom_passive_disarm = class({})

function modifier_custom_passive_disarm:IsHidden() return true end
function modifier_custom_passive_disarm:IsDebuff() return false end
function modifier_custom_passive_disarm:IsPurgable() return false end

function modifier_custom_passive_disarm:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor( "radius" )
        self.damage = ability:GetSpecialValueFor( "damage" )
        self.disarm_duration = ability:GetSpecialValueFor( "duration" )
        self.chance = ability:GetSpecialValueFor( "chance" )
    else
        self.radius = 200
        self.damage = 400
        self.disarm_duration = 1.2
        self.chance = 15
    end
    self.cooldown = 10
    self:StartIntervalThink(0.5)
end

function modifier_custom_passive_disarm:OnRefresh()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.radius = ability:GetSpecialValueFor( "radius" )
        self.damage = ability:GetSpecialValueFor( "damage" )
        self.disarm_duration = ability:GetSpecialValueFor( "duration" )
        self.chance = ability:GetSpecialValueFor( "chance" )
    end
end

function modifier_custom_passive_disarm:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
    if not parent:IsAlive() or parent:IsOutOfGame() or not ability:IsCooldownReady() then return end

    local radius = ability:GetSpecialValueFor( "radius" )
    if not radius or radius <= 0 then
        radius = self.radius or 200
    end

    local enemies = FindUnitsInRadius(
        parent:GetTeamNumber(),
        parent:GetAbsOrigin(),
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE,
        FIND_ANY_ORDER,
        false
    )

    local damage_table = {
        attacker = parent,
        damage = self.damage or 400,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = ability
    }
    local stun_kv = {duration = self.disarm_duration or 1.2}
    for _, enemy in ipairs(enemies) do
        if enemy and not enemy:IsNull() and enemy:IsAlive() and RollPercentage(self.chance or 15) then
            EmitSoundOn("tazer", parent)
            local effect_cast = ParticleManager:CreateParticle( "particles/econ/items/disruptor/disruptor_2022_immortal/disruptor_2022_immortal_static_storm_lightning_start.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
            ParticleManager:ReleaseParticleIndex( effect_cast )
            damage_table.victim = enemy
            ApplyDamage(damage_table)
            if enemy and not enemy:IsNull() and enemy:IsAlive() then
                enemy:AddNewModifier(parent, ability, "modifier_generic_stunned_lua", stun_kv)
            end
            ability:StartCooldown(self.cooldown)
            break
        end
    end
end