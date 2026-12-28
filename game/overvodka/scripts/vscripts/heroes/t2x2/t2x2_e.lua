t2x2_e = class({})
LinkLuaModifier( "modifier_t2x2_e", "heroes/t2x2/t2x2_e", LUA_MODIFIER_MOTION_NONE )

function t2x2_e:Precache( context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_tidehunter.vsndevts", context )
	PrecacheResource( "particle", "particles/heroes/t2x2/t2x2_e_purge.vpcf", context )
end

function t2x2_e:Spawn()
	if not IsServer() then return end
end

function t2x2_e:GetIntrinsicModifierName()
	return "modifier_t2x2_e"
end

modifier_t2x2_e = class({})

function modifier_t2x2_e:IsHidden() return true end
function modifier_t2x2_e:IsDebuff() return false end
function modifier_t2x2_e:IsPurgable() return false end
function modifier_t2x2_e:AllowIllusionDuplicate() return true end

function modifier_t2x2_e:OnCreated(kv)
    self.parent = self:GetParent()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.block = ability:GetSpecialValueFor("damage_reduction")
        self.purge_threshold = ability:GetSpecialValueFor("damage_cleanse")
        self.reset_interval = ability:GetSpecialValueFor("damage_reset_interval")
    else
        self.block = 0
        self.purge_threshold = 0
        self.reset_interval = 0
    end
    if not IsServer() then return end
    self.damage = 0
    self.on_cooldown = false
end

function modifier_t2x2_e:OnRefresh(kv)
    self.parent = self:GetParent()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.block = ability:GetSpecialValueFor("damage_reduction")
        self.purge_threshold = ability:GetSpecialValueFor("damage_cleanse")
        self.reset_interval = ability:GetSpecialValueFor("damage_reset_interval")
    end
end

function modifier_t2x2_e:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_TAKEDAMAGE,
        MODIFIER_PROPERTY_PHYSICAL_CONSTANT_BLOCK,
    }
end

function modifier_t2x2_e:OnTakeDamage(params)
    if not IsServer() then return end
    local parent = self.parent or self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() or ability:GetLevel() <= 0 then return end
    if ability:GetSpecialValueFor("has_facet") == 0 then return end
    if params.unit ~= parent then return end
    if parent:PassivesDisabled() then return end
    if not params.attacker or params.attacker:IsNull() or not params.attacker:GetPlayerOwner() then return end
    if not params.damage or params.damage <= 0 then return end
    if self.on_cooldown then
        return
    end
    local threshold = self.purge_threshold or 0
    if threshold <= 0 then return end
    self.damage = (self.damage or 0) + params.damage
    if self.damage >= threshold then
        self.damage = 0
        parent:Purge(false, true, false, true, true)
        self:PlayEffects()
        local reset_interval = self.reset_interval or 0
        if reset_interval > 0 then
            self.on_cooldown = true
            self:StartIntervalThink(reset_interval)
        end
    end
end

function modifier_t2x2_e:GetModifierPhysical_ConstantBlock(params)
    local parent = self.parent or self:GetParent()
    if not parent or parent:IsNull() or parent:PassivesDisabled() then return 0 end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() or ability:GetLevel() <= 0 then return 0 end
    local hp_pct = ability:GetSpecialValueFor("damage_reduction_hp") or 0
    return (self.block or 0) + parent:GetMaxHealth() * hp_pct * 0.01
end

function modifier_t2x2_e:OnIntervalThink()
    if not IsServer() then return end
    self.on_cooldown = false
    self.damage = 0
    self:StartIntervalThink(-1)
end

function modifier_t2x2_e:PlayEffects()
    local parent = self.parent or self:GetParent()
    if not parent or parent:IsNull() then return end
    local particle_cast = "particles/heroes/t2x2/t2x2_e_purge.vpcf"
    local sound_cast = "Hero_Tidehunter.KrakenShell"
    local effect_cast = ParticleManager:CreateParticle(particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(effect_cast, 3, parent:GetAbsOrigin())
    ParticleManager:SetParticleControl(effect_cast, 4, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(effect_cast)
    EmitSoundOn(sound_cast, parent)
end
